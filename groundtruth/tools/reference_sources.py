"""Source-specific normalization for dev_001 through dev_006.

All numeric parsing is strict: a nonempty cell which cannot be parsed fails
the build instead of silently becoming zero.
"""
import re
import sqlite3
from pathlib import Path

import pandas as pd

from build_reference import (read, clean_rows, inherit, text, numbers, dates,
                             status, flags, put, make_orders, name_key, norm)


def catalog_names(cat):
    return {norm(r["product"]):r["product"] for _,r in cat.iterrows()}


def canonical_customers(s):
    s["customer_id"]=s.customer.map(name_key)
    # Prefer an accented source spelling; names are still grouped by their key.
    names=s[s.customer_id.notna()].groupby("customer_id").customer.agg(
        lambda v:max(v.dropna().unique(),key=lambda x:(sum(ord(c)>127 for c in x),-len(x),x)))
    s["customer"]=s.customer_id.map(names)
    return s


def unit_factors(r, product_col, unit_col, ratio_col, base_col):
    links={}
    for _,v in r.iterrows():
        p=norm(v[product_col]);u=norm(v[unit_col]);base=norm(v[base_col]);x=str(v[ratio_col])
        m=re.fullmatch(r"\s*(\d+(?:[.,]\d+)?)\s*(.*?)\s*",x)
        if not m:raise ValueError(f"Invalid conversion: {v.to_dict()}")
        links[(p,u)]=(float(m[1].replace(",",".")),norm(m[2]) or base)
    def factor(p,u,base,seen=()):
        p,u,base=norm(p),norm(u),norm(base)
        if u==base:return 1
        if (p,u) in seen:raise ValueError("Cyclic unit conversion")
        if (p,u) not in links:raise ValueError(f"Missing conversion: {p} {u} -> {base}")
        n,v=links[p,u];return n*factor(p,v,base,seen+((p,u),))
    return factor


def basic(b,data,db):
    p=data/b
    if b=="dev_001":
        cat=read(p/"Danh sách hàng hóa.xlsx").rename(columns={"Mã hàng hóa":"pid","Tên hàng hóa":"product","Nhóm hàng hóa":"category","Đơn vị tính":"unit"})
        raw=read(p/"So_chi_tiet_ban_hang.xlsx",header=3)
        raw=clean_rows(raw,"Mã đơn hàng")
        raw=inherit(raw,"Mã đơn hàng",["Ngày","Khách hàng","Trạng thái"])
        s=raw.rename(columns={"Mã đơn hàng":"oid","Ngày":"day","Tên hàng hóa":"product","Số lượng quy đổi":"qty","Thành tiền":"amount","Trạng thái":"status","Khách hàng":"customer"})
        s["day"]=dates(s.day)
    else:
        parts=[]
        for f in sorted(p.glob("BanHang_*.xlsx")):
            raw=clean_rows(read(f,header=3),"Mã đơn hàng")
            raw=inherit(raw,"Mã đơn hàng",["Ngày đặt hàng","Tên khách hàng","Trạng thái đơn hàng"])
            raw["day"]=dates(raw["Ngày đặt hàng"]);parts.append(raw)
        s=pd.concat(parts,ignore_index=True).rename(columns={"Mã đơn hàng":"oid","Tên sản phẩm":"product","Số lượng sản phẩm":"sale_qty","Tổng tiền":"amount","Trạng thái đơn hàng":"status","Tên khách hàng":"customer","Đơn vị tính":"sale_unit"})
        if b=="dev_005":
            cat=read(p/"DanhSachSanPham.xlsx").rename(columns={"Mã SKU":"pid","Tên sản phẩm":"product","Loại sản phẩm":"category","Đơn vị":"unit"})
        else:
            # No product catalog is released for this shop. Product names and
            # units come from sales; no category is inferred from the names.
            names=sorted({x.split(" + ")[0] for x in s["product"].dropna()})
            groups={}
            for n in names:groups.setdefault(norm(n),[]).append(n)
            counts=s["product"].str.split(" + ",regex=False).str[0].value_counts()
            names=[max(v,key=lambda x:(sum(ord(c)>127 for c in x),counts.get(x,0),-len(x))) for v in groups.values()]
            cat=pd.DataFrame({"product":names,"pid":names,"category":None,"unit":["ly" if n.lower().endswith(("(m)","(l)","(single)","(double)")) else "cái" for n in names]})
        conv=read(p/"DanhSachQuyDoi.xlsx")
        factor=unit_factors(conv,"Tên sản phẩm","Đơn vị quy đổi","Tỉ lệ quy đổi","Đơn vị cơ bản")
        if b=="dev_002":
            extras=[];base_rows=[]
            s["amount"]=numbers(s.amount)
            for _,v in s.iterrows():
                parts=str(v["product"]).split(" + ");base=v.copy();base["product"]=parts[0]
                for part in parts[1:]:
                    m=re.fullmatch(r"(?:(\d+)\s+)?(.+?)\s*\(([^()]+)\)",part.strip())
                    if not m:raise ValueError(f"Unparsed topping: {part}")
                    amount=float(numbers(pd.Series([m[3]])).iloc[0]);extra=v.copy()
                    extra["product"]="Topping "+m[2];extra["sale_qty"]=int(m[1] or 1);extra["sale_unit"]="phần";extra["amount"]=amount
                    extras.append(extra);base["amount"]-=amount
                base_rows.append(base)
            s=pd.DataFrame(base_rows+extras)
            if extras:
                extra_names=sorted({v["product"] for v in extras})
                cat=pd.concat([cat,pd.DataFrame({"pid":extra_names,"product":extra_names,"category":None,"unit":"phần"})],ignore_index=True)
        names=catalog_names(cat);s["product"]=s["product"].map(lambda x:names.get(norm(x)))
        assert s["product"].notna().all(),"Unmatched product names"
        units=cat.set_index("product").unit.to_dict()
        s["qty"]=numbers(s.sale_qty,True)*s.apply(lambda v:factor(v["product"],v.sale_unit,units[v["product"]]),axis=1)
    names=catalog_names(cat);s["product"]=s["product"].map(lambda x:names.get(norm(x)))
    assert s["product"].notna().all()
    cat=cat.drop_duplicates("product")
    lookup=cat.set_index("product")
    for c in ["pid","category","unit"]:s[c]=s["product"].map(lookup[c])
    s["amount"]=numbers(s.amount);s["qty"]=numbers(s.qty)
    s["cancel"],s["returned"]=status(s.status)
    if b=="dev_005":
        allocations=read(p/"DonHang_Lo.xlsx");returned=set(allocations.loc[numbers(allocations["Số lượng trả"]).gt(0),"Mã đơn hàng"])
        s.loc[s.oid.isin(returned),"returned"]=1
        meds=read(p/"DanhSachThuoc.xlsx").rename(columns={"Mã SKU":"pid","Hoạt chất":"ingredient","Thuốc kê đơn":"prescription"})
        meds["prescription"]=meds.prescription.map(lambda x:int(str(x).lower() in ["true","1"]))
        s=s.merge(meds,on="pid",how="left",validate="many_to_one")
    s=flags(s);s=canonical_customers(s)
    cols=["oid","day","pid","product","category","unit","qty","amount","customer","customer_id","cancel","returned","valid"]+[c for c in ["prescription","ingredient"] if c in s]
    s=s[cols];o=make_orders(s)
    put(db,"sales",s);put(db,"orders",o);put(db,"products",cat[["pid","product","category","unit"]])
    return {"lines":len(s),"orders":len(o),"valid_orders":int(o.valid.sum())}


def handwritten_imports(p,db,cat,filename,header,conv=None):
    r=clean_rows(read(p/filename,header=header),"Số phiếu").rename(columns={"Số phiếu":"iid","Product":"product","Ngày nhập":"day","Thành tiền":"amount","SL nhập":"sale_qty","ĐVT nhập":"sale_unit","ĐVT":"sale_unit","Nhà cung cấp":"supplier","Giá nhập":"price"})
    r["day"]=dates(r.day);r["amount"]=numbers(r.amount);r["price"]=numbers(r.price);r["sale_qty"]=numbers(r.sale_qty,True)
    names=catalog_names(cat);r["product"]=r["product"].map(lambda x:names.get(norm(x)))
    assert r["product"].notna().all()
    r["pid"]=r["product"].map(cat.set_index("product").pid)
    r["qty"]=r.sale_qty if conv is None else r.sale_qty*r.apply(lambda v:conv(v["product"],v.sale_unit,cat.set_index("product").loc[v["product"],"unit"]),axis=1)
    r["cancel"],_=status(r["Ghi chú"] if "Ghi chú" in r else r["Lưu ý"])
    put(db,"imports",r[["iid","day","pid","amount","qty","sale_qty","price","supplier","cancel"]])


def cafe(data,db):
    p=data/"dev_003";file=p/"BanHang_TongHop_2025.xlsx"
    cat=read(file,"BanHang_HangHoa").rename(columns={"Mã H.hóa":"pid","Tên hàng hóa":"product","Nhóm hàng":"category","DVT":"unit","Giá vốn hiện tại":"cost"})
    customers=read(file,"BanHang_KhachHang").rename(columns={"Mã KH mua":"customer_id","Khách hàng mua":"customer","Kiểu khách":"customer_group"})
    raw=pd.concat([read(file,"BanHang"),read(p/"BanHang_TongHop_2026.xlsx","BanHang")],ignore_index=True)
    raw=clean_rows(raw,"Đơn số");raw=inherit(raw,"Đơn số",["Ngày HĐ","Giờ tạo đơn","Trạng thái giao","Mã khách","Khách hàng (tên)","Hình thức thanh toán","Nguồn","Mã NV bán"])
    s=raw.rename(columns={"Đơn số":"oid","Barcode":"pid","Thành tiền (đ)":"amount","SL (ĐV cơ bản)":"qty","Ngày HĐ":"day","Giờ tạo đơn":"timestamp","Trạng thái giao":"status","Mã khách":"customer_id","Hình thức thanh toán":"payment","Nguồn":"channel","Mã NV bán":"employee","Tổng thanh toán":"total","Giá vốn lúc bán":"unit_cost","S.L":"sale_qty","Giá 1 đv":"price"})
    for c in ["oid","pid","customer_id"]:s[c]=text(s[c])
    s["day"]=dates(s.day);s["hour"]=pd.to_datetime(s.timestamp).dt.hour
    for c in ["amount","qty","unit_cost","sale_qty","total","price"]:s[c]=numbers(s[c],c=="sale_qty")
    s["cost"]=s.unit_cost*s.sale_qty
    s["cancel"],s["returned"]=status(s.status);s=flags(s)
    s=s.merge(cat[["pid","product","category","unit"]],on="pid",how="left",validate="many_to_one").merge(customers[["customer_id","customer","customer_group"]],on="customer_id",how="left",validate="many_to_one")
    s["staff_id"]=s.employee
    cols=["oid","pid","day","hour","product","category","unit","qty","amount","price","cost","total","customer_id","customer","customer_group","channel","payment","employee","staff_id","cancel","returned","valid"]
    s=s[cols];put(db,"sales",s);o=make_orders(s);put(db,"orders",o)
    cat["cost"]=numbers(cat.cost);put(db,"products",cat[["pid","product","category","unit","cost"]])
    pay=clean_rows(read(p/"BanHang_PhieuThu.xlsx"),"Mã thanh toán").rename(columns={"Ma don":"oid","Ngày TT":"day","Tiền thu":"amount"})
    pay["oid"]=text(pay.oid);pay["day"]=dates(pay.day);pay["amount"]=numbers(pay.amount);put(db,"payments",pay[["oid","day","amount"]])
    exp=clean_rows(read(p/"SoTay_ChiPhi.xlsx",header=2)).rename(columns={"Ngày mua":"day","Tiền chi":"amount"})
    exp["day"]=dates(exp.day);exp["amount"]=numbers(exp.amount);put(db,"expenses",exp[["day","amount"]])
    r=read(file,"BanHang_DonViQuyDoi");products=cat.set_index("pid")["product"]
    r["product"]=r["Mã vạch"].map(products);r["base"]=r["Mã vạch"].map(cat.set_index("pid").unit)
    conv=unit_factors(r,"product","Quy cách","Bằng","base")
    handwritten_imports(p,db,cat,"SoTay_NhapHang.xlsx",2,conv)
    price=read(file,"BanHang_LichSuGia").rename(columns={"Mã H.hóa":"pid","Ngày áp dụng":"day","Giá cũ":"old","Giá mới":"price"})
    price["day"]=dates(price.day);price["old"]=numbers(price.old);price["price"]=numbers(price.price);put(db,"price_history",price[["pid","day","old","price"]])
    balance=o.total-o.oid.map(pay.groupby("oid").amount.sum()).fillna(0)
    source_remaining=numbers(raw.groupby("Đơn số")["Công nợ"].first())
    return {"orders":len(o),"lines":len(s),"final_debt_matches_source":bool((balance[o.cancel.eq(0)].values==o.loc[o.cancel.eq(0),"oid"].map(source_remaining).values).all())}


def materials(data,db):
    p=data/"dev_004";parts=[]
    for sheet,raw in pd.read_excel(p/"SoBanHang.xlsx",sheet_name=None,header=1,dtype=object).items():
        raw=clean_rows(raw,"Ma don");raw=inherit(raw,"Ma don",["Khách hàng (tên)","Thời gian","Trạng thái xử lý","Tổng phiếu"])
        raw["day"]=dates(raw["Thời gian"],int(sheet[-4:]));parts.append(raw)
    s=pd.concat(parts,ignore_index=True).rename(columns={"Ma don":"oid","Khách hàng (tên)":"customer","Hàng bán":"product","SL bán":"sale_qty","dvt":"sale_unit","Trạng thái xử lý":"status","Amount":"amount","Giá 1 đv":"sale_price"})
    cat=read(p/"TonKho.xlsx").rename(columns={"Tên sản phẩm":"product","ĐV gốc":"unit","Tồn cuối":"stock"});cat["pid"]=cat["product"];cat["category"]=None
    names=catalog_names(cat);s["product"]=s["product"].map(lambda x:names.get(norm(x)));assert s["product"].notna().all()
    convdata=read(p/"DanhMuc.xlsx")
    extra=pd.DataFrame([{"Hàng":prod,"Hệ số":10,"ĐV gốc":"cây","Loại ĐV":"bó"} for prod in cat["product"] if prod.startswith("Ống PVC Bình Minh")])
    conv=unit_factors(pd.concat([convdata,extra]),"Hàng","Loại ĐV","Hệ số","ĐV gốc")
    units=cat.set_index("product").unit
    s["unit"]=s["product"].map(units);s["pid"]=s["product"];s["category"]=None
    for c in ["amount","sale_qty","sale_price"]:s[c]=numbers(s[c],c=="sale_qty")
    factors=s.apply(lambda v:conv(v["product"],v.sale_unit,v.unit),axis=1)
    s["qty"]=s.sale_qty*factors;s["price"]=s.sale_price/factors
    s["hour"]=pd.to_datetime(s["Giờ"]).dt.hour
    s["cancel"],s["returned"]=status(s.status);s.loc[s.sale_qty.lt(0),"returned"]=1;s=flags(s);s=canonical_customers(s)
    s=s[["oid","day","hour","pid","product","unit","category","qty","price","amount","customer","customer_id","cancel","returned","valid"]]
    o=make_orders(s);put(db,"sales",s);put(db,"orders",o);put(db,"products",cat[["pid","product","unit","category","stock"]])
    r=read(p/"SoHanNo.xlsx").rename(columns={"Mã đơn hàng":"oid","Ngày phải trả":"due"});r["due"]=dates(r.due);put(db,"due_dates",r[["oid","due"]])
    r=read(p/"SoGiaoHang.xlsx").rename(columns={"Số đơn":"oid","Thời gian giao":"day","Lượt giao":"trip","Hàng hóa":"product","Số lượng giao":"qty"})
    r["day"]=dates(r.day);r["qty"]=numbers(r.qty);r["trip"]=numbers(r.trip);r["product"]=r["product"].map(lambda x:names.get(norm(x)))
    put(db,"deliveries",r[["oid","day","trip","product","qty"]])
    handwritten_imports(p,db,cat,"SoNhapHang.xlsx",0,conv)
    r=read(p/"BangGia.xlsx").rename(columns={"Diễn giải":"product","Giá cũ":"old","Ngày áp dụng":"day","Giá mới":"price"})
    r["day"]=dates(r.day);r["old"]=numbers(r.old);r["price"]=numbers(r.price);r["pid"]=r["product"]
    put(db,"price_history",r[["pid","day","old","price"]])
    return {"lines":len(s),"orders":len(o),"return_orders":int(o.returned.sum())}


def pharmacy(data,db):
    p=data/"dev_006"
    with sqlite3.connect(f"file:{p/'pos.sqlite'}?mode=ro",uri=True) as source:
        raw={n:pd.read_sql_query(f'SELECT * FROM "{n}"',source) for n, in source.execute("SELECT name FROM sqlite_master WHERE type='table'")}
    cat=raw['san_pham'].rename(columns={"MaHangHoa":"pid","TenGoi":"product","DanhMuc":"category","DonViCoSo":"unit","GiaVonHang":"cost"})
    customers=raw['khach_hang'].rename(columns={"MaKhachHang":"customer_id","TenGoi":"customer","LoaiKhachHang":"customer_group"})
    o=raw['don_hang'].drop_duplicates().rename(columns={"MaHoaDon":"oid","MaKhachHang":"customer_id","MaNhanVien":"employee","KenhBanHang":"channel","NgayLap":"day","ThoiGianLap":"timestamp","TinhTrang":"status","TongThanhToan":"total","PhuongThucTT":"payment"})
    o["day"]=dates(o.day);o["hour"]=pd.to_datetime(o.timestamp).dt.hour;o["cancel"],o["returned"]=status(o.status)
    returned=set(raw['tra_hang'].MaHoaDon)|set(raw['chi_tiet_don_lo'].loc[raw['chi_tiet_don_lo'].SLTraQuyDoi.gt(0),'MaHoaDon'])
    o.loc[o.oid.isin(returned),"returned"]=1;o=flags(o)
    o=o.merge(customers[["customer_id","customer","customer_group"]],on="customer_id",how="left",validate="many_to_one")
    r=raw['chi_tiet_don'].drop_duplicates().rename(columns={"MaHoaDon":"oid","MaHangHoa":"pid","SLQuyDoi":"qty","TriGia":"amount","SL":"sale_qty","GiaVonLucBan":"unit_cost","GiaDonVi":"price"})
    s=r.merge(o[["oid","day","hour","customer_id","customer","customer_group","channel","payment","employee","total","cancel","returned","valid"]],on="oid",validate="many_to_one").merge(cat[["pid","product","category","unit"]],on="pid",how="left",validate="many_to_one")
    s["cost"]=s.sale_qty*s.unit_cost
    meds=raw['thong_tin_thuoc'].rename(columns={"MaHangHoa":"pid","ThanhPhanChinh":"ingredient","BanTheoDon":"prescription"})
    s=s.merge(meds[["pid","ingredient","prescription"]],on="pid",how="left",validate="many_to_one")
    s["staff_id"]=s.employee
    s["staff"]=s.employee.map(raw['nhan_vien'].set_index('MaNhanVien').TenGoi)
    o["amount"]=o.oid.map(s.groupby("oid").amount.sum())
    put(db,"sales",s[["oid","pid","product","category","unit","day","hour","qty","amount","price","cost","customer_id","customer","customer_group","payment","channel","employee","staff_id","staff","cancel","returned","valid","ingredient","prescription"]]);put(db,"orders",o[["oid","day","hour","amount","total","customer_id","customer","customer_group","channel","payment","employee","cancel","returned","valid"]]);put(db,"products",cat[["pid","product","category","unit","cost"]])
    pay=raw['thanh_toan'].drop_duplicates().rename(columns={"MaHoaDon":"oid","NgayGioThu":"day","SoTienThu":"amount"});pay["day"]=dates(pay.day);pay["amount"]=numbers(pay.amount);put(db,"payments",pay[["oid","day","amount"]])
    put(db,"raw_the_kho",raw['the_kho'])
    price=raw['lich_su_gia'].rename(columns={"MaHangHoa":"pid","NgayApDung":"day","GiaBanLe":"price"}).sort_values(["pid","day"]);price["old"]=price.groupby("pid").price.shift();put(db,"price_history",price[["pid","day","price","old"]])
    r=raw['chi_tiet_nhap'].drop_duplicates().rename(columns={"MaPhieuNhap":"iid","MaHangHoa":"pid","SL":"sale_qty","DonGiaNhap":"price","DonViTinh":"sale_unit"})
    i=raw['phieu_nhap'].rename(columns={"MaPhieuNhap":"iid","NgayNhapKho":"day","MaNhaCungCap":"supplier_id","TinhTrang":"status"})
    r=r.merge(i[["iid","day","supplier_id","status"]],on="iid",validate="many_to_one");r["amount"]=r.sale_qty*r.price;r["cancel"],_=status(r.status)
    conv=raw['don_vi_sp'];ratios={(v.MaHangHoa,norm(v.DonViTinh)):v.HeSoQuyDoi for _,v in conv.iterrows()}
    units=cat.set_index("pid").unit
    r["qty"]=r.sale_qty*r.apply(lambda v:1 if norm(v.sale_unit)==norm(units[v.pid]) else ratios[(v.pid,norm(v.sale_unit))],axis=1)
    ncc=raw['nha_cung_cap'].set_index('MaNhaCungCap').TenGoi;r['supplier']=r.supplier_id.map(ncc)
    put(db,"imports",r[["iid","pid","day","amount","qty","price","supplier_id","supplier","cancel"]])
    lots=raw['lo_hang'].rename(columns={"MaHangHoa":"pid","MaLo":"lot","HanSuDung":"expiry","SLNhapQuyDoi":"initial","DonGiaNhap":"cost"})
    a=raw['chi_tiet_don_lo'];net=(a.SLQuyDoi-a.SLTraQuyDoi).groupby(a.MaLo).sum();lots['remaining']=lots.initial-lots.lot.map(net).fillna(0)
    put(db,"lots",lots[["pid","lot","expiry","cost","remaining"]])
    stocks=raw['the_kho'].sort_values(['NgayGioPhatSinh','MaGiaoDichKho']).groupby('MaHangHoa').tail(1).set_index('MaHangHoa').TonCuoi
    grouped=lots.groupby('pid').remaining.sum()
    return {"orders":len(o),"lines":len(s),"lot_and_stock_card_balances_match":bool((stocks.sort_index()==grouped.sort_index()).all())}


def build(b,data,db):
    if b in ["dev_001","dev_002","dev_005"]:return basic(b,data,db)
    if b=="dev_003":return cafe(data,db)
    if b=="dev_004":return materials(data,db)
    if b=="dev_006":return pharmacy(data,db)
    raise ValueError(b)
