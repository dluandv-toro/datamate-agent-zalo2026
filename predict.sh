#!/usr/bin/env bash
# DataMate Agent - Zalo AI Challenge 2026
# Offline multi-GPU entrypoint (BTC Docker standard: bash /code/predict.sh with /data -> /result).
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

PYTHON_BIN="${PYTHON_BIN:-$(command -v python3 || command -v python)}"

if [[ -n "${MODEL_DIR:-}" ]]; then
    MODEL="${MODEL_DIR}"
elif [[ -n "${1:-}" ]]; then
    MODEL="$1"
elif [[ -d "/code/models/Qwen3.5-9B" ]]; then
    MODEL="/code/models/Qwen3.5-9B"
elif [[ -d "/models/Qwen3.5-9B" ]]; then
    MODEL="/models/Qwen3.5-9B"
else
    MODEL="Qwen/Qwen3.5-9B"
fi

if [[ -n "${DATA_DIR:-}" ]]; then
    DATA="${DATA_DIR}"
elif [[ -n "${2:-}" ]]; then
    DATA="$2"
elif [[ -f "/data/questions.jsonl" ]]; then
    DATA="/data"
else
    DATA="data/public_test"
fi

if [[ -n "${OUTPUT_DIR:-}" ]]; then
    OUT="${OUTPUT_DIR}"
elif [[ -n "${RESULT_DIR:-}" ]]; then
    OUT="${RESULT_DIR}"
elif [[ -n "${3:-}" ]]; then
    OUT="$3"
elif [[ -d "/result" || -f "/data/questions.jsonl" ]]; then
    OUT="/result"
else
    OUT="output"
fi

K="${K:-${5:-8}}"
GPU_MEM="${GPU_MEM:-0.92}"
T="${TIMEOUT_SECONDS:-21000}"
DEADLINE=$(( T > 900 ? T - 900 : T ))
FEWSHOT="${FEWSHOT_PATH:-assets/fewshot_bank.jsonl}"
LORA_PATH="${LORA_DIR:-/code/models/lora}"

if [[ -n "${CUDA_VISIBLE_DEVICES:-}" ]]; then
    IFS=',' read -ra GPU_IDS <<< "${CUDA_VISIBLE_DEVICES}"
else
    DET_GPUS="$(nvidia-smi -L 2>/dev/null | grep -c '^GPU ' || true)"
    DET_GPUS="${DET_GPUS:-1}"
    if (( DET_GPUS < 1 )); then
        DET_GPUS=1
    fi
    GPU_IDS=()
    for ((i = 0; i < DET_GPUS; i++)); do
        GPU_IDS+=("$i")
    done
fi
NG="${NUM_GPUS:-${#GPU_IDS[@]}}"
if (( NG < 1 )); then
    NG=1
fi

read -r GPU_VRAM_GB GPU_CAP_MAJOR GPU_CAP_MINOR <<< "$(CUDA_VISIBLE_DEVICES="${GPU_IDS[0]}" "${PYTHON_BIN}" -c '
import torch
if torch.cuda.is_available():
    p = torch.cuda.get_device_properties(0)
    print(f"{int(p.total_memory // (1024**3))} {p.major} {p.minor}")
else:
    print("32 12 0")
' 2>/dev/null || echo "32 12 0")"
GPU_VRAM_GB="${GPU_VRAM_GB:-32}"
GPU_CAP_MAJOR="${GPU_CAP_MAJOR:-12}"
GPU_CAP_MINOR="${GPU_CAP_MINOR:-0}"

if (( GPU_VRAM_GB >= 30 )); then
    QUANT="${QUANT:-${4:-none}}"
    CONTEXT_LEN="${CONTEXT_LEN:-40960}"
    ENGINE="${DATAMATE_ENGINE:-{\"max_num_seqs\":96,\"max_num_batched_tokens\":8192,\"attention_backend\":\"TRITON_ATTN\"}}"
elif (( GPU_CAP_MAJOR > 8 || (GPU_CAP_MAJOR == 8 && GPU_CAP_MINOR >= 9) )); then
    QUANT="${QUANT:-${4:-fp8}}"
    CONTEXT_LEN="${CONTEXT_LEN:-40960}"
    ENGINE="${DATAMATE_ENGINE:-{\"kv_cache_dtype\":\"fp8\",\"max_num_seqs\":64,\"max_num_batched_tokens\":4096,\"attention_backend\":\"TRITON_ATTN\"}}"
else
    QUANT="${QUANT:-${4:-none}}"
    CONTEXT_LEN="${CONTEXT_LEN:-16384}"
    ENGINE="${DATAMATE_ENGINE:-{\"max_num_seqs\":32,\"max_num_batched_tokens\":4096,\"attention_backend\":\"TRITON_ATTN\"}}"
fi

echo "=========================================================="
echo "Starting DataMate Inference Pipeline"
echo "Model      : ${MODEL}"
echo "Data Dir   : ${DATA}"
echo "Output Dir : ${OUT}"
echo "Quant      : ${QUANT}"
echo "Samples (k): ${K}"
echo "GPUs       : ${NG} (devices: ${GPU_IDS[*]})"
echo "GPU Info   : ~${GPU_VRAM_GB}GB VRAM (sm_${GPU_CAP_MAJOR}${GPU_CAP_MINOR}), Context=${CONTEXT_LEN}"
echo "Engine     : ${ENGINE}"
echo "=========================================================="

if [[ "${HF_HUB_OFFLINE:-0}" == "1" && ! -d "${MODEL}" ]]; then
    echo "WARNING: HF_HUB_OFFLINE=1 and local model dir '${MODEL}' does not exist; relying strictly on local HF cache." >&2
fi

mkdir -p "${OUT}/logs"

COMMON_ARGS=(
    --model "${MODEL}"
    --data "${DATA}"
    --k "${K}"
    --think-k 4
    --view-think 4096
    --think-budget 12288
    --context "${CONTEXT_LEN}"
    --max-tokens 2048
    --threshold 0.50
    --gpu-mem "${GPU_MEM}"
    --notes
    --canon-names
    --answer-unanswerable
    --views llm
    --debt-views
    --debt-route
    --repairs 3
    --seed 42
    --deadline "${DEADLINE}"
    --engine "${ENGINE}"
)

if [[ -n "${QUANT}" && "${QUANT,,}" != "none" ]]; then
    COMMON_ARGS+=(--quant "${QUANT}")
fi
if [[ -f "${FEWSHOT}" ]]; then
    COMMON_ARGS+=(--fewshot "${FEWSHOT}")
fi
if [[ -d "${LORA_PATH}" ]]; then
    COMMON_ARGS+=(--lora "${LORA_PATH}" --lora-thinking)
fi

if (( NG == 1 )); then
    CUDA_VISIBLE_DEVICES="${GPU_IDS[0]}" "${PYTHON_BIN}" -m src.predict \
        --output "${OUT}" \
        --shard "0/1" \
        "${COMMON_ARGS[@]}"
else
    SHARD_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/datamate_shards.XXXXXX")"
    PIDS=()
    for ((i = 0; i < NG; i++)); do
        DEV="${GPU_IDS[$i]:-$i}"
        SHARD_OUT="${SHARD_ROOT}/shard${i}"
        mkdir -p "${SHARD_OUT}"
        CUDA_VISIBLE_DEVICES="${DEV}" timeout --signal=TERM --kill-after=15s "${T}s" \
            "${PYTHON_BIN}" -m src.predict \
            --output "${SHARD_OUT}" \
            --shard "${i}/${NG}" \
            "${COMMON_ARGS[@]}" > "${SHARD_ROOT}/shard${i}.log" 2>&1 &
        PIDS+=($!)
    done

    FAIL=0
    for ((i = 0; i < NG; i++)); do
        if ! wait "${PIDS[$i]}"; then
            FAIL=1
            echo "WARNING: shard ${i}/${NG} exited non-zero; tailing log:" >&2
            tail -n 40 "${SHARD_ROOT}/shard${i}.log" >&2 || true
        fi
    done

    "${PYTHON_BIN}" -m src.submission merge "${OUT}" \
        --questions "${DATA}/questions.jsonl" \
        --shards "${SHARD_ROOT}" \
        --cleanup
    rm -rf "${SHARD_ROOT}"
    if (( FAIL != 0 )); then
        echo "WARNING: one or more shards exited non-zero before/after timeout; partial outputs were merged." >&2
    fi
fi

"${PYTHON_BIN}" -m src.submission check "${OUT}/submission.jsonl" --questions "${DATA}/questions.jsonl"
echo "Inference finished! Results saved to ${OUT}/submission.jsonl"
