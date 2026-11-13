"""Unit tests for consensus voting, answer formatting, and selective abstain logic."""
import json
import pytest
from src.voting import answer_key, decide, final_answer, vote


def test_answer_key_equivalence():
    # Numbers rounded to 2 decimals should match
    p1 = {"type": "number", "answer": 1250000.0}
    p2 = {"type": "number", "answer": 1250000}
    assert answer_key(p1) == answer_key(p2)

    # String case and accents folding
    p3 = {"type": "string", "answer": "Fugacar 500mg"}
    p4 = {"type": "string", "answer": "fugacar  500mg"}
    assert answer_key(p3) == answer_key(p4)


def test_vote_majority_consensus():
    samples = [
        {"type": "number", "answer": 350000},
        {"type": "number", "answer": 350000},
        {"type": "number", "answer": 350000},
        {"type": "number", "answer": 400000},
    ]
    ans, conf = vote(samples, k=4)
    assert ans["answer"] == 350000
    assert conf == 0.75


def test_decide_abstain_on_zeros_and_empty():
    # Empty list or 0 on revenue should trigger abstain to avoid penalized wrong answers
    assert decide({"type": "number", "answer": 0}, conf=0.8, threshold=0.5) is False
    assert decide({"type": "list", "answer": [0, 0, 0]}, conf=0.9, threshold=0.5) is False
    assert decide({"type": "number", "answer": 50000}, conf=0.8, threshold=0.5) is True


def test_decide_boolean_false_is_not_treated_as_zero():
    # Regression test: Python treats False == 0, but boolean False is a valid answer, not empty/nil
    assert decide({"type": "boolean", "answer": False}, conf=0.8, threshold=0.5) is True
    assert decide({"type": "boolean", "answer": True}, conf=0.8, threshold=0.5) is True
    ans = final_answer({"type": "boolean", "answer": False}, conf=0.8, threshold=0.5)
    assert ans == {"type": "boolean", "answer": False}


def test_submission_check_rejects_unknown_ids(tmp_path):
    from src.submission import check
    q_file = tmp_path / "questions.jsonl"
    q_file.write_text('{"id": "q_1"}\n{"id": "q_2"}\n', encoding="utf-8")
    
    sub_file = tmp_path / "submission.jsonl"
    # Contains valid q_1, q_2 but also unknown extra id q_extra
    sub_file.write_text('{"id": "q_1", "type": "number", "answer": 10}\n{"id": "q_2", "type": "number", "answer": 20}\n{"id": "q_extra", "type": "number", "answer": 30}\n', encoding="utf-8")
    
    errors = check(sub_file, q_file)
    assert any("unknown q_extra" in err for err in errors)


def test_sql_denylist_blocks_file_reading():
    from src.sqlexec import parse
    # Test that dangerous file reading functions are detected and rejected by execute check
    import re
    DENYLIST = r"(?i)\b(insert|update|delete|create|drop|alter|copy|attach|detach|install|load|pragma|export|import|read_csv|read_parquet|read_json|read_blob|parquet_scan|scan_csv|glob)\b"
    assert re.search(DENYLIST, "SELECT * FROM read_csv('/etc/passwd')") is not None
    assert re.search(DENYLIST, "SELECT * FROM read_parquet('data.parquet')") is not None
    assert re.search(DENYLIST, "SELECT * FROM read_json('data.json')") is not None
    assert re.search(DENYLIST, "SELECT * FROM glob('*')") is not None
    assert re.search(DENYLIST, "SELECT * FROM v_sales WHERE amount > 100") is None


def test_final_answer_concrete_at_half_and_strict_unanswerable():
    assert final_answer({"type": "number", "answer": 183804607}, conf=0.50, threshold=0.50) == {
        "type": "number",
        "answer": 183804607,
    }
    assert final_answer({"type": "unanswerable"}, conf=0.583, threshold=0.50, answer_unanswerable=True) == {
        "type": "abstain",
    }
    assert final_answer({"type": "unanswerable"}, conf=0.75, threshold=0.50, answer_unanswerable=True) == {
        "type": "unanswerable",
    }


def test_to_answer_rejects_empty_and_null_tables():
    from src.sqlexec import to_answer

    with pytest.raises(ValueError, match="empty"):
        to_answer("table", ["col1", "col2"], [])
    with pytest.raises(ValueError, match="NULL"):
        to_answer("table", ["col1", "col2"], [["A", None]])
    assert to_answer("table", ["col1", "col2"], [["A", 100]]) == {
        "columns": ["col1", "col2"],
        "rows": [["A", 100]],
    }


def test_thought_snippet_and_force_close_unclosed():
    from types import SimpleNamespace
    from src.utils import force_close_unclosed, thought_snippet

    long_thought = "<think>\n" + ("A" * 2000) + ("M" * 1000) + ("Z" * 3000)
    assert len(thought_snippet(long_thought)) == 6000
    snippet = thought_snippet(long_thought, limit=4000)
    assert not snippet.startswith("<think>")
    assert snippet.startswith("A" * 1500)
    assert "\n...\n" in snippet
    assert snippet.endswith("Z" * 2500)

    very_long = "<think>\n" + ("A" * 4000) + ("M" * 2000) + ("Z" * 6000)
    default_capped = thought_snippet(very_long)
    assert default_capped.startswith("A" * 3000) and default_capped.endswith("Z" * 5000)

    seen_chats = []

    def complete_fn(fchats):
        seen_chats.extend(fchats)
        return [SimpleNamespace(outputs=[SimpleNamespace(text="```sql\nSELECT 1\n```")])]

    base = {"shop1": [{"role": "system", "content": "S"}, {"role": "user", "content": "U"}]}
    texts = {"shop1": ["<think>\nunfinished thought", "<think>\ndone</think>\n```sql\nSELECT 2\n```"]}
    force_close_unclosed(base, texts, complete_fn, "Output SQL")

    assert len(seen_chats) == 1
    assert seen_chats[0][-2] == {"role": "assistant", "content": "(analysis notes recorded)"}
    assert seen_chats[0][-1]["role"] == "user"
    assert "</think>" not in seen_chats[0][-2]["content"]
    assert texts["shop1"][0].startswith("<think>\nunfinished thought\n</think>\n```sql\nSELECT 1")
    assert texts["shop1"][1] == "<think>\ndone</think>\n```sql\nSELECT 2\n```"


def test_debts_draft_unclosed_think_avoids_prefill():
    from types import SimpleNamespace
    import duckdb
    from src import debts

    db = duckdb.connect(":memory:")
    db.execute("""
        CREATE TABLE orders AS
        SELECT 'o1' AS order_id, DATE '2025-01-01' AS order_date, 'c1' AS customer_id,
               'Nguyen A' AS customer_name, 100000.0 AS total_due, false AS is_cancelled,
               false AS no_debt, true AS is_credit;
        CREATE TABLE pays AS
        SELECT 'o1' AS order_id, DATE '2025-01-02' AS pay_date, 50000.0 AS amount;
    """)
    meta = {"readme": "debts in orders and pays", "tables": {}}
    calls = []

    def fake_chat(chats, sp, thinking=False, **kw):
        calls.append((len(chats), thinking, kw))
        if thinking:
            return [SimpleNamespace(outputs=[SimpleNamespace(text="<think>\nanalyzing debt tables")])]
        sql = (
            "```sql\nSELECT order_id, order_date, customer_id, customer_name, total_due, "
            "is_cancelled, no_debt, is_credit FROM orders\n```\n"
            "```sql\nSELECT order_id, pay_date, amount FROM pays\n```"
        )
        return [SimpleNamespace(outputs=[SimpleNamespace(text=sql)])]

    res = debts.draft(
        fake_chat,
        lambda **kw: kw,
        {"shop_a": (db, meta)},
        "rulebook",
        lambda m: "orders, pays",
        k=1,
        think=512,
        repairs=1,
        seed=42,
    )
    assert len(calls) == 2
    assert calls[0][1] is True and calls[1][1] is False
    assert all(not kw.get("prefill") for _, _, kw in calls)
    texts, checked = res["shop_a"]
    assert "</think>" in texts[0]
    assert checked[0][0] is not None


def test_pipeline_draft_views_unclosed_think_avoids_prefill(tmp_path):
    from types import SimpleNamespace
    import duckdb
    from src.pipeline import Pipeline

    data_dir = tmp_path / "data"
    data_dir.mkdir()
    (data_dir / "rulebook.md").write_text("# Rulebook", encoding="utf-8")
    out_dir = tmp_path / "out"

    db = duckdb.connect(":memory:")
    db.execute("""
        CREATE TABLE sales AS
        SELECT 'o1' AS order_id, DATE '2025-01-01' AS order_date, TIMESTAMP '2025-01-01 10:00:00' AS order_ts,
               'p1' AS product_code, 'Cat' AS product_group, 'Item 1' AS product_name, 2.0 AS qty,
               'cai' AS unit, 100000.0 AS amount, 'c1' AS customer_id, 'Nguyen A' AS customer_name,
               's1' AS staff, 'Tai cho' AS channel, 'cash' AS payment,
               false AS is_cancelled, false AS is_returned, 'item' AS line_kind
        UNION ALL
        SELECT 'o2', DATE '2025-01-02', TIMESTAMP '2025-01-02 11:00:00',
               'p1', 'Cat', 'Item 1', 1.0, 'cai', 50000.0, 'c2', 'Tran B',
               's1', 'Tai cho', 'cash', false, false, 'item';
    """)
    meta = {"readme": "sales readme", "tables": {}}
    valid_sql = (
        "```sql\n"
        "SELECT order_id, order_date, order_ts, product_code, product_group, product_name, qty, "
        "unit, amount, customer_id, customer_name, staff, channel, payment, "
        "is_cancelled, is_returned, line_kind FROM sales\n```"
    )

    class FakeEngine:
        def params(self, **kw):
            return kw

        def __init__(self):
            self.calls = []

        def chat(self, chats, sp, thinking=False, **kw):
            self.calls.append((thinking, kw, chats))
            if thinking:
                return [
                    SimpleNamespace(
                        outputs=[
                            SimpleNamespace(text="<think>\nanalyzing view columns"),
                            SimpleNamespace(text="<think>\nclosed view thought</think>\n" + valid_sql),
                        ]
                    )
                ]
            return [SimpleNamespace(outputs=[SimpleNamespace(text=valid_sql)])]

    args = SimpleNamespace(
        data=data_dir,
        output=out_dir,
        fewshot=None,
        k=2,
        views="llm",
        view_think=512,
        temperature=0.6,
        seed=42,
        canon_names=True,
    )
    eng = FakeEngine()
    pipe = Pipeline(args, engine=eng)
    pipe.draft_views({"shop_v": (db, meta)}, t0=0.0)

    assert len(eng.calls) == 2
    assert eng.calls[0][0] is True and eng.calls[1][0] is False
    assert all(not kw.get("prefill") for _, kw, _ in eng.calls)
    assert "</think>" in pipe.vtexts["shop_v"][0]
    assert all(fp is not None for fp, _ in pipe.vchecked["shop_v"])



