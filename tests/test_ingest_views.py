"""Unit tests for ingest status classification and canonical view helpers."""
import threading
import duckdb
import pandas as pd
import pytest

from src.ingest import CANCELLED, RETURNED, STATUS_COL, canon_spellings, ckey, norm, prepare
from src import views


def test_ingest_status_returned_excludes_kiem_tra_lai():
    df = pd.DataFrame({
        "Số phiếu": ["S01", "S02", "S03", "S04", "S05"],
        "Tiến độ": ["Hoàn tất", "Hoàn tất", "Hủy phiếu", "Khách trả lại", "Hoàn tất"],
        "Ghi chú": ["Bình thường", "Kiểm tra lại tuần sau", "", "", "Hẹn kiểm tra lại phanh"],
    })
    out = prepare(df)
    assert out["_huy"].tolist() == [False, False, True, False, False]
    assert out["_tra"].tolist() == [False, False, False, True, False]


def test_ingest_note_fallback_when_no_status_col():
    df = pd.DataFrame({
        "Mã đơn": ["O1", "O1", "O2", "O3"],
        "Ghi chú": ["Bình thường", "Khách trả hàng", "Kiểm tra lại tuần sau", "Khách hủy đơn"],
    })
    out = prepare(df)
    assert out["_huy"].tolist() == [False, False, False, True]
    assert out["_tra"].tolist() == [False, True, False, False]
    # Order-level flags propagate to all lines of O1
    assert out["_don_tra"].tolist() == [True, True, False, False]


def test_views_customer_key_merges_trailing_phone_numbers():
    db = duckdb.connect()
    db.execute(
        "CREATE TABLE raw_sales AS SELECT * FROM (VALUES "
        "('O1', DATE '2026-01-01', 'P1', 1, 100000, NULL::VARCHAR, 'Doãn Khoa Cường'), "
        "('O2', DATE '2026-01-02', 'P1', 1, 100000, NULL::VARCHAR, 'Doãn Khoa Cường'), "
        "('O3', DATE '2026-01-03', 'P1', 1, 100000, NULL::VARCHAR, 'Doãn Khoa Cường 0356763236'), "
        "('O4', DATE '2026-01-03', 'P1', 1, 100000, NULL::VARCHAR, 'Trần Bình'), "
        "('O5', DATE '2026-01-04', 'P1', 1, 100000, NULL::VARCHAR, 'Trần Bình - 0901.234.567')"
        ") AS t(order_id, order_date, product_name, qty, amount, customer_id, customer_name)"
    )
    sql = (
        "SELECT order_id, order_date, NULL::TIMESTAMP AS order_ts, NULL::VARCHAR AS product_code, "
        "NULL::VARCHAR AS product_group, product_name, qty, 'cái' AS unit, amount, "
        "customer_id, customer_name, NULL::VARCHAR AS staff, NULL::VARCHAR AS channel, "
        "NULL::VARCHAR AS payment, false AS is_cancelled, false AS is_returned, 'item' AS line_kind "
        "FROM raw_sales"
    )
    views.build(db, sql)
    rows = db.execute("SELECT COUNT(DISTINCT customer_key), COUNT(*) FROM v_orders").fetchone()
    assert rows == (2, 5)
    cuong = db.execute("SELECT DISTINCT customer_name FROM v_orders WHERE customer_key = 'doankhoacuong'").fetchall()
    assert cuong == [("Doãn Khoa Cường",)]

    # Verify debts.CUSTOMER strips trailing phone numbers identically when customer_id is NULL
    from src import debts
    db.execute("CREATE TABLE raw_credit AS SELECT order_id, order_date, customer_id, customer_name, amount AS total_due, false AS is_cancelled, false AS no_debt, true AS is_credit FROM raw_sales")
    db.execute("CREATE TABLE raw_pay AS SELECT 'O1' AS order_id, DATE '2026-01-05' AS pay_date, 50000.0 AS amount")
    debts.build(db, ("SELECT * FROM raw_credit", "SELECT * FROM raw_pay"), prefix="t_debt_")
    assert db.execute("SELECT COUNT(DISTINCT customer_key) FROM t_debt_at(DATE '2026-01-05')").fetchone()[0] == 2


def test_views_unit_test_catches_base_qty_with_large_unit():
    db = duckdb.connect()
    db.execute(
        "CREATE TABLE raw_mixed AS "
        "SELECT 'O' || i::VARCHAR AS order_id, DATE '2026-01-01' AS order_date, "
        "CASE WHEN i % 2 = 0 THEN 'Bia A' ELSE 'Bia B' END AS product_name, "
        "1.0 AS qty, CASE WHEN i % 4 < 2 THEN 'lon' ELSE 'thùng' END AS unit, "
        "18000.0 AS amount "
        "FROM range(1, 40) t(i)"
    )
    sql = (
        "SELECT order_id, order_date, NULL::TIMESTAMP AS order_ts, NULL::VARCHAR AS product_code, "
        "NULL::VARCHAR AS product_group, product_name, qty, unit, amount, "
        "NULL::VARCHAR AS customer_id, NULL::VARCHAR AS customer_name, NULL::VARCHAR AS staff, "
        "NULL::VARCHAR AS channel, NULL::VARCHAR AS payment, false AS is_cancelled, "
        "false AS is_returned, 'item' AS line_kind FROM raw_mixed"
    )
    views.build(db, sql)
    with pytest.raises(ValueError, match="nearly the same price per qty"):
        views.unit_test(db, "v_")


def test_canon_spellings_rebuilds_without_update_segments():
    db = duckdb.connect(":memory:")
    db.execute(
        "CREATE TABLE orders AS SELECT * FROM (VALUES "
        "(1, 'Cà phê sữa đá', 'Khách hàng A', 35000.0, 'Cà phê sữa đá'), "
        "(2, 'Ca phe sua da', NULL, 35000.0, 'Ca phe sua da'), "
        "(3, 'Cà phê sữa đá', 'Khach hang A', 35000.0, 'sheet_x'), "
        "(4, NULL, 'Khách hàng A', 0.0, 'sheet_x')"
        ") AS t(id, item, customer, amount, _raw_keep)"
    )
    db.execute(
        "CREATE TABLE calendar AS SELECT * FROM (VALUES ('Cà phê sữa đá'), ('Ca phe sua da')) AS c(note)"
    )
    before_schema = db.execute("DESCRIBE orders").fetchall()

    changed = canon_spellings(db, ["orders", "calendar"])
    assert changed == 2
    assert db.execute("DESCRIBE orders").fetchall() == before_schema
    assert db.execute("SELECT id, item, customer, amount, _raw_keep FROM orders").fetchall() == [
        (1, "Cà phê sữa đá", "Khách hàng A", 35000.0, "Cà phê sữa đá"),
        (2, "Cà phê sữa đá", None, 35000.0, "Ca phe sua da"),
        (3, "Cà phê sữa đá", "Khách hàng A", 35000.0, "sheet_x"),
        (4, None, "Khách hàng A", 0.0, "sheet_x"),
    ]
    # calendar and _-prefixed columns remain untouched
    assert db.execute("SELECT note FROM calendar").fetchall() == [("Cà phê sữa đá",), ("Ca phe sua da",)]
    # Zero DuckDB UpdateSegments exist (preventing UpdateMergeFetch<string_t> segfaults)
    assert db.execute("SELECT * FROM pragma_storage_info('orders') WHERE has_updates").fetchall() == []


def test_canon_spellings_rowid_column_and_interrupted_scan():
    db = duckdb.connect(":memory:")
    db.execute(
        "CREATE TABLE big AS SELECT i AS rowid, "
        "CASE WHEN i % 5 = 0 THEN NULL WHEN i % 7 = 0 THEN 'San pham dai ten chuan hoa' ELSE 'Sản phẩm dài tên chuẩn hóa' END AS name "
        "FROM range(60000) t(i)"
    )
    changed = canon_spellings(db, ["big"])
    assert changed > 0
    assert db.execute("SELECT * FROM pragma_storage_info('big') WHERE has_updates").fetchall() == []
    assert db.execute("SELECT DISTINCT name FROM big WHERE name IS NOT NULL").fetchall() == [("Sản phẩm dài tên chuẩn hóa",)]

    # Verify interrupted parallel scan recovers cleanly
    timer = threading.Timer(0.01, db.interrupt)
    timer.start()
    try:
        db.execute("SELECT count(*) FROM big a JOIN big b ON (a.rowid % 200) = (b.rowid % 200)").fetchall()
    except Exception:
        pass
    finally:
        timer.cancel()
    assert db.execute("SELECT count(*) FROM big").fetchone()[0] == 60000
    db.close()
