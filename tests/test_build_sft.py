"""Fine-tuning data builder: strict matching, and rebuilt conversations equal to what the pipeline sends the model."""
import json
import sys
from pathlib import Path
from types import SimpleNamespace

import duckdb
import pytest

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
import build_sft  # noqa: E402
from build_sft import rebuild, strict_match  # noqa: E402

from src.pipeline import Pipeline  # noqa: E402
from src.prompts import NOTES  # noqa: E402

GOOD = "TYPE: number\n```sql\nSELECT SUM(x) FROM t\n```"
BAD = "TYPE: number\n```sql\nSELECT SUM(nope) FROM t\n```"


# ----------------------------------------------------------------------------- strict matching (rulebook §9)
@pytest.mark.parametrize("pred, gold, ok", [
    ({"type": "number", "answer": 1000}, {"type": "number", "answer": 1000}, True),
    ({"type": "number", "answer": 1004}, {"type": "number", "answer": 1000}, False),   # scoring.py's 1% would accept
    ({"type": "percent", "answer": 12.344}, {"type": "percent", "answer": 12.34}, True),
    ({"type": "percent", "answer": 12.35}, {"type": "percent", "answer": 12.34}, False),
    ({"type": "number", "answer": 12.34}, {"type": "percent", "answer": 12.34}, False),  # type must match
    ({"type": "string", "answer": "  Cà phê  sữa."}, {"type": "string", "answer": "cà phê sữa"}, True),
    ({"type": "string", "answer": "ca phe sua"}, {"type": "string", "answer": "cà phê sữa"}, False),  # accents count
    ({"type": "string", "answer": "B"}, {"type": "string", "answer": "A", "alias": ["b"]}, True),
    ({"type": "list", "answer": ["a", "b"]}, {"type": "list", "answer": ["b", "a"]}, False),  # lists keep order
    ({"type": "table", "answer": {"columns": ["n", "v"], "rows": [["b", 2], ["a", 1]]}},
     {"type": "table", "answer": {"columns": ["n", "v"], "rows": [["a", 1], ["b", 2]]}}, True),  # rows are a multiset
    ({"type": "boolean", "answer": True}, {"type": "boolean", "answer": False}, False),
    ({"type": "unanswerable"}, {"type": "unanswerable", "answer": None}, True),
    ({"type": "abstain"}, {"type": "number", "answer": 1}, False),
    (None, {"type": "number", "answer": 1}, False),
])
def test_strict_match(pred, gold, ok):
    assert strict_match(pred, gold) is ok


# ----------------------------------------------------------------------------- rebuild == what the pipeline sent
class FakeEngine:
    """Records every conversation it is asked to complete and answers from a script."""

    def __init__(self, replies):
        self.replies, self.seen = list(replies), []

    def params(self, **kw):
        return kw

    def chat(self, convs, params, **kw):
        out = []
        for c in convs:
            self.seen.append([dict(m) for m in c])
            out.append(SimpleNamespace(outputs=[SimpleNamespace(text=self.replies.pop(0))]))
        return out


def _shop():
    db = duckdb.connect(":memory:")
    db.execute("CREATE TABLE t AS SELECT * FROM (VALUES (1), (2), (3)) v(x)")
    return SimpleNamespace(db=db)


def test_rebuild_matches_pipeline_repair_conversation():
    half = 2
    chats = [[[{"role": "system", "content": f"SYS{s}"}, {"role": "user", "content": f"USER{s}"}] for s in range(2)]]
    # sample 3 (second system prompt) fails twice, then the second repair fixes it
    texts = [[NOTES + " a\n" + GOOD, NOTES + " b\n" + GOOD, NOTES + " c\n" + GOOD, NOTES + " d\n" + BAD]]
    preds = [[{"type": "number", "answer": 6}] * 3 + [None]]
    errs = [[None, None, None, "Binder Error: column nope not found"]]
    eng = FakeEngine([BAD, GOOD])
    pipe = Pipeline.__new__(Pipeline)
    pipe.a, pipe.engine = SimpleNamespace(repairs=2, max_tokens=64), eng
    pipe._repair(_shop(), [{"question": "tổng x"}], chats, texts, preds, errs, [(0, 3)], lambda j: j // half)

    assert preds[0][3] == {"type": "number", "answer": 6}
    rec = {"prompts": [{"system": c[0]["content"], "user": c[1]["content"]} for c in chats[0]], "half": half}
    msgs, final, n_rep = rebuild(rec, 3, {"text": texts[0][3], "error": errs[0][3]})
    assert n_rep == 2 and final == GOOD
    assert msgs == eng.seen[-1]  # the exact conversation the model answered with the correct SQL


def test_rebuild_skips_thinking_samples():
    rec = {"prompts": [{"system": "s", "user": "u"}] * 2, "half": 2}
    assert rebuild(rec, 4, {"text": "<think>\nx\n</think>\n" + GOOD, "error": None}) is None


# ----------------------------------------------------------------------------- end to end on a fake trace
def _run(tmp_path, recs, answers, *extra):
    trace, ans, out = tmp_path / "trace.jsonl", tmp_path / "answers.jsonl", tmp_path / "sft"
    trace.write_text("".join(json.dumps(r, ensure_ascii=False) + "\n" for r in recs), encoding="utf-8")
    ans.write_text("".join(json.dumps(a) + "\n" for a in answers), encoding="utf-8")
    build_sft.main(["--traces", str(trace), "--answers", str(ans), "--out", str(out), "--val-shops", "biz_9", *extra])
    load = lambda f: [json.loads(x) for x in (out / f).read_text(encoding="utf-8").splitlines() if x]
    return load("train.jsonl"), load("val.jsonl"), json.loads((out / "stats.json").read_text(encoding="utf-8"))


def _rec(qid, shop, samples):
    return {"id": qid, "business_id": shop, "prompts": [{"system": "S", "user": f"U {qid}"}] * 2, "half": 2, "prefill": NOTES,
            "samples": samples}


def test_build_respects_prefill_and_splits_by_shop(tmp_path):
    ok = {"type": "number", "answer": 6}
    recs = [
        _rec("q1", "biz_1", [{"text": NOTES + " sum\n" + GOOD, "pred": ok, "error": None}]),
        # correct only after a repair; the repair answer has no Notes prefill -> repair trajectory only
        _rec("q2", "biz_1", [{"text": NOTES + " x\n" + BAD + "\n#REPAIR\n" + GOOD, "pred": ok, "error": "Binder Error: nope"}]),
        _rec("q3", "biz_1", [{"text": NOTES + " y\n" + BAD, "pred": None, "error": "Binder Error: nope"}]),
        _rec("q4", "biz_9", [{"text": NOTES + " v\n" + GOOD, "pred": ok, "error": None}]),
    ]
    answers = [{"id": "q1", **ok}, {"id": "q2", **ok}, {"id": "q3", "type": "unanswerable", "answer": None}, {"id": "q4", **ok}]
    train, val, stats = _run(tmp_path, recs, answers)

    by = {(r["meta"]["id"], r["meta"]["kind"]): r for r in train}
    assert set(by) == {("q1", "direct"), ("q2", "repair"), ("q3", "direct")}
    assert all(r["completion"][0]["content"].startswith(NOTES) for k, r in by.items() if k[1] == "direct")
    assert [m["role"] for m in by["q2", "repair"]["prompt"]] == ["system", "user", "assistant", "user"]
    assert by["q3", "direct"]["completion"][0]["content"].endswith("TYPE: unanswerable\n```sql\nSELECT 1\n```")
    assert [r["meta"]["id"] for r in val] == ["q4"]
    assert stats["stats"]["direct_skipped_no_prefill"] == 1
    assert (tmp_path / "sft" / "val_ids.txt").read_text().split() == ["q4"]


def test_build_refuses_non_train_ids(tmp_path):
    with pytest.raises(SystemExit):
        _run(tmp_path, [_rec("q_test", "dev_001", [])], [{"id": "q1", "type": "number", "answer": 1}])
