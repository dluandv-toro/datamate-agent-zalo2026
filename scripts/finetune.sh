#!/usr/bin/env bash
# End-to-end LoRA fine-tuning loop for the SQL generator. Run step by step the first time (see docs/finetune.md).
# Usage: bash scripts/finetune.sh <step>     steps: bank | harvest | build | train | eval | merge
set -euo pipefail

TRAIN_DIR="${TRAIN_DIR:-data/train}"                       # questions.jsonl, answers.jsonl, rulebook.md, data/<shop>
VAL_SHOPS="${VAL_SHOPS:-biz_125,biz_126,biz_127,biz_128,biz_129,biz_130}"
GEN_MODEL="${GEN_MODEL:-Qwen/Qwen2.5-Coder-14B-Instruct-AWQ}" # model used to harvest samples (what you serve today)
BASE_BF16="${BASE_BF16:-Qwen/Qwen2.5-Coder-14B-Instruct}"   # bf16 weights to train the adapter on
ADAPTER="${ADAPTER:-weights/lora_sql_r16}"
SEEDS="${SEEDS:-42 7}"
K="${K:-16}"
BANK=assets/fewshot_bank.no_val.jsonl

step="${1:?step: bank | harvest | build | train | eval | merge}"

case "$step" in
bank)  # few-shot bank without the validation shops, so no val SQL leaks into training prompts
  python - "$VAL_SHOPS" <<'EOF'
import json, sys
val = set(sys.argv[1].split(","))
rows = [json.loads(l) for l in open("assets/fewshot_bank.jsonl", encoding="utf-8") if l.strip()]
keep = [r for r in rows if r["business_id"] not in val]
open("assets/fewshot_bank.no_val.jsonl", "w", encoding="utf-8").write("".join(json.dumps(r, ensure_ascii=False) + "\n" for r in keep))
print(f"bank: kept {len(keep)}/{len(rows)} rows (dropped val shops)")
EOF
  ;;
harvest)  # sample the TRAIN split with the current pipeline; one shard per GPU, several seeds = more correct samples
  for seed in $SEEDS; do
    for shard in 0 1; do
      CUDA_VISIBLE_DEVICES=$shard python -m src.predict --data "$TRAIN_DIR" --output "runs/harvest_s${seed}_g${shard}" \
        --model "$GEN_MODEL" --k "$K" --temperature 0.8 --seed "$seed" --repairs 2 \
        --fewshot "$BANK" --save-prompts --shard "${shard}/2" --tp 1 &
    done
    wait
  done
  ;;
build)
  python scripts/build_sft.py --traces runs/harvest_s*_g*/trace.jsonl --answers "$TRAIN_DIR/answers.jsonl" \
    --out sft --val-shops "$VAL_SHOPS" --per-q 2 --repair-share 0.3
  ;;
train)
  python scripts/train_lora.py --model "$BASE_BF16" --data sft --out "$ADAPTER" \
    --r 16 --alpha 32 --lr 1e-4 --epochs 2 --max-length 12288 --grad-acc 16 ${QLORA:+--qlora}
  python scripts/count_params.py "$ADAPTER"
  ;;
eval)  # same val shops, same settings, base vs adapter; decide with strict PA only
  python -m src.predict --data "$TRAIN_DIR" --ids sft/val_ids.txt --output runs/val_base \
    --model "$BASE_BF16" --tp 2 --k 8 --seed 42 --fewshot "$BANK"
  python -m src.predict --data "$TRAIN_DIR" --ids sft/val_ids.txt --output runs/val_lora \
    --model "$BASE_BF16" --tp 2 --k 8 --seed 42 --fewshot "$BANK" --lora "$ADAPTER"
  python scripts/eval_strict.py --answers "$TRAIN_DIR/answers.jsonl" --ids sft/val_ids.txt \
    --submission runs/val_base/submission.jsonl runs/val_lora/submission.jsonl
  ;;
merge)
  python scripts/merge_lora.py --base "$BASE_BF16" --adapter "$ADAPTER" --out weights/coder14b_sql_merged
  python scripts/count_params.py weights/coder14b_sql_merged
  ;;
*) echo "unknown step $step"; exit 1 ;;
esac
