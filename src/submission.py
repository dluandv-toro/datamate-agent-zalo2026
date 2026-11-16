"""The submission file: written atomically during a run, merged across GPU shards, verified before upload.

    python3 -m src.submission check RUN/submission.jsonl [--questions data/public_test/questions.jsonl]
    python3 -m src.submission merge RUN --questions data/public_test/questions.jsonl
"""
from __future__ import annotations

import argparse
import json
import re
import shutil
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


def merge_shards(out: Path, questions: Path, shard_root: Path | None = None, cleanup: bool = False) -> int:
    """Merge multi-GPU shard outputs (shard*/) into out/submission.jsonl, out/logs/, and out/trace.jsonl."""
    out = Path(out)
    questions = Path(questions)
    scan_root = Path(shard_root) if shard_root is not None else out
    out.mkdir(parents=True, exist_ok=True)
    (out / "logs").mkdir(parents=True, exist_ok=True)

    got: dict[str, dict] = {}
    shards = [s for s in sorted(scan_root.glob("shard*/")) if s.is_dir()]
    has_trace = any((s / "trace.jsonl").exists() for s in shards)
    trace_lines: list[str] = []

    for s in shards:
        sub_file = s / "submission.jsonl"
        if sub_file.exists():
            for line in sub_file.read_text(encoding="utf-8").splitlines():
                if not line.strip():
                    continue
                row = json.loads(line)
                qid = row["id"]
                if qid not in got or row.get("type") != "abstain":
                    got[qid] = row
        logs_dir = s / "logs"
        if logs_dir.exists():
            for f in sorted(logs_dir.glob("*.json")):
                if f.name.startswith("_"):
                    shutil.copy2(f, out / f.name)
                else:
                    shutil.copy2(f, out / "logs" / f.name)
        for f in sorted(s.glob("_*.json")):
            shutil.copy2(f, out / f.name)
        trace_file = s / "trace.jsonl"
        if trace_file.exists():
            for line in trace_file.read_text(encoding="utf-8").splitlines():
                if line.strip():
                    trace_lines.append(line)
        if cleanup:
            shutil.rmtree(s, ignore_errors=True)

    if has_trace:
        (out / "trace.jsonl").write_text("\n".join(trace_lines) + ("\n" if trace_lines else ""), encoding="utf-8")

    qs = [json.loads(line) for line in questions.read_text(encoding="utf-8-sig").splitlines() if line.strip()]
    write_submission(out / "submission.jsonl", qs, got)
    merged = sum(1 for q in qs if q["id"] in got)
    answered = sum(1 for q in qs if got.get(q["id"], {}).get("type", "abstain") != "abstain")
    print(f"Merged {merged}/{len(qs)} questions ({answered} non-abstain) -> {out / 'submission.jsonl'}", flush=True)
    return merged


def main(argv=None):
    ap = argparse.ArgumentParser(description="Verify or merge DataMate submission files")
    ap.add_argument("command", choices=["check", "merge"])
    ap.add_argument("path", type=Path, help="check: submission.jsonl path; merge: output dir holding shard*/")
    ap.add_argument("--questions", type=Path, default=Path("data/public_test/questions.jsonl"))
    ap.add_argument("--shards", type=Path, default=None, help="Optional root directory containing shard*/ subdirectories")
    ap.add_argument("--cleanup", action="store_true", help="Remove shard*/ subdirectories after merging")
    args = ap.parse_args(argv)
    if args.command == "merge":
        merge_shards(args.path, args.questions, shard_root=args.shards, cleanup=args.cleanup)
        return
    errors = check(args.path, args.questions)
    if errors:
        sys.exit(1)


if __name__ == "__main__":
    main()
