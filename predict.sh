#!/usr/bin/env bash
set -e

DATA_DIR=${1:-/data}
RESULT_DIR=${2:-/result}

mkdir -p "$RESULT_DIR/logs"

python src/agent.py --data_dir "$DATA_DIR" --result_dir "$RESULT_DIR"
