"""Check pharmacy price history against recorded sales unit prices."""

from __future__ import annotations

import json
import sqlite3
from bisect import bisect_right
from collections import Counter, defaultdict
from pathlib import Path

from eda_biz_119_124 import day, drop_exact_duplicates, money, read_excel


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "reports" / "price_history_verify.json"


def excel_rows(path):
    rows = []
    for _, _, _, values in read_excel(path):
        rows.extend(values)
    return rows


def check(history, orders, lines, h_product, h_date, h_price, o_id, o_date, l_id, l_product, l_qty, l_qty_base, l_price):
    by_product = defaultdict(list)
    invalid_history = []
    for row in history:
        product, when, price = str(row.get(h_product)), day(row.get(h_date)), money(row.get(h_price))
        if when is None or price is None:
            invalid_history.append(product)
        else:
            by_product[product].append((when, price))
    duplicate_date = 0
    increases = decreases = 0
    for product, entries in by_product.items():
        entries.sort()
        duplicate_date += len(entries) - len({when for when, _ in entries})
        for previous, current in zip(entries, entries[1:]):
            increases += current[1] > previous[1]
            decreases += current[1] < previous[1]
    order_dates = {str(row.get(o_id)): day(row.get(o_date)) for row in orders}
    mismatch = []
    missing_history = 0
    unparsed_sale = 0
    for row in lines:
        product, when = str(row.get(l_product)), order_dates.get(str(row.get(l_id)))
        entries = by_product.get(product, [])
        dates = [x[0] for x in entries]
        idx = bisect_right(dates, when) - 1 if when else -1
        quantity, quantity_base, recorded = money(row.get(l_qty)), money(row.get(l_qty_base)), money(row.get(l_price))
        if idx < 0:
            missing_history += 1
        elif not quantity or quantity_base is None or recorded is None or quantity_base % quantity:
            unparsed_sale += 1
        else:
            expected = entries[idx][1] * (quantity_base // quantity)
            if recorded != expected:
                mismatch.append((row.get(l_id), product, when, recorded, expected))
    return {"history_rows": len(history), "products_with_history": len(by_product),
            "invalid_history": len(invalid_history), "duplicate_product_date": duplicate_date,
            "increases": increases, "decreases": decreases,
            "sale_lines": len(lines), "sale_without_effective_history": missing_history,
            "sale_unparsed_unit": unparsed_sale, "sale_price_mismatch": len(mismatch),
            "mismatch_examples": mismatch[:5]}


def main():
    con = sqlite3.connect(f"file:{ROOT / 'train' / 'data' / 'biz_123' / 'pos.sqlite'}?mode=ro", uri=True)
    con.row_factory = sqlite3.Row
    sql = lambda table: [dict(r) for r in con.execute(f'SELECT * FROM "{table}"')]
    lines123, _ = drop_exact_duplicates(sql("chi_tiet_don"), "MaHoaDon")
    result = {"biz_123": check(sql("lich_su_gia"), sql("don_hang"), lines123,
                               "MaHangHoa", "NgayApDung", "GiaBanLe", "MaHoaDon", "NgayLap",
                               "MaHoaDon", "MaHangHoa", "SL", "SLQuyDoi", "GiaDonVi")}
    con.close()
    base = ROOT / "train" / "data" / "biz_124"
    lines124, _ = drop_exact_duplicates(excel_rows(base / "BanHang_ChiTietHoaDon.xlsx"), "Mã giao dịch")
    result["biz_124"] = check(excel_rows(base / "BanHang_LichSuGia.xlsx"),
                              excel_rows(base / "BanHang_HoaDon.xlsx"), lines124,
                              "Mã sản phẩm", "Ngày áp dụng", "Giá mới", "Order ID", "Ngày bán",
                              "Mã giao dịch", "Ma hang", "Slg", "SL cơ bản", "Giá niêm yết")
    OUT.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(result, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
