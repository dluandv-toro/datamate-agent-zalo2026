"""Merge a LoRA adapter into its bf16 base so the shipped model has exactly the base parameter count (Rule 2).

    python scripts/merge_lora.py --base Qwen/Qwen2.5-Coder-14B-Instruct \
        --adapter weights/lora_sql_r16 --out weights/coder14b_sql_merged

Then either serve weights/coder14b_sql_merged in bf16 (tp=2 on the 2x RTX 5090), or quantize it to AWQ/GPTQ with
your usual tool and serve that. After quantizing, re-run the held-out evaluation: quantization can undo part of the gain.
"""
import argparse

import torch
from peft import PeftModel
from transformers import AutoModelForCausalLM, AutoTokenizer


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", required=True)
    ap.add_argument("--adapter", required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args(argv)
    model = AutoModelForCausalLM.from_pretrained(a.base, dtype=torch.bfloat16)
    model = PeftModel.from_pretrained(model, a.adapter).merge_and_unload()
    model.save_pretrained(a.out, safe_serialization=True, max_shard_size="5GB")
    AutoTokenizer.from_pretrained(a.adapter).save_pretrained(a.out)
    print(f"merged model saved to {a.out}")


if __name__ == "__main__":
    main()
