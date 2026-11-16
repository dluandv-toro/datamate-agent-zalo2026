"""The submission file: written atomically during a run, verified before upload."""
from __future__ import annotations

import argparse
import json
import re
import sys
from collections import Counter
from pathlib import Path

TYPES = {"number", "percent", "string", "date", "boolean", "list", "table", "unanswerable", "abstain"}


def write_submission(path, qs, results):
    """Atomic write of submission.jsonl, preserving order of input questions."""
    tmp = path.with_suffix(".tmp")
    with tmp.open("w", encoding="utf-8") as f:
        for q in qs:
            f.write(json.dumps({"id": q["id"], **results.get(q["id"], {"type": "abstain"})}, ensure_ascii=False, default=str) + "\n")
    tmp.replace(path)


def is_num(v) -> bool:
    return isinstance(v, (int, float)) and not isinstance(v, bool)


def problem(row: dict) -> str | None:
    t, a = row.get("type"), row.get("answer")
    if t not in TYPES:
        return f"unknown type {t!r}"
    if t in ("number", "percent") and not is_num(a):
        return f"{t} answer must be a JSON number, got {a!r}"
    if t == "string" and not (isinstance(a, str) and a.strip()):
        return "string answer must be a non-empty string"
    if t == "date" and not (isinstance(a, str) and re.fullmatch(r"\d{4}-\d{2}(-\d{2})?", a)):
        return f"date must be YYYY-MM-DD or YYYY-MM, got {a!r}"
    if t == "boolean" and not isinstance(a, bool):
        return "boolean answer must be true/false"
    if t == "list" and not (isinstance(a, list) and a and all(is_num(x) or isinstance(x, str) for x in a)):
        return "list answer must be a non-empty array of names or numbers"
    if t == "table":
        if not (isinstance(a, dict) and isinstance(a.get("columns"), list) and isinstance(a.get("rows"), list)):
            return "table answer must be {columns, rows}"
        if any(not isinstance(r, list) or len(r) != len(a["columns"]) for r in a["rows"]):
            return "every table row needs one cell per column"
    if t == "unanswerable" and "reason" in row and not isinstance(row["reason"], str):
        return "reason must be a string"
    return None


def check(submission: Path, questions: Path) -> list[str]:
    qs = [json.loads(line) for line in questions.read_text(encoding="utf-8-sig").splitlines() if line.strip()]
    lines = [json.loads(line) for line in submission.read_text(encoding="utf-8").splitlines() if line.strip()]
    seen = Counter(r["id"] for r in lines)
    known = {q["id"] for q in qs}
    errors = [f"missing {q['id']}" for q in qs if q["id"] not in seen]
    errors += [f"unknown {k}" for k in seen if k not in known]
    errors += [f"duplicate {k} ({n}x)" for k, n in seen.items() if n > 1]
    errors += [f"{r['id']}: {err}" for r in lines if (err := problem(r))]
    tally = Counter(r.get("type") for r in lines)
    print(f"Total: {len(lines)} rows (Questions: {len(qs)}). Types: {dict(tally)}")
    if errors:
        print(f"Found {len(errors)} errors. First 5: {errors[:5]}")
    else:
        print("Submission verification PASSED! Ready for leaderboard.")
    return errors
