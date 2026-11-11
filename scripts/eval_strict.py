"""Penalized Accuracy with the rulebook's strict matching (exact money, percent to 2 dp, same type).

src/scoring.py accepts numbers within 1% and number<->percent swaps, so it reads higher than the leaderboard.
Use this one to decide whether a LoRA adapter is better than the base model.

    python scripts/eval_strict.py --submission runs/val_base/submission.jsonl \
        --answers data/train/answers.jsonl --ids sft/val_ids.txt
    python scripts/eval_strict.py --submission runs/val_base/submission.jsonl runs/val_lora/submission.jsonl ...
"""
import argparse
import json
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_sft import strict_match  # noqa: E402


def load(p):
    return {r["id"]: r for r in map(json.loads, Path(p).read_text(encoding="utf-8-sig").splitlines()) if r}


def score(sub, gold, ids):
    c = Counter()
    per = {}
    for q in ids:
        g, p = gold[q], sub.get(q)
        t = g["type"]
        per.setdefault(t, Counter())
        if not p or p.get("type") == "abstain":
            res = "abstain"
        else:
            res = "correct" if strict_match(p, g) else "wrong"
        c[res] += 1
        per[t][res] += 1
    n = len(ids)
    return (c["correct"] - c["wrong"]) / n if n else 0.0, c, per


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--submission", nargs="+", required=True)
    ap.add_argument("--answers", required=True)
    ap.add_argument("--ids", help="file with question ids (e.g. sft/val_ids.txt); default: every id in the first submission")
    a = ap.parse_args()
    gold = load(a.answers)
    subs = [load(s) for s in a.submission]
    ids = [l.strip() for l in Path(a.ids).read_text().splitlines() if l.strip()] if a.ids else sorted(subs[0])
    ids = [q for q in ids if q in gold]
    for path, sub in zip(a.submission, subs):
        pa, c, per = score(sub, gold, ids)
        print(f"\n{path}\n  strict PA = {pa:.4f}   correct {c['correct']}  wrong {c['wrong']}  abstain {c['abstain']}  (n={len(ids)})")
        for t, k in sorted(per.items(), key=lambda x: -sum(x[1].values())):
            m = sum(k.values())
            print(f"    {t:<13} n={m:<5} PA={(k['correct'] - k['wrong']) / m:+.3f}  ✓{k['correct']} ✗{k['wrong']} ∅{k['abstain']}")


if __name__ == "__main__":
    main()
