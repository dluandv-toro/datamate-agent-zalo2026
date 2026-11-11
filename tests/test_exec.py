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

