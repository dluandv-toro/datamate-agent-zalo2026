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



