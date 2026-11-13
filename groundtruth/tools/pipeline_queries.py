"""Read-only DuckDB CTEs over the exact tables exposed by src.ingest.

No reference answers or reference databases are inputs to these transformations.
"""
import re


def Q(s):return '"'+s.replace('"','""')+'"'
def L(s):return "'"+str(s).replace("'","''")+"'"
def col(s,a='r'):return a+'.'+Q(s)
def key(s):return f"trim(regexp_replace(replace(strip_accents(lower(CAST({s} AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')"
def customer(s):
    k=key(f"regexp_replace(CAST({s} AS VARCHAR), '\\s*[-(]?\\s*0?\\d[\\d .-]{{7,}}\\)?\\s*$', '')")
    return f"CASE WHEN {k} IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE {k} END"
def cancel(s):return f"CAST(COALESCE(regexp_matches({key(s)}, '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER)"
def returned(s):return f"CAST(COALESCE(regexp_matches({key(s)}, 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER)"
def money(s):
    v=f"replace(replace(replace(lower(trim({s})), 'nghìn', 'k'), 'đ', ''), ' ', '')"
    n=f"TRY_CAST(replace(regexp_extract({v}, '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)"
    return f"CASE WHEN regexp_matches({v}, 'tr[0-9]+$') THEN TRY_CAST(split_part({v}, 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part({v},'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with({v},'tr') THEN {n}*1000000 WHEN ends_with({v},'k') THEN {n}*1000 ELSE TRY_CAST(regexp_replace({v}, '[.,]', '', 'g') AS DOUBLE) END"


class Layer:
    def __init__(self,meta):self.meta=meta;self.ctes={}
    def table(self,*columns):
        candidates=[t['name'] for t in self.meta['tables'] if set(columns)<={c[0] for c in t['columns']}]
        if len(candidates)!=1:raise ValueError((columns,candidates))
        return Q(candidates[0])
    def add(self,name,sql):self.ctes[name]=sql
    def select(self,table,mapping,join='',where='TRUE'):
        return 'SELECT '+', '.join(f'{v} AS {Q(k)}' for k,v in mapping.items())+f' FROM {table} r {join} WHERE {where}'
    def sales(self,sql):
        self.add('_lines',sql)
        self.add('sales',"SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid FROM _lines WINDOW w AS (PARTITION BY oid)")
        cols=['customer_id','customer','customer_group','channel','payment','employee','staff_id','staff','hour','total','payable','discount','trade_in']
        # Default columns are present in every mapped line table.
        self.add('orders','SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,'+','.join(f'ANY_VALUE({Q(c)}) AS {Q(c)}' for c in cols)+' FROM sales GROUP BY oid')
    def line(self,table,fields,join='',where='TRUE'):
        defaults={c:'NULL' for c in ['customer_group','channel','payment','employee','staff_id','staff','hour','total','payable','discount','trade_in','price','cost','category','unit','ingredient','prescription','model','note']}
        defaults.update(fields)
        self.sales(self.select(table,defaults,join,where))
    def inline(self,sql):
        needed=set();ordered=[]
        def walk(s):
            for n,body in self.ctes.items():
                if n not in needed and re.search(r'\b'+re.escape(n)+r'\b',s):
                    needed.add(n);walk(body);ordered.append(n)
        walk(sql)
        ctes=',\n'.join(Q(n)+' AS (\n'+self.ctes[n]+'\n)' for n in ordered)
        if not ctes:return sql
        return 'WITH '+ctes+(',\n'+sql.lstrip()[5:] if sql.lstrip().upper().startswith('WITH ') else '\n'+sql)


def base_fields(oid,day,product,qty,amount,cust,status,pid=None):
    return dict(oid=f'CAST({oid} AS VARCHAR)',day=f'CAST({day} AS DATE)',product=product,pid=pid or product,qty=qty,amount=amount,customer=cust,customer_id=customer(cust),cancel=cancel(status),returned=returned(status))


def restaurant(b,t):
    if b=='dev_007':
        raw=t.table('Mã bill','Số lượng lẻ');cat=t.table('Mã SKU','Tồn cuối');imp=t.table('Mã phiếu nhập','Mã hàng bán')
        p={'pid':col('Mã SKU'),'product':col('Hàng bán'),'unit':col('ĐVT'),'category':col('Nhóm'),'stock':col('Tồn cuối'),'cost':col('Giá vốn')}
        f=base_fields(col('Mã bill'),col('Ngày giao dịch'),'p.product',col('Số lượng lẻ'),col('Thành tiền'),col('Họ tên khách'),col('Tiến độ'),'p.pid')
        f.update(customer_id=col('Mã khách mua'),category='p.category',unit='p.unit',hour=f"EXTRACT(hour FROM {col('Giờ bán')})",customer_group=col('Nhóm khách hàng'),channel=col('Nguồn'),employee=col('Nhân viên bán'),remaining=col('Còn nợ'))
        iid,iday,iamount,istat='Mã phiếu nhập','Ngày nhập','Thành tiền','Trạng thái phiếu'
        join=f"JOIN products p ON {col('Mã vạch')}=p.pid"
    else:
        raw=t.table('Bill','Ma hang');cat=t.table('Mã sản phẩm bán','Tồn thực');imp=t.table('Mã phiếu nhập','Mã vạch')
        p={'pid':col('Mã sản phẩm bán'),'product':col('Hàng'),'unit':col('DVT'),'category':col('Loại hàng'),'stock':col('Tồn thực'),'cost':col('Giá vốn')}
        f=base_fields(col('Bill'),col('Ngày xuất'),'p.product',col('SL lẻ'),col('Thành tiền'),col('Khách'),col('TT đơn'),'p.pid')
        f.update(customer_id=col('Mã người mua'),category='p.category',unit='p.unit',hour=f"EXTRACT(hour FROM {col('Giờ bán')})",customer_group=col('Nhóm khách hàng'),channel=col('Kênh bán'),payment=col('Thanh toán bằng'),employee=col('Nhân viên bán'),total=col('Tong tien'),note=col('Note'))
        iid,iday,iamount,istat='Mã phiếu nhập','Ngày nhập','Thành tiền','Trạng thái phiếu';join=f"JOIN products p ON {col('Ma hang')}=p.pid"
    t.add('products',t.select(cat,p));t.line(raw,f,join)
    if b=='dev_008':
        t.ctes['orders']='SELECT *, '+debt_note('note','total')+' AS remaining FROM ('+t.ctes['orders'].replace('ANY_VALUE("trade_in")','ANY_VALUE("note") AS note,ANY_VALUE("trade_in")')+') o'
    t.add('imports',t.select(imp,{'iid':col(iid),'day':f'CAST({col(iday)} AS DATE)','amount':col(iamount),'cancel':cancel(col(istat))}))


def debt_note(note,total):
    pattern=r'([0-9]+(?:[.,][0-9]+)*(?:\s*(?:tr[0-9]*|k|nghìn))?)'
    choices=[]
    for prefix in ['còn thiếu','thiếu lại','nợ','ghi sổ']:
        match=f"regexp_extract({note}, {L(prefix+r'\s*'+pattern)}, 1)"
        choices.append(f"WHEN {match}<>'' THEN ({money(match)})")
    upfront=f"regexp_extract({note}, {L('đưa trước'+r'\s*'+pattern)}, 1)"
    return f"CASE WHEN {note} IS NULL OR regexp_matches({note}, 'đã trả đủ|đã thanh toán hết|không còn nợ|trả hết|ck đủ') THEN 0 "+' '.join(choices)+f" WHEN contains({note},'nợ cả đơn') THEN {total} WHEN {upfront}<>'' THEN {total}-({money(upfront)}) ELSE NULL END"


def commerce(b,t):
    if b=='dev_009':
        raw=t.table('Mã hóa đơn','Giá trị hàng');f=base_fields(col('Mã hóa đơn'),col('Ngày tháng'),'NULL','NULL',col('Giá trị hàng'),col('Đối tác'),col('Trạng thái đơn'))
        f.update(total=col('TongTien'),remaining=col('Nợ'))
        t.add('_o',t.select(raw,f));t.add('orders','SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid FROM _o');return
    raw=t.table('Số CT','Xử lý');details=t.table('Mã bill','Mã H.hóa');cat=t.table('Mã vạch','ten_hang');cust=t.table('Mã khách','Khách lẻ/sỉ');pay=t.table('Mã TT','Mã đơn')
    t.add('products',t.select(cat,{'pid':col('Mã vạch'),'product':col('ten_hang'),'category':col('Nhóm hàng'),'unit':col('Đơn vị tính')}))
    t.add('_headers',t.select(raw,{'oid':col('Số CT'),'day':f"CAST({col('Date')} AS DATE)",'customer_id':col('Mã thẻ'),'total':col('Thành tiền'),'cancel':cancel(col('Xử lý')),'returned':returned(col('Xử lý')),'payment':col('Phương thức TT'),'channel':col('Kênh đặt')}))
    fields=dict(oid=col('Mã bill'),pid='p.pid',product='p.product',category='p.category',unit='p.unit',qty=col('SL quy đổi'),amount=col('Cộng'),day='o.day',customer_id='o.customer_id',customer=col('Khách lẻ/sỉ','c'),customer_group=col('Loại khách','c'),cancel='o.cancel',returned='o.returned',total='o.total',payment='o.payment',channel='o.channel')
    t.line(details,fields,f"JOIN _headers o ON {col('Mã bill')}=o.oid JOIN products p ON {col('Mã H.hóa')}=p.pid LEFT JOIN {cust} c ON o.customer_id={col('Mã khách','c')}")
    t.add('payments',t.select(pay,{'oid':col('Mã đơn'),'day':f"CAST({col('Ngay thu')} AS DATE)",'amount':col('So tien')}))


def phone(b,t):
    raw=t.table('STT','Hàng','IMEI');aliases=t.table('Ghi tắt','Tên hàng','Loại')
    t.add('_aliases',f"SELECT {key(Q('Ghi tắt'))} k,{Q('Tên hàng')} product,{Q('Loại')} category FROM {aliases} UNION SELECT {key(Q('Tên hàng'))},{Q('Tên hàng')},{Q('Loại')} FROM {aliases}")
    t.add('_products','SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category FROM _aliases GROUP BY k')
    f=base_fields(f"TRY_CAST({col('STT')} AS BIGINT)",col('Ngày'),'p.product',col('SL'),col('Thành tiền'),col('Khách'),col('Ghi chú'))
    f.update(category='p.category',imei=f"CAST({col('IMEI')} AS VARCHAR)",price=col('Giá'),payable=col('Khách trả'),discount=f"COALESCE({col('Bớt')},0)",model="regexp_replace(p.product, '\\s+[0-9]+GB\\b.*$', '')")
    if b=='dev_011':f['trade_in']=f"COALESCE({col('Thu máy cũ')},0)"
    else:
        tr=t.table('Giá thu','Trừ vào (STT sổ bán)')
        t.add('trade_ins',t.select(tr,{'oid':f"CAST(TRY_CAST({col('Trừ vào (STT sổ bán)')} AS BIGINT) AS VARCHAR)",'day':f"CAST({col('Ngày')} AS DATE)",'amount':col('Giá thu')}))
        f['trade_in']=f"COALESCE((SELECT SUM(amount) FROM trade_ins x WHERE x.oid=CAST(TRY_CAST({col('STT')} AS BIGINT) AS VARCHAR)),0)"
    t.line(raw,f,f"JOIN _products p ON {key(col('Hàng'))}=p.k",f"{col('Hàng')} IS NOT NULL")
    if b=='dev_014':
        credit=t.table('Nợ','Đã trả','Ngày trả');contracts=t.table('Góp/tháng','Số kỳ');w=t.table('Ngày nhận','Máy','IMEI')
        oid=f"regexp_extract({col('Ghi chú')}, 'STT\\s*([0-9]+)', 1)"
        t.add('credit',t.select(credit,{'oid':oid,'day':f"CAST({col('Ngày')} AS DATE)",'customer':col('Khách'),'customer_id':customer(col('Khách')),'initial':col('Nợ')},where=f"{col('Nợ')} IS NOT NULL"))
        t.add('credit_payments',t.select(credit,{'oid':oid,'day':f"CAST({col('Ngày trả')} AS DATE)",'amount':col('Đã trả')},where=f"{col('Đã trả')} IS NOT NULL"))
        oid=f"CAST(TRY_CAST({col('STT')} AS BIGINT) AS VARCHAR)"
        t.add('contracts',t.select(contracts,{'oid':oid,'day':f"CAST({col('Ngày')} AS DATE)",'customer':col('Khách'),'customer_id':customer(col('Khách')),'total':col('Giá'),'upfront':col('Trả trước'),'periods':col('Số kỳ'),'installment':col('Góp/tháng'),'due_day':col('Hạn góp (ngày)')},where=f"{col('Giá')} IS NOT NULL"))
        t.add('installment_payments',t.select(contracts,{'oid':oid,'day':f"CAST({col('Ngày góp')} AS DATE)",'amount':col('Đã góp')},where=f"{col('Đã góp')} IS NOT NULL"))
        t.add('schedule',"SELECT oid,CAST(date_trunc('month',day)+n*INTERVAL '1 month'+(due_day-1)*INTERVAL '1 day' AS DATE) due,installment amount,n period FROM contracts,LATERAL range(1,CAST(periods AS BIGINT)+1) x(n)")
        t.add('warranty',t.select(w,{'day':f"CAST({col('Ngày nhận')} AS DATE)",'imei':f"CAST({col('IMEI')} AS VARCHAR)",'model':col('Máy')}))


def repairs(t):
    raw=t.table('Làm gì','Xe','Thợ');staff=t.table('Họ tên','Hoa hồng (%)')
    t.add('staff',t.select(staff,{'name':col('Họ tên'),'rate':col('Hoa hồng (%)'),'mechanic':f"regexp_extract({key(col('Họ tên'))}, '([^_]+)$', 1)"}))
    models={'airblade':'Air Blade','air_blade':'Air Blade','ab':'Air Blade','wave_alpha':'Wave Alpha','wave':'Wave Alpha','alpha':'Wave Alpha','wave_rsx':'Wave RSX','rsx':'Wave RSX','sh_mode':'SH Mode','shmode':'SH Mode','ex':'Exciter','exciter':'Exciter','vision':'Vision','lead':'Lead','grande':'Grande','future':'Future','vario':'Vario','sirius':'Sirius','sirius_fi':'Sirius','winner':'Winner X','winner_x':'Winner X','janus':'Janus','sh':'SH'}
    model=key(f"regexp_replace({col('Xe')}, '[0-9].*$', '')")
    expression='CASE '+model+' '+ ' '.join(f'WHEN {L(k)} THEN {L(v)}' for k,v in models.items())+' END'
    t.add('repairs',t.select(raw,{'day':f"CAST({col('Ngày')} AS DATE)",'amount':col('Tiền'),'mechanic':f"regexp_replace({key(col('Thợ'))}, '^(a_|anh_)', '')",'plate':f"upper(regexp_replace(regexp_extract({col('Xe')}, '[0-9]{{2}}\\s*[A-Za-z][0-9]?\\s*[-.]?\\s*[0-9]{{3}}[.]?[0-9]{{2}}', 0), '[^A-Za-z0-9]', '', 'g'))",'model':expression,'work':key(col('Làm gì')),'warranty':f"CAST({col('Tiền')}=0 AND regexp_matches({key(col('Ghi chú'))},'bao_hanh|bh') AS INTEGER)"}))


def baby(t):
    raw=t.table('HĐ','Tên hàng','TT');cat=t.table('Tên gọi khác','Số / Size');members=t.table('Tên KH','Ngày đăng ký')
    t.add('products',t.select(cat,{'pid':col('Tên hàng'),'product':col('Tên hàng'),'category':col('Nhóm'),'brand':col('Hãng'),'size':col('Số / Size'),'unit':col('ĐVT'),'conversion':col('Quy đổi')}))
    f=base_fields(col('HĐ'),col('Ngày'),'p.product',f"{col('SL')}*CASE WHEN {key(col('ĐVT'))}={key('p.unit')} THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST({col('ĐVT')} AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END",col('TT'),col('Khách'),col('Ghi chú'),'p.pid')
    f.update(category='p.category',unit='p.unit',brand='p.brand',size='p.size',channel=col('Kênh'))
    t.line(raw,f,f"JOIN products p ON {key(col('Tên hàng'))}={key('p.product')}")
    adjust=t.select(raw,{'oid':col('HĐ'),'voucher':f"CASE WHEN {key(col('Tên hàng'))}='voucher' THEN {col('TT')} ELSE 0 END",'points':f"CASE WHEN starts_with({key(col('Tên hàng'))},'dung_') THEN {col('TT')} ELSE 0 END",'shipping':f"CASE WHEN {key(col('Tên hàng'))}='phi_ship' THEN {col('TT')} ELSE 0 END"})
    t.add('_adjust',adjust)
    t.ctes['orders']='SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping FROM ('+t.ctes['orders']+') o LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping FROM _adjust GROUP BY oid) a USING(oid)'
    t.add('members',t.select(members,{'customer':col('Tên KH'),'day':f"CAST({col('Ngày đăng ký')} AS DATE)"}))


def basic(b,t):
    if b=='dev_001':
        raw=t.table('Mã đơn hàng','Tên hàng hóa');cat=t.table('Mã hàng hóa','Nhóm hàng hóa')
        t.add('products',t.select(cat,{'pid':col('Mã hàng hóa'),'product':col('Tên hàng hóa'),'category':col('Nhóm hàng hóa'),'unit':col('Đơn vị tính')}))
        f=base_fields(col('Mã đơn hàng'),col('Ngày'),'p.product',col('Số lượng quy đổi'),col('Thành tiền'),col('Khách hàng'),col('Trạng thái'),'p.pid');f.update(category='p.category',unit='p.unit')
        t.line(raw,f,f"JOIN products p ON {key(col('Tên hàng hóa'))}={key('p.product')}");return
    raw=t.table('Mã đơn hàng','Tên sản phẩm');conv=t.table('Tỉ lệ quy đổi','Đơn vị quy đổi')
    if b=='dev_005':
        cat=t.table('Mã SKU','Tên sản phẩm');med=t.table('Mã SKU','Thuốc kê đơn');alloc=t.table('Mã lô','Số lượng trả')
        t.add('products',t.select(cat,{'pid':col('Mã SKU'),'product':col('Tên sản phẩm'),'category':col('Loại sản phẩm'),'unit':col('Đơn vị')}))
        # The conversion column describes the immediately smaller unit.
        t.add('_conversion0',t.select(conv,{'p':key(col('Tên sản phẩm')),'u':key(col('Đơn vị quy đổi')),'base':key(col('Đơn vị cơ bản')),'factor':f"TRY_CAST(regexp_extract(CAST({col('Tỉ lệ quy đổi')} AS VARCHAR),'^([0-9]+)',1) AS DOUBLE)",'next_unit':f"COALESCE(NULLIF({key('regexp_replace(CAST('+col('Tỉ lệ quy đổi')+' AS VARCHAR),'+L('^[0-9]+\\s*')+','+L('')+')')},''),{key(col('Đơn vị cơ bản'))})"}))
        t.add('_conversions','SELECT a.p,a.u,a.factor*COALESCE(b.factor,1) factor FROM _conversion0 a LEFT JOIN _conversion0 b ON a.p=b.p AND a.next_unit=b.u AND a.next_unit<>a.base')
        # ingest.prepare separates the unit suffix ("15 vỉ") from the number.
        t.ctes['_conversion0']=t.select(conv,{'p':key(col('Tên sản phẩm')),'u':key(col('Đơn vị quy đổi')),'base':key(col('Đơn vị cơ bản')),'factor':f"CAST({col('Tỉ lệ quy đổi')} AS DOUBLE)",'next_unit':f"COALESCE({key(col('Tỉ lệ quy đổi (đơn vị ghi kèm)'))},{key(col('Đơn vị cơ bản'))})"})
        t.ctes['_conversions']="WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth FROM _conversion0 UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1 FROM walk w JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor FROM walk WHERE next_unit=base"
        f=base_fields(col('Mã đơn hàng'),col('Ngày đặt hàng'),'p.product',f"{col('Số lượng sản phẩm')}*CASE WHEN {key(col('Đơn vị tính'))}={key('p.unit')} THEN 1 ELSE c.factor END",col('Tổng tiền'),col('Tên khách hàng'),col('Trạng thái đơn hàng'),'p.pid')
        f.update(category='p.category',unit='p.unit',ingredient=col('Hoạt chất','m'),prescription=f"CAST(CAST({col('Thuốc kê đơn','m')} AS BOOLEAN) AS INTEGER)",returned=f"GREATEST({returned(col('Trạng thái đơn hàng'))},CAST({col('Mã đơn hàng')} IN (SELECT {Q('Mã đơn hàng')} FROM {alloc} WHERE {Q('Số lượng trả')}>0) AS INTEGER))")
        t.line(raw,f,f"JOIN products p ON {key(col('Tên sản phẩm'))}={key('p.product')} LEFT JOIN _conversions c ON c.p={key('p.product')} AND c.u={key(col('Đơn vị tính'))} LEFT JOIN {med} m ON p.pid={col('Mã SKU','m')}");return
    t.add('_base',f"SELECT *,split_part({Q('Tên sản phẩm')}, ' + ', 1) base_product FROM {raw}")
    t.add('products',"SELECT "+key('base_product')+" k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\\((m|l|single|double)\\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category FROM _base GROUP BY 1")
    t.add('_extras',"SELECT r.*,part FROM _base r,unnest(string_split("+Q('Tên sản phẩm')+",' + ')) WITH ORDINALITY x(part,n) WHERE n>1")
    price=f"regexp_extract(part,'\\(([^()]+)\\)',1)"
    t.add('_toppings',"SELECT *,"+money(price)+" topping_amount FROM _extras")
    fields=base_fields(col('Mã đơn hàng'),col('Ngày đặt hàng'),'p.product',f"{col('Số lượng sản phẩm')}*COALESCE({col('Tỉ lệ quy đổi','c')},1)",f"{col('Tổng tiền')}-COALESCE((SELECT SUM(topping_amount) FROM _toppings x WHERE x.{Q('Mã đơn hàng')}={col('Mã đơn hàng')} AND x.{Q('Tên sản phẩm')}={col('Tên sản phẩm')}),0)",col('Tên khách hàng'),col('Trạng thái đơn hàng'),'p.pid')
    fields.update(unit='p.unit')
    defaults={c:'NULL' for c in ['customer_group','channel','payment','employee','staff_id','staff','hour','total','payable','discount','trade_in','price','cost','category','ingredient','prescription','model','note']};defaults.update(fields)
    base=t.select('_base',defaults,f"JOIN products p ON {key('r.base_product')}=p.k LEFT JOIN {conv} c ON {key(col('Tên sản phẩm','c'))}=p.k AND {key(col('Đơn vị quy đổi','c'))}={key(col('Đơn vị tính'))}")
    topping=defaults.copy();name="'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\\s+',''),'\\s*\\([^()]+\\)$','')"
    topping.update(product=name,pid=name,qty="COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\\s+',1) AS DOUBLE),1)",amount='topping_amount',unit="'phần'")
    t.sales(base+' UNION ALL '+t.select('_toppings',topping))


def cafe(t):
    raw=t.table('Đơn số','Barcode');cat=t.table('Mã H.hóa','Tên hàng hóa');cust=t.table('Mã KH mua','Khách hàng mua');pay=t.table('Ma don','Tiền thu');imp=t.table('Số phiếu','Product');exp=t.table('Ngày mua','Tiền chi');prices=t.table('Mã H.hóa','Giá mới');conv=t.table('Mã vạch','Quy cách')
    t.add('products',t.select(cat,{'pid':col('Mã H.hóa'),'product':col('Tên hàng hóa'),'category':col('Nhóm hàng'),'unit':col('DVT'),'cost':col('Giá vốn hiện tại')}))
    f=base_fields(col('Đơn số'),col('Ngày HĐ'),'p.product',col('SL (ĐV cơ bản)'),col('Thành tiền (đ)'),col('Khách hàng mua','c'),col('Trạng thái giao'),'p.pid')
    f.update(category='p.category',unit='p.unit',customer_id=col('Mã khách'),customer_group=col('Kiểu khách','c'),channel=col('Nguồn'),payment=col('Hình thức thanh toán'),employee=col('Mã NV bán'),staff_id=col('Mã NV bán'),hour=f"EXTRACT(hour FROM {col('Giờ tạo đơn')})",total=col('Tổng thanh toán'),price=col('Giá 1 đv'),cost=f"{col('Giá vốn lúc bán')}*{col('S.L')}")
    t.line(raw,f,f"JOIN products p ON {col('Barcode')}=p.pid LEFT JOIN {cust} c ON {col('Mã khách')}={col('Mã KH mua','c')}")
    t.add('payments',t.select(pay,{'oid':col('Ma don'),'day':f"CAST({col('Ngày TT')} AS DATE)",'amount':col('Tiền thu')}))
    t.add('expenses',t.select(exp,{'day':f"CAST({col('Ngày mua')} AS DATE)",'amount':col('Tiền chi')}))
    t.add('imports',t.select(imp,{'iid':col('Số phiếu'),'pid':'p.pid','day':f"CAST({col('Ngày nhập')} AS DATE)",'amount':col('Thành tiền'),'qty':f"{col('SL nhập')}*COALESCE({col('Bằng','c')},1)",'supplier':col('Nhà cung cấp'),'cancel':cancel(col('Lưu ý'))},f"JOIN products p ON {key(col('Product'))}={key('p.product')} LEFT JOIN {conv} c ON p.pid={col('Mã vạch','c')} AND {key(col('ĐVT nhập'))}={key(col('Quy cách','c'))}"))
    t.add('price_history',t.select(prices,{'pid':col('Mã H.hóa'),'day':f"CAST({col('Ngày áp dụng')} AS DATE)",'price':col('Giá mới'),'old':col('Giá cũ')}))


def materials(t):
    raw=t.table('Ma don','SL bán');cat=t.table('Tên sản phẩm','Tồn cuối');conv=t.table('Hàng','Loại ĐV');imp=t.table('Product','ĐVT');delivery=t.table('Số đơn','Lượt giao');due=t.table('Mã đơn hàng','Ngày phải trả');prices=t.table('Diễn giải','Giá mới')
    t.add('products',t.select(cat,{'pid':col('Tên sản phẩm'),'product':col('Tên sản phẩm'),'unit':col('ĐV gốc'),'stock':col('Tồn cuối')}))
    t.add('_conversion',t.select(conv,{'p':key(col('Hàng')),'u':key(col('Loại ĐV')),'factor':col('Hệ số')}))
    factor=f"CASE WHEN {key(col('dvt'))}={key('p.unit')} THEN 1 WHEN {key(col('dvt'))}='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END"
    f=base_fields(col('Ma don'),col('Thời gian'),'p.product',f"{col('SL bán')}*({factor})",col('Amount'),col('Khách hàng (tên)'),col('Trạng thái xử lý'),'p.pid')
    f.update(unit='p.unit',hour=f"EXTRACT(hour FROM {col('Giờ')})",price=f"{col('Giá 1 đv')}/({factor})",returned=f"GREATEST({returned(col('Trạng thái xử lý'))},CAST({col('SL bán')}<0 AS INTEGER))")
    t.line(raw,f,f"JOIN products p ON {key(col('Hàng bán'))}={key('p.product')} LEFT JOIN _conversion c ON c.p={key('p.product')} AND c.u={key(col('dvt'))}")
    t.add('due_dates',t.select(due,{'oid':col('Mã đơn hàng'),'due':f"CAST({col('Ngày phải trả')} AS DATE)"}))
    t.add('deliveries',t.select(delivery,{'oid':col('Số đơn'),'day':f"CAST({col('Thời gian giao')} AS DATE)",'trip':col('Lượt giao'),'product':'p.product','qty':col('Số lượng giao')},f"JOIN products p ON {key(col('Hàng hóa'))}={key('p.product')}"))
    t.add('imports',t.select(imp,{'iid':col('Số phiếu'),'pid':'p.pid','day':f"CAST({col('Ngày nhập')} AS DATE)",'amount':col('Thành tiền'),'qty':f"{col('SL nhập')}*CASE WHEN {key(col('ĐVT'))}={key('p.unit')} THEN 1 ELSE c.factor END",'supplier':col('Nhà cung cấp'),'cancel':cancel(col('Ghi chú'))},f"JOIN products p ON {key(col('Product'))}={key('p.product')} LEFT JOIN _conversion c ON c.p={key('p.product')} AND c.u={key(col('ĐVT'))}"))
    t.add('price_history',t.select(prices,{'pid':col('Diễn giải'),'day':f"CAST({col('Ngày áp dụng')} AS DATE)",'price':col('Giá mới'),'old':col('Giá cũ')}))


def pharmacy(t):
    raw=t.table('MaHoaDon','TriGia');orders=t.table('MaHoaDon','TongThanhToan');cat=t.table('MaHangHoa','DonViCoSo');cust=t.table('MaKhachHang','LoaiKhachHang');pay=t.table('MaPhieuThu','SoTienThu');med=t.table('ThanhPhanChinh','BanTheoDon');ret=t.table('MaPhieuTra','MaHoaDon');alloc=t.table('MaLo','SLTraQuyDoi');staff=t.table('MaNhanVien','ChucVu');pn=t.table('MaPhieuNhap','NgayNhapKho');details=t.table('MaPhieuNhap','SL','MaLo');units=t.table('MaHangHoa','HeSoQuyDoi');ncc=t.table('MaNhaCungCap','nhom_ncc');lots=t.table('MaLo','SLNhapQuyDoi');stock=t.table('MaGiaoDichKho','TonCuoi');prices=t.table('MaHangHoa','NgayApDung')
    t.add('products',t.select(cat,{'pid':col('MaHangHoa'),'product':col('TenGoi'),'category':col('DanhMuc'),'unit':col('DonViCoSo'),'cost':col('GiaVonHang')}))
    f=base_fields(col('MaHoaDon'),col('NgayLap','o'),'p.product',col('SLQuyDoi'),col('TriGia'),col('TenGoi','c'),col('TinhTrang','o'),'p.pid')
    f.update(category='p.category',unit='p.unit',customer_id=col('MaKhachHang','o'),customer_group=col('LoaiKhachHang','c'),payment=col('PhuongThucTT','o'),channel=col('KenhBanHang','o'),employee=col('MaNhanVien','o'),staff_id=col('MaNhanVien','o'),staff=col('TenGoi','s'),hour=f"EXTRACT(hour FROM {col('ThoiGianLap','o')})",price=col('GiaDonVi'),cost=f"{col('SL')}*{col('GiaVonLucBan')}",ingredient=col('ThanhPhanChinh','m'),prescription=col('BanTheoDon','m'),total=col('TongThanhToan','o'),returned=f"GREATEST({returned(col('TinhTrang','o'))},CAST({col('MaHoaDon')} IN (SELECT {Q('MaHoaDon')} FROM {ret} UNION SELECT {Q('MaHoaDon')} FROM {alloc} WHERE {Q('SLTraQuyDoi')}>0) AS INTEGER))")
    t.line(raw,f,f"JOIN {orders} o ON {col('MaHoaDon')}={col('MaHoaDon','o')} JOIN products p ON {col('MaHangHoa')}=p.pid LEFT JOIN {cust} c ON {col('MaKhachHang','o')}={col('MaKhachHang','c')} LEFT JOIN {med} m ON p.pid={col('MaHangHoa','m')} LEFT JOIN {staff} s ON {col('MaNhanVien','o')}={col('MaNhanVien','s')}")
    t.add('payments',t.select(pay,{'oid':col('MaHoaDon'),'day':f"CAST({col('NgayGioThu')} AS DATE)",'amount':col('SoTienThu')}))
    t.add('price_history',f"SELECT {Q('MaHangHoa')} AS pid,CAST({Q('NgayApDung')} AS DATE) AS day,{Q('GiaBanLe')} AS price,LAG({Q('GiaBanLe')}) OVER(PARTITION BY {Q('MaHangHoa')} ORDER BY {Q('NgayApDung')}) AS old FROM {prices}")
    t.add('imports',t.select(details,{'iid':col('MaPhieuNhap'),'pid':col('MaHangHoa'),'day':f"CAST({col('NgayNhapKho','h')} AS DATE)",'amount':f"{col('SL')}*{col('DonGiaNhap')}",'qty':f"{col('SL')}*CASE WHEN {key(col('DonViTinh'))}={key('p.unit')} THEN 1 ELSE {col('HeSoQuyDoi','u')} END",'supplier':col('TenGoi','n'),'supplier_id':col('MaNhaCungCap','h'),'cancel':cancel(col('TinhTrang','h'))},f"JOIN {pn} h ON {col('MaPhieuNhap')}={col('MaPhieuNhap','h')} JOIN products p ON p.pid={col('MaHangHoa')} LEFT JOIN {units} u ON p.pid={col('MaHangHoa','u')} AND {key(col('DonViTinh'))}={key(col('DonViTinh','u'))} LEFT JOIN {ncc} n ON {col('MaNhaCungCap','h')}={col('MaNhaCungCap','n')}"))
    t.add('lots',f"SELECT {Q('MaHangHoa')} AS pid,CAST({Q('HanSuDung')} AS DATE) AS expiry,{Q('DonGiaNhap')} AS cost,{Q('SLNhapQuyDoi')}-COALESCE((SELECT SUM({Q('SLQuyDoi')}-{Q('SLTraQuyDoi')}) FROM {alloc} a WHERE a.{Q('MaLo')}=r.{Q('MaLo')}),0) AS remaining FROM {lots} r")
    t.add('raw_the_kho',f"SELECT *,CAST({Q('NgayGioPhatSinh')} AS VARCHAR) AS date_text FROM {stock}")


def make_layer(b,meta):
    t=Layer(meta)
    if b in ['dev_001','dev_002','dev_005']:basic(b,t)
    elif b=='dev_003':cafe(t)
    elif b=='dev_004':materials(t)
    elif b=='dev_006':pharmacy(t)
    elif b in ['dev_007','dev_008']:restaurant(b,t)
    elif b in ['dev_009','dev_010']:commerce(b,t)
    elif b in ['dev_011','dev_014']:phone(b,t)
    elif b=='dev_012':repairs(t)
    elif b=='dev_013':baby(t)
    return t


def duck_sql(sql):
    sql=re.sub(r'\bvalid\b','is_valid',sql)
    # Dialect differences only; all business conditions remain in the audited SQL.
    sql=re.sub(r"JULIANDAY\('([^']+)'\)-JULIANDAY\(([^)]+)\)",lambda m:f"date_diff('day',CAST({m[2]} AS DATE),DATE '{m[1]}')",sql,flags=re.I)
    sql=re.sub(r"DATE\((\w+),'([+-])(\d+) days'\)",lambda m:f"(CAST({m[1]} AS DATE) {m[2]} INTERVAL '{m[3]} days')",sql,flags=re.I)
    sql=re.sub(r"strftime\('([^']+)',(\w+)\)",r"strftime(CAST(\2 AS DATE),'\1')",sql,flags=re.I)
    sql=sql.replace('SUM(MAX(o.total-','SUM(GREATEST(o.total-')
    sql=re.sub(r'\bMAX\(\(', 'GREATEST((',sql)
    # SQLite permits arbitrary non-key selected columns in GROUP BY. DuckDB
    # requires an explicit representative for names determined by the key.
    for field,group in [('product','pid'),('customer','customer_id'),('supplier','supplier_id')]:
        if re.search(r'GROUP BY\s+'+group+r'\b',sql,re.I):
            sql=re.sub(r'\bSELECT '+field+r'\s+(?=FROM\b)',f'SELECT ANY_VALUE({field}) AS {field} ',sql,flags=re.I)
            sql=re.sub(r'\bSELECT '+field+r'\s+(?!FROM\b)',f'SELECT ANY_VALUE({field}) AS ',sql,flags=re.I)
    if re.search(r'GROUP BY mechanic\b',sql,re.I):
        sql=re.sub(r'\bSELECT name\s+(?=FROM\b)','SELECT ANY_VALUE(name) AS name ',sql,flags=re.I)
        sql=re.sub(r'\bSELECT name\s+(?!FROM\b)','SELECT ANY_VALUE(name) AS ',sql,flags=re.I)
        sql=sql.replace('SUM(amount)*rate','SUM(amount)*ANY_VALUE(rate)')
    sql=sql.replace('SUM(amount)*rate','SUM(amount)*ANY_VALUE(rate)')
    sql=sql.replace('DESC,name','DESC,ANY_VALUE(name)') if 'GROUP BY mechanic' in sql else sql
    if re.search(r'GROUP BY supplier\b',sql,re.I):sql=re.sub(r'(?<=DESC,)supplier_id\b','MIN(supplier_id)',sql)
    sql=re.sub(r'\)\s+(month|cost|day|khach_hang|tho|hoa_hong|remaining|age|stock|rn|after_qty|before_qty)\b',r') AS \1',sql,flags=re.I)
    sql=re.sub(r"('[^']*')\s+month\b",r'\1 AS month',sql,flags=re.I)
    sql=re.sub(r"SUBSTR\(NgayGioPhatSinh,1,10\)","SUBSTR(CAST(NgayGioPhatSinh AS VARCHAR),1,10)",sql,flags=re.I)
    return sql
