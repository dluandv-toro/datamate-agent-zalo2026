"""Independent pharmacy-specific checks beyond the general EDA audit.

Reads the original files and writes pharmacy_verify.json. It does not alter train/.
"""

from __future__ import annotations

import json
import csv
import sqlite3
from collections import Counter, defaultdict
from pathlib import Path

from eda_biz_119_124 import day, money, normalize_ascii, read_excel


ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "train" / "data"
OUT = ROOT / "reports" / "pharmacy_verify.json"
AS_OF = {119: "2026-07-13", 120: "2026-06-12", 121: "2026-09-20", 122: "2026-07-17", 123: "2026-06-28", 124: "2026-05-25"}


def files(biz):
    tables = defaultdict(list)
    for path in sorted((DATA / f"biz_{biz}").glob("*.xlsx")):
        if path.name.startswith("~$"):
            continue
        for sheet, _, _, rows in read_excel(path):
            tables[path.name].extend(rows)
            tables[f"{path.name}/{sheet}"].extend(rows)
    for path in sorted((DATA / f"biz_{biz}").glob("*.csv")):
        with path.open(encoding="utf-8-sig", newline="") as handle:
            tables[path.name].extend(dict(row) for row in csv.DictReader(handle))
    return tables


def count_by(rows, key, value):
    totals = defaultdict(int)
    for row in rows:
        totals[str(row.get(key))] += money(row.get(value)) or 0
    return totals


def lot_balance(import_rows, sale_rows, import_lot, import_product, import_qty, expiry_col, sale_lot, sold_qty, returned_qty, as_of):
    imports = count_by(import_rows, import_lot, import_qty)
    sold = count_by(sale_rows, sale_lot, sold_qty)
    returned = count_by(sale_rows, sale_lot, returned_qty)
    products = {str(r.get(import_lot)): str(r.get(import_product)) for r in import_rows}
    expiries = {str(r.get(import_lot)): day(r.get(expiry_col)) for r in import_rows}
    duplicate_import_lots = len(import_rows) - len(imports)
    missing_sale_lots = sorted(set(sold) - set(imports))
    balances = {lot: qty - sold.get(lot, 0) + returned.get(lot, 0) for lot, qty in imports.items()}
    by_product = defaultdict(int)
    for lot, qty in balances.items():
        by_product[products[lot]] += qty
    expired_positive = [lot for lot, qty in balances.items() if qty > 0 and expiries.get(lot) and expiries[lot] <= as_of]
    negative_lots = [(lot, qty) for lot, qty in balances.items() if qty < 0]
    unparsed_expiry = [lot for lot, date_value in expiries.items() if date_value is None]
    return {
        "import_lots": len(imports), "duplicate_import_lots": duplicate_import_lots,
        "sale_lots_missing_import": len(missing_sale_lots), "sale_lots_missing_import_example": missing_sale_lots[:3],
        "sold_base_total": sum(sold.values()), "returned_base_total": sum(returned.values()),
        "net_stock_base_total": sum(balances.values()), "negative_lots": len(negative_lots),
        "negative_lot_example": negative_lots[:3], "expired_lots_with_positive_balance": len(expired_positive),
        "expired_positive_base_total": sum(balances[lot] for lot in expired_positive),
        "expired_positive_example": expired_positive[:3], "unparsed_expiry": len(unparsed_expiry),
        "by_product": dict(by_product), "lot_balances": balances,
    }


def snapshot_check(rows, key, qty, derived):
    recorded = {str(r.get(key)): money(r.get(qty)) for r in rows}
    mismatches = [(product, recorded.get(product), balance) for product, balance in derived.items() if recorded.get(product) != balance]
    return {"products_in_snapshot": len(recorded), "products_in_derived": len(derived),
            "mismatch_count": len(mismatches), "mismatch_examples": mismatches[:5],
            "snapshot_sum": sum(v or 0 for v in recorded.values()), "derived_sum": sum(derived.values()),
            "snapshot_without_derived": sorted(set(recorded) - set(derived))[:5]}


def status_return_check(orders, oid, status_col, sales, sale_oid, return_col):
    returned_by_order = count_by(sales, sale_oid, return_col)
    returned = [r for r in orders if any(x in str(r.get(status_col)).casefold() for x in ("trả", "hoàn hàng", "đổi trả", "returned"))]
    returned_ids = {str(r.get(oid)) for r in returned}
    return {"return_status_orders": len(returned),
            "return_status_without_positive_lot_return": sum(returned_by_order.get(str(r.get(oid)), 0) <= 0 for r in returned),
            "positive_lot_return_without_return_status": sum(value > 0 and order not in returned_ids for order, value in returned_by_order.items()),
            "returned_base_total": sum(returned_by_order.values())}


def customer_check(orders, id_col, name_col):
    placeholders = {"", "kl", "khach le", "khach vang lai"}
    by_name = defaultdict(set)
    placeholder_rows = 0
    missing_id = 0
    for row in orders:
        name = str(row.get(name_col) or "").strip()
        key = normalize_ascii(name)
        placeholder_rows += key in placeholders
        if id_col:
            missing_id += not row.get(id_col)
        if key not in placeholders:
            by_name[key].add(name)
    variants = [names for names in by_name.values() if len(names) > 1]
    return {"orders": len(orders), "missing_customer_id": missing_id if id_col else None,
            "walkin_name_orders": placeholder_rows, "name_groups_with_variant_spelling": len(variants),
            "raw_name_variants_in_those_groups": sum(len(names) for names in variants)}


def debt_check(orders, oid, status_col, total, paid, balance):
    mismatches = []
    positive = Counter()
    for row in orders:
        expected = (money(row.get(total)) or 0) - (money(row.get(paid)) or 0)
        actual = money(row.get(balance)) or 0
        status = str(row.get(status_col))
        if expected != actual:
            mismatches.append((row.get(oid), status, expected, actual))
        if actual > 0:
            positive[status] += 1
    return {"mismatch_count": len(mismatches), "mismatch_by_status": dict(Counter(x[1] for x in mismatches)),
            "mismatch_examples": mismatches[:3], "positive_balance_orders": sum(positive.values()),
            "positive_balance_by_status": dict(positive)}


def receipt_check(orders, oid, paid_col, receipts, receipt_oid, amount_col):
    sums = count_by(receipts, receipt_oid, amount_col)
    mismatch = [(r.get(oid), money(r.get(paid_col)), sums.get(str(r.get(oid)), 0)) for r in orders
                if (money(r.get(paid_col)) or 0) != sums.get(str(r.get(oid)), 0)]
    return {"receipts": len(receipts), "paid_mismatch_count": len(mismatch), "paid_mismatch_examples": mismatch[:3]}


def medicine_check(products, drugs, product_code, drug_code, prescription_col, ingredient_col):
    pids = {str(r.get(product_code)) for r in products}
    dids = {str(r.get(drug_code)) for r in drugs}
    return {"catalog_products": len(products), "medicine_rows": len(drugs),
            "duplicate_catalog_codes": len(products) - len(pids), "duplicate_medicine_codes": len(drugs) - len(dids),
            "catalog_without_medicine_row": len(pids - dids), "medicine_without_catalog": len(dids - pids),
            "prescription_products": sum(str(r.get(prescription_col)).strip().lower() in ("1", "true") for r in drugs),
            "blank_ingredient": sum(not r.get(ingredient_col) for r in drugs)}


def run_excel(biz):
    t = files(biz)
    if biz in (119, 120):
        lots = t["DanhSachLoHang.xlsx"]
        sales = t["DanhSachHoaDonChiTietLo.xlsx"]
        balance = lot_balance(lots, sales, "Lô", "Mã hàng", "Số lượng (ĐVT cơ bản)", "Hạn sử dụng", "Lô", "Số lượng (ĐVT cơ bản)", "Số lượng trả (ĐVT cơ bản)", AS_OF[biz])
        stock = snapshot_check(t["BaoCaoTonKho.xlsx"], "Mã hàng", "Tồn cuối kỳ", balance["by_product"])
        orders = t["DanhSachHoaDon.xlsx"]
        statuses = status_return_check(orders, "Mã hóa đơn", "Trạng thái", sales, "Mã hóa đơn", "Số lượng trả (ĐVT cơ bản)")
        customers = customer_check(orders, "Mã KH", "Khách hàng")
        if biz == 120:
            debt_orders = [{**r, "_total_for_debt": (money(r.get("Tổng tiền hàng")) or 0) - (money(r.get("Giảm giá")) or 0)} for r in orders]
            debt_total = "_total_for_debt"
        else:
            debt_orders = orders
            debt_total = "Tổng sau giảm giá"
        debt = debt_check(debt_orders, "Mã hóa đơn", "Trạng thái", debt_total, "Khách đã trả", "Còn nợ")
        receipts = None
        medicines = medicine_check(t["DanhSachSanPham.xlsx"], t["DanhSachThuoc.xlsx"], "Mã hàng", "Mã hàng", "Thuốc kê đơn", "Hoạt chất")
    elif biz in (121, 122):
        if biz == 121:
            lots = t["DuLieuXuat.xlsx/DonNhapHang_ChiTiet"]
            sales = t["DuLieuXuat.xlsx/DonHang_Lo"]
            order_lines = t["DonHang_ChiTiet.xlsx"]
        else:
            lots = t["DonNhapHang_ChiTiet.xlsx"]
            sales = t["DonHang_Lo_1.xlsx"] + t["DonHang_Lo_2.xlsx"]
            order_lines = t["DonHang_ChiTiet_1.xlsx"] + t["DonHang_ChiTiet_2026.xlsx"]
        balance = lot_balance(lots, sales, "Mã lô", "Mã SKU", "Số lượng nhập", "Hạn sử dụng", "Mã lô", "Số lượng", "Số lượng trả", AS_OF[biz])
        orders = [r for r in order_lines if r.get("Mã đơn hàng")]
        statuses = status_return_check(orders, "Mã đơn hàng", "Trạng thái đơn hàng", sales, "Mã đơn hàng", "Số lượng trả")
        stock = None
        customers = customer_check(orders, None, "Tên khách hàng")
        debt = None
        receipts = None
        if biz == 121:
            medicines = medicine_check(t["DuLieuXuat.xlsx/DanhSachSanPham"], t["DuLieuXuat.xlsx/DanhSachThuoc"], "Mã SKU", "Mã SKU", "Thuốc kê đơn", "Hoạt chất")
        else:
            medicines = medicine_check(t["DanhSachSanPham.xlsx"], t["DanhSachThuoc.xlsx"], "Mã SKU", "Mã SKU", "Thuốc kê đơn", "Hoạt chất")
    else:
        lots = t["BanHang_LoHang.xlsx"]
        sales = t["BanHang_BanTheoLo.xlsx"]
        balance = lot_balance(lots, sales, "Lô", "Mã món", "SL nhập (ĐVT cơ bản)", "HSD", "Lô", "SL quy ra lẻ", "SL trả (ĐVT cơ bản)", AS_OF[biz])
        stock = snapshot_check(t["ton_kho.csv"], "ID SP", "Ton kho", balance["by_product"])
        orders = t["BanHang_HoaDon.xlsx"]
        statuses = status_return_check(orders, "Order ID", "Trạng thái", sales, "Mã hóa đơn", "SL trả (ĐVT cơ bản)")
        customers = customer_check(orders, "Mã KH mua", "Tên KH")
        debt = debt_check(orders, "Order ID", "Trạng thái", "Tong tien", "Đã thu", "Còn nợ")
        receipts = receipt_check(orders, "Order ID", "Đã thu", t["BanHang_PhieuThu.xlsx"], "Mã bill", "Số tiền thu")
        medicines = medicine_check(t["BanHang_HangHoa.xlsx"], t["BanHang_Thuoc.xlsx"], "ma_sp", "Mã HH", "Kê đơn", "Hoạt chất")
    balance.pop("by_product")
    balance.pop("lot_balances")
    return {"lot": balance, "snapshot": stock, "return_status": statuses,
            "customers": customers, "debt": debt, "receipts": receipts, "medicines": medicines}


def run_sqlite():
    con = sqlite3.connect(f"file:{DATA / 'biz_123' / 'pos.sqlite'}?mode=ro", uri=True)
    con.row_factory = sqlite3.Row
    read = lambda table: [dict(r) for r in con.execute(f'SELECT * FROM "{table}"')]
    lots = read("lo_hang")
    sales = read("chi_tiet_don_lo")
    orders = read("don_hang")
    ledger = read("the_kho")
    balance = lot_balance(lots, sales, "MaLo", "MaHangHoa", "SLNhapQuyDoi", "HanSuDung", "MaLo", "SLQuyDoi", "SLTraQuyDoi", AS_OF[123])
    latest = {}
    for row in ledger:
        key = (row["MaHangHoa"], row["MaChiNhanh"])
        marker = (str(row["NgayGioPhatSinh"]), str(row["MaGiaoDichKho"]))
        if key not in latest or marker > latest[key][0]:
            latest[key] = (marker, row)
    stock_rows = [{"product": key[0], "qty": value[1]["TonCuoi"]} for key, value in latest.items()]
    stock = snapshot_check(stock_rows, "product", "qty", balance["by_product"])
    statuses = status_return_check(orders, "MaHoaDon", "TinhTrang", sales, "MaHoaDon", "SLTraQuyDoi")
    names = {r["MaKhachHang"]: r["TenGoi"] for r in read("khach_hang")}
    customers = customer_check([{**r, "_customer_name": names.get(r["MaKhachHang"])} for r in orders], "MaKhachHang", "_customer_name")
    debt = debt_check(orders, "MaHoaDon", "TinhTrang", "TongThanhToan", "KhachDaTra", "ConPhaiThu")
    receipts = receipt_check(orders, "MaHoaDon", "KhachDaTra", read("thanh_toan"), "MaHoaDon", "SoTienThu")
    medicines = medicine_check(read("san_pham"), read("thong_tin_thuoc"), "MaHangHoa", "MaHangHoa", "BanTheoDon", "ThanhPhanChinh")
    balance.pop("by_product")
    balance.pop("lot_balances")
    con.close()
    return {"lot": balance, "snapshot": stock, "return_status": statuses,
            "customers": customers, "debt": debt, "receipts": receipts, "medicines": medicines}


def main():
    result = {}
    for biz in range(119, 125):
        result[f"biz_{biz}"] = run_sqlite() if biz == 123 else run_excel(biz)
        summary = result[f"biz_{biz}"]
        print(f"biz_{biz}: {summary['lot']['import_lots']} lots, {summary['lot']['negative_lots']} negative, snapshot mismatch {summary['snapshot']['mismatch_count'] if summary['snapshot'] else 'n/a'}", flush=True)
    OUT.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    print(OUT)


if __name__ == "__main__":
    main()
