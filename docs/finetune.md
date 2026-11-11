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
| 2: ≤ 15B parameters in total | Qwen2.5-Coder-14B ≈ 14.77B. A LoRA on all 7 projections adds `r × 89,600 × 48 layers`: **r=16 → +69M (14.84B, OK)**, r=32 → +138M (14.91B, OK), **r=64 → +275M (15.04B, over the limit)**. `llm.py` allows `max_lora_rank=64`, so don't use it. Merging the adapter (`merge_lora.py`) leaves exactly the base count. Check with `scripts/count_params.py` and declare the result in the README. |
| 3: offline | The adapter or merged weights must be `COPY`'d into the image. Nothing may be downloaded at run time (`HF_HUB_OFFLINE=1` is already set). |
| 4: no hard-coding | Training examples are whole prompts for many shops. Nothing is keyed on question or shop ids. |
| 8: reproducible | Keep `--seed` fixed and run the final image twice on the same data. The two submissions must agree (the limit is \|ΔPA\| ≤ 0.03); check this with the adapter on, not only for the base. |

## 3. Before anything else: the Docker image cannot run on the RTX 5090

`Dockerfile` uses `pytorch/pytorch:2.4.0-cuda12.1` and `vllm==0.6.4.post1`. Blackwell GPUs need CUDA ≥ 12.8 and a
matching PyTorch/vLLM build (Technical Rule 7). Switch to the base image from the organizers' Docker guideline
and a vLLM release built for CUDA 12.8+ **first**. This blocks the submission with or without fine-tuning.
Retest `--lora` on the new vLLM version.

## 4. Step by step

All steps are in `scripts/finetune.sh`. Environment variables override the defaults at its top.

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
SEEDS="42 7" K=16 bash scripts/finetune.sh harvest
```

This runs the real pipeline on the 3000 train questions with `--save-prompts`. The patched `src/pipeline.py`
now also stores both system/user prompts and `half` in `trace.jsonl`, which the builder needs. Notes:

- **More samples = more solved questions.** `K=16` at `temperature 0.8` finds correct SQL for questions where K=8 at
  0.7 finds none. A second seed adds more. Diversity matters more than volume here.
- **Two GPUs.** The script runs one shard per GPU (`--shard 0/2`, `1/2`, `--tp 1`). The 14B AWQ model fits on one card.
- **Cost.** At K=16 this is roughly 3× the questions and 2× the samples of a public-test run. Time one seed first
  (`--limit 200`) and extrapolate before launching everything.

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
   (`SYSTEM` or `SYSTEM_ALT`), the user message (README, schema, views, date anchors, entity hits, few-shot), and for repaired
   samples every failed attempt plus the `ERROR: … Fix the query` turn with the same `repair_hint` text.
3. **Selection per question.** It keeps up to `--per-q 2` correct samples with **different SQL shapes**, preferring
   first-try correct, then the shortest. Every kept sample becomes a *direct* example (original prompt → correct answer).
   `--repair-share 0.3` of the repaired ones are also kept as a *repair* example (multi-turn prompt → fixed answer).
4. **Unanswerable.** Gold-unanswerable questions with no correct sample get the canonical
   `TYPE: unanswerable / SELECT 1` completion, so abstaining on missing data is learned too.
5. **Thinking samples are skipped** (a different decoding mode), and exact duplicates across seeds are removed.

How to read `stats.json`: `solved_by_type` is the share of train questions with at least one correct sample. That share
caps what fine-tuning can learn. If a type is very low (say `table` or `list`), fix the prompt or views for it
before training, not after.

### Step 4: train the adapter

```bash
bash scripts/finetune.sh train            # bf16 LoRA, needs a GPU with ≥ 40 GB for 12k-token examples
QLORA=1 bash scripts/finetune.sh train    # 4-bit QLoRA for 24–32 GB cards (e.g. one RTX 5090)
```

Train on the **bf16** checkpoint (`Qwen/Qwen2.5-Coder-14B-Instruct`), not the `-AWQ` one. Training through AWQ int4
layers is poorly supported; QLoRA (bitsandbytes 4-bit) is the low-memory route.

| Setting | Value | Why |
|---|---|---|
| target modules | q,k,v,o,gate,up,down | All linear layers; better than attention-only for code. |
| r / alpha | 16 / 32 | Enough for a narrow task, safely under 15B. Try 32 only if val loss plateaus high. |
| lr | 1e-4, cosine, 3% warmup | Standard for LoRA on 7–14B. Halve it if val loss rises after epoch 1. |
| epochs | 2 | The data is model-generated and repetitive; more epochs overfit fast. |
| effective batch | 16 (1 × grad-acc 16) | Stable with variable-length prompts. |
| max length | 12288 | Prompts are long (README + schema + views + shots). Longer examples are **dropped, not truncated**: truncation would cut the answer, which sits at the end. Check the "kept X/Y" lines; if more than ~5% are dropped, raise it or use QLoRA to fit. |
| loss | completion only | Checked in a smoke test: only `TYPE…SQL<|im_end|>` is trained, never the prompt. |
| packing | off | One conversation per sequence; no cross-example attention. |

Watch `eval_loss` on the val shops. It should fall in epoch 1 and flatten in epoch 2. `load_best_model_at_end` keeps
the best checkpoint. A falling train loss with a rising val loss means memorized shops: stop early or lower the lr.

### Step 5: decide with held-out shops, strictly

```bash
bash scripts/finetune.sh eval
```

This runs the full pipeline on the val shops twice, identical settings, without and with `--lora`, and prints strict
PA by answer type. Ship the adapter only if:

- strict PA improves by a clear margin (≥ 2 points on ~600 questions; less is within seed noise, so rerun with a
  second seed to check), **and**
- no answer type got clearly worse, **and**
- the run time is still inside budget. Agreement usually goes up, so time shouldn't go up.

Then run public test once with and once without the adapter and compare leaderboard scores. That is a second unseen-shop
check. Never feed public-test traces back into training.

### Step 6: ship it

Option A, adapter (fastest to try): serve the bf16 base with `--tp 2` and `--lora weights/lora_sql_r16`.
14B bf16 ≈ 29.5 GB of weights split over 2 × 32 GB, which leaves room for the KV cache.

Option B, merged (cleanest for Rule 2): `bash scripts/finetune.sh merge`, then serve
`weights/coder14b_sql_merged` with `--tp 2` and no `--lora` flag. To use AWQ again, quantize the merged model and
**re-run step 5**, because quantization can erase part of the gain.

Either way: `COPY weights/ /app/weights/` in the Dockerfile, point `predict.sh` at the local path, and run the
`docker run --network none` test.

### Optional round 2 (if time allows)

Harvest again on train with the adapter (`--lora`), rebuild with both rounds' traces, and train a fresh adapter
from the base. Questions the first model never solved sometimes get solved by the second. Stop when solved-share and val PA
stop rising.

## 5. Pitfalls checklist

- [ ] Harvest, build and train used **train only**. Public/private test traces never reach `build_sft.py`.
- [ ] Few-shot bank used during harvest and eval excludes the val shops.
- [ ] Strict matcher used for both data selection and the go/no-go decision.
- [ ] Trained on the bf16 checkpoint. LoRA rank ≤ 32, or the adapter merged. `count_params.py` total ≤ 15B, declared in the README.
- [ ] `kept X/Y` after the length filter: few examples dropped.
- [ ] Docker image on CUDA ≥ 12.8 with a Blackwell-capable vLLM. `--lora` tested in that image with `--network none`.
- [ ] Base pipeline kept as the fallback (`predict.sh` without `--lora`) until the adapter wins on held-out shops.

## 6. Worth checking in the pipeline (affects which samples are correct)

`build_chats` adds the few-shot block (examples written **on the canonical views**) only to the `SYSTEM_ALT`
prompt, and that prompt says *"do not use the v_sales / v_orders views"*. With `--hide-raw` (default `True`,
and since it uses `store_true` it can't be turned off from the command line) the raw tables may also be hidden when views exist.
The second prompt may therefore get contradictory instructions. Check a few `SYSTEM_ALT` samples in the trace before
harvesting, because the fine-tuned model will learn whatever behaviour wins there.
