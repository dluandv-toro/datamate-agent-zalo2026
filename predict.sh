#!/usr/bin/env bash
# DataMate Agent - Zalo AI Challenge 2026
# Inference entrypoint script
set -euo pipefail

MODEL="${1:-Qwen/Qwen3.5-9B}"
DATA_DIR="${2:-data/public_test}"
OUTPUT_DIR="${3:-output}"
QUANT="${4:-fp8}"
K="${5:-8}"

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
    --view-think 6144 \
    --think-budget 12288 \
    --context 40960 \
    --max-tokens 2048 \
    --threshold 0.55 \
    --notes \
    --canon-names \
    --answer-unanswerable \
    --views llm \
    --debt-views \
    --debt-route \
    --repairs 2

echo "✅ Inference finished! Results saved to ${OUTPUT_DIR}/submission.jsonl"
