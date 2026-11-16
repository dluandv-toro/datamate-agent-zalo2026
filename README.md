# DataMate: Agentic Tabular QA System (Zalo AI Challenge 2026)

This repository contains the technical solution for the **DataMate track of Zalo AI Challenge 2026**: an offline, multi-sample Text-to-SQL agent over heterogeneous Vietnamese retail tables (SQLite, multi-sheet Excel, and CSV) executed in a DuckDB sandbox.

---

## 1. Model Manifest & Competition Compliance

- **Foundation LLM**: `Qwen/Qwen3.5-9B` ([Hugging Face](https://huggingface.co/Qwen/Qwen3.5-9B))
  - **HF Revision**: `c202236235762e1c871ad0ccb60c8ee5ba337b9a` (`2026-03-02T00:51:43Z`)
  - **License**: `Apache-2.0`
  - **Parameter Count**: `9,653,104,368` (~9.65B `<= 15B` parameter limit, single LLM, no external API or internet calls, no separate embedding/reranker models)
  - **Precision & Runtime**: Native `bfloat16` weights and `bfloat16` KV cache (`TRITON_ATTN` backend, `max_num_seqs=96`) on `2 × NVIDIA RTX 5090 (32 GB VRAM each, 64 GB total), 512 GB RAM` (with automatic `fp8` fallback on 24 GB GPUs), `vllm==0.33.0` (`torch==2.14.0+cu130`, CUDA 13.0 >= 12.8 for Blackwell `sm_120`, `transformers==5.20.2`), `duckdb==2.0.0`, `pandas==2.2.3`
  - **Manifest**: See [model_manifest.json](model_manifest.json), [training_code/README.md](training_code/README.md), and [training_code/data_manifest.json](training_code/data_manifest.json).
- **Offline Execution Guarantee**: Container runs with `HF_HUB_OFFLINE=1` and `TRANSFORMERS_OFFLINE=1` (`--network none`), reading input read-only from `/data` and writing `/result/submission.jsonl` and per-question JSON logs under `/result/logs/`.

### 1.2. Data, Few-Shot Bank & Training Declaration

- **Model Training Status**: **No fine-tuning / SFT / LoRA weight training or synthetic training data generation was performed.** Inference runs directly on unmodified official `Qwen/Qwen3.5-9B` base weights packaged inside `/code/models/Qwen3.5-9B`.
- **Training Few-Shot Bank (`assets/fewshot_bank.jsonl`)**: `1,711` verified DuckDB Text-to-SQL examples (SHA-256 `2844dcb5f67185a958d7701f491f71cfb8a7700ced59e9ee481e6163252f438e`) filtered strictly from the official `train` split (`3,000` raw questions across `30` businesses `biz_101`–`biz_130`), with `0` overlap with `public_test` or `private_test`. Never trained or tuned on test data or test answers. Full paths, byte sizes, and SHA-256 checksums are recorded in [training_code/data_manifest.json](training_code/data_manifest.json).

## 2. Architecture & Project Structure

1. **Multi-format Ingestion (`src/ingest.py`, `src/schema.py`)**: Loads `.sqlite`, `.xlsx` (`openpyxl`/`python-calamine`), and `.csv` into in-memory DuckDB tables, canonicalizes Vietnamese spelling/unit variations, and prunes large schemas to fit prompt context cleanly.
2. **Dynamic Canonical Views & Debt Layer (`src/views.py`, `src/debts.py`)**: Per shop, drafts `v_sales` / `v_orders` views and `debt_at` / `debt_new` / `debt_repaid` DuckDB macros using execution-based self-consistency and watchdog timeouts.
3. **Hybrid SQL Generation & Voting (`src/pipeline.py`, `src/prompts.py`, `src/hints.py`, `src/sqlexec.py`, `src/voting.py`)**:
   - Generates `k=8` non-thinking SQL candidates across dual prompts (`SYSTEM` + retrieved training few-shot examples from `assets/fewshot_bank.jsonl`), auto-repairs SQL errors up to 3 turns, and routes hard/debt questions to `think_k=4` thinking samples.
   - Aggregates valid candidates via consensus voting with `effective_threshold` (`0.50` / `5/12` conditional margin) and out-of-range unanswerable checks.
4. **Multi-GPU Data Parallelism (`predict.sh`, `src/submission.py`)**: Auto-detects available GPUs (e.g. `2 × RTX 5090 32 GB`), launches 1 shop-sharded worker per GPU (`--shard i/N`), merges shard predictions/logs via `python3 -m src.submission merge`, and verifies submission schema with `python3 -m src.submission check`.

```text
.
├── assets/
│   └── fewshot_bank.jsonl     # Verified training-set Text-to-SQL few-shot bank
├── models/                    # Local offline model weights (models/Qwen3.5-9B)
├── training_code/             # Training status, data manifest (SHA-256) & reproducibility docs
│   ├── README.md
│   └── data_manifest.json
├── src/                       # Core inference pipeline, DuckDB sandbox, voting, submission CLI
├── tests/                     # Automated unit & regression test suite
├── Dockerfile                 # FROM vllm/vllm-openai:v0.33.0, WORKDIR /code, offline ENV
├── predict.sh                 # Offline command entrypoint (bash /code/predict.sh)
├── model_manifest.json        # Exact model revision, parameter count, license & config
├── requirements.txt           # Pinned data libs matching Colab + vllm==0.33.0 base image
└── pyproject.toml             # Base data deps + optional [llm] extra for local vs GPU sync
```

---

## 3. Local Development & Testing (`uv`)

Data/unit tests do not require downloading CUDA/vLLM locally because `vllm`, `torch`, and `transformers` are scoped under `[project.optional-dependencies] llm`:

```bash
# Lightweight local test environment
uv sync
uv run pytest -v tests/

# Full GPU inference environment (on CUDA 13 machine)
uv sync --extra llm
```

---

## 4. Docker Build, Offline Smoke Test & Submission Packaging

### 4.1. Download Base Model Weights Offline

Download the exact pinned revision of `Qwen/Qwen3.5-9B` into `models/Qwen3.5-9B`:

```bash
hf download Qwen/Qwen3.5-9B \
  --revision c202236235762e1c871ad0ccb60c8ee5ba337b9a \
  --local-dir models/Qwen3.5-9B
```

### 4.2. Build Image (`linux/amd64`)

Ensure at least ~80 GB free disk space before building:

```bash
docker build --platform linux/amd64 -t zaic2026_datamate_zeplaophobia:final .
```

### 4.3. Verify Container Layout & Offline Run (Scoring Command)

Test with 2 GPUs, read-only `/data`, writable `/result`, `--shm-size=16g`, and `--network none`:

```bash
docker run --rm --network none --entrypoint "" \
  zaic2026_datamate_zeplaophobia:final find /code -maxdepth 2

docker run --rm --gpus '"device=0,1"' --network none --shm-size=16g \
  --entrypoint bash \
  -v /path/to/public_test:/data:ro \
  -v /path/to/output:/result \
  zaic2026_datamate_zeplaophobia:final /code/predict.sh
```

Verify output format and reproducibility:

```bash
python3 -m src.submission check /path/to/output/submission.jsonl \
  --questions /path/to/public_test/questions.jsonl
```

### 4.4. Export Compressed Archive (Uncompressed `<= 100 GB`) & MD5 Checksum

```bash
set -o pipefail
docker save zaic2026_datamate_zeplaophobia:final | pigz -p 8 > zaic2026_datamate_zeplaophobia.tar.gz

# Verify uncompressed tar size <= 100 GB (107374182400 bytes)
pigz -dc zaic2026_datamate_zeplaophobia.tar.gz | wc -c

# Generate MD5 checksum for Google Drive upload
md5sum zaic2026_datamate_zeplaophobia.tar.gz > zaic2026_datamate_zeplaophobia.tar.gz.md5
cat zaic2026_datamate_zeplaophobia.tar.gz.md5
```
