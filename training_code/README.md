# Training & Artifact Preparation Notes

## Current Model Status
- **Base Model**: `Qwen/Qwen3.5-9B` (unmodified official weights, revision `c202236235762e1c871ad0ccb60c8ee5ba337b9a`, released `2026-03-02`, Apache-2.0 license, `9,653,104,368` parameters `<= 15B`).
- **Fine-Tuning Status**: Currently using base pretrained weights directly without supervised fine-tuning (LoRA adapter directory `/code/models/lora` is optional and omitted when unused).
- **In-Context Learning Bank**: `assets/fewshot_bank.jsonl` stores verified DuckDB Text-to-SQL examples derived solely from the competition training split (`data/train`). At inference time, `src/fewshot.py` filters out same-shop entries by `business_id` and selects top-`k` structural matches offline without any external API calls.

## Optional LoRA Adapter Integration
If a fine-tuned LoRA adapter (e.g. QLoRA/RFT within the `<= 15B` parameter budget) is prepared prior to final image freeze:
1. Record the exact training script, hyperparameters, and random seed in this `training_code/` directory.
2. Save the adapter weights under `models/lora/` and update `model_manifest.json`.
3. `predict.sh` automatically detects `/code/models/lora` when present and passes `--lora` and `--lora-thinking` to `src.predict`.
