"""Reference SQL must operate on pipeline tables and preserve business grain."""
import csv
import sys
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "groundtruth" / "tools"))
from pipeline_queries import Layer, base_fields, col, duck_sql, make_layer
from src.ingest import load_business


def metadata(db):
    return {"tables": [{"name": name, "columns": db.execute(f'DESCRIBE "{name}"').fetchall()}
                       for name, in db.execute("SHOW TABLES").fetchall()]}


def test_whole_returned_order_is_excluded_through_raw_ctes():
    with duckdb.connect() as db:
        db.execute("CREATE TABLE source(oid VARCHAR, day DATE, product VARCHAR, qty INT, amount INT, customer VARCHAR, status VARCHAR)")
        db.execute("INSERT INTO source VALUES ('a','2026-01-01','A',1,100,'Lan','Xong'),('a','2026-01-01','B',1,200,'Lan','trả hàng'),('b','2026-01-01','A',1,150,'kl','Đang giao')")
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
