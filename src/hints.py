"""Hints computed from the question text alone: date windows, question-shape hints, lot tables, out-of-range periods."""
import re
from datetime import date, timedelta

from .utils import ckey, norm, quote


def date_anchors(as_of):
    d = date.fromisoformat(as_of)
    mon = d - timedelta(days=d.weekday())
    m1 = d.replace(day=1)
    pm_end = m1 - timedelta(days=1)
    pm1 = pm_end.replace(day=1)
    pm_same = pm1.replace(day=min(d.day, pm_end.day))
    nxt = lambda x: x + timedelta(days=1)
    return "\n".join([
        f"today (hôm nay, bữa nay, hnay) = {d} ({['Mon','Tue','Wed','Thu','Fri','Sat','Sun'][d.weekday()]}) = [{d}, {nxt(d)})",
        f"the data may go on after today; those later rows have not happened yet (rulebook), so a question naming no period covers the data up to and including today ({d}); a named period keeps its own window; cancel/return status is the order's recorded status",
        f"yesterday (hôm qua, bữa qua, hqua) = {d - timedelta(days=1)} = [{d - timedelta(days=1)}, {d})",
        f"this week (tuần này) = [{mon}, {nxt(d)}); last week (tuần trước, tuần rồi) = [{mon - timedelta(days=7)}, {mon})",
        f"this month (tháng này) = [{m1}, {nxt(d)}); last month same days = [{pm1}, {nxt(pm_same)}); whole last month = [{pm1}, {m1}) — compare 'tháng này' vs 'tháng trước' using last month same days [{pm1}, {nxt(pm_same)}) unless 'cả tháng trước / nguyên tháng trước' is asked",
        f"year to date (từ đầu năm) = [{d.replace(month=1, day=1)}, {nxt(d)})",
        *(f"quarters of {y}: " + "; ".join(f"Q{i} (quý {i}) = [{y}-{3*i-2:02d}-01, {y + (i == 4)}-{(3*i+1) % 12 or 12:02d}-01)" for i in range(1, 5))
          for y in (d.year - 1, d.year)),
        f"last 7 days = [{d - timedelta(days=6)}, {nxt(d)}); last 30 days = [{d - timedelta(days=29)}, {nxt(d)}); last N days = [today - (N-1) days, {nxt(d)})",
    ])


def _expand_month_lists(question):
    """Propagate a shared trailing year across month lists, e.g. 'th7, th8, th9/2025'."""
    pat = re.compile(
        r"(?i)\b(th[aá]ng|thg|th|t)\s*(\d{1,2}(?:\s*(?:,|và|&)\s*(?:(?:th[aá]ng|thg|th|t)\s*)?\d{1,2})+)\s*(?:[/-]|năm\s*)(20\d\d|\d\d)\b"
    )

    def repl(m):
        prefix, body, yr = m.groups()
        nums = [int(x) for x in re.findall(r"(?:(?:th[aá]ng|thg|th|t)\s*)?(\d{1,2})", body)]
        if not nums or not all(1 <= n <= 12 for n in nums):
            return m.group(0)
        tag = "T" if prefix.lower() == "t" else "tháng "
        return ", ".join(f"{tag}{n}/{yr}" for n in nums)

    return pat.sub(repl, question)


def period_hints(question, as_of, db=None):
    q_exp = _expand_month_lists(question)
    d, t, out = date.fromisoformat(as_of), norm(q_exp), []
    first = lambda y, m: date(y + (m - 1) // 12, (m - 1) % 12 + 1, 1)

    def year_of(m_start):
        return d.year if first(d.year, m_start) <= d else d.year - 1

    # Month ranges, e.g. "T3/2026 tới T5/2026", "từ 02/2025 đến 04/2025", "từ th12/2025 đến th2/2026"
    for m1, y1, m2, y2 in re.findall(
        r"(?:^|_)(?:tu_)?(?:(?:thang|thg|th|t)_?)?(\d{1,2})_?(20\d{2})_(?:den|toi|qua)_(?:(?:thang|thg|th|t)_?)?(\d{1,2})_?(20\d{2})(?=_|$)",
        t,
    ):
        m1, y1, m2, y2 = int(m1), int(y1), int(m2), int(y2)
        if 1 <= m1 <= 12 and 1 <= m2 <= 12 and (y1, m1) <= (y2, m2):
            out.append(f"từ tháng {m1}/{y1} đến tháng {m2}/{y2} = [{first(y1, m1)}, {first(y2, m2 + 1)})")

    for m, y, m2, y2 in re.findall(r"(?:^|_)(?:(?:thang_|thg_?|th_?)(\d{1,2})(?:_nam|_)?_?(\d{4}|\d{2})?|t(\d{1,2})_(\d{4}|\d{2}))(?=_|$)", t):
        is_t_short = bool(m2)
        m, y = int(m or m2), y or y2
        if 1 <= m <= 12:
            y = (int(y) + (2000 if len(y) == 2 else 0)) if y else year_of(m)
            if is_t_short:
                out.append(f"T{m}/{y} (tháng {m}/{y}, KHÔNG phải quý) = [{first(y, m)}, {first(y, m + 1)})")
            else:
                out.append(f"tháng {m}/{y} = [{first(y, m)}, {first(y, m + 1)})")

    for mt in re.finditer(r"(?<![\d/.-])(\d{1,2}) ?[/-] ?(20\d\d|\d\d)(?![\d/.-])", q_exp):
        if re.search(r"(?i)(?:^|\W)(?:qu[yý]|q|th[aá]ng|thg|th|t)\s*$", q_exp[:mt.start()]):
            continue
        m, y = mt.groups()
        m, yy = int(m), int(y)
        if 1 <= m <= 12 and (len(y) == 4 or d.year - 2005 <= yy <= d.year - 1999):
            y = yy + (2000 if len(y) == 2 else 0)
            out.append(f"tháng {m}/{y} = [{first(y, m)}, {first(y, m + 1)})")

    for qn, y in re.findall(r"(?:^|_)quy_([1-4])(?:_nam|_)?_?(\d{4})?(?=_|$)", t):
        qn = int(qn)
        y = int(y) if y else year_of(3 * qn - 2)
        out.append(f"quý {qn}/{y} = [{first(y, 3 * qn - 2)}, {first(y, 3 * qn + 1)})")

    for y in re.findall(r"(?:^|_)nam_(\d{4})(?=_|$)", re.sub(r"(?:thang|quy)_\d{1,2}_nam_\d{4}", "", t)):
        out.append(f"năm {y} = [{y}-01-01, {int(y) + 1}-01-01)")

    if re.search(r"(?:^|_)tet(?=_|$)", t) and db is not None:
        ys = [int(y) for y in re.findall(r"tet(?:_nam)?_(\d{4})", t)] or [d.year]
        for y in ys:
            try:
                a, b = db.execute("SELECT min(date) FILTER (WHERE lunar_year = ? - 1 AND lunar_month = 12 AND lunar_day = 23 AND NOT lunar_leap), "
                                  "min(date) FILTER (WHERE lunar_year = ? AND lunar_month = 1 AND lunar_day = 10 AND NOT lunar_leap) FROM calendar", [y, y]).fetchone()
            except Exception:
                break
            if a and b:
                n = (b - a).days + 1
                out.append(f"Tết {y} = [{a}, {b + timedelta(days=1)}) ({n} days); trước Tết (same {n} days before) = [{a - timedelta(days=n)}, {a})")

    for n in re.findall(r"(?:^|_)(\d{1,3})_ngay_(?:gan_nhat|gan_day|qua|vua_qua|truoc(?!_(?:do|tet|khi|ngay|hom|dot|lan))|cuoi)", t):
        if len(re.findall(rf"(?:^|_){n}_ngay(?=_|$)", t)) > 1:
            continue
        n = int(n)
        out.append(f"{n} ngày gần nhất (incl. today) = [{d - timedelta(days=n - 1)}, {d + timedelta(days=1)})")

    days = []
    for dd, mm, yy in re.findall(r"(?:^|_)(\d{1,2})_(\d{1,2})_(\d{4})(?=_|$)", t):
        try:
            x = date(int(yy), int(mm), int(dd))
            out.append(f"ngày {x} = [{x}, {x + timedelta(days=1)})")
            days.append(x)
        except ValueError:
            pass

    k = re.search(r"(?:^|_)(\d{1,3})_ngay_ke_tu(?=_|$)", t)
    if k and len(set(days)) == 1:
        n, x = int(k.group(1)), days[0]
        out.append(f"{n} ngày kể từ {x} (incl. {x}) = [{x}, {x + timedelta(days=n)})")
        if re.search(r"(?:^|_)truoc(?=_|$)", t[k.end():]):
            out.append(f"{n} ngày ngay trước {x} = [{x - timedelta(days=n)}, {x})")

    for d1, m1, y1, d2, m2, y2 in re.findall(r"(?:^|_)tu_(?:ngay_)?(\d{1,2})_(\d{1,2})_(\d{4})_(?:den|toi)_het_(?:ngay_)?(\d{1,2})_(\d{1,2})_(\d{4})(?=_|$)", t):
        try:
            a, b = date(int(y1), int(m1), int(d1)), date(int(y2), int(m2), int(d2))
            if a <= b:
                out.append(f"từ {a} đến hết {b} (inclusive) = [{a}, {b + timedelta(days=1)})")
        except ValueError:
            pass

    nxt = d + timedelta(days=1)
    yest = d - timedelta(days=1)
    mon = d - timedelta(days=d.weekday())
    m1 = d.replace(day=1)
    pm_end = m1 - timedelta(days=1)
    pm1 = pm_end.replace(day=1)
    pm_same = pm1.replace(day=min(d.day, pm_end.day))
    t_no_cum = re.sub(r"(?:^|_)(?:tinh_)?(?:den|toi|het)_(?:het_)?(?:hom_nay|bua_nay|hnay|hom_ni|bua_ni|gio|nay)(?=_|$)", "", t)
    if re.search(r"(?:^|_)(?:hom_nay|bua_nay|hnay|hom_ni|bua_ni)(?=_|$)", t_no_cum):
        out.append(f"hôm nay / bữa nay ({d}) = [{d}, {nxt})")
    if re.search(r"(?:^|_)(?:hom_qua|bua_qua|hqua|bqua)(?=_|$)", t):
        out.append(f"hôm qua / bữa qua ({yest}) = [{yest}, {d})")
    if re.search(r"(?:^|_)tuan_nay(?=_|$)", t):
        out.append(f"tuần này = [{mon}, {nxt})")
    if re.search(r"(?:^|_)tuan_(?:truoc|roi)(?=_|$)", t):
        out.append(f"tuần trước = [{mon - timedelta(days=7)}, {mon})")
    has_this_month = bool(re.search(r"(?:^|_)(?:thang_nay|dau_thang_(?:toi|den)_(?:nay|hom_nay|bua_nay|hnay|bua_ni|gio))(?=_|$)", t))
    if has_this_month:
        out.append(f"tháng này = [{m1}, {nxt})")
    has_whole_prev = bool(re.search(r"(?:^|_)(?:ca|nguyen)_thang_truoc(?=_|$)", t))
    if re.search(r"(?:^|_)cung_ky_thang_truoc(?=_|$)", t) or (
        (has_this_month or re.search(r"(?:^|_)so_voi_thang_truoc(?=_|$)", t)) and "thang_truoc" in t and not has_whole_prev
    ):
        out.append(f"cùng kỳ tháng trước (same days 1..{pm_same.day}) = [{pm1}, {pm_same + timedelta(days=1)})")
    elif has_whole_prev or (re.search(r"(?:^|_)thang_truoc(?=_|$)", t) and not has_this_month and "cung_ky" not in t):
        out.append(f"tháng trước = [{pm1}, {m1})")

    return list(dict.fromkeys(out))


COUNT_DAYS = re.compile(r"(?:^|_)(?:may|bao_nhieu|bn|bnhiu|bao_nheiu|so)_(?:ngay|bua|hom)(?:_|$)")
THRESHOLD = re.compile(r"tro_l|tro_xuong|(?:^|_)(?:tren|duoi|it_nhat|vuot|qua)_\d|≥|>=")
PRICE_UP = re.compile(r"(?:^|_)(?:len_gia|tang_gia|doi_gia|len_\d)")
N_DAYS = re.compile(r"(?:^|_)\d{1,3}_ngay")
DAY_MONTH = re.compile(r"(?:^|_)\d{1,2}_\d{1,2}(?:_\d{4})?(?=_|$)")
GROSS_PROFIT = re.compile(r"(?:^|_)(?:lai_gop|loi_gop|loi_nhuan_gop)(?:_|$)")
NET_PROFIT = re.compile(r"(?:^|_)(?:lai_rong|loi_rong|loi_that|lai_that|tru_chi_phi|loi_nhuan_rong)(?:_|$)")
PERCENT_CUE = re.compile(r"%|(?:^|_)(?:phan_tr\w*|ti_le|ty_le|ti_trong|ty_trong|ty_suat|ti_suat|chiem|bien_loi|chiet_khau|lai_suat|giam_gia|tang_truong)(?:_|$)")
TRIPS = re.compile(r"(?:^|_)(?:dot|luot|chuyen)_(?:\w+_)?(?:giao|hang)(?:_|$)|giao_(?:\w+_){0,3}(?:may|bao_nhieu|bn|bnhiu|bao_nhiu)_(?:dot|luot|chuyen)(?:_|$)")
LOT = re.compile(r"het_han(?:_|$)|han_dung(?!_(?:hom|bua|ngay|ky))|han_su_dung|(?:^|_)hsd(?:_|$)|(?:^|_)lo_(?:hang|ton|thuoc|gan|sap|con|nao|co)(?:_|$)")
ORDER_PAY = re.compile(r"(?:^|_)(?:khach_phai_tra|khach_tra(?!_(?:hang|lai|ve|sp|do|thuoc))|tien_bot|duoc_bot|thu_(?:mua_|lai_)?may_cu|tro_gia)(?:_|$)")
ADJUST_FEE_CUE = re.compile(r"(?:^|_)(?:phi_ship|tien_ship|phi_giao_hang|phi_van_chuyen|voucher|dung_diem|doi_diem|giam_nho_dung_diem)(?:_|$)")
PHONE_LINE = re.compile(r"(?:^|_)dong_(?:may|dien_thoai|dt)(?:_|$)")
WORKER_JOIN = re.compile(r"(?:^|_)(?:hoa_hong|hue_hong|tho)(?:_|$)")
DUE_DATE_LOG = re.compile(r"(?:^|_)(?:ngay_phai_tra|han_no|han_tra|ban_chiu|qua_han_tra)(?:_|$)")
EXCLUSION_CUE = re.compile(r"(?:^|_)(?:khong_tinh|ngoai_tru|loai_tru|khong_bao_gom|tru_cac|tru_nhung)(?:_|$)|(?:^|_)tru_.*_(?:ra|nhe)(?:_|$)")
INSTALLMENT_CUE = re.compile(r"(?:^|_)(?:tra_gop|ky_gop|han_gop|qua_han_gop|so_ky|gop_thang|gop_moi_thang|lich_gop|tra_truoc|khach_gop|no_gop)(?:_|$)")
REPAIR_TEXT_COL = re.compile(r"(?:^|_)(?:lam_gi|cong_viec|xe|dich_vu|hang_muc|mo_ta)(?:_|$)")
SUBJECTIVE_CUE = re.compile(
    r"(?:^|_)(?:uy_tin|dang_tin_cay|nhiet_tinh|than_thien|de_tinh|vui_ve|trung_thuc|lich_su|thai_do|ngon_nhat|chat_luong_tot_nhat|hop_ve_sinh|sach_se|dep_nhat)(?:_|$)"
)


def lot_hint(question, meta):
    if not LOT.search(norm(question)):
        return []
    tabs = [f"{quote(t['name'])}({', '.join(c for c, *_ in t['columns'] if c != '_sheet')})" for t in meta["tables"]
            if any(re.search(r"(?:^|_)(?:lo|lot|batch|so_lo)$", ckey(c)) for c, *_ in t["columns"])]
    if len(tabs) < 2:
        return []
    return ["LOT STOCK (rulebook: only lots still in stock count): tables keyed by lot: " + "; ".join(tabs) + ". A lot's stock at day D = its received base quantity "
            "minus SUM(quantity taken - quantity returned) of the rows linking sale lines to that lot, on orders up to D. Compute it per lot in a CTE, summing the "
            "links in their own subquery GROUP BY lot before joining them to the lot, and keep stock > 0 (and expiry >= today for 'not expired') BEFORE taking MIN(expiry)."]


def grain_hints(question, meta=None):
    t, out = norm(question), []
    if COUNT_DAYS.search(t) and THRESHOLD.search(t + question):
        out.append("GRAIN: count DAYS, not orders: total the amount per day (GROUP BY the date), then count the days whose daily total meets the condition.")
    if PRICE_UP.search(t) and N_DAYS.search(t) and not DAY_MONTH.search(t):
        out.append("PRICE INCREASE DATE D is not given: in a CTE take D from the price table = the first date the item's price became the new price, "
                   "higher than its price right before; then compare quantity sold in [D, D + INTERVAL 'N days') (strictly N days via INTERVAL, NEVER '1 month') with [D - INTERVAL 'N days', D).")
    if GROSS_PROFIT.search(t) and not NET_PROFIT.search(t):
        out.append("GROSS PROFIT (lãi gộp, rulebook): revenue of valid sale lines - SUM(quantity in the SALE unit * cost recorded on the sale line), line by line: "
                   "that cost is per sale unit (the unit of the unit price), so never multiply it by a base-unit quantity (qty of v_sales). "
                   "When a raw sale-line table (e.g. chi_tiet_don) stores historical cost per sale unit (e.g. GiaVonLucBan), query that raw line table directly joined ONLY to valid order IDs (e.g. v_orders USING (order_id) or the header table with NOT _huy AND NOT _tra) and compute SUM(line_amount) - SUM(sale_qty * GiaVonLucBan) — NEVER join v_sales to chi_tiet_don on order_id alone (which duplicates multi-line orders) and NEVER multiply v_sales.qty by GiaVonLucBan. "
                   "Do NOT subtract operating expenses (chi phí) when computing gross profit.")
    elif NET_PROFIT.search(t) or re.search(r"(?:^|_)loi_nhuan(?:_|$)", t):
        out.append("NET PROFIT (lãi ròng / lời thật, rulebook): gross profit (revenue minus sale-line COGS) minus SUM(expenses) dated in the period. "
                   "Compute sales gross profit and SUM(expenses) in SEPARATE scalar subqueries or CTEs — NEVER LEFT JOIN expenses onto daily sales (zero-sale days still have expenses).")
    if TRIPS.search(t):
        out.append("DELIVERY TRIPS (rulebook): each trip (đợt, 'Lượt giao') of each order counts once: COUNT(DISTINCT (order id, trip number)) over the delivery log rows dated in the period.")
    if ORDER_PAY.search(t):
        out.append("ORDER PAYABLE GRAIN (rulebook): v_orders.revenue is the sum of line amounts BEFORE order-level discounts (Bớt, Chiết khấu) and trade-ins (Thu máy cũ). "
                   "In multi-line sales tables (e.g. sobanhang_so_ban_hang), order-level columns like \"Khách trả\", \"Bớt\", and \"Thu máy cũ\" repeat on EVERY item line of the same order/\"STT\": "
                   "ALWAYS query the raw sales table where NOT _don_huy AND NOT _don_tra (filtering order date in the window / <= today) and deduplicate to 1 row per order (GROUP BY \"STT\" / order_id using MAX(col)) BEFORE summing — NEVER SUM(\"Thu máy cũ\") or SUM(\"Khách trả\") across raw item lines! "
                   "When a separate trade-in table exists (thumaycu), ALWAYS join ONLY \"v_orders\" (1 row per valid order: JOIN \"v_orders\" o ON CAST(TRY_CAST(t.\"Trừ vào (STT sổ bán)\" AS BIGINT) AS VARCHAR) = o.order_id) — NEVER join thumaycu to the multi-line raw sales table \"sobanhang_all\" (which multiplies trade-ins by the number of items in the order).")
    if ADJUST_FEE_CUE.search(t):
        out.append("ORDER ADJUSTMENTS & SHIPPING FEES (rulebook): voucher discounts, point redemptions ('Dùng ... điểm') and shipping fees ('Phí ship', 'Phí giao hàng') ONLY count on VALID orders (not cancelled, not returned) by the invoice/order date, and their total is reported as a POSITIVE number (e.g. ROUND(SUM(ABS(amount)))). "
                   "In v_sales_all they have line_kind = 'adjust', so prefer querying v_sales_all WHERE is_valid AND line_kind = 'adjust' (or if querying a raw sales table directly, ALWAYS filter NOT _don_huy AND NOT _don_tra).")
    if DUE_DATE_LOG.search(t):
        out.append("GRAIN: Credit due-date / companion log (Sổ hạn nợ / sohanno): companion tables that only store (Mã đơn hàng, Ngày phải trả) do NOT have order_date or cancelled status and contain future orders beyond today! "
                   "You MUST JOIN v_orders (or the sales table) ON Mã đơn hàng = order_id and filter order_date <= today AND NOT is_cancelled (and NOT is_returned). "
                   "Never filter Ngày phải trả <= today unless asked if the due date itself has passed; 'Tới hôm nay ... có mấy đơn ghi ngày phải trả...' filters order_date <= today!")
    if PHONE_LINE.search(t):
        out.append("PRODUCT LINE ('dòng máy', rulebook): 'dòng máy' means the phone model line before storage capacity (e.g. REGEXP_REPLACE(product_name, '\\s+\\d+\\s*(?:GB|TB).*$', '', 'i')), excluding accessories ('phụ kiện').")
    elif meta and (re.search(r"(?:^|_)(?:may|dien_thoai|thiet_bi|model|dong)(?:_|$)", t) or re.search(r"\b[A-Za-z]+\s+\d{1,3}\b", question)):
        has_dev_acc = any(
            any("phu_kien" in ckey(str(v)) for v in (c[3] if isinstance(c[3], list) else []))
            for tab in meta.get("tables", []) for c in tab.get("columns", [])
        )
        if has_dev_acc:
            out.append("DEVICE vs ACCESSORY & EXACT MODEL FILTER: this shop separates main devices from accessories ('Phụ kiện'); when counting/ranking a model family (e.g. 'iPhone 13'), exclude accessory rows and do not mix sibling tiers (Pro, Max, Plus, Mini, Ultra) when a base model is asked.")
    has_tho_table = bool(meta and any("tho" in ckey(tab.get("name", "")) for tab in meta.get("tables", [])))
    if WORKER_JOIN.search(t) or (has_tho_table and re.search(r"(?:^|_)(?:ten|nguoi|ai|doanh_thu_theo|hoa_hong|hue_hong|sua|lam)(?:_|$)", t)):
        out.append("WORKER NAME JOIN & COMMISSION (rulebook): when the repair/transaction log stores short nicknames ('Đạt', 'A.Đạt', 'a Phúc') alongside a staff lookup table (DanhSachTho), "
                   "join the lookup table matching lower(regexp_extract(trim(log_col), '[^.\\s]+$')) = lower(regexp_extract(trim(full_name), '[^.\\s]+$')) and always output the full name from the lookup table. "
                   "For 'Bảng hoa hồng thợ' or commission ranking (TYPE: table), return EXACTLY 2 columns: (full_name, ROUND(SUM(amount * rate))) ordered by commission DESC — do NOT include total revenue as a 3rd column unless explicitly requested.")
    if EXCLUSION_CUE.search(t):
        out.append("NULL-SAFE EXCLUSION: in SQL, NULL != 'x' and NULL NOT LIKE '%x%' drop rows whose column is NULL. Wrap nullable tag/note columns with COALESCE(col, '') (e.g. replace(strip_accents(lower(COALESCE(col, ''))), 'đ', 'd') NOT LIKE '%...%').")
    if INSTALLMENT_CUE.search(t) or (meta and "qua_han" in t and any(re.search(r"(?:^|_)(?:so_ky|han_gop|tra_gop|gop_thang)(?:_|$)", ckey(c[0])) for tab in meta.get("tables", []) for c in tab.get("columns", []))):
        out.append("GRAIN: INSTALLMENT CONTRACTS & SCHEDULES (e.g. sono_tra_gop): in single-sheet installment ledgers mixing contracts and payments, \"Ngày\" is the contract date (copied onto continuation rows), while \"Ngày góp\" is the payment date (which may fall after as_of). Contract fields (\"Giá\", \"Trả trước\", \"Số kỳ\", \"Góp/tháng\", \"Hạn góp (ngày)\") appear only on the contract header row (where \"Giá\" IS NOT NULL), whereas \"Đã góp\" and \"Ngày góp\" appear on both the header and continuation rows (where \"Giá\" is NULL). "
                   "ALWAYS aggregate per contract GROUP BY \"STT\" (and join v_orders on CAST(TRY_CAST(\"STT\" AS BIGINT) AS VARCHAR) = order_id filtering contract_date <= as_of): "
                   "contract_date = MIN(TRY_CAST(\"Ngày\" AS DATE)), price = MAX(\"Giá\"), upfront = COALESCE(MAX(\"Trả trước\"), 0), periods = CAST(MAX(\"Số kỳ\") AS INT), monthly = MAX(\"Góp/tháng\"), due_day = CAST(MAX(\"Hạn góp (ngày)\") AS INT), "
                   "and paid_to_date = COALESCE(SUM(\"Đã góp\") FILTER (WHERE TRY_CAST(COALESCE(\"Ngày góp\", \"Ngày\") AS DATE) <= as_of), 0) — NEVER write row-level SUM(\"Giá\" - \"Trả trước\" - \"Đã góp\") because \"Giá\" is NULL on continuation rows! "
                   "Total remaining contract debt (including future not-yet-due periods, 'tính cả kỳ chưa tới hạn' / 'kể cả kỳ chưa tới hạn') = GREATEST((price - upfront) - paid_to_date, 0). "
                   "For overdue schedules, generate period n in 1..periods using CROSS JOIN generate_series(1, CAST(periods AS BIGINT)) AS _gs(n) (ALWAYS specify BOTH table and column alias AS _gs(n) so _gs.n is BIGINT, never STRUCT) with due_date = CAST(date_trunc('month', contract_date) + _gs.n * INTERVAL '1 month' + (due_day - 1) * INTERVAL '1 day' AS DATE): "
                   "period _gs.n is unpaid if _gs.n * monthly > paid_to_date (remaining on period = GREATEST(0, LEAST(monthly, _gs.n * monthly - paid_to_date))), and overdue as of as_of when due_date < as_of AND unpaid.")
    if SUBJECTIVE_CUE.search(t):
        out.append("UNANSWERABLE SUBJECTIVE TRAIT (rulebook §7): adjectives like 'uy tín', 'đáng tin cậy' (reputable/trustworthy supplier), 'nhiệt tình', 'thân thiện', 'vui vẻ', 'trung thực', 'ngon nhất', 'chất lượng tốt nhất' are subjective qualities NOT defined in the rulebook (do NOT confuse 'nhà cung cấp uy tín / đáng tin cậy' with 'nhà cung cấp chính', and do NOT confuse 'thợ nhiệt tình nhất' with 'thợ làm nhiều nhất / chăm chỉ nhất'). Unless a table explicitly has a rating/review column recording that exact trait, output TYPE: unanswerable and SELECT 1.")
    if meta and any(REPAIR_TEXT_COL.search(ckey(c[0])) for tab in meta.get("tables", []) for c in tab.get("columns", [])):
        if not ORDER_PAY.search(t) and re.search(r"(?:^|_)(?:bao_nhieu|may|so|ty_le|ti_le|doanh_thu|tong|xe|dong_xe|bien_so|ca|sua|thay|lam|va|dien|lap|hop_so|luot|lan|khach_quen|quay_lai|bao_hanh|nhieu_nhat|cao_nhat|it_nhat|top)(?:_|$)", t):
            out.append("FREE-TEXT / VEHICLE / WORK MATCHING: DuckDB strip_accents('đ') keeps 'đ', so always normalize text with replace(strip_accents(lower(col)), 'đ', 'd') before keyword matching "
                       "(e.g. 'làm điện'/'sửa điện' -> LIKE '%dien%', 'thay dầu láp'/'nhớt hộp số' -> LIKE '%lap%' OR LIKE '%hop so%', 'vá xe' -> word-bounded regexp_matches(norm_work, '(^|[^a-z])va([^a-z]|$)')). "
                       "When counting service jobs or paid visits, exclude free warranty visits (Tiền = 0 where Ghi chú matches '%bảo hành%', i.e. require Tiền > 0 or COALESCE(Ghi chú, '') NOT ILIKE '%bảo hành%'). "
                       "For distinct vehicles (chiếc xe, xe khác nhau) or repeat visits (khách quen, quay lại >= N lần), extract and normalize license plates via NULLIF(upper(regexp_replace(regexp_extract(\"Xe\", '[0-9]{2}\\s*[A-Za-z][0-9]?\\s*[-.]?\\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')), '') and filter plate IS NOT NULL. "
                       "For vehicle model grouping (dòng xe), strip the plate (trim(regexp_replace(\"Xe\", '[0-9]{2}\\s*[A-Za-z].*$', ''))) and map shorthands before GROUP BY: 'ab'/'airblade'/'air blade'->'Air Blade', 'alpha'/'wave'/'wave alpha'/'wave α'->'Wave Alpha', 'rsx'/'wave rsx'->'Wave RSX', 'sh mode'/'shmode'->'SH Mode', 'ex'/'exciter'->'Exciter', 'sirius'/'sirius fi'->'Sirius', 'winner'/'winner x'->'Winner X', 'vision'->'Vision', 'lead'->'Lead', 'sh'->'SH', 'vario'->'Vario', 'future'->'Future', 'grande'->'Grande', 'janus'->'Janus'.")
    return out


def data_span(meta):
    best = (0, None, None)
    for t in meta["tables"]:
        ds = [v for col, typ, d, v in t["columns"] if d is None and typ.startswith(("DATE", "TIMESTAMP")) and v[0] != "None"
              and re.search(r"ngay|date|thoi_gian|time", ckey(col)) and not re.search(r"(^|_)(han|han_dung|het_han|hsd|nsx|sinh|san_xuat|expir\w*)(_|$)", ckey(col))]
        if ds and t["name"] != "calendar" and t["rows"] > best[0]:
            best = (t["rows"], min(v[0][:10] for v in ds), max(v[1][:10] for v in ds))
    return best[1:]


def outside(periods, span):
    w = [m for p in periods for m in re.findall(r"\[(\d{4}-\d\d-\d\d), (\d{4}-\d\d-\d\d)\)", p)[:1]]
    lo, hi = span
    return bool(w and lo) and all(e <= lo or s > hi for s, e in w)


DEBT_WORDS = re.compile(r"(?:^|_)(?:no|nowj|cong_no|mua_chiu|ghi_no|thieu_tien|con_thieu|chua_tra_het)(?:_|$)")


def question_hints(question, as_of, db, meta):
    return period_hints(question, as_of, db) + grain_hints(question, meta) + lot_hint(question, meta)
