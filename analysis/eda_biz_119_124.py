"""Read-only EDA audit for the six assigned DataMate businesses.

Run: python3 analysis/eda_biz_119_124.py
The script writes derived audit JSON to a temporary directory; it never edits train data.
"""

from __future__ import annotations

import csv
import json
import re
import sqlite3
import tempfile
import unicodedata
from collections import Counter, defaultdict
from datetime import date, datetime, timedelta
from decimal import Decimal, InvalidOperation
from pathlib import Path
from zipfile import BadZipFile, is_zipfile

from openpyxl import load_workbook


ROOT = Path(__file__).resolve().parents[1]
TRAIN = next(
    (path for path in (ROOT / "data" / "train", ROOT / "train")
     if (path / "questions.jsonl").is_file()),
    None,
)
if TRAIN is None:
    raise FileNotFoundError("Không tìm thấy data/train/questions.jsonl hoặc train/questions.jsonl")
DATA = next(
    (path for path in (TRAIN / "data", TRAIN, ROOT / "data")
     if (path / "biz_119").is_dir()),
    None,
)
if DATA is None:
    raise FileNotFoundError("Không tìm thấy thư mục dữ liệu biz_119")
OUT = Path(tempfile.gettempdir()) / "eda_biz_119_124_metrics.json"
BUSINESSES = range(119, 125)
KNOWN_STATUSES = {
    119: {"Hoàn thành", "Đã hủy", "Đã trả hàng", "Đang giao hàng"},
    120: {"ok", "Thành công", "hủy đơn", "Huỷ đơn", "trả hàng", "Đã trả hàng", "Đang xử lý"},
    121: {"Đã hoàn thành", "Đã hủy", "Đã hoàn hàng", "Đang giao dịch"},
    122: {"Đã hoàn thành", "Đã hủy", "Đã hoàn hàng", "Đang giao dịch"},
    123: {"completed", "cancelled", "returned", "shipping"},
    124: {"Đã giao", "Không giao được", "Đổi trả", "Đang vận chuyển"},
}
DATE_HINTS = (
    "ngày bán", "ngày đặt hàng", "ngàylap", "ngaylap", "ngàylập",
    "thời gian", "thoigianlap", "ngày nhập", "ngaynhapkho",
    "ngày chi", "ngày áp dụng", "ngayapdung", "ngày thu", "ngaygiothu",
    "ngaygiophatsinh", "ngày phát sinh", "ngày trả", "ngaygiotra",
)


def empty(value):
    return value is None or str(value).strip() == ""


def normalize(value):
    text = unicodedata.normalize("NFC", str(value or "")).casefold()
    return " ".join(text.split())


def normalize_ascii(value):
    text = normalize(value).replace("đ", "d")
    return "".join(c for c in unicodedata.normalize("NFD", text) if unicodedata.category(c) != "Mn")


def money(value):
    if empty(value):
        return None
    if isinstance(value, (int, float, Decimal)):
        return int(Decimal(str(value)).quantize(Decimal("1")))
    text = str(value).strip().lower().replace(" ", "")
    text = text.replace("đồng", "").replace("vnd", "").replace("đ", "")
    factor = 1
    if text.endswith("tr"):
        factor, text = 1_000_000, text[:-2]
    elif text.endswith("k"):
        factor, text = 1_000, text[:-1]
    if factor != 1:
        text = text.replace(",", ".")
        if text.count(".") > 1:
            return None
    else:
        text = text.replace(",", "").replace(".", "")
    try:
        return int((Decimal(text) * factor).quantize(Decimal("1")))
    except InvalidOperation:
        return None


def day(value):
    if empty(value):
        return None
    if isinstance(value, datetime):
        return value.date().isoformat()
    if isinstance(value, date):
        return value.isoformat()
    if isinstance(value, (int, float)) or re.fullmatch(r"\d+(?:\.\d+)?", str(value)):
        number = float(value)
        if 35_000 < number < 60_000:
            return (date(1899, 12, 30) + timedelta(days=int(number))).isoformat()
        return None
    text = str(value).strip()
    match = re.fullmatch(r"(\d{1,2}) thg (\d{1,2}) (\d{4})", text, re.I)
    if match:
        dd, mm, yyyy = map(int, match.groups())
        return date(yyyy, mm, dd).isoformat()
    for fmt in ("%d/%m/%Y", "%Y-%m-%d", "%d-%m-%Y", "%Y-%m-%d %H:%M:%S"):
        try:
            return datetime.strptime(text, fmt).date().isoformat()
        except ValueError:
            pass
    return None


def header_row(rows):
    for idx, row in enumerate(rows[:5]):
        vals = {str(v).strip() for v in row if not empty(v)}
        if vals & {"Mã đơn hàng", "Mã hóa đơn", "Số tiền thu", "SL nhập", "Ngày chi"}:
            return idx
    return 0


def read_excel(path):
    try:
        wb = load_workbook(path, read_only=True, data_only=True)
    except BadZipFile as exc:
        raise ValueError(f"File có đuôi .xlsx nhưng không phải workbook Excel hợp lệ: {path}") from exc
    for sheet in wb:
        iterator = sheet.iter_rows(values_only=True)
        preview = []
        for _ in range(5):
            row = next(iterator, None)
            if row is None:
                break
            preview.append(row)
        h = header_row(preview)
        columns = [str(v).strip() if not empty(v) else f"__blank_{i+1}" for i, v in enumerate(preview[h])]
        rows = []
        for idx, row in enumerate(preview[h + 1 :], h + 2):
            if any(not empty(v) for v in row):
                rows.append({**dict(zip(columns, row)), "_row": idx, "_sheet": sheet.title, "_file": path.name})
        for idx, row in enumerate(iterator, len(preview) + 1):
            if any(not empty(v) for v in row):
                rows.append({**dict(zip(columns, row)), "_row": idx, "_sheet": sheet.title, "_file": path.name})
        yield sheet.title, h + 1, columns, rows
    wb.close()


def read_csv(path):
    with path.open(encoding="utf-8-sig", newline="") as handle:
        reader = csv.DictReader(handle)
        rows = [{**row, "_row": i, "_sheet": "CSV", "_file": path.name} for i, row in enumerate(reader, 2)]
        return list(reader.fieldnames or []), rows


def source_ref(row):
    return f"{row['_file']} / {row['_sheet']} / dòng {row['_row']}"


def primary_date_column(columns):
    names = [c for c in columns if any(h in c.casefold() for h in DATE_HINTS)]
    names = [c for c in names if not any(x in c.casefold() for x in ("hạn", "han")) and c.casefold() not in ("ngàysinh", "ngaysinh")]
    return names[0] if names else None


def value_format(value):
    if empty(value):
        return "trống"
    if isinstance(value, (int, float, Decimal)):
        return "số Excel/SQLite"
    text = str(value).strip().lower().replace(" ", "")
    if text.endswith("tr"):
        return "hậu tố tr"
    if text.endswith("k"):
        return "hậu tố k"
    if text.endswith("đ") or text.endswith("đồng"):
        return "hậu tố đ"
    if "," in text or "." in text:
        return "chuỗi có dấu phân cách"
    return "chuỗi số thuần" if text.isdigit() else "chuỗi khác"


def inventory(source, columns, rows, header=None, as_of=None):
    missing = Counter()
    for row in rows:
        missing.update(c for c in columns if empty(row.get(c)))
    key_candidates = [c for c in columns if re.search(r"(?i)(mã hóa đơn|mã đơn hàng|order id|mahoadon|mahoadon|mã sku|mã hàng|mahanghoa|ma_sp|mã sp|mã lô|mã nhập|mã đơn nhập|mã phiếu nhập|maphieunhap|mahang|id sp)", c)]
    dc = primary_date_column(columns)
    parsed = [day(row.get(dc)) for row in rows] if dc else []
    valid = [x for x in parsed if x]
    nonempty_date = sum(not empty(row.get(dc)) for row in rows) if dc else 0
    money_cols = [c for c in columns if c.casefold() in ("tổng tiền", "thành tiền", "thanh tien", "so tien", "giá nhập")]
    formats = {c: dict(Counter(value_format(r.get(c)) for r in rows)) for c in money_cols}
    return {
        "source": source, "rows": len(rows), "columns": len(columns), "header_row": header,
        "keys": key_candidates[:4], "date_column": dc,
        "date_min": min(valid) if valid else None, "date_max": max(valid) if valid else as_of,
        "date_unparsed": nonempty_date - len(valid),
        "money_formats": formats,
        "missing_top": [
            {"column": c, "count": n, "pct": round(n * 100 / len(rows), 1) if rows else 0}
            for c, n in missing.most_common(5) if n
        ],
    }


def group_rows(tables, prefix):
    result = []
    for key, rows in tables.items():
        if key.startswith(prefix):
            result.extend(rows)
    return result


def issue(check, count, example=None, detail=None, priority="P2"):
    return {"check": check, "count": count, "example": example, "detail": detail, "priority": priority}


def unique_duplicates(rows, key_columns):
    seen = set()
    duplicates = []
    for row in rows:
        key = tuple(row.get(c) for c in key_columns)
        if key in seen:
            duplicates.append(row)
        seen.add(key)
    return duplicates


def drop_exact_duplicates(rows, order_column):
    seen = set()
    clean = []
    duplicate = []
    for row in rows:
        fields = tuple(sorted((k, str(v)) for k, v in row.items() if not k.startswith("_")))
        key = (row.get(order_column), fields)
        if key in seen:
            duplicate.append(row)
        else:
            clean.append(row)
            seen.add(key)
    return clean, duplicate


def lot_quantity_check(details, lot_rows, detail_key, lot_key, detail_quantity, lot_quantity):
    sold = defaultdict(int)
    allocated = defaultdict(int)
    for row in details:
        sold[tuple(row.get(k) for k in detail_key)] += int(money(row.get(detail_quantity)) or 0)
    for row in lot_rows:
        allocated[tuple(row.get(k) for k in lot_key)] += int(money(row.get(lot_quantity)) or 0)
    bad = [(key, value, allocated.get(key, 0)) for key, value in sold.items() if value != allocated.get(key, 0)]
    return len(bad), bad[0] if bad else None, bad


def aliases(rows, code_col, name_col):
    names = defaultdict(set)
    for row in rows:
        code, name = row.get(code_col), row.get(name_col)
        if not empty(code) and not empty(name):
            names[str(code)].add(str(name).strip())
    return {code: sorted(vals) for code, vals in names.items() if len(vals) > 1}


def amount_reconciliation(orders, details, order_id, header_total, detail_order_id, detail_total):
    totals = defaultdict(int)
    malformed = []
    for row in details:
        value = money(row.get(detail_total))
        if value is None:
            malformed.append(row)
        else:
            totals[str(row.get(detail_order_id))] += value
    mismatch = []
    for row in orders:
        expected = money(row.get(header_total))
        actual = totals.get(str(row.get(order_id)))
        if expected is not None and actual is not None and expected != actual:
            mismatch.append({"id": row.get(order_id), "expected": expected, "actual": actual, "ref": source_ref(row)})
    return {"mismatch_count": len(mismatch), "examples": mismatch[:3], "unparsed_detail": len(malformed),
            "unparsed_example": source_ref(malformed[0]) if malformed else None}


def status_counts(rows, column):
    return dict(Counter(str(r.get(column) or "<trống>").strip() for r in rows))


def valid_sale_status(value):
    st = normalize(value)
    return not any(x in st for x in ("huỷ", "hủy", "trả", "hoàn hàng", "không giao", "cancel", "return"))


def category_revenue(orders, details, order_id, status_col, detail_order_id, amount_col, product_col, category_map):
    valid = {str(r.get(order_id)) for r in orders if valid_sale_status(r.get(status_col))}
    totals = defaultdict(int)
    for row in details:
        if str(row.get(detail_order_id)) in valid:
            category = category_map.get(str(row.get(product_col)), "<không nối được>")
            totals[str(category or "<trống>")] += money(row.get(amount_col)) or 0
    return dict(sorted(totals.items(), key=lambda pair: (-pair[1], pair[0])))


def stock_summary(rows, column):
    amounts = [money(r.get(column)) for r in rows]
    return {"products": len(rows), "zero": sum(x == 0 for x in amounts),
            "negative": sum(x is not None and x < 0 for x in amounts),
            "unparsed": sum(x is None for x in amounts)}


def expiry_summary(rows, column, as_of):
    dates = [day(r.get(column)) for r in rows]
    valid = [x for x in dates if x]
    return {"lots": len(rows), "unparsed": len(rows) - len(valid),
            "date_min": min(valid) if valid else None, "date_max": max(valid) if valid else None,
            "expiry_on_or_before_as_of": sum(x <= as_of for x in valid)}


def monthly(orders, details, oid, date_col, status_col, detail_oid, detail_amount):
    revenue = defaultdict(int)
    count = Counter()
    by_order = defaultdict(int)
    for row in details:
        value = money(row.get(detail_amount))
        if value is not None:
            by_order[str(row.get(detail_oid))] += value
    for row in orders:
        dt = day(row.get(date_col))
        if not dt:
            continue
        month = dt[:7]
        count[month] += 1
        if valid_sale_status(row.get(status_col)):
            revenue[month] += by_order.get(str(row.get(oid)), 0)
    return {"orders": dict(sorted(count.items())), "revenue_vnd": dict(sorted(revenue.items()))}


def excel_business(biz, tables, info):
    checks = []
    if biz in (119, 120):
        orders = group_rows(tables, "DanhSachHoaDon.xlsx/")
        details = group_rows(tables, "DanhSachHoaDonChiTiet.xlsx/")
        products = group_rows(tables, "DanhSachSanPham.xlsx/")
        lots = group_rows(tables, "DanhSachHoaDonChiTietLo.xlsx/")
        imports = group_rows(tables, "DanhSachNhapHang.xlsx/")
        import_lines = group_rows(tables, "DanhSachChiTietNhapHang.xlsx/")
        stock = group_rows(tables, "BaoCaoTonKho.xlsx/")
        details_clean, duplicate_rows = drop_exact_duplicates(details, "Mã hóa đơn")
        dup_orders = unique_duplicates(orders, ["Mã hóa đơn"])
        checks.append(issue("Mã hóa đơn lặp trong bảng đầu đơn", len(dup_orders), source_ref(dup_orders[0]) if dup_orders else None, priority="P1"))
        oids = {r.get("Mã hóa đơn") for r in orders}
        orphans = [r for r in details if r.get("Mã hóa đơn") not in oids]
        checks.append(issue("Dòng bán không nối được đầu đơn", len(orphans), source_ref(orphans[0]) if orphans else None, priority="P1"))
        recon = amount_reconciliation(orders, details_clean, "Mã hóa đơn", "Tổng tiền hàng", "Mã hóa đơn", "Thành tiền")
        checks.append(issue("Tổng tiền hàng khác tổng thành tiền dòng sau bỏ dòng trùng", recon["mismatch_count"], recon["examples"][0] if recon["examples"] else None, priority="P1"))
        checks.append(issue("Thành tiền dòng không đọc được", recon["unparsed_detail"], recon["unparsed_example"], priority="P1"))
        checks.append(issue("Dòng bán trùng mọi ô trong cùng đơn", len(duplicate_rows), source_ref(duplicate_rows[0]) if duplicate_rows else None, priority="P1"))
        checks.append(issue("Dòng bán theo lô không nối được đơn", sum(r.get("Mã hóa đơn") not in oids for r in lots), next((source_ref(r) for r in lots if r.get("Mã hóa đơn") not in oids), None), priority="P1"))
        pids = {r.get("Mã hàng") for r in products}
        checks.append(issue("Dòng bán không nối được mã sản phẩm", sum(r.get("Mã hàng") not in pids for r in details), next((source_ref(r) for r in details if r.get("Mã hàng") not in pids), None), priority="P1"))
        inids = {r.get("Mã nhập hàng") for r in imports}
        checks.append(issue("Dòng nhập không nối được phiếu nhập", sum(r.get("Mã nhập hàng") not in inids for r in import_lines), next((source_ref(r) for r in import_lines if r.get("Mã nhập hàng") not in inids), None), priority="P1"))
        purchase_totals = defaultdict(int)
        for row in import_lines:
            purchase_totals[row.get("Mã nhập hàng")] += (money(row.get("Số lượng")) or 0) * (money(row.get("Đơn giá")) or 0)
        bad_purchase = [r for r in imports if money(r.get("Cần trả NCC")) != purchase_totals.get(r.get("Mã nhập hàng"), 0)]
        checks.append(issue("Tiền phiếu nhập khác tổng số lượng nhân đơn giá", len(bad_purchase), source_ref(bad_purchase[0]) if bad_purchase else None, priority="P1"))
        lots_in = group_rows(tables, "DanhSachLoHang.xlsx/")
        checks.append(issue("Lô nhập không nối được phiếu nhập", sum(r.get("Mã nhập hàng") not in inids for r in lots_in), next((source_ref(r) for r in lots_in if r.get("Mã nhập hàng") not in inids), None), priority="P1"))
        lotids = {r.get("Lô") for r in lots_in}
        checks.append(issue("Lô bán không nối được lô nhập", sum(r.get("Lô") not in lotids for r in lots), next((source_ref(r) for r in lots if r.get("Lô") not in lotids), None), priority="P1"))
        if biz == 119:
            mismatch, example, mismatch_rows = lot_quantity_check(details_clean, lots, ("Mã hóa đơn", "STT"), ("Mã hóa đơn", "STT"), "Số lượng quy đổi", "Số lượng (ĐVT cơ bản)")
        else:
            mismatch, example, mismatch_rows = lot_quantity_check(details_clean, lots, ("Mã hóa đơn",), ("Mã hóa đơn",), "Số lượng quy đổi", "Số lượng (ĐVT cơ bản)")
        status_by_id = {r["Mã hóa đơn"]: r["Trạng thái"] for r in orders}
        breakdown = dict(Counter(status_by_id.get(key[0][0], "<không rõ>") for key in mismatch_rows))
        unexpected = sum(n for status, n in breakdown.items() if valid_sale_status(status))
        checks.append(issue("Số lượng bán quy đổi khác tổng phân bổ lô", mismatch, example, {"theo trạng thái": breakdown, "ngoài đơn huỷ": unexpected}, priority="P1" if unexpected else "P3"))
        category_map = {str(r.get("Mã hàng")): r.get("Nhóm hàng(3 Cấp)") for r in products}
        duplicate_overcount = sum(money(r.get("Thành tiền")) or 0 for r in duplicate_rows if valid_sale_status(status_by_id.get(r.get("Mã hóa đơn"))))
        info.update({"orders": len(orders), "order_lines": len(details), "statuses": status_counts(orders, "Trạng thái"),
                     "stock_rows": len(stock), "lot_rows": len(lots), "import_rows": len(imports),
                     "duplicate_revenue_overcount_vnd": duplicate_overcount,
                     "product_aliases": aliases(details, "Mã hàng", "Tên hàng"),
                     "stock": stock_summary(stock, "Tồn cuối kỳ"),
                     "expiry": expiry_summary(lots_in, "Hạn sử dụng", "2026-07-13" if biz == 119 else "2026-06-12"),
                     "category_revenue_vnd": category_revenue(orders, details_clean, "Mã hóa đơn", "Trạng thái", "Mã hóa đơn", "Thành tiền", "Mã hàng", category_map),
                     "monthly": monthly(orders, details_clean, "Mã hóa đơn", "Thời gian", "Trạng thái", "Mã hóa đơn", "Thành tiền")})
    elif biz in (121, 122):
        orders = group_rows(tables, "DonHang_ChiTiet")
        products = group_rows(tables, "DanhSachSanPham")
        if biz == 121:
            products = group_rows(tables, "DuLieuXuat.xlsx/DanhSachSanPham")
            conversions = group_rows(tables, "DuLieuXuat.xlsx/DanhSachQuyDoi")
            lots = group_rows(tables, "DuLieuXuat.xlsx/DonHang_Lo")
            import_lots = group_rows(tables, "DuLieuXuat.xlsx/DonNhapHang_ChiTiet")
        else:
            conversions = group_rows(tables, "DanhSachQuyDoi")
            lots = group_rows(tables, "DonHang_Lo")
            import_lots = group_rows(tables, "DonNhapHang_ChiTiet")
        blanks = [r for r in orders if empty(r.get("Mã đơn hàng"))]
        checks.append(issue("Dòng tiếp nối đơn để trống mã đơn", len(blanks), source_ref(blanks[0]) if blanks else None, "Chỉ forward-fill trong cùng sheet, sau dòng mở đầu đơn.", "P2"))
        ffilled = []
        previous = None
        previous_sheet = None
        for row in orders:
            row = dict(row)
            this_sheet = (row["_file"], row["_sheet"])
            if this_sheet != previous_sheet:
                previous = None
            if not empty(row.get("Mã đơn hàng")):
                previous = {c: row.get(c) for c in ("Mã đơn hàng", "Ngày đặt hàng", "Trạng thái đơn hàng", "Tên khách hàng")}
            elif previous:
                for c, val in previous.items():
                    if empty(row.get(c)):
                        row[c] = val
            previous_sheet = this_sheet
            ffilled.append(row)
        orphan = [r for r in ffilled if empty(r.get("Mã đơn hàng"))]
        checks.append(issue("Dòng hàng còn thiếu mã đơn sau điền theo nhóm", len(orphan), source_ref(orphan[0]) if orphan else None, priority="P1"))
        dup_lines = unique_duplicates(ffilled, ["Mã đơn hàng", "Tên sản phẩm", "Số lượng sản phẩm", "Giá sản phẩm", "Tổng tiền", "Đơn vị tính"])
        checks.append(issue("Dòng bán trùng mọi ô trong cùng đơn", len(dup_lines), source_ref(dup_lines[0]) if dup_lines else None, priority="P1"))
        bad_money = [r for r in ffilled if money(r.get("Tổng tiền")) is None]
        checks.append(issue("Tổng tiền dòng không đọc được", len(bad_money), source_ref(bad_money[0]) if bad_money else None, priority="P1"))
        arithmetic = [r for r in ffilled if (money(r.get("Số lượng sản phẩm")) or 0) * (money(r.get("Giá sản phẩm")) or 0) != money(r.get("Tổng tiền"))]
        greater = sum((money(r.get("Tổng tiền")) or 0) > (money(r.get("Số lượng sản phẩm")) or 0) * (money(r.get("Giá sản phẩm")) or 0) for r in arithmetic)
        checks.append(issue("Tổng tiền dòng thấp/khác số lượng nhân đơn giá", len(arithmetic), source_ref(arithmetic[0]) if arithmetic else None, {"thấp hơn giá niêm yết": len(arithmetic) - greater, "cao hơn giá niêm yết": greater}, priority="P1" if greater else "P3"))
        names = {normalize(r.get("Tên sản phẩm")) for r in products}
        ascii_names = defaultdict(set)
        for r in products:
            ascii_names[normalize_ascii(r.get("Tên sản phẩm"))].add(normalize(r.get("Tên sản phẩm")))
        no_product = [r for r in ffilled if normalize(r.get("Tên sản phẩm")) not in names]
        aliasable = [r for r in no_product if len(ascii_names.get(normalize_ascii(r.get("Tên sản phẩm")), set())) == 1]
        unresolved = [r for r in no_product if len(ascii_names.get(normalize_ascii(r.get("Tên sản phẩm")), set())) != 1]
        checks.append(issue("Tên dòng bán khác dấu/hoa thường nhưng nối được duy nhất", len(aliasable), source_ref(aliasable[0]) if aliasable else None, priority="P2"))
        checks.append(issue("Tên dòng bán không nối được danh mục", len(unresolved), source_ref(unresolved[0]) if unresolved else None, priority="P1"))
        conv = {(normalize_ascii(r.get("Tên sản phẩm")), normalize(r.get("Đơn vị quy đổi"))) for r in conversions}
        base = {normalize_ascii(r.get("Tên sản phẩm")): normalize(r.get("Đơn vị")) for r in products}
        no_unit = [r for r in ffilled if normalize(r.get("Đơn vị tính")) != base.get(normalize_ascii(r.get("Tên sản phẩm"))) and (normalize_ascii(r.get("Tên sản phẩm")), normalize(r.get("Đơn vị tính"))) not in conv]
        checks.append(issue("Đơn vị bán không có hệ số quy đổi", len(no_unit), source_ref(no_unit[0]) if no_unit else None, priority="P1"))
        order_ids = {r.get("Mã đơn hàng") for r in ffilled}
        no_lot = [r for r in lots if r.get("Mã đơn hàng") not in order_ids]
        checks.append(issue("Dòng bán theo lô không nối được đơn", len(no_lot), source_ref(no_lot[0]) if no_lot else None, priority="P1"))
        import_rows = group_rows(tables, "DuLieuXuat.xlsx/DonNhapHang") if biz == 121 else group_rows(tables, "DonNhapHang.xlsx/")
        import_ids = {r.get("Mã đơn nhập") for r in import_rows}
        bad_import = [r for r in import_lots if r.get("Mã đơn nhập") not in import_ids]
        checks.append(issue("Lô nhập không nối được phiếu nhập", len(bad_import), source_ref(bad_import[0]) if bad_import else None, priority="P1"))
        import_lot_ids = {r.get("Mã lô") for r in import_lots}
        bad_sale_lot = [r for r in lots if r.get("Mã lô") not in import_lot_ids]
        checks.append(issue("Lô bán không nối được lô nhập", len(bad_sale_lot), source_ref(bad_sale_lot[0]) if bad_sale_lot else None, priority="P1"))
        # One row per order for the time and status distribution.
        first = {}
        for row in ffilled:
            first.setdefault(row.get("Mã đơn hàng"), row)
        factors = {(normalize_ascii(r.get("Tên sản phẩm")), normalize(r.get("Đơn vị quy đổi"))): money(r.get("Tỉ lệ quy đổi")) for r in conversions}
        valid_ids = {oid for oid, row in first.items() if valid_sale_status(row.get("Trạng thái đơn hàng"))}
        quantity_details = []
        for row in ffilled:
            product_key = normalize_ascii(row.get("Tên sản phẩm"))
            unit = normalize(row.get("Đơn vị tính"))
            factor = 1 if unit == base.get(product_key) else factors.get((product_key, unit))
            if factor is not None and row.get("Mã đơn hàng") in valid_ids:
                quantity_details.append({**row, "_quantity_base": (money(row.get("Số lượng sản phẩm")) or 0) * factor})
        lot_mismatch, lot_example, _ = lot_quantity_check(quantity_details, lots, ("Mã đơn hàng",), ("Mã đơn hàng",), "_quantity_base", "Số lượng")
        checks.append(issue("Số lượng đơn hợp lệ khác tổng phân bổ lô", lot_mismatch, lot_example, priority="P1"))
        category_map = {normalize_ascii(r.get("Tên sản phẩm")): r.get("Loại sản phẩm") for r in products}
        mapped_details = [{**row, "_product_key": normalize_ascii(row.get("Tên sản phẩm"))} for row in ffilled]
        info.update({"orders": len(first), "order_lines": len(ffilled), "statuses": status_counts(first.values(), "Trạng thái đơn hàng"),
                     "lot_rows": len(lots), "conversion_rows": len(conversions),
                     "expiry": expiry_summary(import_lots, "Hạn sử dụng", "2026-09-20" if biz == 121 else "2026-07-17"),
                     "category_revenue_vnd": category_revenue(first.values(), mapped_details, "Mã đơn hàng", "Trạng thái đơn hàng", "Mã đơn hàng", "Tổng tiền", "_product_key", category_map),
                     "monthly": monthly(first.values(), ffilled, "Mã đơn hàng", "Ngày đặt hàng", "Trạng thái đơn hàng", "Mã đơn hàng", "Tổng tiền")})
    elif biz == 124:
        orders = group_rows(tables, "BanHang_HoaDon")
        details = group_rows(tables, "BanHang_ChiTietHoaDon")
        products = group_rows(tables, "BanHang_HangHoa")
        lots = group_rows(tables, "BanHang_BanTheoLo")
        payments = group_rows(tables, "BanHang_PhieuThu")
        purchases = group_rows(tables, "SoTay_NhapHang")
        stock = group_rows(tables, "ton_kho.csv")
        details_clean, duplicate_rows = drop_exact_duplicates(details, "Mã giao dịch")
        dup_orders = unique_duplicates(orders, ["Order ID"])
        checks.append(issue("Order ID lặp ở đầu đơn", len(dup_orders), source_ref(dup_orders[0]) if dup_orders else None, priority="P1"))
        oids = {r.get("Order ID") for r in orders}
        no_order = [r for r in details if r.get("Mã giao dịch") not in oids]
        checks.append(issue("Dòng bán không nối được đầu đơn", len(no_order), source_ref(no_order[0]) if no_order else None, priority="P1"))
        recon = amount_reconciliation(orders, details_clean, "Order ID", "Tiền hàng trước giảm", "Mã giao dịch", "Thanh tien")
        checks.append(issue("Tiền hàng trước giảm khác tổng thành tiền dòng sau bỏ dòng trùng", recon["mismatch_count"], recon["examples"][0] if recon["examples"] else None, priority="P1"))
        checks.append(issue("Thành tiền dòng không đọc được", recon["unparsed_detail"], recon["unparsed_example"], priority="P1"))
        checks.append(issue("Dòng bán trùng mọi ô trong cùng đơn", len(duplicate_rows), source_ref(duplicate_rows[0]) if duplicate_rows else None, priority="P1"))
        pids = {r.get("ma_sp") for r in products}
        no_product = [r for r in details if r.get("Ma hang") not in pids]
        checks.append(issue("Dòng bán không nối được mã sản phẩm", len(no_product), source_ref(no_product[0]) if no_product else None, priority="P1"))
        checks.append(issue("Phiếu thu không nối được đơn", sum(r.get("Mã bill") not in oids for r in payments), next((source_ref(r) for r in payments if r.get("Mã bill") not in oids), None), priority="P1"))
        checks.append(issue("Dòng bán theo lô không nối được đơn", sum(r.get("Mã hóa đơn") not in oids for r in lots), next((source_ref(r) for r in lots if r.get("Mã hóa đơn") not in oids), None), priority="P1"))
        lotids = {r.get("Lô") for r in group_rows(tables, "BanHang_LoHang")}
        checks.append(issue("Lô bán không nối được lô nhập", sum(r.get("Lô") not in lotids for r in lots), next((source_ref(r) for r in lots if r.get("Lô") not in lotids), None), priority="P1"))
        notebook_lotids = {r.get("Lô") for r in purchases}
        import_lots = group_rows(tables, "BanHang_LoHang")
        bad_import_lot = [r for r in import_lots if r.get("Lô") not in notebook_lotids]
        checks.append(issue("Lô danh mục không nối được sổ nhập", len(bad_import_lot), source_ref(bad_import_lot[0]) if bad_import_lot else None, priority="P1"))
        mismatch, example, mismatch_rows = lot_quantity_check(details_clean, lots, ("Mã giao dịch", "TT dòng"), ("Mã hóa đơn", "No."), "SL cơ bản", "SL quy ra lẻ")
        status_by_id = {r["Order ID"]: r["Trạng thái"] for r in orders}
        breakdown = dict(Counter(status_by_id.get(key[0][0], "<không rõ>") for key in mismatch_rows))
        unexpected = sum(n for status, n in breakdown.items() if valid_sale_status(status))
        checks.append(issue("Số lượng bán quy đổi khác tổng phân bổ lô", mismatch, example, {"theo trạng thái": breakdown, "ngoài đơn huỷ": unexpected}, priority="P1" if unexpected else "P3"))
        product_names = {normalize(r.get("Món")) for r in products}
        unmatched_purchase = [r for r in purchases if normalize(r.get("Product")) not in product_names]
        checks.append(issue("Tên hàng sổ nhập không nối được danh mục", len(unmatched_purchase), source_ref(unmatched_purchase[0]) if unmatched_purchase else None, priority="P1"))
        bad_purchase_amount = [r for r in purchases if (money(r.get("SL nhập")) or 0) * (money(r.get("Giá nhập")) or 0) != money(r.get("Thành tiền"))]
        checks.append(issue("Thành tiền sổ nhập khác số lượng nhân giá nhập", len(bad_purchase_amount), source_ref(bad_purchase_amount[0]) if bad_purchase_amount else None, priority="P1"))
        checks.append(issue("Tồn kho CSV không nối được mã sản phẩm", sum(r.get("ID SP") not in pids for r in stock), next((source_ref(r) for r in stock if r.get("ID SP") not in pids), None), priority="P1"))
        category_map = {str(r.get("ma_sp")): r.get("Phân loại") for r in products}
        duplicate_overcount = sum(money(r.get("Thanh tien")) or 0 for r in duplicate_rows if valid_sale_status(status_by_id.get(r.get("Mã giao dịch"))))
        info.update({"orders": len(orders), "order_lines": len(details), "statuses": status_counts(orders, "Trạng thái"),
                     "stock_rows": len(stock), "lot_rows": len(lots), "payment_rows": len(payments), "purchase_rows": len(purchases),
                     "duplicate_revenue_overcount_vnd": duplicate_overcount,
                     "product_aliases": aliases(details, "Ma hang", "Chi tiết hàng"),
                     "stock": stock_summary(stock, "Ton kho"),
                     "expiry": expiry_summary(group_rows(tables, "BanHang_LoHang"), "HSD", "2026-05-25"),
                     "category_revenue_vnd": category_revenue(orders, details_clean, "Order ID", "Trạng thái", "Mã giao dịch", "Thanh tien", "Ma hang", category_map),
                     "monthly": monthly(orders, details_clean, "Order ID", "Ngày bán", "Trạng thái", "Mã giao dịch", "Thanh tien")})
    return checks


def sqlite_business(path, info):
    con = sqlite3.connect(f"file:{path}?mode=ro", uri=True)
    con.row_factory = sqlite3.Row
    tables = {}
    for (name,) in con.execute("SELECT name FROM sqlite_master WHERE type='table' ORDER BY name"):
        rows = [dict(row) for row in con.execute(f'SELECT * FROM "{name}"')]
        columns = [x[1] for x in con.execute(f'PRAGMA table_info("{name}")')]
        tables[name] = rows
        info["sources"].append(inventory(f"pos.sqlite / {name}", columns, rows))
    checks = []
    orders, lines = tables["don_hang"], tables["chi_tiet_don"]
    oids = {r["MaHoaDon"] for r in orders}
    pids = {r["MaHangHoa"] for r in tables["san_pham"]}
    lotids = {r["MaLo"] for r in tables["lo_hang"]}
    for label, rows, col, ids in (
        ("Dòng bán không nối được đơn", lines, "MaHoaDon", oids),
        ("Dòng bán không nối được sản phẩm", lines, "MaHangHoa", pids),
        ("Thanh toán không nối được đơn", tables["thanh_toan"], "MaHoaDon", oids),
        ("Trả hàng không nối được đơn", tables["tra_hang"], "MaHoaDon", oids),
        ("Dòng bán theo lô không nối được lô", tables["chi_tiet_don_lo"], "MaLo", lotids),
    ):
        bad = [r for r in rows if r[col] not in ids]
        checks.append(issue(label, len(bad), {col: bad[0][col]} if bad else None, priority="P1"))
    import_ids = {r["MaPhieuNhap"] for r in tables["phieu_nhap"]}
    bad_import = [r for r in tables["chi_tiet_nhap"] if r["MaPhieuNhap"] not in import_ids]
    checks.append(issue("Dòng nhập không nối được phiếu nhập", len(bad_import), {"MaPhieuNhap": bad_import[0]["MaPhieuNhap"]} if bad_import else None, priority="P1"))
    purchase_totals = defaultdict(int)
    for row in tables["chi_tiet_nhap"]:
        purchase_totals[row["MaPhieuNhap"]] += (money(row["SL"]) or 0) * (money(row["DonGiaNhap"]) or 0)
    bad_purchase = [r for r in tables["phieu_nhap"] if money(r["TongGiaTriNhap"]) != purchase_totals.get(r["MaPhieuNhap"], 0)]
    checks.append(issue("Tiền phiếu nhập khác tổng số lượng nhân đơn giá", len(bad_purchase), {"MaPhieuNhap": bad_purchase[0]["MaPhieuNhap"]} if bad_purchase else None, priority="P1"))
    dup = unique_duplicates(orders, ["MaHoaDon"])
    checks.append(issue("Mã hóa đơn lặp ở đầu đơn", len(dup), {"MaHoaDon": dup[0]["MaHoaDon"]} if dup else None, priority="P1"))
    lines_clean, duplicate_rows = drop_exact_duplicates(lines, "MaHoaDon")
    checks.append(issue("Dòng bán trùng mọi ô trong cùng đơn", len(duplicate_rows), {"MaHoaDon": duplicate_rows[0]["MaHoaDon"], "SoThuTu": duplicate_rows[0]["SoThuTu"]} if duplicate_rows else None, priority="P1"))
    sums = defaultdict(int)
    for row in lines_clean:
        sums[row["MaHoaDon"]] += money(row["TriGia"]) or 0
    bad = [r for r in orders if money(r["TongTienHang"]) != sums.get(r["MaHoaDon"], 0)]
    checks.append(issue("Tổng tiền hàng khác tổng TriGia dòng sau bỏ dòng trùng", len(bad), {"MaHoaDon": bad[0]["MaHoaDon"], "header": bad[0]["TongTienHang"], "lines": sums[bad[0]["MaHoaDon"]]} if bad else None, priority="P1"))
    lot_qty, lot_example, mismatch_rows = lot_quantity_check(lines_clean, tables["chi_tiet_don_lo"], ("MaHoaDon", "SoThuTu"), ("MaHoaDon", "SoThuTu"), "SLQuyDoi", "SLQuyDoi")
    status_by_id = {r["MaHoaDon"]: r["TinhTrang"] for r in orders}
    breakdown = dict(Counter(status_by_id.get(key[0][0], "<không rõ>") for key in mismatch_rows))
    unexpected = sum(n for status, n in breakdown.items() if valid_sale_status(status))
    checks.append(issue("Số lượng bán quy đổi khác tổng phân bổ lô", lot_qty, lot_example, {"theo trạng thái": breakdown, "ngoài đơn huỷ": unexpected}, priority="P1" if unexpected else "P3"))
    receipt = defaultdict(int)
    for r in tables["thanh_toan"]:
        receipt[r["MaHoaDon"]] += money(r["SoTienThu"]) or 0
    bad_pay = [r for r in orders if (money(r["KhachDaTra"]) or 0) != receipt.get(r["MaHoaDon"], 0)]
    checks.append(issue("Khách đã trả khác tổng phiếu thu", len(bad_pay), {"MaHoaDon": bad_pay[0]["MaHoaDon"]} if bad_pay else None, priority="P2"))
    latest_stock = {}
    for row in tables["the_kho"]:
        key = (row["MaHangHoa"], row["MaChiNhanh"])
        marker = (str(row["NgayGioPhatSinh"]), str(row["MaGiaoDichKho"]))
        if key not in latest_stock or marker > latest_stock[key][0]:
            latest_stock[key] = (marker, row)
    info.update({"orders": len(orders), "order_lines": len(lines), "statuses": status_counts(orders, "TinhTrang"),
                 "stock_rows": len(tables["the_kho"]), "lot_rows": len(tables["lo_hang"]),
                 "payment_rows": len(tables["thanh_toan"]), "return_rows": len(tables["tra_hang"]),
                 "duplicate_revenue_overcount_vnd": sum(money(r["TriGia"]) or 0 for r in duplicate_rows if valid_sale_status(status_by_id.get(r["MaHoaDon"]))),
                 "stock": stock_summary([item[1] for item in latest_stock.values()], "TonCuoi"),
                 "expiry": expiry_summary(tables["lo_hang"], "HanSuDung", "2026-06-28"),
                 "category_revenue_vnd": category_revenue(orders, lines_clean, "MaHoaDon", "TinhTrang", "MaHoaDon", "TriGia", "MaHangHoa", {str(r.get("MaHangHoa")): r.get("DanhMuc") for r in tables["san_pham"]}),
                 "monthly": monthly(orders, lines_clean, "MaHoaDon", "NgayLap", "TinhTrang", "MaHoaDon", "TriGia")})
    con.close()
    return checks


def main():
    questions = defaultdict(list)
    for line in (TRAIN / "questions.jsonl").open():
        q = json.loads(line)
        questions[q["business_id"]].append(q)
    result = {"scope": "biz_119..biz_124", "businesses": {}}
    for biz in BUSINESSES:
        directory = DATA / f"biz_{biz}"
        info = {"questions": len(questions[f"biz_{biz}"]), "sources": []}
        if biz == 123:
            info["checks"] = sqlite_business(directory / "pos.sqlite", info)
        else:
            tables = {}
            for path in sorted(directory.glob("*.xlsx")):
                if path.name.startswith("~$"):
                    print(f"Bỏ qua file khóa tạm của Excel: {path}", flush=True)
                    continue
                if not is_zipfile(path):
                    raise ValueError(f"File có đuôi .xlsx nhưng không phải workbook Excel hợp lệ: {path}")
                for sheet, header, columns, rows in read_excel(path):
                    key = f"{path.name}/{sheet}"
                    tables[key] = rows
                    info["sources"].append(inventory(key, columns, rows, header))
            for path in sorted(directory.glob("*.csv")):
                columns, rows = read_csv(path)
                tables[path.name] = rows
                info["sources"].append(inventory(path.name, columns, rows, 1))
            info["checks"] = excel_business(biz, tables, info)
        unknown_statuses = set(info["statuses"]) - KNOWN_STATUSES[biz]
        if unknown_statuses:
            raise ValueError(f"biz_{biz}: trạng thái đơn chưa được phân loại: {sorted(unknown_statuses)}")
        result["businesses"][f"biz_{biz}"] = info
        print(f"biz_{biz}: {len(info['sources'])} sources, {info['orders']} orders, {len(info['checks'])} checks", flush=True)
    OUT.parent.mkdir(exist_ok=True)
    OUT.write_text(json.dumps(result, ensure_ascii=False, indent=2, default=str), encoding="utf-8")
    print(OUT)


if __name__ == "__main__":
    main()
