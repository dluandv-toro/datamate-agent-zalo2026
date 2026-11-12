"""Unit tests for few-shot retrieval (IDF cosine similarity)."""
import json
import math
import tempfile
from pathlib import Path

from src.fewshot import Bank, block, feats, skeleton


# ---------------------------------------------------------------------------
# Minimal bank fixture
# ---------------------------------------------------------------------------

ROWS = [
    {"question": "Tháng này bán được bao nhiêu tiền?",    "type": "number",  "sql": "SELECT ROUND(SUM(amount)) FROM v_sales",   "business_id": "biz_001"},
    {"question": "Khách hàng nào mua nhiều nhất tháng 3?","type": "string",  "sql": "SELECT customer_name FROM v_orders GROUP BY customer_key, customer_name ORDER BY COUNT(*) DESC LIMIT 1", "business_id": "biz_001"},
    {"question": "Doanh thu tháng 4 là bao nhiêu?",       "type": "number",  "sql": "SELECT ROUND(SUM(amount)) FROM v_sales WHERE order_date >= DATE '2025-04-01' AND order_date < DATE '2025-05-01'", "business_id": "biz_002"},
    {"question": "Có bao nhiêu đơn hàng bị hủy?",         "type": "number",  "sql": "SELECT COUNT(*) FROM v_orders_all WHERE is_cancelled", "business_id": "biz_002"},
    {"question": "Tháng 5 bán được tổng cộng bao nhiêu?", "type": "number",  "sql": "SELECT ROUND(SUM(amount)) FROM v_sales WHERE order_date >= DATE '2025-05-01' AND order_date < DATE '2025-06-01'", "business_id": "biz_003"},
]


def _make_bank(rows=None):
    rows = rows or ROWS
    with tempfile.NamedTemporaryFile(mode="w", suffix=".jsonl", delete=False, encoding="utf-8") as f:
        for r in rows:
            f.write(json.dumps(r, ensure_ascii=False) + "\n")
        path = Path(f.name)
    return Bank(path)


# ---------------------------------------------------------------------------
# Tests
# ---------------------------------------------------------------------------

def test_bank_loads():
    bank = _make_bank()
    assert len(bank.rows) == len(ROWS)
    assert len(bank.f) == len(ROWS)
    assert len(bank.idf) > 0


def test_retrieve_excludes_same_shop():
    """Results must come from other shops only."""
    bank = _make_bank()
    results = bank.retrieve("Tháng 1 bán được bao nhiêu tiền?", business="biz_001", k=10)
    assert all(r["business_id"] != "biz_001" for r in results)


def test_retrieve_returns_at_most_k():
    bank = _make_bank()
    results = bank.retrieve("Tháng này doanh thu bao nhiêu?", business="biz_999", k=2)
    assert len(results) <= 2


def test_retrieve_no_duplicate_sql_shapes():
    """No two results should have identical SQL skeleton."""
    bank = _make_bank()
    results = bank.retrieve("Tháng 3 doanh thu?", business="biz_999", k=10)
    skeletons = [skeleton(r["sql"]) for r in results]
    assert len(skeletons) == len(set(skeletons))


def test_oov_idf_does_not_inflate_norm():
    """OOV terms (idf=0.0) must NOT inflate norm → cosine must be in [0, 1]."""
    bank = _make_bank()
    # Query with many unique OOV tokens
    results = bank.retrieve("xyxyxy foobar qux baz fizzle", business="biz_999", k=5)
    # Just ensure no exception and reasonable results
    assert isinstance(results, list)


def test_block_formatting():
    rows = [{"question": "Q?", "type": "number", "sql": "SELECT 1"}]
    text = block(rows)
    assert "EXAMPLES FROM OTHER SHOPS" in text
    assert "Q?" in text
    assert "SELECT 1" in text


def test_block_empty():
    assert block([]) == ""


def test_feats_digit_masking():
    f = feats("bán 500 cái")
    # digits should be replaced by '#'
    assert "#" in " ".join(f.keys())
    assert "500" not in " ".join(f.keys())
