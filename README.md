# DataMate: Agentic Tabular QA System (Zalo AI Challenge 2026)

This repository contains the technical solution for the **DataMate** track of **Zalo AI Challenge 2026**. The goal is to build an autonomous agentic system capable of answering natural language Vietnamese business queries over heterogeneous and messy tabular datasets (SQLite, multi-sheet Excel, and CSV) under strict offline execution constraints.

---

## 1. System Overview

The solution employs a **Code-Execution Agentic Pipeline**:

1. **Schema Profiling:** Automatically extracts table schemas, column types, and sample records across varying directory structures.
2. **Context Assembly:** Injects business notes, temporal resolution anchors (`as_of_date`), and global financial rulebook constraints into the prompt context.
3. **Deterministic Code Synthesis:** Uses a locally served instruction-tuned language model to synthesize executable Python/Pandas logic.
4. **Sandboxed Execution & Risk Mitigation:** Executes synthesized code within an isolated sandbox. If runtime anomalies or missing fields occur, the agent abstains (`{"type": "abstain"}`) to avoid penalization.
5. **Post-Processing:** Formats answers strictly according to target evaluation schemas, including Unicode NFC normalization and numeric rounding.

---

## 2. Models & Parameter Count

In compliance with **Technical Rule 2** (total parameters ≤ 15 billion across all models):

| Component | Model Identifier | Parameter Count | Precision / Quantization |
| :--- | :--- | :---: | :--- |
| Core Reasoning / Code LLM | `Qwen/Qwen2.5-Coder-7B-Instruct` | 7.61B | AWQ / GPTQ INT4 |
| Embeddings / Routing (Optional) | TBD | — | — |
| **Total Parameters** | | **< 8B** | **Within the 15B limit** |

---

## 3. Directory Structure

```text
.
├── data/                   # Mounted data directory (split-dependent)
├── docs/                   # EDA reports and solution development notes
├── notebooks/              # EDA notebooks, named to match the reports
├── src/                    # Core source code
│   ├── schema_extractor.py # Dynamic schema discovery across file types
│   ├── sandbox.py          # Isolated code execution engine
│   ├── evaluator.py        # Local Penalized Accuracy metric evaluator
│   └── agent.py            # Main inference pipeline
├── weights/                # Local model weights directory
├── result/                 # Target output directory
│   ├── submission.jsonl    # Final prediction outputs
│   └── logs/               # Per-question execution traces
├── Dockerfile              # Containerization definition
├── predict.sh              # Standard competition entry point
└── requirements.txt        # Python dependency manifest
```

### EDA notebooks and reports

Use lowercase `snake_case` names without sequence prefixes. Each business range shares the same stem: `notebooks/eda_business_<start>_<end>.ipynb` and `docs/eda_business_<start>_<end>.md`. Question–answer notebooks use `eda_questions_answers_<start>_<end>.ipynb`.

- Businesses 101–106: [notebook](notebooks/eda_business_101_106.ipynb), [report](docs/eda_business_101_106.md), [question–answer notebook](notebooks/eda_questions_answers_101_106.ipynb).
- Businesses 107–112: [notebook](notebooks/eda_business_107_112.ipynb), [report](docs/eda_business_107_112.md).
- Businesses 113–118: [notebook](notebooks/eda_business_113_118.ipynb), [report](docs/eda_business_113_118.md).
- Businesses 125–130: [notebook](notebooks/eda_business_125_130.ipynb), [report](docs/eda_business_125_130.md).

---

## 4. Local Development Setup

We use [uv](https://docs.astral.sh/uv/) for fast dependency management and virtual environment configuration.

### Prerequisites

- Python 3.10+
- `uv` installed

Install `uv` using one of the following commands:

**Linux / WSL:**

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
```

**Windows (PowerShell):**

```powershell
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
```

### Quickstart with `uv`

**1. Create a virtual environment:**

```bash
uv venv .venv --python 3.10
```

**2. Activate the virtual environment:**

Linux / macOS / WSL:

```bash
source .venv/bin/activate
```

Windows (PowerShell):

```powershell
.venv\Scripts\Activate.ps1
```

**3. Install dependencies:**

```bash
uv pip install -r requirements.txt
```

**4. Check and format code with Ruff:**

```bash
# Check for linting issues
uvx ruff check .

# Automatically fix fixable linting issues
uvx ruff check --fix .

# Format Python code
uvx ruff format .
```

### Local Validation

Run the local evaluator to evaluate predictions against the training reference answers:

```bash
python local_evaluator.py
```

Make sure the required datasets and prediction files are available at the paths expected by the evaluator before running it.

---

## 5. Offline Inference & Docker Deployment

The final solution runs entirely offline without internet connectivity.

### Running via `predict.sh`

The entry-point script accepts the test data directory and produces predictions at the specified output path.

```bash
bash predict.sh /data /result/submission.jsonl
```

### Building and Testing the Docker Container

Build the Docker image:

```bash
docker build -t datamate-agent:latest .
```

Run inference without network access:

```bash
docker run --rm --gpus all --network none \
    -v "$(pwd)/data/public_test:/data:ro" \
    -v "$(pwd)/result:/result" \
    datamate-agent:latest
```

---

## 6. License & Compliance

This codebase is developed strictly for the **Zalo AI Challenge 2026**. All open-source foundation models and third-party libraries used are intended to comply with the competition's licensing requirements and applicable technical rules.
