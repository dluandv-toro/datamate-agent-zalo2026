"""Reference SQL must operate on pipeline tables and preserve business grain."""
import csv
import sqlite3
import sys
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "groundtruth" / "tools"))
from pipeline_queries import Layer, base_fields, col, duck_sql, make_layer
from reference_queries import restaurant_plans, repair_plans
from src.ingest import load_business


def metadata(db):
    return {"tables": [{"name": name, "columns": db.execute(f'DESCRIBE "{name}"').fetchall()}
                       for name, in db.execute("SHOW TABLES").fetchall()]}


def test_whole_returned_order_is_excluded_through_raw_ctes():
    with duckdb.connect() as db:
        db.execute("CREATE TABLE source(oid VARCHAR, day DATE, product VARCHAR, qty INT, amount INT, customer VARCHAR, status VARCHAR)")
        db.execute("INSERT INTO source VALUES ('a','2026-01-01','A',1,100,'Lan','Xong'),('a','2026-01-01','B',1,200,'Lan','khách mang trả'),('b','2026-01-01','A',1,150,'kl','Đang giao')")
        layer = Layer({"tables": []})
        layer.line('source', base_fields(col('oid'), col('day'), col('product'), col('qty'), col('amount'), col('customer'), col('status')))
        sql = layer.inline(duck_sql("SELECT SUM(amount) FROM sales WHERE valid=1"))
        assert db.execute(sql).fetchone()[0] == 150
        assert db.execute(layer.inline("SELECT customer_id FROM orders WHERE oid='b'")).fetchone()[0] is None


def test_medicine_nested_units_use_ingested_unit_suffix():
    with duckdb.connect() as db:
        db.execute('CREATE TABLE conversions AS SELECT * FROM (VALUES (\'Drug\',\'vỉ\',12.0,NULL,\'viên\'),(\'Drug\',\'hộp\',15.0,\'vỉ\',\'viên\')) t("Tên sản phẩm","Đơn vị quy đổi","Tỉ lệ quy đổi","Tỉ lệ quy đổi (đơn vị ghi kèm)","Đơn vị cơ bản")')
        db.execute('CREATE TABLE products AS SELECT \'SP1\' "Mã SKU",\'Drug\' "Tên sản phẩm",\'thuốc\' "Loại sản phẩm",\'viên\' "Đơn vị"')
        db.execute('CREATE TABLE drugs AS SELECT \'SP1\' "Mã SKU",\'X\' "Hoạt chất",\'False\' "Thuốc kê đơn"')
        db.execute('CREATE TABLE allocation("Mã đơn hàng" VARCHAR,"Mã lô" VARCHAR,"Số lượng trả" INT)')
        db.execute('CREATE TABLE source AS SELECT \'a\' "Mã đơn hàng",DATE \'2026-01-01\' "Ngày đặt hàng",\'Drug\' "Tên sản phẩm",1 "Số lượng sản phẩm",1000 "Tổng tiền",\'Lan\' "Tên khách hàng",\'Xong\' "Trạng thái đơn hàng",\'hộp\' "Đơn vị tính"')
        layer = make_layer('dev_005', metadata(db))
        sql = layer.inline(duck_sql("SELECT SUM(qty) FROM sales WHERE valid=1"))
        assert db.execute(sql).fetchone()[0] == 180


def test_ingest_registers_unicode_strings_and_parsed_values(tmp_path):
    folder = tmp_path / 'data' / 'shop'
    folder.mkdir(parents=True)
    with (folder / 'sales.csv').open('w') as f:
        writer = csv.writer(f)
        writer.writerow(['Mã đơn hàng', 'Ngày', 'Tên hàng', 'Thành tiền'])
        writer.writerow(['A', '01/01/2026', 'Điện thoại', '19tr990'])
    db, meta = load_business(tmp_path, 'shop')
    try:
        assert meta['tables'][0]['name'] == 'sales'
        assert db.execute('SELECT "Tên hàng", "Thành tiền" FROM sales').fetchone() == ('Điện thoại', 19990000)
    finally:
        db.close()


def test_public_favourite_is_order_frequency_not_quantity():
    qs = [{"as_of_date": "2026-09-19"} for _ in range(60)]
    sql = restaurant_plans("dev_007", qs)[47]
    with sqlite3.connect(":memory:") as db:
        db.execute("CREATE TABLE sales(oid,pid,product,qty,day,valid)")
        db.executemany("INSERT INTO sales VALUES (?,?,?,?,?,1)", [
            ("a", "A", "Bulk item", 100, "2025-07-01"),
            ("b", "B", "Frequent item", 1, "2025-07-01"),
            ("c", "B", "Frequent item", 1, "2025-07-02"),
        ])
        assert db.execute(sql).fetchone()[0] == "Frequent item"


def test_public_change_of_mind_counts_cancelled_orders():
    qs = [{"as_of_date": "2026-07-22"} for _ in range(99)]
    sql = restaurant_plans("dev_008", qs)[64]
    with sqlite3.connect(":memory:") as db:
        db.execute("CREATE TABLE orders(oid,customer_id,customer,day,cancel,valid)")
        db.executemany("INSERT INTO orders VALUES (?,?,?,?,?,?)", [
            ("a", "A", "Lan", "2025-07-01", 1, 0),
            ("b", "A", "Lan", "2025-07-02", 1, 0),
            ("c", "B", "Mai", "2025-07-03", 0, 1),
        ])
        assert db.execute(sql).fetchone()[0] == "Lan"


def test_public_repair_warranty_is_a_visit_but_not_a_paid_repeat_or_service():
    qs = [{"as_of_date": "2026-08-31"} for _ in range(50)]
    plans = repair_plans(qs)
    with sqlite3.connect(":memory:") as db:
        db.execute("CREATE TABLE repairs(day,amount,mechanic,plate,model,work,warranty)")
        db.executemany("INSERT INTO repairs VALUES (?,?,?,?,?,?,?)", [
            ("2025-08-01", 100, "an", "A", "Wave Alpha", "sua_dien", 0),
            ("2025-08-02", 0, "an", "A", "Wave Alpha", "sua_dien", 1),
            ("2025-08-03", 100, "an", "B", "Wave Alpha", "thay_bong_den", 0),
            ("2025-10-01", 100, "an", "A", "Wave Alpha", "va_ruot", 0),
            ("2025-10-02", 0, "an", "A", "Wave Alpha", "va_ruot", 1),
            ("2025-10-03", 100, "an", "B", "Wave Alpha", "nhot_lap", 0),
            ("2025-10-04", 100, "an", "B", "Wave Alpha", "nhot_lap", 0),
        ])
        assert db.execute(plans[21]).fetchone()[0] == 1
        assert db.execute(plans[29]).fetchone()[0] == 1


def test_public_hard_working_mechanic_is_working_days_including_warranty():
    qs = [{"as_of_date": "2026-08-31"} for _ in range(50)]
    with sqlite3.connect(":memory:") as db:
        db.execute("CREATE TABLE staff(mechanic,name,rate)")
        db.executemany("INSERT INTO staff VALUES (?,?,30)", [("an", "An"), ("duc", "Đức")])
        db.execute("CREATE TABLE repairs(day,mechanic,amount)")
        db.executemany("INSERT INTO repairs VALUES (?,?,?)", [
            ("2025-09-01", "an", 100), ("2025-09-02", "an", 0),
            ("2025-09-01", "duc", 100), ("2025-09-01", "duc", 100),
            ("2025-09-01", "duc", 100),
        ])
        assert db.execute(repair_plans(qs)[34]).fetchone()[0] == "An"


def test_public_weekday_mean_includes_closed_days():
    qs = [{"as_of_date": "2026-08-31"} for _ in range(50)]
    with sqlite3.connect(":memory:") as db:
        db.execute("CREATE TABLE repairs(day)")
        db.executemany("INSERT INTO repairs VALUES (?)", [("2026-03-04",), ("2026-03-04",)])
        db.execute("CREATE TABLE calendar(date)")
        db.executemany("INSERT INTO calendar VALUES (?)", [(f"2026-03-{d:02d}",) for d in [4, 11, 18, 25]])
        assert db.execute(repair_plans(qs)[23]).fetchone()[0] == 0.5
