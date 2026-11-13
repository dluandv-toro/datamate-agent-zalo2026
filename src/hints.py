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
ORDER_PAY = re.compile(r"(?:^|_)(?:khach_phai_tra|khach_tra(?!_(?:hang|lai|ve|sp|do|thuoc))|tien_bot|duoc_bot|thu_may_cu|tro_gia)(?:_|$)")
PHONE_LINE = re.compile(r"(?:^|_)dong_(?:may|dien_thoai|dt)(?:_|$)")
WORKER_JOIN = re.compile(r"(?:^|_)(?:hoa_hong|tho)(?:_|$)")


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
                   "Do NOT subtract operating expenses (chi phí) when computing gross profit.")
    elif NET_PROFIT.search(t) or re.search(r"(?:^|_)loi_nhuan(?:_|$)", t):
        out.append("NET PROFIT (lãi ròng / lời thật, rulebook): gross profit (revenue minus sale-line COGS) minus SUM(expenses) dated in the period. "
                   "Compute sales gross profit and SUM(expenses) in SEPARATE scalar subqueries or CTEs — NEVER LEFT JOIN expenses onto daily sales (zero-sale days still have expenses).")
    if TRIPS.search(t):
        out.append("DELIVERY TRIPS (rulebook): each trip (đợt, 'Lượt giao') of each order counts once: COUNT(DISTINCT (order id, trip number)) over the delivery log rows dated in the period.")
    if ORDER_PAY.search(t):
        out.append("ORDER PAYABLE GRAIN (rulebook): columns/tables like 'Khách trả' / 'Khách phải trả' / 'Bớt' / 'Thu máy cũ' are order-level amounts on valid sales orders (not debt tables). "
                   "Always filter via JOIN v_orders USING (order_id) (or order_date <= today and valid status), and deduplicate per order before summing — never join an order-level table directly to multi-line sales rows without GROUP BY order_id.")
    if PHONE_LINE.search(t):
        out.append("PRODUCT LINE ('dòng máy', rulebook): 'dòng máy' means the phone model line before storage capacity (e.g. REGEXP_REPLACE(product_name, '\\s+\\d+\\s*(?:GB|TB).*$', '', 'i')), excluding accessories ('phụ kiện').")
    elif meta and re.search(r"(?:^|_)(?:may|dien_thoai|thiet_bi|model|dong)(?:_|$)", t):
        has_dev_acc = any(
            any("phu_kien" in ckey(str(v)) for v in (c[3] if isinstance(c[3], list) else []))
            for tab in meta.get("tables", []) for c in tab.get("columns", [])
        )
        if has_dev_acc:
            out.append("DEVICE vs ACCESSORY FILTER: this shop separates main devices from accessories ('Phụ kiện'); when matching a model family, also check product group/category or exclude accessory rows so accessories named after that model are not mixed in.")
    if WORKER_JOIN.search(t):
        out.append("WORKER NAME JOIN (rulebook): repair logs may store short/given worker names ('An', 'a An', 'A.An') while the staff list stores full names ('Đàm Lan An'). "
                   "Match on the last word of both names (lower(regexp_extract(staff_col, '[^.\\s]+$')) = lower(regexp_extract(full_name_col, '\\S+$'))).")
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


DEBT_WORDS = re.compile(r"(?:^|_)(?:no|nowj|cong_no|mua_chiu|ghi_no)(?:_|$)")


def question_hints(question, as_of, db, meta):
    return period_hints(question, as_of, db) + grain_hints(question, meta) + lot_hint(question, meta)
