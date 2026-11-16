"""Executing one sample: parse its TYPE line and SQL, run the query read-only with a timeout, turn the result into a typed
answer, and reject results the rulebook makes implausible (the error goes back to the model in a repair turn)."""
import math
import re
import threading
from datetime import date, datetime
from decimal import Decimal, ROUND_HALF_UP

from .hints import DEBT_WORDS, GROSS_PROFIT, NET_PROFIT, PERCENT_CUE
from .utils import norm

DEBT_CALL = re.compile(r"debt_(at|new|repaid)\s*\(")
TYPES = ("number", "percent", "string", "date", "boolean", "list", "table", "unanswerable")


def parse(text):
    if "<think>" in text:
        if "</think>" not in text:
            return None, None
        text = text.split("</think>")[-1]
    t = re.search(r"TYPE:\s*([a-z]+)", text)
    s = re.findall(r"```(?:sql)?\s*(.*?)```", text, re.S)
    return (t.group(1) if t else None), (s[-1].strip() if s else None)


def cell(v):
    if isinstance(v, (list, tuple)):
        return [cell(x) for x in v]
    if isinstance(v, dict):
        return {str(k): cell(x) for k, x in v.items()}
    if isinstance(v, Decimal):
        v = float(v)
    if isinstance(v, float):
        if not math.isfinite(v):
            raise ValueError("non-finite number")
        return int(v) if v.is_integer() else round(v, 4)
    if isinstance(v, (datetime, date)):
        return v.isoformat()[:10]
    return v


def run_sql(db, sql, timeout=20):
    done = threading.Event()
    timed_out = False

    def _watchdog():
        nonlocal timed_out
        if not done.wait(timeout):
            timed_out = True
            while not done.is_set():
                try:
                    db.interrupt()
                except Exception:
                    pass
                if done.wait(0.1):
                    break

    watcher = threading.Thread(target=_watchdog, daemon=True)
    watcher.start()
    try:
        cur = db.execute(sql)
        names = [c[0] for c in cur.description]
        rows = cur.fetchmany(2001)
        if timed_out:
            raise TimeoutError(f"SQL query timed out after {timeout}s")
    finally:
        done.set()
        watcher.join(timeout=0.5)
    if len(rows) > 2000:
        raise ValueError("result too large")
    return names, [[cell(v) for v in r] for r in rows]


def to_answer(kind, names, rows):
    if kind == "table":
        if not rows:
            raise ValueError("table is empty (check filters/JOIN keys)")
        if any(c is None for r in rows for c in r):
            raise ValueError("a table cell is NULL (check filters/JOIN keys)")
        return {"columns": names, "rows": rows}
    if kind == "list":
        if len(names) == 1:
            out = [r[0] for r in rows]
        elif len(rows) == 1:
            out = rows[0]
        else:
            raise ValueError(f"list needs one column, got {names}")
        if any(x is None for x in out):
            raise ValueError("a list item is NULL (check filters/values)")
        if any(isinstance(x, (bool, list, dict)) for x in out):
            raise ValueError("every list item must be one name or number (one row per item, one column)")
        return out
    if len(rows) != 1 or len(names) != 1:
        raise ValueError(f"expected one cell, got {len(rows)} rows x {names}")
    v = rows[0][0]
    if v is None:
        raise ValueError("result is NULL (check filters/values)")
    if kind in ("number", "percent"):
        if isinstance(v, bool) or not isinstance(v, (int, float)):
            raise ValueError("expected a number")
        v = float(Decimal(str(v)).quantize(Decimal("1" if kind == "number" and abs(v) >= 1000 else ".01"), rounding=ROUND_HALF_UP))
        return int(v) if v.is_integer() else v
    if kind == "boolean":
        if not isinstance(v, bool):
            raise ValueError("expected boolean")
        return v
    v = str(v)
    if kind == "date" and not re.fullmatch(r"\d{4}-\d{2}(-\d{2})?", v):
        raise ValueError("date must be YYYY-MM-DD or YYYY-MM")
    return v


CHANGE = re.compile(r"(?:^|_)(?:tang|giam(?!_(?:dau|gia|can|beo|mo|sot))|thay_doi|hon_hay_kem|cao_hay_thap|len_xuong|tang_truong|chenh_lech)(?:_|$)")


def has_debt_layer(db):
    try:
        return bool(db.execute("SELECT count(*) FROM duckdb_functions() WHERE function_name = 'debt_at'").fetchone()[0])
    except Exception:
        return False


_CLAUSE_KW = {
    "where", "on", "using", "cross", "inner", "left", "right", "full", "natural",
    "join", "group", "order", "having", "qualify", "limit", "offset", "union",
    "intersect", "except", "window", "values", "set", "from", "select",
}


def _fix_table_series_aliases(sql):
    """Rewrite `JOIN|FROM|, [LATERAL] generate_series|range(...) [AS] n` -> `... AS n(n)` so `n` is BIGINT, not STRUCT."""
    pat = re.compile(r"(?i)(\b(?:join|from)\s+(?:lateral\s+)?|,\s*(?:lateral\s+)?)(generate_series|range)\s*\(")
    out, i = [], 0
    while True:
        m = pat.search(sql, i)
        if not m:
            out.append(sql[i:])
            break
        depth, j, in_sq, in_dq = 1, m.end(), False, False
        while j < len(sql) and depth > 0:
            ch = sql[j]
            if in_sq:
                if ch == "'":
                    in_sq = False
            elif in_dq:
                if ch == '"':
                    in_dq = False
            elif ch == "'":
                in_sq = True
            elif ch == '"':
                in_dq = True
            elif ch == "(":
                depth += 1
            elif ch == ")":
                depth -= 1
            j += 1
        if depth != 0:
            out.append(sql[i:m.end()])
            i = m.end()
            continue
        am = re.match(r"(?is)^(\s+(?:(as)\s+)?([a-zA-Z_]\w*))\b(?!\s*\()", sql[j:])
        if am and (am.group(2) or am.group(3).lower() not in _CLAUSE_KW):
            alias = am.group(3)
            out.append(sql[i:j])
            out.append(f" AS {alias}({alias})")
            i = j + len(am.group(1))
        else:
            out.append(sql[i:j])
            i = j
    return "".join(out)


def execute(db, text, question=""):
    kind, sql = parse(text)
    if kind not in TYPES:
        raise ValueError("missing or invalid TYPE line")
    if kind == "unanswerable":
        return {"type": kind}
    if not sql or not re.match(r"(?is)\s*(with|select|from)\b", sql) or re.search(r"(?i)\b(insert|update|delete|create|drop|alter|copy|attach|detach|install|load|pragma|export|import|read_csv|read_parquet|read_json|read_blob|parquet_scan|scan_csv|glob)\b", sql):
        raise ValueError("need one read-only SELECT query in ```sql``` (no write or file-reading operations)")
    sql = re.sub(r'"(%[^"]*)"', r"'\1'", sql)
    sql = _fix_table_series_aliases(sql)
    qn = norm(question) if question else ""
    if kind == "percent" and question.strip() and not (PERCENT_CUE.search(question) or PERCENT_CUE.search(qn)):
        raise ValueError("this question does not ask for a percentage (TYPE: percent); use TYPE: number for counts, quantities or money")
    if kind == "percent" and CHANGE.search(qn) and "-" not in re.sub(r"'[^']*'", "", sql):
        raise ValueError("a change in % is ROUND(100.0 * (new - old) / old, 2), negative when it fell; this query has no subtraction")
    is_gross = bool(GROSS_PROFIT.search(qn) and not NET_PROFIT.search(qn))
    if is_gross and re.search(r"(?i)(?:chi_?phi|expense|so_?chi)", re.sub(r"'[^']*'", "", sql)):
        raise ValueError("gross profit (lãi gộp) is sales revenue minus product cost of goods sold only; do NOT subtract operating expenses (chi phí)")
    if DEBT_WORDS.search(qn) and not DEBT_CALL.search(sql) and has_debt_layer(db):
        raise ValueError("this shop has the debt layer: answer a debt question with its macros, debt_at(DATE 'X') for what is owed at the end of a day, "
                         "debt_new(DATE 'A', DATE 'B') for new debt and debt_repaid(DATE 'A', DATE 'B') for repayments in a period (see DEBTS), not from the raw tables")
    names, rows = run_sql(db, sql.rstrip(";"))
    ans = to_answer(kind, names, rows)
    if kind == "list" and len(ans) == 1 and isinstance(ans[0], str) and question.strip() and not re.search(r"(?i)\b(liệt kê|những|các|top|danh sách)\b", question):
        kind, ans = "string", ans[0]
    if kind == "string" and (m := re.fullmatch(r"(?i)\s*th[aá]ng\s*(\d{1,2})\s*[/-]\s*(\d{4})\s*", ans)) and 1 <= int(m[1]) <= 12:
        ans = f"{m[2]}-{int(m[1]):02d}"
    if kind == "string" and re.fullmatch(r"\d{4}-\d{2}(-\d{2})?", ans):
        kind = "date"
    if kind == "number" and isinstance(ans, (int, float)) and ans < 0 and is_gross:
        raise ValueError(f"gross profit {ans} < 0 is implausible: cost on sale line is for ONE SALE UNIT, so multiply it "
                         "by the quantity in that sale unit, not by base-unit quantity, and do not subtract purchases or expenses")
    if kind == "percent" and isinstance(ans, (int, float)) and abs(ans) > 1000:
        raise ValueError(f"{ans}% is implausible: the base of the ratio is (almost) empty. If the period it compares with lies outside the shop's data dates, "
                         "the question is unanswerable (TYPE: unanswerable); otherwise check its filters")
    return {"type": kind, "answer": ans}
