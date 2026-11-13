"""Rebuild auditable public-test references from the released source data.

These are independently calculated references, not official hidden labels.
Run from the repository root: python groundtruth/tools/build_reference.py --help
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import sqlite3
import sys
import unicodedata
from datetime import date, datetime, timedelta
from decimal import Decimal, ROUND_HALF_UP
from functools import lru_cache
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from src.ingest import to_dates, to_number
from src.utils import norm


def rulebook_metadata(data):
    path = data / "rulebook.md"
    content = path.read_bytes()
    if "bộ public test" not in content.decode("utf-8-sig").lower():
        raise ValueError(f"Expected the public-test rulebook, not the train rulebook: {path}")
    return {"path": str(path), "sha256": hashlib.sha256(content).hexdigest()}


def fold(x):
    return " ".join(unicodedata.normalize("NFC", str(x)).lower().split())


def name_key(x):
    s = re.sub(r"\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$", "", str(x)).strip()
    k = norm(s)
    return None if k in ("", "khach_le", "kl", "le", "vang_lai", "khach_vang_lai") else k


def text(s):
    return s.astype("string").str.strip().replace("", pd.NA)


def numbers(s, quantity=False):
    t = text(s)
    n = to_number(t)
    if quantity:
        n = n.fillna(pd.to_numeric(t.str.extract(r"^([+-]?\d+(?:[.,]\d+)?)\s*[^\d\s.,=:/-][^=:/]*$")[0].str.replace(",", "."), errors="coerce"))
    bad = t.notna() & n.isna()
    if bad.any():
        raise ValueError(f"Unparsed numeric values in {s.name}: {t[bad].unique()[:12]}")
    return n


def dates(s, year=None):
    result = to_dates(text(s), year)
    native = s.map(lambda x: isinstance(x, (datetime, date, pd.Timestamp)))
    result.loc[native] = pd.to_datetime(s[native])
    bad = text(s).notna() & result.isna()
    if bad.any():
        raise ValueError(f"Unparsed dates in {s.name}: {s[bad].unique()[:12]}")
    return result.dt.strftime("%Y-%m-%d")


def read(path, sheet=0, header=0):
    if path.suffix == ".csv":
        df=pd.read_csv(path, dtype=object, keep_default_na=False).replace("", None)
    else:
        df=pd.read_excel(path, sheet_name=sheet, header=header, dtype=object).dropna(how="all")
    return df.map(lambda x:x.strip() if isinstance(x,str) else x)


def clean_rows(df, id_col=None):
    # Remove repeated headers and daily total/footer rows before inheriting cells.
    repeats = sum(text(df[c]).eq(str(c)).fillna(False).astype(int) for c in df.columns)
    df = df.loc[repeats < 2].copy()
    label = df.apply(lambda c:text(c).str.match(r"(?i)^(ghi chú|ghi chu|tổng|tong cong|cộng|total)").fillna(False)).any(axis=1)
    note = label & ((df.notna().sum(axis=1)<=3) | (text(df[id_col]).isna() if id_col else False))
    df = df.loc[~note].copy()
    if id_col:
        v = text(df[id_col])
        df = df.loc[~v.str.match(r"(?i)^(tổng|cộng|ghi chú|total)").fillna(False)].copy()
        df[id_col] = text(df[id_col]).ffill()
        df = df[df[id_col].notna()].copy()
        df = df.drop_duplicates()
    return df.reset_index(drop=True)


def inherit(df, oid, cols):
    for c in cols:
        df[c] = text(df[c]).fillna(df.groupby(oid, sort=False)[c].transform("first"))
    return df


def status(s):
    k = s.fillna("").map(norm)
    cancelled = k.str.contains(r"(?:^|_)(?:huy|cancel\w*|khong_giao_duoc)(?:_|$)", regex=True)
    returned = k.str.contains(r"tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(?:^|_)khach_(?:mang_)?tra(?:_|$)|hang_tra", regex=True)
    return cancelled.astype(int), returned.astype(int)


def flags(sales):
    for c in ["cancel", "returned"]:
        sales[c] = sales.groupby("oid")[c].transform("max").astype(int)
    sales["valid"] = ((sales.cancel == 0) & (sales.returned == 0)).astype(int)
    return sales


def make_orders(s):
    o = s.groupby("oid", sort=False).first().reset_index()
    o["amount"] = o.oid.map(s.groupby("oid").amount.sum())
    return o.drop(columns=[c for c in ["pid", "product", "qty", "unit", "category", "price", "cost"] if c in o])


def put(db, table, df):
    df.to_sql(table, db, if_exists="replace", index=False)
    for c in ["oid", "pid", "day", "customer_id", "lot"]:
        if c in df:
            db.execute(f'CREATE INDEX IF NOT EXISTS "idx_{table}_{c}" ON "{table}" ("{c}")')


def restaurant(b, data, db):
    p = data / b
    if b == "dev_007":
        raw = read(p / "chi_tiet_hoa_don.csv")
        mapping = {"Mã bill":"oid", "Mã vạch":"pid", "Mặt hàng":"product", "Phân loại":"category", "Thành tiền":"amount", "Số lượng lẻ":"qty", "Sluong":"sale_qty", "Giờ bán":"timestamp", "Ngày giao dịch":"day", "Tiến độ":"status", "Mã khách mua":"customer_id", "Họ tên khách":"customer", "Nhóm khách hàng":"customer_group", "Nguồn":"channel", "Nhân viên bán":"employee", "Còn nợ":"remaining", "Tổng tiền hàng":"source_amount"}
        cat = read(p / "danh_muc_hang.csv").rename(columns={"Mã SKU":"pid", "Hàng bán":"product", "Nhóm":"category", "ĐVT":"unit", "Giá vốn":"cost", "Tồn cuối":"stock"})
        imp = read(p / "chi_tiet_nhap_hang.csv").rename(columns={"Mã phiếu nhập":"iid", "Ngày nhập":"day", "Thành tiền":"amount", "Trạng thái phiếu":"status", "Tổng tiền phiếu":"source_total"})
    else:
        raw = pd.concat([read(p / f"ChiTietHoaDon_{i}.xlsx") for i in (1,2)], ignore_index=True)
        mapping = {"Bill":"oid", "Ma hang":"pid", "Tên hàng":"product", "Nhóm hàng":"category", "Thành tiền":"amount", "SL lẻ":"qty", "SLg":"sale_qty", "Giờ bán":"timestamp", "Ngày xuất":"day", "TT đơn":"status", "Mã người mua":"customer_id", "Khách":"customer", "Nhóm khách hàng":"customer_group", "Kênh bán":"channel", "Nhân viên bán":"employee", "Note":"note", "Tong tien":"total", "Thanh toán bằng":"payment", "Tổng tiền hàng":"source_amount"}
        cat = read(p / "DanhMucHang.xlsx").rename(columns={"Mã sản phẩm bán":"pid", "Hàng":"product", "Loại hàng":"category", "DVT":"unit", "Giá vốn":"cost", "Tồn thực":"stock"})
        imp = read(p / "ChiTietNhapHang.xlsx").rename(columns={"Mã phiếu nhập":"iid", "Ngày nhập":"day", "Thành tiền":"amount", "Trạng thái phiếu":"status", "Tổng tiền phiếu":"source_total"})
    raw = raw[raw[next(k for k,v in mapping.items() if v=="pid")].notna()].copy()
    raw = clean_rows(raw, next(k for k,v in mapping.items() if v=="oid")).rename(columns=mapping)
    raw = inherit(raw, "oid", [c for c in ["day", "timestamp", "customer_id", "customer", "customer_group", "channel", "employee", "status", "payment", "note"] if c in raw])
    s = raw[list(mapping.values())].copy()
    for c in ["amount", "qty", "sale_qty", "source_amount"] + (["remaining"] if b=="dev_007" else ["total"]): s[c] = numbers(s[c], c=="sale_qty").fillna(0)
    s["day"] = dates(s.day)
    s["hour"] = pd.to_datetime(raw.timestamp).dt.hour
    s["cancel"],s["returned"] = status(s.status)
    s = flags(s)
    cat["stock"] = numbers(cat.stock)
    cat["cost"] = numbers(cat.cost)
    for c in ["product", "category", "unit"]: s[c] = s.pid.map(cat.set_index("pid")[c])
    assert s["product"].notna().all()
    s["customer_id"] = text(s.customer_id)
    # A real name spelling from the source, with ID used for grouping/ties.
    names = raw[raw.customer_id.notna()].groupby("customer_id").customer.agg(lambda v: min(v.dropna(), key=len))
    s["customer"] = s.customer_id.map(names)
    if b == "dev_008":
        # Notes describe final balances. They are not historical payment dates.
        s["remaining"] = [parse_debt_note(note,total) for note,total in zip(s.note.fillna(""),s.total)]
    o = make_orders(s)
    imp = clean_rows(imp, "iid")
    imp["day"] = dates(imp.day)
    imp["amount"] = numbers(imp.amount)
    imp["source_total"] = numbers(imp.source_total)
    imp["cancel"], _ = status(imp.status)
    put(db, "sales", s); put(db, "orders", o); put(db,"products",cat[["pid","product","category","unit","stock","cost"]]);put(db,"imports",imp[["iid","day","amount","cancel","source_total"]])
    return {"raw_lines":len(raw), "orders":len(o), "valid_orders":int(o.valid.sum()), "source_order_totals_match": bool((o.amount==o.source_amount).all())}


def parse_debt_note(s, total):
    if not s: return 0
    if re.search(r"đã trả đủ|đã thanh toán hết|không còn nợ|trả hết|ck đủ", s, re.I): return 0
    money=r"([+-]?\d+(?:[., ]\d+)*(?:\s*(?:tr\d*|k|nghìn))?)"
    for prefix in [r"còn thiếu",r"thiếu lại",r"nợ",r"ghi sổ"]:
        m=re.search(prefix+r"\s*"+money,s,re.I)
        if m:return float(numbers(pd.Series([m[1].strip().replace('nghìn','k')])).iloc[0])
    if "nợ cả đơn" in s:return total
    m=re.search(r"đưa trước\s*"+money,s,re.I)
    if m:return total-float(numbers(pd.Series([m[1].strip().replace('nghìn','k')])).iloc[0])
    raise ValueError(f"Unparsed debt note: {s!r}")


def csv_orders(b, data, db):
    p=data/b
    if b=="dev_009":
        raw=clean_rows(read(p/"danh_sach_hoa_don.csv"),"Mã hóa đơn")
        o=raw.rename(columns={"Mã hóa đơn":"oid","Ngày tháng":"day","Trạng thái đơn":"status","Giá trị hàng":"amount","TongTien":"total","Nợ":"remaining","Đối tác":"customer"})
        o["customer_id"]=o.customer.map(name_key)
        for c in ["amount","total","remaining"]:o[c]=numbers(o[c]).fillna(0)
        o["day"]=dates(o.day);o["cancel"],o["returned"]=status(o.status);o=flags(o)
        put(db,"orders",o)
        return {"orders":len(o)}
    o=clean_rows(read(p/"don_hang.csv"),"Số CT").rename(columns={"Số CT":"oid","Date":"day","Xử lý":"status","Thành tiền":"total","Con no":"remaining","Mã thẻ":"customer_id","Phương thức TT":"payment","Kênh đặt":"channel"})
    o["day"]=dates(o.day);o["cancel"],o["returned"]=status(o.status);o=flags(o)
    for c in ["total","remaining"]:o[c]=numbers(o[c])
    customers=read(p/"khach_hang.csv").rename(columns={"Mã khách":"customer_id","Khách lẻ/sỉ":"customer","Loại khách":"customer_group"})
    cat=read(p/"san_pham.csv").rename(columns={"Mã vạch":"pid","ten_hang":"product","Nhóm hàng":"category","Đơn vị tính":"unit"})
    o=o.merge(customers[["customer_id","customer","customer_group"]],on="customer_id",how="left",validate="many_to_one")
    r=clean_rows(read(p/"chi_tiet_don.csv"),"Mã bill").rename(columns={"Mã bill":"oid","Mã H.hóa":"pid","Cộng":"amount","SL quy đổi":"qty"})
    for c in ["amount","qty"]:r[c]=numbers(r[c])
    s=r[["oid","pid","amount","qty"]].merge(o.drop(columns=["remaining"]),on="oid",validate="many_to_one").merge(cat[["pid","product","category","unit"]],on="pid",validate="many_to_one")
    o["amount"]=o.oid.map(s.groupby("oid").amount.sum())
    pay=clean_rows(read(p/"thanh_toan.csv"),"Mã TT").rename(columns={"Mã đơn":"oid","Ngay thu":"day","So tien":"amount"})
    pay["day"]=dates(pay.day);pay["amount"]=numbers(pay.amount)
    put(db,"orders",o);put(db,"sales",s);put(db,"payments",pay[["oid","day","amount"]]);put(db,"products",cat[["pid","product","category","unit"]])
    return {"orders":len(o),"lines":len(s)}


def phone(b, data, db):
    p=data/b;book=pd.ExcelFile(p/"SoBanHang.xlsx")
    alias=read(p/"SoBanHang.xlsx","Ghi tắt");lookup={norm(r.iloc[0]):(r.iloc[1],r.iloc[2]) for _,r in alias.iterrows()}
    for _,r in alias.iterrows():lookup[norm(r.iloc[1])]=(r.iloc[1],r.iloc[2])
    parts=[]
    for sheet in book.sheet_names:
        if sheet=="Ghi tắt":continue
        raw=clean_rows(read(p/"SoBanHang.xlsx",sheet,0 if b=="dev_011" else 1),"STT")
        raw=inherit(raw,"STT",["Ngày","Khách","Ghi chú","Bớt","Khách trả"]+(["Thu máy cũ"] if b=="dev_011" else []))
        raw["day"]=dates(raw["Ngày"]);parts.append(raw)
    raw=pd.concat(parts,ignore_index=True)
    s=raw.rename(columns={"STT":"oid","Hàng":"product","SL":"qty","Giá":"price","Thành tiền":"amount","Khách":"customer","Ghi chú":"note","Bớt":"discount","Khách trả":"payable","IMEI":"imei"})
    s["oid"]=numbers(s.oid).astype(int)
    for c in ["qty","price","amount","discount","payable"]:s[c]=numbers(s[c],c=="qty").fillna(0)
    mapped=s["product"].map(lambda x: lookup.get(norm(x)))
    if mapped.isna().any():raise ValueError(s.loc[mapped.isna(),"product"].unique())
    s["product"]=mapped.map(lambda x:x[0]);s["category"]=mapped.map(lambda x:x[1]);s["pid"]=s["product"]
    s["model"]=s["product"].str.replace(r"\s+\d+GB\b.*$","",regex=True)
    s["customer_id"]=s.customer.map(name_key)
    s["cancel"],s["returned"]=status(s.note);s=flags(s)
    # This table has no line numbers. Normalize/fill order cells BEFORE dedup:
    # two native export copies have identical normalized representations.
    s=s.drop_duplicates(subset=["oid","pid","qty","price","amount","imei"])
    if b=="dev_011":s["trade_in"]=numbers(s["Thu máy cũ"]).fillna(0)
    o=make_orders(s)
    if b=="dev_014":
        t=clean_rows(read(p/"ThuMayCu.xlsx"));t=t.rename(columns={"Ngày":"day","Giá thu":"amount","Trừ vào (STT sổ bán)":"oid"})
        t["day"]=dates(t.day);t["amount"]=numbers(t.amount)
        o["trade_in"]=o.oid.map(t.groupby("oid").amount.sum()).fillna(0)
        put(db,"trade_ins",t[["oid","day","amount"]])
        phone_aux(p, db, o)
    put(db,"sales",s[[c for c in ["oid","pid","product","model","category","day","qty","price","amount","customer_id","customer","imei","valid","cancel","returned"] if c in s]])
    put(db,"orders",o[[c for c in ["oid","day","customer_id","customer","amount","payable","discount","trade_in","valid","cancel","returned"] if c in o]])
    return {"orders":len(o),"lines":len(s),"order_amount_less_discounts_trade_in_matches_payable":bool((o.amount-o.discount-o.trade_in==o.payable).all())}


def phone_aux(p, db, orders):
    r=read(p/"SoNo.xlsx","Sổ nợ")
    r["oid"]=text(r["Ghi chú"]).str.extract(r"STT\s*(\d+)")[0].astype(int)
    first=r[r["Nợ"].notna()].copy()
    first["day"]=dates(first["Ngày"]);first["initial"]=numbers(first["Nợ"]);first["customer_id"]=first["Khách"].map(name_key)
    put(db,"credit",first[["oid","day","initial","customer_id"]].assign(customer=first["Khách"]))
    pay=r[r["Đã trả"].notna()].copy();pay["day"]=dates(pay["Ngày trả"]);pay["amount"]=numbers(pay["Đã trả"])
    put(db,"credit_payments",pay[["oid","day","amount"]])
    r=read(p/"SoNo.xlsx","Trả góp").rename(columns={"STT":"oid"})
    first=r[r["Ngày"].notna()].copy()
    first["day"]=dates(first["Ngày"]);first["customer_id"]=first["Khách"].map(name_key)
    for source,target in [("Giá","total"),("Trả trước","upfront"),("Số kỳ","periods"),("Góp/tháng","installment"),("Hạn góp (ngày)","due_day")]:first[target]=numbers(first[source])
    put(db,"contracts",first[["oid","day","customer_id","total","upfront","periods","installment","due_day"]].assign(customer=first["Khách"]))
    pay=r[r["Đã góp"].notna()].copy();pay["day"]=dates(pay["Ngày góp"]);pay["amount"]=numbers(pay["Đã góp"])
    put(db,"installment_payments",pay[["oid","day","amount"]])
    schedule=[]
    for _,v in first.iterrows():
        d=date.fromisoformat(v.day)
        for n in range(1,int(v.periods)+1):
            m=d.month-1+n;y=d.year+m//12;m=m%12+1
            import calendar
            deadline=date(y,m,min(int(v.due_day),calendar.monthrange(y,m)[1])).isoformat()
            schedule.append({"oid":v.oid,"due":deadline,"amount":v.installment,"period":n})
    put(db,"schedule",pd.DataFrame(schedule))
    r=read(p/"SoNo.xlsx","Bảo hành").rename(columns={"Ngày nhận":"day","IMEI":"imei","Máy":"model"})
    r["day"]=dates(r.day)
    put(db,"warranty",r[["day","imei","model"]])


def repair(data, db):
    p=data/"dev_012";parts=[]
    for sheet,raw in pd.read_excel(p/"SoSuaXe.xlsx",sheet_name=None,header=1,dtype=object).items():
        r=clean_rows(raw);r=r[text(r["Ngày"]).notna()].copy();r["day"]=dates(r["Ngày"],int(sheet[-4:]));parts.append(r)
    r=pd.concat(parts,ignore_index=True)
    r["amount"]=numbers(r["Tiền"]);r["mechanic"]=r["Thợ"].map(norm).str.replace(r"^(a_|anh_)","",regex=True)
    staff=read(p/"DanhSachTho.xlsx").rename(columns={"Họ tên":"name","Hoa hồng (%)":"rate"})
    staff["mechanic"]=staff.name.map(norm).str.split("_").str[-1];staff["rate"]=numbers(staff.rate)
    r["plate"]=r["Xe"].str.extract(r"(\d{2}\s*[A-Za-z]\d?\s*[-.]?\s*\d{3}[.]?\d{2})")[0].map(lambda x:re.sub(r"\W","",str(x)).upper())
    raw_model=r["Xe"].str.replace(r"\d.*$","",regex=True).str.strip().map(norm)
    model_map={"airblade":"Air Blade","air_blade":"Air Blade","ab":"Air Blade","wave_alpha":"Wave Alpha","wave":"Wave Alpha","alpha":"Wave Alpha","wave_rsx":"Wave RSX","rsx":"Wave RSX","sh_mode":"SH Mode","shmode":"SH Mode","ex":"Exciter","exciter":"Exciter","vision":"Vision","lead":"Lead","grande":"Grande","future":"Future","vario":"Vario","sirius":"Sirius","sirius_fi":"Sirius","winner":"Winner X","winner_x":"Winner X","janus":"Janus","sh":"SH"}
    r["model"]=raw_model.map(model_map)
    if r.model.isna().any():raise ValueError(raw_model[r.model.isna()].unique())
    r["work"]=r["Làm gì"].map(norm);r["warranty"]=(r.amount.eq(0)&r["Ghi chú"].fillna("").map(norm).str.contains("bao_hanh|bh")).astype(int)
    put(db,"repairs",r[["day","amount","mechanic","plate","model","work","warranty"]]);put(db,"staff",staff[["mechanic","name","rate"]])
    return {"repair_visits":len(r),"warranty_visits":int(r.warranty.sum())}


def baby(data,db):
    p=data/"dev_013";cat=read(p/"QuanLy.xlsx","DanhMuc").rename(columns={"Tên hàng":"product","Nhóm":"category","Hãng":"brand","Số / Size":"size","ĐVT":"unit"})
    lookup={norm(r["product"]):r["product"] for _,r in cat.iterrows()}
    for _,r in cat.iterrows():
        for alias in str(r["Tên gọi khác"] or "").split(","):lookup[norm(alias)]=r["product"]
    parts=[]
    for y in [2025,2026]:
        for sheet,raw in pd.read_excel(p/f"BanHang_{y}.xlsx",sheet_name=None,header=1,dtype=object).items():
            raw=clean_rows(raw,"HĐ");raw=inherit(raw,"HĐ",["Ngày","Khách","Kênh","Ghi chú"])
            raw["day"]=dates(raw["Ngày"],y);parts.append(raw)
    r=pd.concat(parts,ignore_index=True).rename(columns={"HĐ":"oid","Tên hàng":"product","TT":"amount","SL":"sale_qty","ĐVT":"sale_unit","Khách":"customer","Kênh":"channel","Ghi chú":"note"})
    r["amount"]=numbers(r.amount);r["sale_qty"]=numbers(r.sale_qty,True)
    r["kind"]=r["product"].map(lambda x:"voucher" if norm(x)=="voucher" else "points" if norm(x).startswith("dung_") else "shipping" if norm(x)=="phi_ship" else "product")
    r["cancel"],r["returned"]=status(r.note);r=flags(r)
    s=r[r.kind=="product"].copy();s["product"]=s["product"].map(lambda x:lookup.get(norm(x)))
    if s["product"].isna().any():raise ValueError(r.loc[s[s["product"].isna()].index,"product"].unique())
    cat["pid"]=cat["product"];s=s.merge(cat[["product","pid","category","brand","size","unit","Quy đổi"]],on="product",how="left",validate="many_to_one")
    def factor(row):
        if norm(row.sale_unit)==norm(row.unit):return 1
        for part in str(row["Quy đổi"]).split(";"):
            m=re.fullmatch(r"\s*1\s+(.+?)\s*=\s*(\d+)\s+(.+?)\s*",part)
            if m and norm(m[1])==norm(row.sale_unit):return int(m[2])
        raise ValueError(f"Unknown conversion: {row.to_dict()}")
    s["qty"]=s.sale_qty*s.apply(factor,axis=1);s["customer_id"]=s.customer.map(name_key)
    o=make_orders(s)
    for kind in ["voucher","points","shipping"]:o[kind]=o.oid.map(r[r.kind==kind].groupby("oid").amount.sum()).fillna(0)
    members=read(p/"QuanLy.xlsx","KhachHang").rename(columns={"Tên KH":"customer","Ngày đăng ký":"day"});members["day"]=dates(members.day)
    put(db,"sales",s[["oid","day","pid","product","category","brand","size","unit","qty","amount","channel","customer","customer_id","valid","cancel","returned"]]);put(db,"orders",o);put(db,"products",cat[["pid","product","category","brand","size","unit"]]);put(db,"members",members[["customer","day"]])
    return {"lines":len(s),"orders":len(o)}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--data",type=Path,default=ROOT/"public_test")
    parser.add_argument("--business",nargs="*",default=[f"dev_{i:03d}" for i in range(1,15)])
    parser.add_argument("--output",type=Path,default=ROOT/"groundtruth"/"query")
    parser.add_argument("--reuse-db",action="store_true",help="Replay existing normalized DBs without rereading source files")
    parser.add_argument("--reuse-pipeline",action="store_true",help="Reuse DuckDB tables previously loaded by src.ingest")
    args=parser.parse_args();args.output.mkdir(parents=True,exist_ok=True)
    rulebook_path=args.data/"rulebook.md"
    if not rulebook_path.is_file():
        raise FileNotFoundError(f"Missing public-test rulebook: {rulebook_path}")
    checks_path=args.output.parent/"audit"/"source_checks.json"
    reports=json.loads(checks_path.read_text()) if checks_path.exists() else {}
    for b in args.business:
        target=args.output.parent/".cache"/"databases";target.mkdir(parents=True,exist_ok=True)
        old=args.output/b/"reference.sqlite"
        if old.exists() and not (target/f"{b}.sqlite").exists():
            old.rename(target/f"{b}.sqlite");old.parent.rmdir()
        with sqlite3.connect(target/f"{b}.sqlite") as db:
            put(db,"calendar",read(args.data/"calendar.csv"))
            if not args.reuse_db:
                if b<"dev_007":
                    from reference_sources import build
                    reports[b]=build(b,args.data/"data",db)
                elif b in ["dev_007","dev_008"]:reports[b]=restaurant(b,args.data/"data",db)
                elif b in ["dev_009","dev_010"]:reports[b]=csv_orders(b,args.data/"data",db)
                elif b in ["dev_011","dev_014"]:reports[b]=phone(b,args.data/"data",db)
                elif b=="dev_012":reports[b]=repair(args.data/"data",db)
                elif b=="dev_013":reports[b]=baby(args.data/"data",db)
            print(b,reports.get(b,"reusing database"),flush=True)
            checks_path.write_text(json.dumps(reports,ensure_ascii=False,indent=2)+"\n")
    export_references(args.data,args.output,args.business)
    from build_pipeline_reference import build as build_pipeline
    if not build_pipeline(args.data,args.output,args.business,reuse=args.reuse_pipeline):
        raise RuntimeError("Pipeline SQL verification failed; query files were not published")


def dump_jsonl(path,rows):
    path.write_text("".join(json.dumps(r,ensure_ascii=False,allow_nan=False)+"\n" for r in rows),encoding="utf-8")


def pretty_sql(sql):
    # Format only SQL code, never the contents of quoted source names.
    parts=re.split(r"('(?:''|[^'])*')",sql)
    for i in range(0,len(parts),2):
        parts[i]=re.sub(r"\s+(FROM|WHERE|GROUP BY|ORDER BY|HAVING|UNION ALL|LEFT JOIN|JOIN|LIMIT)\s+",r"\n\1 ",parts[i],flags=re.I)
    return "".join(parts)


def json_value(value):
    if isinstance(value,float) and value.is_integer():return int(value)
    if isinstance(value,list):return [json_value(v) for v in value]
    if isinstance(value,dict):return {k:json_value(v) for k,v in value.items()}
    return value


def export_references(data=ROOT/"public_test",output=ROOT/"groundtruth"/"query",businesses=None):
    from reference_queries import restaurant_plans,commerce_plans,phone_plans,repair_plans,baby_plans
    rulebook=rulebook_metadata(data)
    questions=[json.loads(s) for s in (data/"questions.jsonl").read_text().splitlines() if s.strip()]
    legacy=[json.loads(s) for s in (ROOT/"groundtruth"/"legacy"/"groundtruth_dev_001_006.jsonl").read_text().splitlines() if s.strip()]
    baseline=output.parent/"audit"/"baseline_answers.jsonl"
    if not baseline.exists():
        baseline.parent.mkdir(exist_ok=True)
        old=legacy+[json.loads(s) for s in (ROOT/"groundtruth"/"submission_dev007_dev014_full.jsonl").read_text().splitlines() if s.strip()]
        dump_jsonl(baseline,[{k:r[k] for k in ["id","type","answer","reason"] if k in r} for r in old])
    original={r["id"]:r for s in baseline.read_text().splitlines() if (r:=json.loads(s))}
    legacy_by_id={r["id"]:r for r in legacy}
    old_by_id={qid:{**legacy_by_id.get(qid,{}),**r} for qid,r in original.items()}
    references=[];changes=[];report={}
    for b in businesses or [f"dev_{i:03d}" for i in range(1,15)]:
        target=output.parent/".cache"/"databases"/f"{b}.sqlite"
        if not target.exists():continue
        qs=[q for q in questions if q["business_id"]==b]
        if b<"dev_007":
            plans={i:old_by_id[q["id"]].get("sql") for i,q in enumerate(qs)}
        elif b in ["dev_007","dev_008"]:plans=restaurant_plans(b,qs)
        elif b in ["dev_009","dev_010"]:plans=commerce_plans(b,qs)
        elif b in ["dev_011","dev_014"]:plans=phone_plans(b,qs)
        elif b=="dev_012":plans=repair_plans(qs)
        else:plans=baby_plans(qs)
        assert set(plans)==set(range(len(qs))),f"Missing SQL plans for {b}"
        sqlfile=[f"-- {b}: independently calculated public-test references (SQLite 3).",f"-- Database: groundtruth/.cache/databases/{b}.sqlite", "-- Rebuild from raw data: python groundtruth/tools/build_reference.py", "-- Each statement is independent. Unanswerable entries contain comments only.", ""]
        with sqlite3.connect(target) as db:
            for i,q in enumerate(qs):
                oldr=old_by_id[q["id"]];typ=oldr["type"];sql=plans[i]
                reason=None
                if sql is None:
                    typ="unanswerable";answer=None
                    reason=oldr.get("reason") or "Dữ liệu phát hành không ghi thông tin hoặc tiêu chí khách quan cần để trả lời câu hỏi này."
                else:
                    try:
                        cur=db.execute(sql);rows=cur.fetchall();columns=[c[0] for c in cur.description]
                    except Exception as e:raise RuntimeError(f"{b} #{i} {q['id']}: {sql}") from e
                    if typ=="table":answer={"columns":columns,"rows":[list(r) for r in rows]}
                    elif typ=="list":answer=[v for r in rows for v in r]
                    else:
                        assert len(rows)==1 and len(rows[0])==1,f"Wrong SQL shape for {q['id']}: {rows}"
                        answer=rows[0][0]
                        if answer is None:raise ValueError(f"NULL answer for {q['id']}: {q['question']}")
                        if typ=="boolean":answer=bool(answer)
                answer=json_value(answer)
                r={**q,"question_index":i,"type":typ,"answer":answer,"sql":sql,"status":"unanswerable" if typ=="unanswerable" else "computed"}
                if reason:r["reason"]=reason
                references.append(r)
                oldval={k:oldr[k] for k in ["type","answer"] if k in oldr and not(oldr["type"]=="unanswerable" and k=="answer")}
                newval={"type":typ,**({"answer":answer} if typ!="unanswerable" else {})}
                if oldval!=newval:changes.append({"id":q["id"],"business_id":b,"question":q["question"],"previous":oldval,"recalculated":newval,"sql_file":f"groundtruth/query/{b}.sql"})
                sqlfile.extend([f"-- id: {q['id']} | index: {i} | as_of_date: {q['as_of_date']}",f"-- question: {q['question']}",f"-- type: {typ}","-- result: "+json.dumps(answer,ensure_ascii=False,allow_nan=False)])
                if sql:sqlfile.append(pretty_sql(sql.rstrip("; "))+";")
                else:sqlfile.append("-- unanswerable: "+reason)
                sqlfile.append("")
        # The final query files are written by build_pipeline_reference only
        # after their DuckDB results have reconciled for every business.
        own=[r for r in references if r["business_id"]==b]
        report[b]={"questions":len(qs),"computed":sum(r["sql"] is not None for r in own),"unanswerable":sum(r["sql"] is None for r in own),"changed":sum(r["business_id"]==b for r in changes)}
    references.sort(key=lambda r:r["id"])
    dump_jsonl(output.parent/"audit"/"reference_recalculated.jsonl",references)
    submissions=[{"id":r["id"],"type":r["type"],**({"reason":r["reason"]} if r["type"]=="unanswerable" else {"answer":r["answer"]})} for r in references]
    if len(references)==len(questions):
        assert {r["id"] for r in references}=={q["id"] for q in questions}
        dump_jsonl(output.parent/"submission_dev001_dev014_full.jsonl",submissions)
        selected=[r for r in submissions if r["id"] in {q["id"] for q in questions if q["business_id"]>="dev_007"}]
        dump_jsonl(output.parent/"submission_dev007_dev014_full.jsonl",selected)
    dump_jsonl(output.parent/"audit"/"answer_changes.jsonl",changes)
    (output.parent/"audit"/"recalculation_report.json").write_text(json.dumps({"official_score":None,"rulebook":rulebook,"businesses":report,"total":len(references),"changed":len(changes),"note":"SQL replay and source reconciliation are not an official leaderboard evaluation."},ensure_ascii=False,indent=2)+"\n")
    print(json.dumps(report,ensure_ascii=False,indent=2))


if __name__=="__main__":main()
