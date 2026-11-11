"""LoRA / QLoRA supervised fine-tuning on the set built by scripts/build_sft.py.

Loss only on the assistant completion (TYPE line + SQL), never on the long prompt (README, schema, rulebook hints).

Example (1 GPU with >= 40 GB, bf16 LoRA on the 14B coder):
    python scripts/train_lora.py --model Qwen/Qwen2.5-Coder-14B-Instruct \
        --data sft/ --out weights/lora_sql_r16 --max-length 12288

Example (24-32 GB GPU, QLoRA 4-bit):
    python scripts/train_lora.py --model Qwen/Qwen2.5-Coder-14B-Instruct --qlora \
        --data sft/ --out weights/lora_sql_r16 --max-length 8192

Train on the bf16 (unquantized) checkpoint, not the -AWQ one. Serve either the bf16 base + adapter in vLLM
(--lora), or merge the adapter (scripts/merge_lora.py) and quantize the merged model again.
"""
from __future__ import annotations

import argparse
import json
import math
from pathlib import Path

import torch
from datasets import load_dataset
from peft import LoraConfig, get_peft_model, prepare_model_for_kbit_training
from transformers import AutoModelForCausalLM, AutoTokenizer
from trl import SFTConfig, SFTTrainer

TARGETS = ["q_proj", "k_proj", "v_proj", "o_proj", "gate_proj", "up_proj", "down_proj"]


def n_tokens(tok, ex):
    return len(tok.apply_chat_template(ex["prompt"] + ex["completion"], tokenize=True, return_dict=False))


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True, help="bf16 base checkpoint (HF id or local dir)")
    ap.add_argument("--data", type=Path, required=True, help="dir with train.jsonl and val.jsonl")
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--qlora", action="store_true", help="load the base in 4-bit (bitsandbytes) to fit a 24-32 GB GPU")
    ap.add_argument("--r", type=int, default=16)
    ap.add_argument("--alpha", type=int, default=32)
    ap.add_argument("--dropout", type=float, default=0.05)
    ap.add_argument("--lr", type=float, default=1e-4)
    ap.add_argument("--epochs", type=float, default=2)
    ap.add_argument("--max-length", type=int, default=12288, help="examples longer than this are DROPPED, never truncated")
    ap.add_argument("--batch", type=int, default=1)
    ap.add_argument("--grad-acc", type=int, default=16)
    ap.add_argument("--eval-steps", type=int, default=50)
    ap.add_argument("--seed", type=int, default=42)
    ap.add_argument("--attn", default="sdpa", help="sdpa | flash_attention_2")
    ap.add_argument("--max-steps", type=int, default=-1, help="for smoke tests")
    a = ap.parse_args(argv)

    torch.manual_seed(a.seed)
    tok = AutoTokenizer.from_pretrained(a.model)
    if tok.pad_token is None:
        tok.pad_token = tok.eos_token

    files = {"train": str(a.data / "train.jsonl")}
    if (a.data / "val.jsonl").exists() and (a.data / "val.jsonl").stat().st_size > 0:
        files["validation"] = str(a.data / "val.jsonl")
    ds = load_dataset("json", data_files=files)
    ds = ds.remove_columns([c for c in ds["train"].column_names if c not in ("prompt", "completion")])

    # Truncation would cut the completion (it sits at the end), so drop over-long examples instead.
    for split in list(ds):
        before = len(ds[split])
        ds[split] = ds[split].filter(lambda ex: n_tokens(tok, ex) <= a.max_length)
        print(f"{split}: kept {len(ds[split])}/{before} examples <= {a.max_length} tokens")

    dtype = torch.bfloat16 if torch.cuda.is_available() and torch.cuda.is_bf16_supported() else torch.float32
    kw = {"dtype": dtype, "attn_implementation": a.attn}
    if a.qlora:
        from transformers import BitsAndBytesConfig

        kw["quantization_config"] = BitsAndBytesConfig(load_in_4bit=True, bnb_4bit_quant_type="nf4",
                                                       bnb_4bit_compute_dtype=torch.bfloat16, bnb_4bit_use_double_quant=True)
    model = AutoModelForCausalLM.from_pretrained(a.model, **kw)
    if a.qlora:
        model = prepare_model_for_kbit_training(model, use_gradient_checkpointing=True)
    model = get_peft_model(model, LoraConfig(r=a.r, lora_alpha=a.alpha, lora_dropout=a.dropout,
                                             target_modules=TARGETS, task_type="CAUSAL_LM"))
    trainable = sum(p.numel() for p in model.parameters() if p.requires_grad)
    total = sum(p.numel() for p in model.parameters())
    print(f"trainable {trainable / 1e6:.1f}M params; base+adapter as loaded {total / 1e9:.3f}B "
          f"(4-bit layers count packed, use scripts/count_params.py on the saved files for Rule 2)")

    has_val = "validation" in ds
    # warmup as an explicit step count: works on old and new transformers (warmup_ratio was removed in v5)
    steps = a.max_steps if a.max_steps > 0 else math.ceil(len(ds["train"]) / (a.batch * a.grad_acc)) * a.epochs
    cfg = SFTConfig(
        output_dir=str(a.out),
        completion_only_loss=True,      # loss on the assistant answer only
        packing=False,                  # keep one conversation per sequence
        max_length=None,                # already filtered above
        per_device_train_batch_size=a.batch,
        per_device_eval_batch_size=1,
        gradient_accumulation_steps=a.grad_acc,
        gradient_checkpointing=True,
        learning_rate=a.lr,
        lr_scheduler_type="cosine",
        warmup_steps=max(1, int(0.03 * steps)),
        num_train_epochs=a.epochs,
        max_steps=a.max_steps,
        weight_decay=0.0,
        bf16=dtype == torch.bfloat16,
        logging_steps=10,
        eval_strategy="steps" if has_val else "no",
        eval_steps=a.eval_steps,
        save_strategy="steps",
        save_steps=a.eval_steps,
        save_total_limit=3,
        load_best_model_at_end=has_val,
        metric_for_best_model="eval_loss" if has_val else None,
        report_to="none",
        seed=a.seed,
        data_seed=a.seed,
    )
    trainer = SFTTrainer(model=model, args=cfg, train_dataset=ds["train"],
                         eval_dataset=ds["validation"] if has_val else None, processing_class=tok)
    trainer.train()
    trainer.save_model(str(a.out))      # adapter_config.json + adapter_model.safetensors
    tok.save_pretrained(str(a.out))
    (a.out / "train_args.json").write_text(json.dumps(vars(a), default=str, indent=1), encoding="utf-8")
    print(f"saved adapter to {a.out}")


if __name__ == "__main__":
    main()
