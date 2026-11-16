# Training & Artifact Preparation Notes

## Current Model Status
- **Base Model**: `Qwen/Qwen3.5-9B` (unmodified official weights, revision `c202236235762e1c871ad0ccb60c8ee5ba337b9a`, released `2026-03-02`, Apache-2.0 license, `9,653,104,368` parameters `<= 15B`).
- **Fine-Tuning Status**: Currently using base pretrained weights directly without supervised fine-tuning (`training_performed=false`; LoRA adapter directory `/code/models/lora` is optional and omitted when unused).
- **In-Context Learning Bank & Manifest**: `assets/fewshot_bank.jsonl` stores `1,711` verified DuckDB Text-to-SQL examples derived solely from the competition training split (`data/train`, `30` shops `biz_101..biz_130`, SHA-256 `2844dcb5f67185a958d7701f491f71cfb8a7700ced59e9ee481e6163252f438e`, zero test overlap). At inference time, `src/fewshot.py` filters out same-shop entries by `business_id` and selects top-`k` structural matches offline without any external API calls. See [data_manifest.json](data_manifest.json) for full file sizes and SHA-256 checksums.

## Optional LoRA Adapter Integration
If a fine-tuned LoRA adapter (e.g. QLoRA/RFT within the `<= 15B` parameter budget) is prepared prior to final image freeze:
1. Record the exact training script, hyperparameters, and random seed in this `training_code/` directory.
2. Save the adapter weights under `models/lora/` and update `model_manifest.json`.
3. `predict.sh` automatically detects `/code/models/lora` when present and passes `--lora` and `--lora-thinking` to `src.predict`.
