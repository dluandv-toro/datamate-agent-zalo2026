# Fine-tuning the SQL generator (LoRA, rejection sampling)

This guide fine-tunes the model that writes the `TYPE:` line + DuckDB SQL in `src/pipeline.py`
(`Pipeline.sample` and `_repair`, the calls made with `lora=True`). View drafting (`views.py`) and debt
drafting (`debts.py`) keep using the base model; they have no gold answer to learn from.

## 1. The method in one picture

```
 train questions ──► current pipeline (k samples, repairs) ──► trace.jsonl (prompt + every sample + its answer)
                                                                        │
                                       strict match against train gold  ▼  (rulebook §9: exact)
                                                              correct samples only
                                                                        │
                         build_sft.py: rebuild the exact conversation   ▼  split by SHOP (val shops held out)
                                                         sft/train.jsonl, sft/val.jsonl
                                                                        │
                                           train_lora.py (loss on answer only)
                                                                        ▼
                                  LoRA adapter ──► eval on held-out shops, strict PA, base vs adapter
                                                                        │ better? ship it. Otherwise keep the base.
                                                                        ▼
                                          (optional round 2: harvest again with the adapter)
```

This is **rejection-sampling fine-tuning** (also known as STaR, RFT or expert iteration). We have gold
*answers* for the 3000 train questions but no gold *SQL*. The pipeline samples many SQL queries, we execute
them, and we keep only the queries whose result equals the gold answer. The model is then trained on its own best
work, in exactly the prompt format it sees at inference time.

What it improves, realistically:

- **Agreement.** The correct pattern becomes the most likely one, so more of the K votes land on the same
  answer. Fewer abstains, and fewer wrong majority votes.
- **Format and conventions.** TYPE choice, `COUNT(DISTINCT order)`, rounding, view usage, half-open date
  windows, the debt macros.
- **Repairs.** Repaired trajectories teach the model to fix an error in one turn.

What it cannot do: learn a question type that no sample ever solved. Those stay unsolved, and the only way
in is round 2 (more samples, thinking samples, or a fix in the prompt or views).

## 2. Competition rules that apply

| Rule | What to do |
|---|---|
| 6: no training on test data | Harvest and train **only on `data/train`**. `build_sft.py` exits if a trace id is not in the train answers. Never run `build`/`train` on public or private test traces. |
| 2: ≤ 15B parameters in total | Qwen3-14B ≈ 14.77B (40 layers). A LoRA on all 7 projections adds `r × 100,352 × 40 layers`: **r=16 → +64M (14.83B, OK)**, r=32 → +128M (14.90B, OK), **r=64 → +257M (15.03B, over the limit)**. Qwen2.5-Coder-14B (48 layers, `r × 89,600` per layer) gives the same verdicts. `llm.py` allows `max_lora_rank=64`, so don't use it. Merging the adapter (`merge_lora.py`) leaves exactly the base count. Check with `scripts/count_params.py` and declare the result in the README. |
| 3: offline | The adapter or merged weights must be `COPY`'d into the image. Nothing may be downloaded at run time (`HF_HUB_OFFLINE=1` is already set). |
| 4: no hard-coding | Training examples are whole prompts for many shops. Nothing is keyed on question or shop ids. |
| 8: reproducible | Keep `--seed` fixed and run the final image twice on the same data. The two submissions must agree (the limit is \|ΔPA\| ≤ 0.03); check this with the adapter on, not only for the base. |

## 3. Before anything else: the pinned vLLM cannot serve the model or run on the RTX 5090

`Dockerfile` uses `pytorch/pytorch:2.4.0-cuda12.1` and `pyproject.toml` pins `vllm==0.6.4.post1`. Two problems:

- `predict.sh` serves **Qwen3-14B-AWQ**. vLLM added the Qwen3 architecture in the 0.8 series (use ≥ 0.8.5), so the pinned
  version cannot load it at all (harvest, eval and submission all go through it).
- Blackwell GPUs need CUDA ≥ 12.8 and a matching PyTorch/vLLM build (Technical Rule 7).

Move to the organizers' base image and a vLLM release built for CUDA 12.8+ **first**. This blocks the submission with
or without fine-tuning. Retest `--lora` on the new vLLM version.

## 4. Step by step

All steps are in `scripts/finetune.sh`. Environment variables override the defaults at its top:

| Variable | Default | Meaning |
|---|---|---|
| `TRAIN_DIR` | `data/train` | train split: `questions.jsonl`, `answers.jsonl`, `rulebook.md`, `data/<shop>` |
| `GEN_MODEL` / `QUANT` | `Qwen/Qwen3-14B-AWQ` / `awq` | the model `predict.sh` serves; harvests samples and runs the eval |
| `BASE_BF16` | `Qwen/Qwen3-14B` | bf16 weights **of the same model**, to train the adapter on |
| `NGPU` | `1` | harvest: one shard per GPU; eval: tensor parallel over all of them |
| `SEEDS` / `K` | `42 7` / `16` | harvest seeds and samples per question |
| `EVAL_K` | `8` | samples per question in the eval; keep it equal to what you submit with |
| `MAX_LEN` | `16384` | training examples longer than this are dropped |
| `LIMIT` | – | e.g. `LIMIT=200` to time a harvest first |
| `PER_Q` / `EPOCHS` | `2` / `2` | correct samples kept per question; training epochs. Both scale training time |
| `QLORA` / `LIGER` | – | set to `1` for 4-bit QLoRA / Liger fused cross-entropy |
| `TRAIN_ARGS` | – | extra `train_lora.py` flags, e.g. `--attn flash_attention_2`, `--max-steps 5` |

**Harvest and eval call `predict.sh`**, which forwards extra flags to `src.predict` after its own defaults. The
prompts the adapter is trained on are then built with the same flags it will see at inference (`--notes`,
`--canon-names`, `--view-think`, `--context`, ...). If you change `predict.sh`, harvest again: an adapter trained on
other prompts can be worse than none.

The train split is the `train/` folder of `train.zip` (it holds `questions.jsonl`, `answers.jsonl`, `rulebook.md`, `calendar.csv`, `data/`).
Put it at `data/train` or set `TRAIN_DIR`.

### Step 1: few-shot bank without the validation shops

```bash
VAL_SHOPS=biz_125,biz_126,biz_127,biz_128,biz_129,biz_130 bash scripts/finetune.sh bank
# bank: kept 876/1194 rows (dropped val shops)
```

**Why:** `assets/fewshot_bank.jsonl` holds gold-verified SQL from every train shop. If the val shops' SQL showed
up in training prompts, the validation score would be optimistic. Use the same filtered bank for harvesting **and** for
the base-vs-adapter comparison.

Choice of val shops: hold out **whole shops**, never random questions. The test sets are shops the model has never seen
(`dev_001…dev_014`), and a random split would measure memorized schemas. Pick ~6 shops that together cover
the file styles (flat CSV, multi-sheet Excel, SQLite POS, pharmacy batches, debts). `biz_125–biz_130` already mixes
flat files, POS-style CSVs, a KiotViet-style export and a monthly multi-file book.

### Step 2: harvest samples on train

```bash
NGPU=2 SEEDS="42 7" K=16 bash scripts/finetune.sh harvest
```

This runs `predict.sh` on the 3000 train questions, adding `--k 16 --temperature 0.8 --seed S --think-k 0
--fewshot <bank without val shops> --save-prompts --shard g/NGPU --tp 1`. With `--save-prompts`, `src/pipeline.py` stores
both system/user prompts, `half` and the `--notes` prefill in `trace.jsonl`; the builder needs all three. Notes:

- **More samples = more solved questions.** `K=16` at `temperature 0.8` finds correct SQL for questions where K=8 at
  0.7 finds none. A second seed adds more. Diversity matters more than volume here.
- **No thinking samples.** The builder skips them (a different decoding mode), so `--think-k 0` saves the time.
- **GPUs.** One shard per GPU (`--shard g/NGPU`, `--tp 1`). The 14B AWQ model fits on one 32 GB card.
- **Cost.** At K=16 this is roughly 3× the questions and 2× the samples of a public-test run, plus view drafting for
  30 shops. Time one seed first (`LIMIT=200`) and extrapolate before launching everything.

### Step 3: build the dataset

```bash
bash scripts/finetune.sh build
cat sft/stats.json
```

What `build_sft.py` does, and why:

1. **Strict matching.** It implements rulebook §9: money exact to the đồng, percent equal after rounding to 2 dp, type
   must be equal, strings compared ignoring case, spaces and punctuation but **not** accents, tables as a row multiset, lists in order.
   `src/scoring.py` accepts numbers within **1%** and number↔percent swaps. In a test with 300 answers, 32 of them
   off by 0.4%, it counted all 300 as correct. Using it here would train the model on wrong SQL. (Fix `scoring.py`
   too, or your local PA reads higher than the leaderboard.)
2. **Rebuilding the conversation.** Each sample is turned back into the exact chat it came from: the system prompt
   (`SYSTEM` twice when a few-shot bank is used, else `SYSTEM` / `SYSTEM_ALT`), the user message (README, schema, views,
   date anchors, entity hits, few-shot on the second prompt), and for repaired samples every failed attempt plus the
   `ERROR: … Fix the query` turn with the same `repair_hint` text. `tests/test_build_sft.py` drives the real
   `Pipeline._repair` with a fake engine and checks the rebuilt chat is exactly the one the model answered.
3. **Selection per question.** It keeps up to `--per-q 2` correct samples with **different SQL shapes**, preferring
   first-try correct, then the shortest. A kept sample becomes a *direct* example (original prompt → correct answer)
   when its answer starts with the `--notes` prefill (`Notes:\n-`) that inference forces on a first try. A repair-turn
   answer usually does not, so it is kept only as a *repair* example (multi-turn prompt → fixed answer); otherwise
   `--repair-share 0.3` of the repaired ones are also kept as repair examples. `stats.json` counts the skipped direct
   ones as `direct_skipped_no_prefill`.
4. **Unanswerable.** Gold-unanswerable questions with no correct sample get the canonical
   `TYPE: unanswerable / SELECT 1` completion (after the prefill and a one-line note), so abstaining on missing data is
   learned too.
5. **Thinking samples are skipped** (a different decoding mode), and exact duplicates across seeds are removed.

How to read `stats.json`: `solved_by_type` is the share of train questions with at least one correct sample. That share
caps what fine-tuning can learn. If a type is very low (say `table` or `list`), fix the prompt or views for it
before training, not after.

### Step 4: train the adapter

```bash
pip install -r requirements-finetune.txt          # separate env from inference (vllm pins its own torch/transformers)
LIGER=1 bash scripts/finetune.sh train            # bf16 LoRA, 80 GB GPU (A100/H100) for 16k-token examples
QLORA=1 LIGER=1 bash scripts/finetune.sh train    # 4-bit QLoRA, 32–48 GB GPU (one RTX 5090 is tight at 16k: try it with LIMIT'ed data first)
```

Train on the **bf16** checkpoint of the model you serve (`Qwen/Qwen3-14B` for `Qwen3-14B-AWQ`), not the `-AWQ` one.
Training through AWQ int4 layers is poorly supported; QLoRA (bitsandbytes 4-bit) is the low-memory route. `--liger`
uses a fused linear cross-entropy, so the 16k × 152k-vocab logits are never materialized (several GB saved).

#### On an A100

An A100 has bf16 and FlashAttention-2, and is not Blackwell, so the CUDA 12.8 problem of section 3 does not apply to
training. (Harvest still needs a vLLM that serves Qwen3, ≥ 0.8.5.)

```bash
pip install -r requirements-finetune.txt   # optional: pip install flash-attn --no-build-isolation

# 1. smoke run first: checks the env end to end, and its s/it gives the time of the full run
LIGER=1 MAX_LEN=20480 TRAIN_ARGS="--max-steps 5 --eval-steps 5" ADAPTER=weights/smoke bash scripts/finetune.sh train

# 2a. A100 80GB: plain bf16 LoRA, long enough to keep biz_119/biz_120
LIGER=1 MAX_LEN=20480 TRAIN_ARGS="--attn flash_attention_2" bash scripts/finetune.sh train
# 2b. A100 40GB: bf16 weights alone are ~29.5 GB, so use 4-bit QLoRA
QLORA=1 LIGER=1 MAX_LEN=16384 bash scripts/finetune.sh train
```

Drop `--attn flash_attention_2` if `flash-attn` is not installed (`sdpa` uses a flash kernel at batch 1 anyway).

**Time.** Every token of the long prompt is run forward and backward, even though only the answer is in the loss. So the
cost is the token count `train_lora.py` prints (`kept … ; X M tokens`), not the number of examples. As a rough guide, a
14B bf16 LoRA with gradient checkpointing runs on the order of 1–2K tokens/s on one A100. With ~4–5K examples of ~11K
tokens, that is around 50M tokens per epoch, so **expect many hours per epoch**: read the smoke run's s/it × total steps
before committing. QLoRA is slower again (dequantization). To cut time: `EPOCHS=1` first and check the eval, then
`PER_Q=1` at the build step (half the examples). Evals use a random 200 val examples (`--val-max`) so they stay cheap.

Qwen3 note: inference calls the chat template with `enable_thinking=False`, which renders an empty
`<think>\n\n</think>\n\n` before the answer. Rendering prompt + completion for training produces the same empty block, so
the training and inference token sequences agree. It just sits inside the trained completion.

| Setting | Value | Why |
|---|---|---|
| target modules | q,k,v,o,gate,up,down | All linear layers; better than attention-only for code. |
| r / alpha | 16 / 32 | Enough for a narrow task, safely under 15B. Try 32 only if val loss plateaus high. |
| lr | 1e-4, cosine, 3% warmup | Standard for LoRA on 7–14B. Halve it if val loss rises after epoch 1. |
| epochs | 2 | The data is model-generated and repetitive; more epochs overfit fast. |
| effective batch | 16 (1 × grad-acc 16) | Stable with variable-length prompts. |
| max length | 16384 | Prompts are long: on the train shops, system + rulebook + README + schema + 4 shots is 7.4K–15K Qwen3 tokens (median 9.6K) **before** views and hints. 12288 would drop every example of 8 shops (biz_108, 117, 119, 120, 122, 123, 124, 128): the big schemas, exactly the hard cases. Longer examples are **dropped, not truncated**: truncation would cut the answer, which sits at the end. Check the "kept X/Y" lines; biz_119/biz_120 may still need ~18K. |
| loss | completion only | Checked in a smoke test: only `TYPE…SQL<|im_end|>` is trained, never the prompt. |
| packing | off | One conversation per sequence; no cross-example attention. |

Watch `eval_loss` on the val shops. It should fall in epoch 1 and flatten in epoch 2. `load_best_model_at_end` keeps
the best checkpoint. A falling train loss with a rising val loss means memorized shops: stop early or lower the lr.

### Step 5: decide with held-out shops, strictly

```bash
bash scripts/finetune.sh eval
```

This runs `predict.sh` on the val shops twice, identical settings (`GEN_MODEL`, `EVAL_K`, seed 42), without and with
`--lora`, and prints strict PA by answer type. The adapter is applied on the **AWQ** model you serve: vLLM supports
LoRA on AWQ bases, and that is the configuration you would ship (Option A below). Ship the adapter only if:

- strict PA improves by a clear margin (≥ 2 points on ~600 questions; less is within seed noise, so rerun with a
  second seed to check), **and**
- no answer type got clearly worse, **and**
- the run time is still inside budget. Agreement usually goes up, so time shouldn't go up.

Then run public test once with and once without the adapter and compare leaderboard scores. That is a second unseen-shop
check. Never feed public-test traces back into training.

### Step 6: ship it

Option A, adapter (what step 5 measured): `bash predict.sh <AWQ model> <data> <out> awq 8 --lora weights/lora_sql_r16`.
Serving the bf16 base instead (`--tp 2`, 14B bf16 ≈ 29.5 GB over 2 × 32 GB) also works, but re-run step 5 that way.

Option B, merged (cleanest for Rule 2): `bash scripts/finetune.sh merge`, then serve
`weights/sql_merged` with `--tp 2` and no `--lora` flag. To use AWQ again, quantize the merged model and
**re-run step 5**, because quantization can erase part of the gain.

Either way: `COPY weights/ /app/weights/` in the Dockerfile, point `predict.sh` at the local path, and run the
`docker run --network none` test.

### Optional round 2 (if time allows)

Harvest again on train with the adapter (`--lora`), rebuild with both rounds' traces, and train a fresh adapter
from the base. Questions the first model never solved sometimes get solved by the second. Stop when solved-share and val PA
stop rising.

## 5. Pitfalls checklist

- [ ] Harvest, build and train used **train only**. Public/private test traces never reach `build_sft.py`.
- [ ] Harvested with the **current** `predict.sh` (same model, flags, prompts). Changed it since? Harvest again.
- [ ] Few-shot bank used during harvest and eval excludes the val shops.
- [ ] Strict matcher used for both data selection and the go/no-go decision.
- [ ] Trained on the bf16 checkpoint. LoRA rank ≤ 32, or the adapter merged. `count_params.py` total ≤ 15B, declared in the README.
- [ ] `kept X/Y` after the length filter: few examples dropped.
- [ ] Docker image on CUDA ≥ 12.8 with a Blackwell-capable vLLM. `--lora` tested in that image with `--network none`.
- [ ] Base pipeline kept as the fallback (`predict.sh` without `--lora`) until the adapter wins on held-out shops.

## 6. Worth checking in the pipeline (affects which samples are correct)

An earlier version gave the few-shot block (examples on the canonical views) to `SYSTEM_ALT`, which says *"do not use
the v_sales / v_orders views"*, with `--hide-raw` forced on. That is fixed: with a bank both prompts are `SYSTEM` and
only the second gets the shots, and `--hide-raw` is off unless passed. Still, read a few samples of each prompt in a
`LIMIT=200` harvest trace before the full run: the fine-tuned model learns whatever behaviour wins there.
