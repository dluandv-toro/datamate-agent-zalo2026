#!/usr/bin/env bash
# DataMate Agent - Zalo AI Challenge 2026
# Inference entrypoint script
# Usage: bash predict.sh [MODEL] [DATA_DIR] [OUTPUT_DIR] [QUANT] [K] [extra src.predict flags...]
# Extra flags are appended last, so they override the defaults below (argparse keeps the last value).
# scripts/finetune.sh relies on this so harvest/eval prompts match inference exactly.
set -euo pipefail

MODEL="${1:-Qwen/Qwen3-14B-AWQ}"
DATA_DIR="${2:-data/public_test}"
OUTPUT_DIR="${3:-output}"
QUANT="${4:-awq}"
K="${5:-8}"
EXTRA=("${@:6}")

echo "=========================================================="
echo "🚀 Starting DataMate Inference Pipeline"
echo "Model      : ${MODEL}"
echo "Data Dir   : ${DATA_DIR}"
echo "Output Dir : ${OUTPUT_DIR}"
echo "Quant      : ${QUANT}"
echo "Samples (k): ${K}"
echo "=========================================================="

mkdir -p "${OUTPUT_DIR}"

python -m src.predict \
    --model "${MODEL}" \
    --data "${DATA_DIR}" \
    --output "${OUTPUT_DIR}" \
    --quant "${QUANT}" \
    --k "${K}" \
    --think-k 4 \
    --view-think 4096 \
    --think-budget 8192 \
    --context 32768 \
    --max-tokens 2048 \
    --threshold 0.55 \
    --notes \
    --canon-names \
    --answer-unanswerable \
    --views llm \
    --debt-views \
    --debt-route \
    --repairs 2 \
    ${EXTRA[@]+"${EXTRA[@]}"}

echo "✅ Inference finished! Results saved to ${OUTPUT_DIR}/submission.jsonl"
