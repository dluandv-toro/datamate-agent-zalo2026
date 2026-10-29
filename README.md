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

---

## 4. Local Development Setup

### Prerequisites

- Python 3.10+
- CUDA 12.8-compatible environment (e.g., PyTorch 2.x and vLLM)
- Docker Engine

### Installation

Create and activate a virtual environment:

```bash
python3 -m venv venv
source venv/bin/activate
```

Install project dependencies:

```bash
pip install -r requirements.txt
```

### Local Validation

Run local evaluation on the training split against the ground-truth answers:

```bash
python3 src/evaluator.py \
    --gold data/training/answers.jsonl \
    --pred result/submission.jsonl
```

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
