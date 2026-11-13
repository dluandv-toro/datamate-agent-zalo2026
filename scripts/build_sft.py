"""Build a LoRA fine-tuning set from pipeline traces on the TRAIN split (rejection sampling / RFT).

Idea: run the normal pipeline on train with --save-prompts (several seeds if time allows), then keep only the
samples whose executed answer matches the gold answer STRICTLY (rulebook §9: exact money, percent to 2 dp,
same type). Each kept sample becomes one supervised example in TRL prompt-completion format:

    {"prompt": [system, user, (assistant, user)*], "completion": [assistant], "meta": {...}}

Loss is computed on the completion only, so the model learns to write the TYPE line + SQL for the exact
prompt the pipeline will show it at inference time (same system prompts, schema text, views, hints, few-shot).

Usage:
    python scripts/build_sft.py \
        --traces runs/train_s42/trace.jsonl runs/train_s7/trace.jsonl \
        --answers data/train/answers.jsonl \
        --out sft/ --val-shops biz_125,biz_126,biz_127,biz_128,biz_129,biz_130

Never point this at public_test / private_test: Rule 6 forbids training on test data.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import random
import re
import sys
import unicodedata
from collections import Counter, defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from src.prompts import repair_hint  # noqa: E402
from src.sqlexec import parse  # noqa: E402

UNANSWERABLE_COMPLETION = "TYPE: unanswerable\n```sql\nSELECT 1\n```"
UNANSWERABLE_NOTE = " No table or column in SCHEMA holds the information this question needs.\n"


def unanswerable_completion(prefill: str) -> str:
    """Canonical unanswerable answer, starting with the same assistant prefill the pipeline uses (--notes)."""
    return prefill + UNANSWERABLE_NOTE + UNANSWERABLE_COMPLETION if prefill else UNANSWERABLE_COMPLETION


# --------------------------------------------------------------------------- strict scoring (rulebook §9)
def _fold(s: str) -> str:
    """Case, whitespace and punctuation insensitive; Vietnamese accents must still match."""
    s = unicodedata.normalize("NFC", str(s)).lower()
    return " ".join("".join(c if c.isalnum() or c.isspace() else " " for c in s).split())


def _is_num(v) -> bool:
    return isinstance(v, (int, float)) and not isinstance(v, bool)


def _cell_eq(a, b, kind="number") -> bool:
    if isinstance(a, bool) or isinstance(b, bool):
        return a is b or a == b and type(a) is type(b)
    if _is_num(a) and _is_num(b):
        if kind == "percent":
            return round(float(a), 2) == round(float(b), 2)
        return abs(float(a) - float(b)) <= 1e-6 * max(1.0, abs(float(b)))  # float noise only
    if isinstance(a, str) and isinstance(b, str):
        return _fold(a) == _fold(b)
    return a == b


def _list_eq(a, b, kind) -> bool:
    return isinstance(a, list) and isinstance(b, list) and len(a) == len(b) and all(_cell_eq(x, y, kind) for x, y in zip(a, b))


def _table_eq(a, b) -> bool:
    if not (isinstance(a, dict) and isinstance(b, dict)):
        return False
    ac, bc = a.get("columns") or [], b.get("columns") or []
    ar, br = a.get("rows") or [], b.get("rows") or []
    if len(ac) != len(bc) or len(ar) != len(br):
        return False
    fa, fb = [_fold(c) for c in ac], [_fold(c) for c in bc]
    order = [fa.index(c) for c in fb] if sorted(fa) == sorted(fb) and len(set(fa)) == len(fa) else list(range(len(ac)))
    ar = [[r[i] for i in order] for r in ar]
    left = list(br)
    for r in ar:  # rows are an unordered multiset
        for k, g in enumerate(left):
            if len(r) == len(g) and all(_cell_eq(x, y) for x, y in zip(r, g)):
                del left[k]
                break
        else:
            return False
    return not left


def strict_match(pred: dict | None, gold: dict) -> bool:
    if not pred or pred.get("type") in (None, "abstain"):
        return False
    pt, gt = pred["type"], gold["type"]
    if pt != gt:
        return False
    if gt == "unanswerable":
        return True
    pa, golds = pred.get("answer"), [gold.get("answer")] + list(gold.get("alias") or [])
    for ga in golds:
        if gt in ("number", "percent") and _is_num(pa) and _is_num(ga) and _cell_eq(pa, ga, gt):
            return True
        if gt == "string" and isinstance(pa, str) and isinstance(ga, str) and _fold(pa) == _fold(ga):
            return True
        if gt == "date" and str(pa) == str(ga):
            return True
        if gt == "boolean" and isinstance(pa, bool) and pa == ga:
            return True
        if gt == "list" and _list_eq(pa, ga, "number"):
            return True
        if gt == "table" and _table_eq(pa, ga):
            return True
    return False


# --------------------------------------------------------------------------- conversation rebuild
def skeleton(text: str) -> str:
    _, sql = parse(text.split("\n#REPAIR\n")[-1])
    sql = sql or text
    return re.sub(r"'[^']*'|\d+", "?", re.sub(r"\s+", " ", sql)).lower().strip()


def rebuild(rec: dict, j: int, sample: dict):
    """Return (messages_before_final_answer, final_answer_text, n_repairs) for sample j, or None."""
    prompts, half = rec.get("prompts"), rec.get("half")
    if not prompts or not half:
        return None
    if j >= 2 * half:  # thinking samples: different decoding mode, skip
        return None
    p = prompts[j // half]
    msgs = [{"role": "system", "content": p["system"]}, {"role": "user", "content": p["user"]}]
    attempts = sample["text"].split("\n#REPAIR\n")
    errors = (sample.get("error") or "").split(" | ") if sample.get("error") else []
    if len(attempts) > 1 and len(errors) != len(attempts) - 1:
        return None  # trace does not line up, do not guess
    for k, att in enumerate(attempts[:-1]):
        content = att.split("</think>")[-1].strip()
        e = errors[k]
        msgs.append({"role": "assistant", "content": content})
        msgs.append({"role": "user", "content": f"ERROR: {e}\n{repair_hint(e)}Fix the query. Answer again in the same format."})
    final = attempts[-1].strip()
    if "<think>" in final:
        return None
    return msgs, final, len(attempts) - 1


# --------------------------------------------------------------------------- main
def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--traces", nargs="+", type=Path, required=True, help="trace.jsonl files from TRAIN runs (--save-prompts)")
    ap.add_argument("--answers", type=Path, required=True, help="data/train/answers.jsonl")
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--val-shops", default="", help="comma list of business_id held out for validation (whole shops)")
    ap.add_argument("--per-q", type=int, default=2, help="max distinct-SQL correct samples kept per question")
    ap.add_argument("--repair-share", type=float, default=0.3, help="fraction of repaired samples also kept as a repair trajectory")
    ap.add_argument("--max-per-shop", type=int, default=0, help="cap examples per shop (0 = no cap) to avoid one shop dominating")
    ap.add_argument("--add-unanswerable", action="store_true", default=True,
                    help="for gold-unanswerable questions with no correct sample, add the canonical unanswerable completion")
    ap.add_argument("--seed", type=int, default=0)
    a = ap.parse_args(argv)

    rng = random.Random(a.seed)
    gold = {r["id"]: r for r in map(json.loads, a.answers.read_text(encoding="utf-8-sig").splitlines()) if r}
    val_shops = {s.strip() for s in a.val_shops.split(",") if s.strip()}

    # merge every run: question id -> (one record with prompts, all samples)
    recs, samples = {}, defaultdict(list)
    for tf in a.traces:
        for line in tf.read_text(encoding="utf-8").splitlines():
            if not line.strip():
                continue
            r = json.loads(line)
            if r["id"] not in gold:
                sys.exit(f"{r['id']} from {tf} is not in {a.answers}: only TRAIN traces may be used (Rule 6).")
            if "prompts" not in r:
                sys.exit(f"{tf} has no 'prompts' field: rerun the pipeline with --save-prompts (patched src/pipeline.py).")
            recs.setdefault(r["id"], r)
            for j, s in enumerate(r["samples"]):
                samples[r["id"]].append((r, j, s))

    stats = Counter()
    by_type_solved, by_type_total = Counter(), Counter()
    out = {"train": [], "val": []}
    for qid, rec in recs.items():
        g = gold[qid]
        split = "val" if rec["business_id"] in val_shops else "train"
        by_type_total[g["type"]] += 1
        cands = []
        for r, j, s in samples[qid]:
            stats["samples"] += 1
            if not strict_match(s.get("pred"), g):
                continue
            built = rebuild(r, j, s)
            if built is None:
                stats["skipped_unrebuildable"] += 1
                continue
            cands.append((built[2], len(built[1]), skeleton(s["text"]), built))
        prefill = rec.get("prefill") or ""
        if not cands and g["type"] == "unanswerable" and a.add_unanswerable and rec.get("prompts"):
            p = rec["prompts"][0]
            cands.append((0, 0, "unanswerable", ([{"role": "system", "content": p["system"]}, {"role": "user", "content": p["user"]}],
                                                 unanswerable_completion(prefill), 0)))
            stats["synth_unanswerable"] += 1
        if not cands:
            stats["unsolved_questions"] += 1
            continue
        by_type_solved[g["type"]] += 1
        cands.sort(key=lambda c: (c[0], c[1]))  # first-try correct first, then shortest
        seen, kept = set(), 0
        for n_rep, _, sk, (msgs, final, _) in cands:
            if sk in seen or kept >= a.per_q:
                continue
            seen.add(sk)
            kept += 1
            meta = {"id": qid, "business_id": rec["business_id"], "type": g["type"], "repairs": n_rep}
            # direct example: original prompt -> correct answer (even if it was reached through repairs).
            # At inference a first try is prefilled (--notes), so its completion must start with that prefill;
            # a repair-turn answer that does not is kept only as a repair trajectory.
            direct = final.startswith(prefill)
            if direct:
                out[split].append({"prompt": msgs[:2], "completion": [{"role": "assistant", "content": final}], "meta": {**meta, "kind": "direct"}})
            else:
                stats["direct_skipped_no_prefill"] += 1
            if n_rep and (not direct or rng.random() < a.repair_share):
                out[split].append({"prompt": msgs, "completion": [{"role": "assistant", "content": final}], "meta": {**meta, "kind": "repair"}})

    a.out.mkdir(parents=True, exist_ok=True)
    for split, rows in out.items():
        # dedupe identical examples coming from several runs
        uniq = {}
        for r in rows:
            h = hashlib.sha1(json.dumps([r["prompt"], r["completion"]], ensure_ascii=False).encode()).hexdigest()
            uniq.setdefault(h, r)
        rows = list(uniq.values())
        if a.max_per_shop and split == "train":
            per = defaultdict(list)
            for r in rows:
                per[r["meta"]["business_id"]].append(r)
            rows = [x for v in per.values() for x in (rng.sample(v, a.max_per_shop) if len(v) > a.max_per_shop else v)]
        rng.shuffle(rows)
        with (a.out / f"{split}.jsonl").open("w", encoding="utf-8") as fh:
            for r in rows:
                fh.write(json.dumps(r, ensure_ascii=False) + "\n")
        stats[f"{split}_examples"] = len(rows)
        stats[f"{split}_repair_examples"] = sum(r["meta"]["kind"] == "repair" for r in rows)
    val_ids = sorted(q for q, r in recs.items() if r["business_id"] in val_shops)
    (a.out / "val_ids.txt").write_text("\n".join(val_ids) + "\n", encoding="utf-8")

    report = {"stats": dict(stats), "questions": len(recs),
              "solved_by_type": {t: f"{by_type_solved[t]}/{n}" for t, n in by_type_total.most_common()}}
    (a.out / "stats.json").write_text(json.dumps(report, ensure_ascii=False, indent=1), encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    main()
