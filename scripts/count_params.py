"""Count parameters from .safetensors headers (no GPU, no model load) for the Rule 2 declaration (<= 15B total).

    python scripts/count_params.py weights/qwen3_14b weights/lora_sql_r16

Pass every model directory used at inference (base, adapter, embedding model, ...). The sum is what counts.
Packed int4 checkpoints (AWQ/GPTQ) store several weights per element: count the bf16 original instead.
"""
import json
import struct
import sys
from math import prod
from pathlib import Path


def count_dir(d: Path) -> int:
    total = 0
    for f in sorted(d.rglob("*.safetensors")):
        with f.open("rb") as fh:
            n = struct.unpack("<Q", fh.read(8))[0]
            header = json.loads(fh.read(n))
        total += sum(prod(v["shape"]) for k, v in header.items() if k != "__metadata__")
    return total


if __name__ == "__main__":
    grand = 0
    for p in sys.argv[1:]:
        n = count_dir(Path(p))
        grand += n
        print(f"{p}: {n:,} ({n / 1e9:.3f}B)")
    print(f"TOTAL: {grand:,} ({grand / 1e9:.3f}B) -> {'OK' if grand <= 15e9 else 'OVER 15B LIMIT'}")
