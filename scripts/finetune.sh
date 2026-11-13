#!/usr/bin/env bash
# End-to-end LoRA fine-tuning loop for the SQL generator. Run step by step the first time (see docs/finetune.md).
# Usage: bash scripts/finetune.sh <step>     steps: bank | harvest | build | train | eval | merge
#
# harvest and eval run through predict.sh, so they use exactly the inference flags (--notes, --canon-names,
# --view-think, --context, ...). The adapter is then trained on the same prompts it will see at inference.
# Only harvest-specific flags (more samples, hotter sampling, no thinking samples, sharding) are added on top.
set -euo pipefail
cd "$(dirname "$0")/.."

TRAIN_DIR="${TRAIN_DIR:-data/train}"                        # questions.jsonl, answers.jsonl, rulebook.md, data/<shop>
VAL_SHOPS="${VAL_SHOPS:-biz_125,biz_126,biz_127,biz_128,biz_129,biz_130}"
GEN_MODEL="${GEN_MODEL:-Qwen/Qwen3-14B-AWQ}"                 # the model predict.sh serves; harvests samples
QUANT="${QUANT:-awq}"                                       # quantization of GEN_MODEL
BASE_BF16="${BASE_BF16:-Qwen/Qwen3-14B}"                    # bf16 weights of the same model, to train the adapter on
ADAPTER="${ADAPTER:-weights/lora_sql_r16}"
MERGED="${MERGED:-weights/sql_merged}"
NGPU="${NGPU:-1}"                                           # harvest: one shard per GPU; eval: tensor parallel over all
SEEDS="${SEEDS:-42 7}"
K="${K:-16}"
EVAL_K="${EVAL_K:-8}"                                       # keep equal to the K you submit with
MAX_LEN="${MAX_LEN:-16384}"                                 # train shops reach ~15K tokens before views; 12288 drops 8 of 30 shops
LIMIT="${LIMIT:-}"                                          # e.g. LIMIT=200 to time a harvest before the full run
PER_Q="${PER_Q:-2}"                                         # correct samples kept per question (training time scales with it)
EPOCHS="${EPOCHS:-2}"
TRAIN_ARGS="${TRAIN_ARGS:-}"                                # extra train_lora.py flags, e.g. "--attn flash_attention_2 --max-steps 10"
BANK=assets/fewshot_bank.no_val.jsonl

step="${1:?step: bank | harvest | build | train | eval | merge}"

need_train_split() {
  [[ -f "$TRAIN_DIR/answers.jsonl" ]] || { echo "$TRAIN_DIR/answers.jsonl not found: point TRAIN_DIR at the TRAIN split (Rule 6: never test data)"; exit 1; }
  [[ -f "$BANK" ]] || { echo "$BANK not found: run 'bash scripts/finetune.sh bank' first"; exit 1; }
}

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
harvest)  # sample the TRAIN split with the inference pipeline; one shard per GPU, several seeds = more correct samples
  need_train_split
  for seed in $SEEDS; do
    for ((g = 0; g < NGPU; g++)); do
      CUDA_VISIBLE_DEVICES=$g bash predict.sh "$GEN_MODEL" "$TRAIN_DIR" "runs/harvest_s${seed}_g${g}" "$QUANT" "$K" \
        --temperature 0.8 --seed "$seed" --think-k 0 --fewshot "$BANK" --save-prompts \
        --shard "${g}/${NGPU}" --tp 1 ${LIMIT:+--limit "$LIMIT"} &
    done
    wait
  done
  ;;
build)
  python scripts/build_sft.py --traces runs/harvest_s*_g*/trace.jsonl --answers "$TRAIN_DIR/answers.jsonl" \
    --out sft --val-shops "$VAL_SHOPS" --per-q "$PER_Q" --repair-share 0.3
  ;;
train)
  python scripts/train_lora.py --model "$BASE_BF16" --data sft --out "$ADAPTER" \
    --r 16 --alpha 32 --lr 1e-4 --epochs "$EPOCHS" --max-length "$MAX_LEN" --grad-acc 16 ${QLORA:+--qlora} ${LIGER:+--liger} $TRAIN_ARGS
  python scripts/count_params.py "$ADAPTER"
  ;;
eval)  # held-out shops, identical inference settings, base vs adapter; decide with strict PA only
  need_train_split
  [[ -f sft/val_ids.txt ]] || { echo "sft/val_ids.txt not found: run the build step first"; exit 1; }
  for run in base lora; do
    lora=()
    if [[ $run == lora ]]; then lora=(--lora "$ADAPTER"); fi
    bash predict.sh "$GEN_MODEL" "$TRAIN_DIR" "runs/val_${run}" "$QUANT" "$EVAL_K" \
      --ids sft/val_ids.txt --fewshot "$BANK" --seed 42 --tp "$NGPU" ${lora[@]+"${lora[@]}"}
  done
  python scripts/eval_strict.py --answers "$TRAIN_DIR/answers.jsonl" --ids sft/val_ids.txt \
    --submission runs/val_base/submission.jsonl runs/val_lora/submission.jsonl
  ;;
merge)
  python scripts/merge_lora.py --base "$BASE_BF16" --adapter "$ADAPTER" --out "$MERGED"
  python scripts/count_params.py "$MERGED"
  ;;
*) echo "unknown step $step"; exit 1 ;;
esac
