"""Explicit, reviewable SQL plans. Periods are inclusive and based on as_of_date."""
import calendar
from datetime import date, timedelta


def lit(s): return "'"+str(s).replace("'","''")+"'"
def month(y,m): return (f"{y:04d}-{m:02d}-01",f"{y:04d}-{m:02d}-{calendar.monthrange(y,m)[1]}")
def period(p, col="day"):
    if isinstance(p,str):
        y,m=map(int,p.split("-"));p=month(y,m)
    return f"{col} BETWEEN {lit(p[0])} AND {lit(p[1])}"
def week(q,previous=True):
    d=date.fromisoformat(q["as_of_date"]);m=d-timedelta(days=d.weekday())
    return ((m-timedelta(days=7)).isoformat(),(m-timedelta(days=1)).isoformat()) if previous else (m.isoformat(),d.isoformat())
def recent(q,n):
    d=date.fromisoformat(q["as_of_date"]);return ((d-timedelta(days=n-1)).isoformat(),d.isoformat())
def today(q,offset=0):
    d=(date.fromisoformat(q["as_of_date"])+timedelta(days=offset)).isoformat();return(d,d)
def mtd(q):return(q["as_of_date"][:8]+"01",q["as_of_date"])
def ytd(q):return(q["as_of_date"][:4]+"-01-01",q["as_of_date"])
def prior_mtd(q):
    d=date.fromisoformat(q["as_of_date"]);m=d.month-1 or 12;y=d.year-(d.month==1)
    return(f"{y}-{m:02d}-01",f"{y}-{m:02d}-{min(d.day,calendar.monthrange(y,m)[1]):02d}")
def total(p,where="1=1",table="sales",measure="amount",valid=True):
    return f"SELECT COALESCE(SUM({measure}),0) FROM {table} WHERE {period(p)} AND {'valid=1' if valid else '1=1'} AND {where}"
def count(p,where="1=1",table="orders",valid=True):
    return f"SELECT COUNT(*) FROM {table} WHERE {period(p)} AND {'valid=1' if valid else '1=1'} AND {where}"
def avg(p,where="1=1",measure="amount",table="orders"):
    return f"SELECT ROUND(AVG({measure}),0) FROM {table} WHERE {period(p)} AND valid=1 AND {where}"
def change(a,b):return f"WITH a(v) AS ({a}), b(v) AS ({b}) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b"
def ratio(a,b):return f"WITH a(v) AS ({a}), b(v) AS ({b}) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2) FROM a,b"
def union(*sql):return " UNION ALL ".join(sql)
def top(p,kind="product",measure="SUM(qty)",k=1,where="1=1",table="sales"):
    key={"product":"pid","customer":"customer_id","employee":"employee","day":"day","model":"model","brand":"brand"}[kind]
    extra=" AND customer_id IS NOT NULL" if kind=="customer" else " AND product!='Phí phục vụ'" if kind=="product" else ""
    return f"SELECT {kind} FROM {table} WHERE {period(p)} AND valid=1 AND {where}{extra} GROUP BY {key} ORDER BY {measure} DESC,{key} ASC LIMIT {k}"
def threshold(p,n,kind="customer",measure="COUNT(*)",table="orders",pct=False):
    key="customer_id" if kind=="customer" else "pid"
    filt="customer_id IS NOT NULL" if kind=="customer" else "product!='Phí phục vụ'"
    sub=f"SELECT {key},{measure} n FROM {table} WHERE {period(p)} AND valid=1 AND {filt} GROUP BY {key}"
    if pct:return f"SELECT ROUND(100.0*SUM(n>={n})/NULLIF(COUNT(*),0),2) FROM ({sub})"
    return f"SELECT COUNT(*) FROM ({sub}) WHERE n>={n}"
def cancelled(p,pct=False):
    a=count(p,"cancel=1",valid=False)
    return ratio(a,count(p,valid=False)) if pct else a
def price_effect(product,d,n):
    d=date.fromisoformat(d)
    a=(d.isoformat(),(d+timedelta(days=n-1)).isoformat());b=((d-timedelta(days=n)).isoformat(),(d-timedelta(days=1)).isoformat())
    return change(total(a,f"product={lit(product)}",measure="qty"),total(b,f"product={lit(product)}",measure="qty"))
def stock_value():return "SELECT ROUND(SUM(stock*cost),0) FROM products WHERE stock>0"
def imports(p):return total(p,"cancel=0","imports",valid=False)


def restaurant_plans(b,qs):
    q=lambda i:qs[i]
    T=total;C=count;A=avg;R=ratio;D=change
    qty=lambda p,w:T(p,w,measure="qty")
    cp=lambda a,b:D(T(a),T(b))
    revgroup=lambda p,g:T(p,"category="+lit(g))
    sharegroup=lambda p,g:R(revgroup(p,g),T(p))
    staff=lambda p,e:T(p,"employee="+lit(e))
    channel=lambda p,c:T(p,"channel="+lit(c))
    customergroup=lambda p,g:T(p,"customer_group="+lit(g))
    shift=lambda p,h:T(p,f"hour BETWEEN {h} AND {h+7}")
    shiftdiff=lambda p:D(shift(p,14),shift(p,6))
    shiftcount=lambda p:D(C(p,"hour BETWEEN 14 AND 21"),C(p,"hour BETWEEN 6 AND 13"))
    if b=="dev_007":
        return {
          0:shift("2026-08",14),1:cp("2026-04","2026-03"),2:C(("2025-07-01","2025-09-30")),3:T(today(q(3),-1)),4:T(("2025-07-01","2025-09-30")),5:imports(mtd(q(5))),
          6:sharegroup("2025-08","khai vị"),7:cancelled("2026-06",True),8:cp("2026-01","2025-12"),9:qty(today(q(9),-1),"unit='lon'"),10:cancelled("2026-02"),11:R(customergroup(mtd(q(11)),"thân thiết"),T(mtd(q(11)))),
          12:sharegroup("2026-05","hải sản"),13:cancelled("2026-07"),14:C(today(q(14))),15:revgroup("2025-12","gỏi"),16:T(today(q(16),-1)),17:cancelled("2025-03"),18:shift(week(q(18)),6),19:cancelled("2025-07",True),20:channel(mtd(q(20)),"zalo_oa"),21:T(today(q(21),-1)),22:C(week(q(22)),"hour BETWEEN 14 AND 21"),23:top("2025-03","customer","SUM(amount)",5,table="orders"),
          24:cp("2026-08","2025-08"),25:staff("2026-03","NV004"),26:T("2025-08","product='Bia Sài Gòn Special lon'"),27:union(channel("2026-03","zalo_oa"),channel("2026-03","phone")),28:staff("2026-02","NV001"),29:T("2026-08","product='Sụn gà rang muối'"),30:T("2025-07","product='Trứng chiên thịt bằm'"),31:T("2025-10"),32:A("2026-02"),33:stock_value(),34:top("2026-07","employee","SUM(amount)"),35:cp("2025-08","2025-07"),36:top("2026-08",k=3),37:imports("2026-08"),38:union(channel(mtd(q(38)),"zalo_oa"),channel(mtd(q(38)),"store")),39:T("2026-07"),40:top("2025-05",k=3),41:shiftdiff(week(q(41))),42:cp("2026-06","2025-06"),43:top("2026-07","day","SUM(amount)"),44:staff("2026-06","NV005"),45:T(today(q(45))),46:qty(today(q(46),-1),"unit='lon'"),
          47:top("2025-07",measure="COUNT(DISTINCT oid)"),48:customergroup("2026-06","thân thiết"),49:A("2025-11"),50:T(("2026-01-01","2026-03-31")),51:cancelled("2025-10",True),52:shiftcount("2026-06"),53:qty("2026-01","category='chiên xào' AND unit='đĩa'"),54:top("2026-01","employee","SUM(amount)"),55:T("2026-05"),56:None,57:A("2026-08"),58:cp("2026-02","2025-02"),59:top("2026-01","day","SUM(amount)")}
    daily=lambda p,n:f"SELECT COUNT(*) FROM (SELECT day,SUM(amount) v FROM sales WHERE {period(p)} AND valid=1 GROUP BY day) WHERE v>={n}"
    big=lambda p,n:C(p,f"amount>={n}")
    return {
      0:top(week(q(0)),k=5),1:threshold("2026-01",187,"product","COUNT(DISTINCT oid)","sales"),2:A(week(q(2))),3:T(mtd(q(3)),"payment='ewallet'"),4:big("2026-05",1100000),5:imports("2026-03"),6:daily("2026-04",40000000),7:imports("2025-06"),8:None,9:qty(week(q(9)),"unit='đĩa'"),10:C(ytd(q(10))),11:top("2025-11","employee","SUM(amount)"),12:qty(week(q(12),False),"unit='đĩa'"),13:T("2025-07"),14:C(recent(q(14),30)),15:sharegroup("2025-10","cơm mì cháo"),16:A(mtd(q(16)),"customer_group='thân thiết'"),17:qty(recent(q(17),30),"unit='lon'"),18:cp(mtd(q(18)),prior_mtd(q(18))),19:T(week(q(19))),20:T(ytd(q(20))),21:T(recent(q(21),7)),22:daily("2025-03",34000000),23:cp("2026-06","2026-05"),24:cp(mtd(q(24)),prior_mtd(q(24))),25:cancelled("2025-03",True),26:C(ytd(q(26))),27:big("2025-01",410000),28:T("2025-10","pid='SP0009'"),29:top("2025-04","day","SUM(amount)"),30:union(T("2025-12"),T("2026-01"),T("2026-02")),31:price_effect("Má heo nướng nước mắm","2026-04-15",30),32:cp("2026-01","2025-01"),33:cp("2026-05","2025-05"),34:qty("2025-09","product='Cháo nghêu'"),35:shiftdiff("2025-05"),36:threshold("2026-03",9,pct=True),37:top(week(q(37),False)),38:shiftcount("2025-04"),39:A("2026-03"),40:R(customergroup(mtd(q(40)),"thân thiết"),T(mtd(q(40)))),41:price_effect("Bò lúc lắc khoai tây","2025-11-14",7),42:final_debt("2026-07-22","top",5),43:top(week(q(43)),"customer","SUM(amount)",5,table="orders"),44:A(week(q(44))),45:threshold("2026-05",9),46:R(channel("2026-01","store"),T("2026-01")),47:staff(mtd(q(47)),"NV001"),48:daily("2025-07",38000000),49:stock_value(),50:imports(mtd(q(50))),51:union(channel("2025-06","store"),channel("2025-06","phone")),52:C(ytd(q(52))),53:shiftcount("2025-10"),54:final_debt("2026-07-22","ages"),55:top("2026-01","customer","COUNT(*)",table="orders"),56:threshold("2025-11",8),57:None,58:union(T("2025-03"),T("2025-04"),T("2025-05")),59:shift("2026-01",6),60:T(recent(q(60),30)),61:staff("2026-05","NV005"),62:threshold("2026-02",5,pct=True),63:top("2025-09","customer","COUNT(*)",table="orders"),64:"SELECT customer FROM orders WHERE day BETWEEN '2025-07-01' AND '2025-09-30' AND cancel=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY COUNT(*) DESC,customer_id LIMIT 1",65:revgroup("2025-11","chiên xào"),66:None,67:best_month(["2026-02","2026-03","2026-04"]),68:T(ytd(q(68))),69:staff("2025-08","NV002"),70:threshold("2025-05",172,"product","COUNT(DISTINCT oid)","sales"),71:threshold("2025-07",6,pct=True),72:increasing(["2025-06","2025-07","2025-08"]),73:C(recent(q(73),30)),74:cancelled(mtd(q(74)),True),75:best_month(["2026-04","2026-05","2026-06"]),76:A("2025-05"),77:A("2025-09"),78:shiftdiff(week(q(78))),79:sharegroup("2026-05","bia"),80:cp("2025-02","2025-01"),81:final_debt("2026-07-22","customers"),82:A(week(q(82))),83:threshold("2025-10",8),84:cp(mtd(q(84)),prior_mtd(q(84))),85:threshold("2025-04",157,"product","COUNT(DISTINCT oid)","sales"),86:cp("2026-04","2026-03"),87:customergroup("2026-03","thân thiết"),88:cancelled("2025-08",True),89:T(ytd(q(89))),90:T("2025-09"),91:T("2025-08"),92:price_effect("Mực chiên nước mắm","2025-05-29",14),93:final_debt("2026-07-22","sum",age=10),94:T("2025-10","product='Canh chua cá lóc'"),95:top("2025-10","day","SUM(amount)"),96:increasing(["2025-09","2025-10","2025-11"]),97:final_debt("2026-07-22"),98:big("2025-07",1000000)}


def best_month(ms):
    return "SELECT m FROM ("+union(*(f"SELECT {lit(m)} m,({total(m)}) v" for m in ms))+") ORDER BY v DESC,m LIMIT 1"
def increasing(ms):
    return f"SELECT (({total(ms[1])})>({total(ms[0])})) AND (({total(ms[2])})>({total(ms[1])}))"
def debt_result(kind="sum",k=5,age=None):
    if kind=="top":return f"SELECT customer khach_hang,SUM(remaining) so_tien_no FROM debt WHERE remaining>0 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY so_tien_no DESC,customer_id LIMIT {k}"
    if kind=="customers":return "SELECT COUNT(DISTINCT customer_id) FROM debt WHERE remaining>0"
    if kind=="ages":return union(*(f"SELECT COALESCE(SUM(remaining),0) FROM debt WHERE remaining>0 AND {w}" for w in ["age BETWEEN 0 AND 7","age BETWEEN 8 AND 15","age>15"]))
    return "SELECT COALESCE(SUM(remaining),0) FROM debt WHERE remaining>0"+(f" AND age>{age}" if age is not None else "")
def final_debt(d,kind="sum",k=5,age=None):
    return f"WITH debt AS (SELECT *,CAST(julianday({lit(d)})-julianday(day) AS INTEGER) age FROM orders WHERE cancel=0 AND payment NOT IN ('cod') AND channel NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND day<={lit(d)}) "+debt_result(kind,k,age)
def payment_debt(d,kind="sum",k=5,age=None):
    return f"WITH debt AS (SELECT o.oid,o.day,o.customer_id,o.customer,o.total,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<={lit(d)}),0) remaining,CAST(julianday({lit(d)})-julianday(o.day) AS INTEGER) age FROM orders o WHERE o.day<={lit(d)} AND cancel=0 AND payment!='cod' AND channel NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace')) "+debt_result(kind,k,age)


def commerce_plans(b,qs):
    q=lambda i:qs[i];T=total;C=count;A=avg;R=ratio;D=change
    if b=="dev_009":
        T=lambda p:total(p,table="orders")
        return {0:C(today(q(0))),1:T(today(q(1))),2:T(today(q(2),-1)),3:C(today(q(3),-1)),4:T(today(q(4),-1)),5:C(("2025-10-01","2025-12-31")),6:top("2025-08","day","SUM(amount)",table="orders"),7:C(("2025-01-01","2025-03-31")),8:C(today(q(8),-1)),9:T("2025-05"),10:C(today(q(10),-1)),11:C(("2026-01-01","2026-03-31")),12:T("2025-02"),13:T(today(q(13),-1)),14:T(("2026-01-01","2026-03-31")),15:T(today(q(15))),16:T("2026-03"),17:T(("2025-04-01","2025-06-30")),18:T(("2025-01-01","2025-03-31")),19:top("2025-01","day","SUM(amount)",table="orders"),20:top("2025-06","day","SUM(amount)",table="orders")}
    cp=lambda a,b:D(T(a),T(b))
    group=lambda p,g:T(p,"customer_group="+lit(g))
    channel=lambda p,c:T(p,"channel="+lit(c))
    collect=lambda p:f"SELECT COALESCE(SUM(p.amount),0) FROM payments p JOIN orders o USING(oid) WHERE o.cancel=0 AND o.payment='debt' AND p.day>o.day AND {period(p,'p.day')}"
    return {0:T(("2025-10-01","2025-12-31")),1:group("2026-04","sỉ"),2:cp("2026-02","2026-01"),3:collect("2025-12"),4:cancelled("2026-06"),5:T(today(q(5),-1),"unit='gói'",measure="qty"),6:union(channel("2026-01","store"),channel("2026-01","phone")),7:cancelled("2026-07",True),8:T("2026-01","product='Bao tay bao chân sơ sinh set 3 đôi'"),9:top("2025-09","day","SUM(amount)"),10:A("2026-02"),11:R(T("2025-06","category='bỉm tã'"),T("2025-06")),12:top("2025-08","day","COUNT(*)",table="orders"),13:T("2025-09","product='Nước giặt xả D-nee 3000ml'"),14:C(("2025-07-01","2025-09-30")),15:T(today(q(15),-1)),16:cp("2026-05","2025-05"),17:cp("2026-06","2025-06"),18:A("2025-12"),19:cancelled("2025-11"),20:R(T("2025-07","payment='transfer'"),T("2025-07")),21:cancelled("2026-06",True),22:union(T(mtd(q(22)),"payment='cash'"),T(mtd(q(22)),"payment='ewallet'")),23:payment_debt(q(23)["as_of_date"],"customers"),24:collect("2025-07"),25:None,26:T(today(q(26),-1)),27:T(today(q(27))),28:cp("2025-12","2025-11"),29:group("2026-04","thân thiết"),30:R(group("2026-08","thân thiết"),T("2026-08")),31:T("2025-05","category='bình sữa'"),32:top("2026-05","customer","SUM(amount)",table="orders"),33:C(today(q(33),-1)),34:payment_debt(q(34)["as_of_date"],"top",5),35:A("2025-11"),36:collect("2025-11"),37:T(today(q(37),-1)),38:cancelled("2025-06",True),39:cancelled("2026-04"),40:R(T("2026-05","category='ăn dặm'"),T("2026-05")),41:T("2026-08"),42:payment_debt(q(42)["as_of_date"],"top",3),43:cp("2026-07","2025-07"),44:T(today(q(44),-1),"unit='gói'",measure="qty"),45:T("2026-01","product='Trái cây nghiền HiPPiS Organic 100g'"),46:payment_debt(q(46)["as_of_date"]),47:top("2025-07",k=5),48:C(today(q(48),-1)),49:cp("2025-07","2025-06"),50:C(("2026-04-01","2026-06-30")),51:T(("2026-01-01","2026-03-31")),52:T("2026-04"),53:C(today(q(53),-1)),54:T("2025-10"),55:C(today(q(55))),56:top("2025-07","day","SUM(amount)"),57:top("2025-11"),58:R(group("2025-12","sỉ"),T("2025-12"))}


def phone_debt(d,kind="sum"):
    return f"""WITH balances AS (
      SELECT c.oid,c.day,c.customer_id,c.customer,c.initial-COALESCE((SELECT SUM(p.amount) FROM credit_payments p WHERE p.oid=c.oid AND p.day<={lit(d)}),0) remaining
      FROM credit c JOIN orders o USING(oid) WHERE c.day<={lit(d)} AND o.cancel=0
      UNION ALL
      SELECT c.oid,c.day,c.customer_id,c.customer,c.total-c.upfront-COALESCE((SELECT SUM(p.amount) FROM installment_payments p WHERE p.oid=c.oid AND p.day<={lit(d)}),0) remaining
      FROM contracts c JOIN orders o USING(oid) WHERE c.day<={lit(d)} AND o.cancel=0
    ),debt AS (SELECT *,CAST(julianday({lit(d)})-julianday(day) AS INTEGER) age FROM balances)
    """+debt_result(kind)


def installments(d,kind="sum",customer=None):
    expr="c.total-c.upfront" if kind in ["sum","customer"] else f"COALESCE((SELECT SUM(s.amount) FROM schedule s WHERE s.oid=c.oid AND s.due<{lit(d)}),0)"
    cte=f"WITH balances AS (SELECT c.*,MAX(({expr})-COALESCE((SELECT SUM(p.amount) FROM installment_payments p WHERE p.oid=c.oid AND p.day<={lit(d)}),0),0) remaining FROM contracts c JOIN orders o USING(oid) WHERE c.day<={lit(d)} AND o.cancel=0) "
    if kind=="overdue_customers":return cte+"SELECT COUNT(DISTINCT customer_id) FROM balances WHERE remaining>0"
    return cte+"SELECT COALESCE(SUM(remaining),0) FROM balances"+(" WHERE customer_id="+lit(customer) if customer else "")


def phone_plans(b,qs):
    q=lambda i:qs[i];T=total;C=count;A=avg;D=change;R=ratio
    qty=lambda p,w="1=1":T(p,w,measure="qty")
    phones="category IN ('máy mới','máy cũ')"
    traded=lambda p:total(p,table="orders",measure="trade_in")
    payable=lambda p:total(p,table="orders",measure="payable")
    if b=="dev_011":
        return {0:C(today(q(0),-1)),1:traded(mtd(q(1))),2:qty(mtd(q(2)),"model='Xiaomi Redmi Note 14'"),3:top("2025-11","day","SUM(amount)"),4:top("2026-01"),5:C(("2025-10-01","2025-12-31")),6:C(("2026-01-01","2026-03-31")),7:C(today(q(7),-1)),8:T(("2025-07-01","2025-09-30")),9:T("2026-03","category='máy mới'"),10:payable("2025-06"),11:C(today(q(11))),12:traded("2025-06"),13:T(today(q(13),-1)),14:traded("2025-11"),15:T("2026-07","product='Củ sạc nhanh 20W Type-C'"),16:C(today(q(16),-1)),17:qty("2026-06","model='Samsung Galaxy A56 5G'"),18:qty("2026-05",phones),19:payable(mtd(q(19))),20:qty(mtd(q(20)),"category='máy cũ'"),21:T("2026-01","product='Giá đỡ điện thoại để bàn'"),22:T("2025-06","category='máy cũ'"),23:qty("2025-06",phones),24:qty("2026-06","category='máy cũ'"),25:top("2026-07"),26:T("2026-06"),27:top("2026-04","day","SUM(amount)"),28:qty("2025-10","product='Thẻ nhớ microSD 64GB'"),29:qty(mtd(q(29)),"model='iPhone 16 Pro Max'"),30:qty("2025-07",phones),31:qty("2026-04","category='máy cũ'"),32:T(today(q(32))),33:T("2025-07"),34:T("2025-11"),35:T(today(q(35))),36:payable("2025-12"),37:T(today(q(37),-1)),38:T(today(q(38),-1)),39:T("2025-09","category='phụ kiện'")}
    warranty=lambda p:f"SELECT COUNT(*) FROM warranty WHERE {period(p)}"
    newshare=lambda p:R(T(p,"category='máy mới'"),T(p,phones))
    tradeshare=lambda p:R(C(p,"trade_in>0"),C(p))
    avgphone=lambda p:f"SELECT ROUND(1.0*SUM(amount)/SUM(qty),0) FROM sales WHERE {period(p)} AND valid=1 AND {phones}"
    avpay=lambda p:A(p,measure="payable")
    due=lambda i,c:f"SELECT COUNT(*) FROM schedule JOIN contracts USING(oid) WHERE due<={lit(q(i)['as_of_date'])} AND customer_id={lit(c)}"
    sold_warranty=lambda p,d:f"SELECT COUNT(DISTINCT w.imei) FROM sales s JOIN warranty w ON instr('/'||replace(s.imei,' ','')||'/', '/'||w.imei||'/')>0 WHERE {period(p,'s.day')} AND s.valid=1 AND w.day<={lit(d)}"
    tet=("2026-02-10","2026-02-26")
    return {0:installments(q(0)["as_of_date"]),1:traded("2025-09"),2:D(T(mtd(q(2))),T(prior_mtd(q(2)))),3:traded("2026-02"),4:due(4,"ta_dung_long"),5:installments(q(5)["as_of_date"],"overdue_customers"),6:D(T("2026-03"),T("2026-02")),7:R(warranty(("2026-07-01","2026-09-30")),qty(("2026-07-01","2026-09-30"),phones)),8:T("2026-02","product='Củ sạc nhanh 25W Samsung'"),9:T(ytd(q(9))),10:T(ytd(q(10))),11:qty("2025-08","category='máy cũ'"),12:installments(q(12)["as_of_date"],"overdue_customers"),13:C("2026-05","amount>=340000"),14:tradeshare("2026-04"),15:newshare("2026-04"),16:qty("2025-08",phones),17:None,18:qty(mtd(q(18)),"model='iPhone 13'"),19:installments(q(19)["as_of_date"],"customer","ong_hieu_anh"),20:top(("2026-01-01","2026-03-31"),"model","SUM(qty)",3,phones),21:newshare(mtd(q(21))),22:payable("2026-02"),23:top(tet),24:A(week(q(24))),25:installments(q(25)["as_of_date"]),26:installments(q(26)["as_of_date"],"overdue_customers"),27:warranty(("2026-01-01","2026-03-31")),28:installments(q(28)["as_of_date"],"customer","ngo_nam_ngan"),29:tradeshare(mtd(q(29))),30:D(T("2025-08"),T("2025-07")),31:installments(q(31)["as_of_date"],"overdue"),32:price_effect("Cáp Type-C sang Lightning 1m","2025-12-01",14),33:payable("2025-12"),34:top("2026-01","model","SUM(qty)",3,phones),35:payable(mtd(q(35))),36:R(qty("2025-10","product LIKE 'Samsung %' AND "+phones),qty("2025-10",phones)),37:None,38:sold_warranty("2025-08",q(38)["as_of_date"]),39:A(week(q(39))),40:traded("2025-08"),41:due(41,"trieu_thu_trang"),42:avgphone(mtd(q(42))),43:f"SELECT model FROM warranty WHERE {period(('2026-04-01','2026-06-30'))} GROUP BY model ORDER BY COUNT(*) DESC,model LIMIT 1",44:avpay("2025-08"),45:D(T(tet),T(("2026-01-24","2026-02-09"))),46:warranty(("2025-10-01","2025-12-31")),47:installments(q(47)["as_of_date"],"overdue"),48:sold_warranty("2026-07",q(48)["as_of_date"]),49:installments(q(49)["as_of_date"],"overdue"),50:qty("2026-01","product='Ốp lưng silicon iPhone'"),51:union(T("2026-07"),T("2026-08"),T("2026-09")),52:top("2026-02",where="category='máy mới'"),53:avgphone("2025-12"),54:T(tet),55:avpay("2026-06"),56:phone_debt(q(56)["as_of_date"]),57:qty("2026-01","model='Xiaomi Redmi Note 14'"),58:installments(q(58)["as_of_date"],"customer","luong_khoa_hoang"),59:avpay("2026-08"),60:phone_debt(q(60)["as_of_date"],"ages"),61:T("2026-01"),62:phone_debt(q(62)["as_of_date"],"customers")}


def repair_plans(qs):
    q=lambda i:qs[i]
    t=lambda p,w="1=1":total(p,w,"repairs",valid=False)
    c=lambda p,w="1=1":count(p,w,"repairs",False)
    av=lambda p:f"SELECT ROUND(AVG(amount),0) FROM repairs WHERE {period(p)} AND amount>0"
    best=lambda p,measure:f"SELECT name FROM repairs JOIN staff USING(mechanic) WHERE {period(p)} GROUP BY mechanic ORDER BY {measure} DESC,name LIMIT 1"
    commission=lambda p:f"SELECT name tho,ROUND(SUM(amount)*rate/100.0,0) hoa_hong FROM repairs JOIN staff USING(mechanic) WHERE {period(p)} GROUP BY mechanic ORDER BY hoa_hong DESC,name"
    distinct=lambda p,m:f"SELECT COUNT(DISTINCT plate) FROM repairs WHERE {period(p)} AND model={lit(m)}"
    repeats=lambda p:f"SELECT COUNT(*) FROM (SELECT plate FROM repairs WHERE {period(p)} AND amount>0 GROUP BY plate HAVING COUNT(*)>=2)"
    weekday=lambda p,w:f"SELECT ROUND(1.0*(SELECT COUNT(*) FROM repairs WHERE {period(p)} AND strftime('%w',day)='{w}')/NULLIF((SELECT COUNT(*) FROM calendar WHERE {period(p, 'date')} AND strftime('%w',date)='{w}'),0),2)"
    day=lambda p:f"SELECT day FROM repairs WHERE {period(p)} GROUP BY day ORDER BY SUM(amount) DESC,day LIMIT 1"
    return {0:f"SELECT ROUND(SUM(amount)*rate/100.0,0) FROM repairs JOIN staff USING(mechanic) WHERE {period('2025-08')} AND mechanic='phuc'",1:av("2026-02"),2:t(mtd(q(2)),"mechanic='an'"),3:distinct(mtd(q(3)),"SH Mode"),4:change(t("2025-08"),t("2025-07")),5:commission("2026-07"),6:commission("2026-03"),7:t(("2026-04-01","2026-06-30")),8:c(mtd(q(8))),9:t("2026-02"),10:f"SELECT model FROM repairs WHERE {period('2025-10')} GROUP BY model ORDER BY SUM(amount) DESC,model LIMIT 1",11:c("2025-08","mechanic='dat'"),12:av("2025-08"),13:None,14:best("2026-03","COUNT(*)"),15:best("2026-02","SUM(amount)*rate"),16:day("2025-10"),17:c("2026-02"),18:t(today(q(18),-1)),19:day("2026-01"),20:day("2026-08"),21:c("2025-08","warranty=0 AND work LIKE '%dien%'"),22:t(("2025-07-01","2025-09-30")),23:weekday("2026-03",3),24:distinct("2026-01","Air Blade"),25:ratio(c(("2025-10-01","2025-12-31"),"warranty=1"),c(("2025-10-01","2025-12-31"),"amount>0")),26:t(today(q(26))),27:t(today(q(27),-1)),28:c("2025-09","warranty=0 AND (work LIKE '%lap%' OR work LIKE '%hop_so%')"),29:repeats("2025-10"),30:c("2026-05","mechanic='phuc'"),31:weekday(mtd(q(31)),2),32:change(t("2026-07"),t("2026-06")),33:c(mtd(q(33)),"mechanic='an'"),34:best("2025-09","COUNT(DISTINCT day)"),35:best("2026-03","SUM(amount)"),36:t("2026-04","mechanic='duc'"),37:best(mtd(q(37)),"COUNT(*)"),38:best("2026-04","SUM(amount)"),39:distinct("2025-12","Wave Alpha"),40:repeats(("2025-09-01","2025-11-30")),41:c(mtd(q(41)),"warranty=0 AND instr('_'||work||'_', '_va_')>0"),42:commission("2025-11"),43:c(("2026-04-01","2026-06-30"),"warranty=1"),44:change(t("2026-04"),t("2026-03")),45:t("2026-05"),46:c("2026-08","warranty=1"),47:av("2026-01"),48:t("2026-07","mechanic='dat'"),49:t("2025-11")}


def baby_plans(qs):
    q=lambda i:qs[i];T=total;C=count;A=avg;R=ratio;D=change
    cp=lambda i:D(T(mtd(q(i))),T(prior_mtd(q(i))))
    qty=lambda p,w:T(p,w,measure="qty")
    diaper="category='bỉm tã' AND unit='bịch'"
    dq=lambda p,w="1=1":qty(p,diaper+" AND "+w)
    share=lambda p,w:R(dq(p,w),dq(p))
    daily=lambda p,n:f"SELECT COUNT(*) FROM (SELECT day,SUM(amount) v FROM sales WHERE {period(p)} AND valid=1 GROUP BY day) WHERE v>={n}"
    extra=lambda p,m:total(p,table="orders",measure=m)
    voucher=lambda p:extra(p,"-voucher")
    channel=lambda p,c:T(p,"channel="+lit(c))
    return {0:T("2026-06","category='đồ dùng'"),1:cp(1),2:T("2025-08"),3:T(ytd(q(3))),4:top("2026-03","brand","SUM(qty)",where="category='sữa bột' AND size='Số 2'"),5:T(ytd(q(5))),6:C("2025-05","amount>=760000"),7:voucher("2026-06"),8:None,9:qty(mtd(q(9)),"category='sữa bột' AND size='Số 4' AND unit='lon'"),10:qty(mtd(q(10)),"category='sữa bột' AND size='Số 2' AND unit='lon'"),11:T("2026-06"),12:daily("2026-06",15000000),13:cp(13),14:R(T("2026-06","category='sữa bột'"),T("2026-06")),15:A("2026-06"),16:extra("2026-05","shipping"),17:D(T("2026-06"),T("2026-05")),18:dq("2026-05","size='Size XL'"),19:price_effect("Phô mai Con Bò Cười hộp 8 miếng","2025-06-07",30),20:extra("2026-06","shipping"),21:A(week(q(21))),22:T(ytd(q(22))),23:voucher("2025-12"),24:f"SELECT COUNT(*) FROM (SELECT DISTINCT pid FROM sales WHERE day<{lit(recent(q(24),7)[0])} AND valid=1 EXCEPT SELECT pid FROM sales WHERE {period(recent(q(24),7))} AND valid=1)",25:None,26:C("2025-07","amount>=780000"),27:T(week(q(27))),28:voucher(mtd(q(28))),29:dq(mtd(q(29)),"size='Size L'"),30:share(mtd(q(30)),"brand='Bobby'"),31:share(mtd(q(31)),"size='Size XL'"),32:share("2026-01","size='Size NB'"),33:union(T("2026-01"),T("2026-02"),T("2026-03")),34:share(mtd(q(34)),"brand='Moony'"),35:union(channel("2026-05","Sàn TMĐT"),channel("2026-05","Zalo")),36:dq("2026-05","size='Size M'"),37:cp(37),38:T("2026-06","category='bình sữa'"),39:R(channel("2025-11","Tại tiệm"),T("2025-11")),40:T(recent(q(40),30)),41:daily("2025-09",15000000),42:None,43:C("2026-06","amount>=450000"),44:extra(mtd(q(44)),"shipping"),45:extra("2026-06","-points"),46:share("2026-02","brand='Huggies'"),47:count("2026-05",table="members",valid=False),48:top(week(q(48)),"customer","SUM(amount)",5,table="orders"),49:T("2025-12"),50:share(mtd(q(50)),"size='Size M'"),51:A(week(q(51))),52:union(T("2025-05"),T("2025-06"),T("2025-07")),53:R(channel(mtd(q(53)),"Sàn TMĐT"),T(mtd(q(53)))),54:union(T("2025-09"),T("2025-10"),T("2025-11")),55:daily("2025-12",18000000),56:A(week(q(56)))}
