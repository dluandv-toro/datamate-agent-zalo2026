# DataMate: Agentic Tabular QA System (Zalo AI Challenge 2026)

This repository contains the technical solution for the **DataMate track of Zalo AI Challenge 2026**. The goal is to build an autonomous agentic system capable of answering natural language business queries in Vietnamese over heterogeneous and messy tabular datasets (SQLite, multi-sheet Excel, and CSV) under strict offline execution constraints.

---

## 1. System Overview

### 1.1. End-to-End Automation

- Automatically processes input data, analyzes questions, generates SQL queries, and executes them in a secure sandbox environment.
- Requires no manual intervention throughout the reasoning and inference process.

### 1.2. Schema Pruning

- Addresses context overflow issues when dealing with large and complex databases.
- The `src/schema.py` module automatically filters out irrelevant and system tables, compresses lookup table signatures, and limits string value samples.
- Reduces the schema representation from over **45K characters to less than 7.7K characters (~1.9K tokens)**, ensuring it consistently fits within the model's context window.

### 1.3. Consensus Voting

- Generates **K candidate SQL queries** using two independent system prompts.
- Automatically detects and repairs SQL errors within a DuckDB sandbox environment.
- Uses majority voting to select reliable SQL candidates and selectively abstains when the consensus threshold is not met.
- Applies additional safeguards for empty or invalid query results while preserving legitimate zero-valued answers.

---

## 2. Project Structure

```text
.
├── assets/
│   └── fewshot_bank.jsonl         # Example bank extracted from the training set
├── docs/
│   ├── architecture.md            # Detailed technical architecture documentation
│   └── *.md                       # EDA reports for individual shops
├── notebooks/
│   ├── 01_eda_business_101_106.ipynb
│   ├── 02_eda_questions_answers.ipynb
│   └── 03_kaggle_inference.ipynb   # Inference notebook for Kaggle GPU
├── src/
│   ├── __init__.py
│   ├── utils.py                   # String processing, Vietnamese normalization, SQL identifier quoting
│   ├── schema.py                  # Schema profiler and context-aware schema pruning
│   ├── ingest.py                  # Multi-format data ingestion (CSV, XLSX, SQLite) into DuckDB
│   ├── views.py                   # Dynamic generation of standardized sales views (v_sales, v_orders)
│   ├── debts.py                   # Dynamic generation of debt calculation macros (debt_at)
│   ├── hints.py                   # Date range extraction, intent detection, and entity matching
│   ├── prompts.py                 # Dual system prompts, user context, and SQL repair hints
│   ├── fewshot.py                 # Retrieval of standardized few-shot examples from the training set
│   ├── llm.py                     # vLLM wrapper (multiprocess spawning, AWQ/GPTQ support)
│   ├── sqlexec.py                 # DuckDB sandbox execution, type coercion, and SQL linting
│   ├── voting.py                  # Majority voting and safe abstention mechanism
│   ├── pipeline.py                # End-to-end orchestration: Shop -> Question -> Submission
│   ├── predict.py                 # Main CLI entry point
│   └── submission.py              # Submission validation and submission.jsonl generation
├── tests/
│   ├── test_schema.py             # Tests for schema compression and prompt length control
│   └── test_exec.py               # Tests for voting and abstention logic
├── data/                           # Input datasets (not included in the repository)
├── runs/                           # Generated predictions and inference outputs
├── .dockerignore
├── .gitignore
├── .python-version                # Python version configuration
├── pyproject.toml                 # Project metadata and dependencies
├── uv.lock                        # Locked dependency versions
├── requirements.txt               # pip-compatible dependency list
├── Dockerfile                     # Docker configuration for Private Test evaluation
└── README.md
```

### EDA notebooks and reports

Use lowercase `snake_case` names without sequence prefixes. Each business range shares the same stem: `notebooks/eda_business_<start>_<end>.ipynb` and `docs/eda_business_<start>_<end>.md`. Question–answer notebooks use `eda_questions_answers_<start>_<end>.ipynb`.

- Businesses 101–106: [notebook](notebooks/eda_business_101_106.ipynb), [report](docs/eda_business_101_106.md), [question–answer notebook](notebooks/eda_questions_answers_101_106.ipynb).
- Businesses 107–112: [notebook](notebooks/eda_business_107_112.ipynb), [report](docs/eda_business_107_112.md).
- Businesses 113–118: [notebook](notebooks/eda_business_113_118.ipynb), [report](docs/eda_business_113_118.md).
- Businesses 125–130: [notebook](notebooks/eda_business_125_130.ipynb), [report](docs/eda_business_125_130.md).

---

## 3. Quickstart with uv

### 3.1. Prerequisites

- Python 3.12
- [uv](https://docs.astral.sh/uv/) package manager
- Git

Install uv if it is not already available:

```bash
# Linux / macOS
curl -LsSf https://astral.sh/uv/install.sh | sh
```

### 3.2. Clone the Repository

```bash
git clone https://github.com/dluandv-toro/datamate-agent-zalo2026.git
cd datamate-agent-zalo2026
```

### 3.3. Environment Setup

The project uses Python 3.12, managed through `.python-version`.

Install dependencies and synchronize the environment:

```bash
uv sync
```

`uv` automatically creates the `.venv` virtual environment and installs the dependencies specified in `pyproject.toml` and `uv.lock`.

### 3.4. Dependency Management

This project uses `uv` as its primary Python package and dependency manager.

| File | Purpose |
| --- | --- |
| `pyproject.toml` | Project metadata and dependency declarations |
| `uv.lock` | Exact dependency versions for reproducible environments |
| `requirements.txt` | Dependency list for pip-based environments |
| `.python-version` | Specifies the Python version used by the project |

Common dependency management commands:

```bash
# Add a dependency
uv add pandas

# Add a development dependency
uv add --dev pytest

# Remove a dependency
uv remove pandas

# Synchronize the environment
uv sync

# Inspect installed dependencies
uv tree
```

If a pip-compatible dependency file is required, export it from the lockfile:

```bash
uv export --format requirements-txt --output-file requirements.txt
```

---

## 4. Hardware Requirements

### 4.1. Software Requirements

- Python 3.12
- CUDA-compatible PyTorch installation
- vLLM with compatible CUDA and GPU dependencies
- DuckDB for SQL execution and data processing

### 4.2. Hardware Requirements

- An NVIDIA GPU is recommended for local LLM inference.
- GPU memory must be sufficient for the selected model, quantization configuration, and inference context length.
- The model weights must be available locally before offline inference begins.

### 4.3. Verify GPU Availability

Check whether PyTorch can access the CUDA device:

```bash
uv run python -c "import torch; print(torch.cuda.is_available())"
```

For additional GPU information:

```bash
nvidia-smi
```

**Note:** Installing the Python dependencies does not automatically guarantee GPU compatibility. PyTorch, CUDA, and vLLM versions must be compatible with the target hardware and runtime environment.

---

## 5. Usage

### 5.1. Dataset Preparation

Competition datasets are not included in this repository.

Place the provided datasets in the `data/` directory before running inference.

Example:

```text
data/
└── public_test/
    ├── ...
```

The ingestion module supports heterogeneous tabular data formats, including:

- SQLite databases
- Multi-sheet Excel workbooks (`.xlsx`)
- CSV files

### 5.2. Run Unit Tests

Execute the test suite:

```bash
uv run pytest tests/
```

The tests cover schema compression, prompt length control, SQL execution, voting, and abstention logic.

### 5.3. Run Inference via CLI

Run the inference pipeline using:

```bash
uv run python -m src.predict \
    --data data/public_test \
    --output runs/public_run \
    --model Qwen/Qwen2.5-Coder-14B-Instruct-AWQ \
    --k 8 \
    --threshold 0.5 \
    --quant awq \
    --context 16384
```

### 5.4. CLI Arguments

| Argument | Description |
| --- | --- |
| `--data` | Directory containing input datasets and questions |
| `--output` | Directory for generated predictions and outputs |
| `--model` | Hugging Face model identifier or local model path |
| `--k` | Number of candidate SQL queries generated |
| `--threshold` | Minimum consensus ratio required to accept an answer |
| `--quant` | Model quantization configuration |
| `--context` | Maximum model context length |

**Note:** The model weights must be downloaded and prepared in advance. For strictly offline execution, use a local model path and ensure that all required model files and dependencies are available before starting inference.

---

## 6. Competition Compliance

### 6.1. Model Parameters

Uses `Qwen2.5-Coder-14B-Instruct-AWQ` (14.7B parameters), complying with the **15B parameter limit** specified in Technical Rule No. 2.

### 6.2. Fully Offline Execution

- No external API calls are made during the inference process.
- Model weights and dependencies are prepared before offline execution.
- All data processing, SQL generation, execution, and answer selection take place within the local execution environment.

### 6.3. Transparency and Reproducibility

- The solution is implemented using modular, standalone Python source files.
- Dependencies are managed through `uv` and locked using `uv.lock`.
- The modular architecture makes the codebase easier to inspect, audit, maintain, and reproduce.

---

## 7. License

This repository is developed as a technical solution for **Zalo AI Challenge 2026**.

Please refer to the competition rules and dataset usage policies when using or redistributing any competition-related materials.
