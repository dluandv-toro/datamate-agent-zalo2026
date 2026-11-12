-- Run against dev_006.sqlite, not the raw source schema.

-- q_033e37dde4d5 | Tuần này bán được tổng cộng bao nhiêu gói rồi ha?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2026-06-22' AND '2026-06-25' AND valid=1 AND unit IN ('gói');

-- q_0389b0c41da6 | Dịp Tết âm lịch 2026 có doanh thu hơn hay kém 17 ngày trước Tết bao nhiêu %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-10' AND '2026-02-26' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-24' AND '2026-02-09' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_049f0a34efdc | 02/2026 có mấy khách mua từ 4 đơn trở lên z?
SELECT COUNT(*) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id) WHERE n>=4;

-- q_052834325528 | 10/25 doanh thu ca chieu hon hay kem ca sang may %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND hour BETWEEN 14 AND 21),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_0641a621b596 | Kể giúp dthu 3 tháng liền từ T4/2025 tới T6/2025, theo thứ tự thời gian.
SELECT v FROM (SELECT '2025-04' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-05' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-06' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1) v) ORDER BY month;

-- q_0878814b6a76 | Thang nay nhap cua ncc nao nhieu tien nhat z?
SELECT supplier FROM imports WHERE day BETWEEN '2026-08-01' AND '2026-08-08' AND cancel=0 GROUP BY supplier ORDER BY SUM(amount) DESC,supplier_id LIMIT 1;

-- q_0a9819711554 | Le Son Trung T7/2026: no them bnhiu tien, tra no bnhiu?
SELECT COALESCE(SUM(MAX(o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day=o.day),0),0)),0) FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND o.day BETWEEN '2026-07-01' AND '2026-07-31' AND customer IN ('Lê Sơn Trung') UNION ALL SELECT COALESCE(SUM(p.amount),0) FROM payments p JOIN orders o USING(oid) WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2026-07-01' AND '2026-07-31' AND customer IN ('Lê Sơn Trung');

-- q_0b78b53675c1 | Tết âm lịch 2026 sp nào bán chạy nhất?
SELECT product FROM sales WHERE day BETWEEN '2026-02-10' AND '2026-02-26' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 1;

-- q_0ca19cd317cb | Kể giúp các sp còn lô tồn hết hạn trong 90 ngày tới.
SELECT product FROM lots JOIN products USING(pid) WHERE remaining>0 AND expiry BETWEEN '2026-08-08' AND '2026-11-06' GROUP BY pid ORDER BY MIN(expiry),pid;

-- q_113d86c3eb6a | Dthu th8/2025 hơn hay kém tháng trước mấy %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_169bfdcce0ae | Trong tat ca khach co mua 12/2025, khach mua it nhat 6 don chiem may phan tram?
SELECT ROUND(100.0*SUM(CASE WHEN n>=6 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id);

-- q_1c2ff6b4820f | 2/2026 hàng mô lãi gộp nhiều nhất rứa?
SELECT product FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(amount-cost) DESC,pid ASC LIMIT 1;

-- q_210d0cfc81e5 | Tinh tai ngay 08/08/2026, Berocca Performance vien sui tuyp 10 vien con lo gan het han nhat la het han ngay may?
SELECT MIN(expiry) FROM lots JOIN products USING(pid) WHERE remaining>0 AND expiry>='2026-08-08' AND product IN ('Berocca Performance viên sủi tuýp 10 viên');

-- q_29efb04a938b | Khach nu 5-2025 dong gop may phan tram tong doanh thu?
-- UNANSWERABLE: Dữ liệu không ghi giá trị cho trường gender.

-- q_2d5eb3a196b7 | Tháng 11 năm 2025 tiệm đòi được bnhiu tiền nợ từ khách mua chịu?
SELECT COALESCE(SUM(p.amount),0) FROM payments p JOIN orders o USING(oid) WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2025-11-01' AND '2025-11-30';

-- q_35c586d5d831 | Th9/2025 khách nhóm sỉ trung bình mỗi đơn bao nhiêu tiền hàng?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND customer_group IN ('sỉ') GROUP BY oid);

-- q_393267cfdee1 | Mấy lô còn tồn có hạn dùng từ 08/08/2026 tới hết 06/12/2026 đang đọng bnhiu tiền vốn ha?
SELECT ROUND(COALESCE(SUM(remaining*cost),0),0) FROM lots WHERE remaining>0 AND expiry BETWEEN '2026-08-08' AND '2026-12-06';

-- q_39abf982c56e | th7/2025 sp nao lãi gộp cao nhut z ta
SELECT product FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(amount-cost) DESC,pid ASC LIMIT 1;

-- q_3b70619cf8cc | cko e coi tổng tiền hàng kác đơn nv Từ Hùng Hằng bán trog th4/2025 jùm mik nha 🙏
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND staff IN ('Từ Hùng Hằng');

-- q_3c935a94dc79 | Đến hết 17/12/2025 chia tiền nợ còn lại theo tuổi nợ 0–7 ngày, 8–15 ngày và trên 15 ngày, từng nhóm có bao nhiêu tiền?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2025-12-17'),0) remaining,CAST(JULIANDAY('2025-12-17')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-12-17') SELECT COALESCE(SUM(CASE WHEN age BETWEEN 0 AND 7 THEN remaining ELSE 0 END),0) FROM debt WHERE remaining>0 UNION ALL SELECT COALESCE(SUM(CASE WHEN age BETWEEN 8 AND 15 THEN remaining ELSE 0 END),0) FROM debt WHERE remaining>0 UNION ALL SELECT COALESCE(SUM(CASE WHEN age>15 THEN remaining ELSE 0 END),0) FROM debt WHERE remaining>0;

-- q_411cb8ae0f94 | Lô Oresol 245 DHG hộp 20 gói gần hết hạn nhất, hsd là ngày mấy z?
SELECT MIN(expiry) FROM lots JOIN products USING(pid) WHERE remaining>0 AND expiry>='2026-08-08' AND product IN ('Oresol 245 DHG hộp 20 gói');

-- q_41a1d3818421 | Khách mua từ 6 đh trở lên chiếm bnhiu % số khách đã mua 08/2025 z?
SELECT ROUND(100.0*SUM(CASE WHEN n>=6 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id);

-- q_41e962bb640f | Tuần trước cửa hàng bán được bao nhiêu tiền nhỉ?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-02' AND '2025-06-08' AND valid=1 AND 1=1;

-- q_468d8ef6f198 | Th nay nhom khach si mua tong bnhiu dthu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-08-01' AND '2026-08-08' AND valid=1 AND customer_group IN ('sỉ');

-- q_4807f35b3b8c | 07/2025 bán được bao nhiêu miếng Băng cá nhân Urgo Transparent hộp 100 miếng?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND product IN ('Băng cá nhân Urgo Transparent hộp 100 miếng');

-- q_481401f5b908 | Tính tại ngày 08/08/2026, lô Augmentin 625mg hộp 2 vỉ x 7 viên cận date nhứt hết hạn ngày nào?
SELECT MIN(expiry) FROM lots JOIN products USING(pid) WHERE remaining>0 AND expiry>='2026-08-08' AND product IN ('Augmentin 625mg hộp 2 vỉ x 7 viên');

-- q_4838293f61b5 | Tuần rồi bình quân mỗi đơn đem dề bao nhiêu doanh thu vậy?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-04-14' AND '2025-04-20' AND valid=1 AND 1=1 GROUP BY oid);

-- q_48b77f4a1b30 | 11/2025 khách Vương Chi Hà nợ thêm bnhiu tiền, trả bớt nợ được bnhiu?
SELECT COALESCE(SUM(MAX(o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day=o.day),0),0)),0) FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND o.day BETWEEN '2025-11-01' AND '2025-11-30' AND customer IN ('Vương Chi Hà') UNION ALL SELECT COALESCE(SUM(p.amount),0) FROM payments p JOIN orders o USING(oid) WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2025-11-01' AND '2025-11-30' AND customer IN ('Vương Chi Hà');

-- q_4b2f4e1688fa | T4/2026 có mấy đơn bị huỷ ha?
SELECT SUM(cancel) FROM orders WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND 1=1;

-- q_4b3bc2d8b207 | Den het ngay 13/12/2025 tiem con bao nhieu khach no chua tra xong?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2025-12-13'),0) remaining,CAST(JULIANDAY('2025-12-13')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-12-13') SELECT COUNT(DISTINCT customer_id) FROM debt WHERE remaining>0;

-- q_4c8fda6cf0df | Tại ngày 11/05/2026 ai đang nợ tiệm nhiều nhất, cho top 3 kèm số nợ từng người nha.
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2026-05-11'),0) remaining,CAST(JULIANDAY('2026-05-11')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-05-11') SELECT customer khach_hang,SUM(remaining) so_tien_no FROM debt WHERE remaining>0 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY so_tien_no DESC,customer_id LIMIT 3;

-- q_4d20e306e0bc | Cuoi ngay hom nay co may mat hang dang chay hang?
WITH ranked AS (SELECT MaHangHoa pid,TonCuoi stock,ROW_NUMBER() OVER(PARTITION BY MaHangHoa ORDER BY NgayGioPhatSinh DESC,MaGiaoDichKho DESC) rn FROM raw_the_kho WHERE SUBSTR(NgayGioPhatSinh,1,10)<='2026-06-07') SELECT COUNT(*) FROM ranked WHERE rn=1 AND stock=0;

-- q_4e3c77d294d3 | hoi nhanh, th5/2026 dthu don ban tai quay chiem bn % tong dthu kua shop mik luon
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND channel IN ('store'))/NULLIF((SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1),0),2);

-- q_501cc0b20b1b | Kể từ ngày Acyclovir Stella kem 5% tuýp 5g tăng giá lên 18.000đ/tuýp, số tuýp bán trong 30 ngày đầu so với 30 ngày ngay trước đó nhiều hơn hay ít hơn bao nhiêu phần trăm?
WITH change(d) AS (SELECT MIN(day) FROM price_history JOIN products USING(pid) WHERE price=18000 AND price>old AND product IN ('Acyclovir Stella kem 5% tuýp 5g')),q AS (SELECT SUM(CASE WHEN day>=d AND day<DATE(d,'+30 days') THEN qty ELSE 0 END) after_qty,SUM(CASE WHEN day>=DATE(d,'-30 days') AND day<d THEN qty ELSE 0 END) before_qty FROM sales,change WHERE valid=1 AND product IN ('Acyclovir Stella kem 5% tuýp 5g')) SELECT ROUND(100.0*(after_qty-before_qty)/NULLIF(before_qty,0),2) FROM q;

-- q_51f4751e4eb3 | Th3/2026, dthu các đơn trả xi ô đi và các đơn trả ví điện tử lần lượt là bnhiu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND payment IN ('cod') UNION ALL SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND payment IN ('ewallet');

-- q_5598af728eea | Th11/2025 top 3 sp bán chạy nhất là gì z?
SELECT product FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 3;

-- q_57028085023b | Lợi nhuận gộp 2/2026 được bnhiu?
SELECT COALESCE(SUM(amount-cost),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1;

-- q_57632dfbe478 | 11-2025 tiệm bán đc bnhiu tiền?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1;

-- q_583a942f4d85 | Khách nhóm thân thiết tháng ni bìn quân mỗi đơn mua bao nhiêu tiền rứa?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2026-08-01' AND '2026-08-08' AND valid=1 AND customer_group IN ('thân thiết') GROUP BY oid);

-- q_5e7b3b2822b9 | Tu khi Hapacol 250 hop 24 goi tang gia len 2.100d/goi, so goi ban trong 7 ngay ke tu ngay tang so voi 7 ngay lien truoc nhieu hay it hon bao nhieu %?
WITH change(d) AS (SELECT MIN(day) FROM price_history JOIN products USING(pid) WHERE price=2100 AND price>old AND product IN ('Hapacol 250 hộp 24 gói')),q AS (SELECT SUM(CASE WHEN day>=d AND day<DATE(d,'+7 days') THEN qty ELSE 0 END) after_qty,SUM(CASE WHEN day>=DATE(d,'-7 days') AND day<d THEN qty ELSE 0 END) before_qty FROM sales,change WHERE valid=1 AND product IN ('Hapacol 250 hộp 24 gói')) SELECT ROUND(100.0*(after_qty-before_qty)/NULLIF(before_qty,0),2) FROM q;

-- q_60022421ae73 | Vitamin C 500mg Quapharco hop 10 vi x 10 vien thang 9 nam 2025: lay so vien nhap vo tru so vien ban ra thi duoc bao nhieu?
SELECT (SELECT COALESCE(SUM(qty),0) FROM imports JOIN products USING(pid) WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND cancel=0 AND product IN ('Vitamin C 500mg Quapharco hộp 10 vỉ x 10 viên'))-(SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND product IN ('Vitamin C 500mg Quapharco hộp 10 vỉ x 10 viên'));

-- q_611bf24dd2f9 | Xem giúp mình tháng 11/2025, nhà cung cấp uy tín của cửa hàng là ai?
-- UNANSWERABLE: Không có đánh giá uy tín nhà cung cấp.

-- q_624351bf768f | 6/2025 các đơn trả bằng chuyển khoản đem về bao nhiêu doanh thu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND payment IN ('transfer');

-- q_647711394825 | 10-2025 nhân viên Đinh Đạt Đức bán được bnhiu tiền vậy?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND staff IN ('Đinh Đạt Đức');

-- q_64e62d4bea7d | Dthu bq mỗi đơn tuần trc là bnhiu?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2026-02-23' AND '2026-03-01' AND valid=1 AND 1=1 GROUP BY oid);

-- q_682e548226be | Doanh thu 3 thang lien nhau tinh toi 3-2026, tung thang bao nhieu, xep tu thang cu toi thang gan nhat?
SELECT v FROM (SELECT '2026-01' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-02' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-03' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1) v) ORDER BY month;

-- q_68d46c34c960 | Dthu th5/2026, th6/2026, th7/2026 lần lượt bnhiu?
SELECT v FROM (SELECT '2026-05' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-06' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-07' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND valid=1 AND 1=1) v) ORDER BY month;

-- q_690a98214478 | Doanh thu thang nay so voi cung so ngay cua thang truoc tang hay giam may %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-24' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-24' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_69b7d08012e5 | Tới ngày 27/03/2026 tiền khách nợ chưa thu còn bnhiu?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2026-03-27'),0) remaining,CAST(JULIANDAY('2026-03-27')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-03-27') SELECT COALESCE(SUM(remaining),0) FROM debt WHERE remaining>0;

-- q_6c18fd06a115 | Hom nay ban duoc may don?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-06-06' AND '2025-06-06' AND valid=1 AND 1=1;

-- q_6c4f54f5fb85 | Nhung sp nao con hang trong kho co hsd tu 08/08/2026 toi het 05/01/2027 vay?
SELECT product FROM lots JOIN products USING(pid) WHERE remaining>0 AND expiry BETWEEN '2026-08-08' AND '2027-01-05' GROUP BY pid ORDER BY MIN(expiry),pid;

-- q_6cb40ee1f329 | Cho mình xem Costar Omega 3 1000mg lọ 100 viên trong T12/2025 bán được bao nhiêu lọ?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND product IN ('Costar Omega 3 1000mg lọ 100 viên');

-- q_6dc8a5070da6 | Zyrtec 10mg hộp 1 vỉ x 10 viên th7/2026 bán được tổng bn viên?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND valid=1 AND product IN ('Zyrtec 10mg hộp 1 vỉ x 10 viên');

-- q_6f0c8057ccdb | Nhập hàng T8/2025 tốn nhiêu tiền z?
SELECT COALESCE(SUM(amount),0) FROM imports WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND cancel=0;

-- q_715e9ea420ef | Th2/2026 bnhiu ngày dthu từ 8.400.000đ trở lên?
SELECT COUNT(*) FROM (SELECT day FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1 GROUP BY day HAVING SUM(amount)>=8400000);

-- q_78569aa4cbd0 | Thuốc kê đơn tháng ni, mấy % tổng doanh thu?
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-08-01' AND '2026-08-08' AND valid=1 AND COALESCE(prescription,0)=1)/NULLIF((SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-08-01' AND '2026-08-08' AND valid=1 AND 1=1),0),2);

-- q_78737a198776 | Khách có mua th5/2025, mấy % mua từ 4 đơn trở lên?
SELECT ROUND(100.0*SUM(CASE WHEN n>=4 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id);

-- q_7b45716b3dda | Tháng 6/2025 tiệm cất hàng hết tổng cộng bao nhiêu tiền?
SELECT COALESCE(SUM(amount),0) FROM imports WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND cancel=0;

-- q_7bc2b2afb992 | So voi thang truoc, doanh thu th5/2026 tang hay giam bao nhieu %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_86198c3c128b | Tuần này 5 mặt hàng nào bán chạy nhất?
SELECT product FROM sales WHERE day BETWEEN '2025-07-14' AND '2025-07-20' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 5;

-- q_8865baf2a84d | Th6/2026 dthu ca chiều so ca sáng chênh bnhiu %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND valid=1 AND hour BETWEEN 14 AND 21),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_8c88fcb609eb | Phosphalugel hộp 26 gói từ hồi lên giá 5.400 đồng/gói, 30 ngày đầu bán nhiều hay ít hơn 30 ngày liền trước bao nhiêu %, tính theo số gói?
WITH change(d) AS (SELECT MIN(day) FROM price_history JOIN products USING(pid) WHERE price=5400 AND price>old AND product IN ('Phosphalugel hộp 26 gói')),q AS (SELECT SUM(CASE WHEN day>=d AND day<DATE(d,'+30 days') THEN qty ELSE 0 END) after_qty,SUM(CASE WHEN day>=DATE(d,'-30 days') AND day<d THEN qty ELSE 0 END) before_qty FROM sales,change WHERE valid=1 AND product IN ('Phosphalugel hộp 26 gói')) SELECT ROUND(100.0*(after_qty-before_qty)/NULLIF(before_qty,0),2) FROM q;

-- q_908d0d681cd8 | 6-2026 co may ngay ban duoc tu 9.700.000 dong tro len?
SELECT COUNT(*) FROM (SELECT day FROM sales WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND valid=1 AND 1=1 GROUP BY day HAVING SUM(amount)>=9700000);

-- q_928423a8bbc6 | Dthu tháng 7/26 so với tháng 7/25 tăng hay giảm bnhiu %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_94acd8f437f4 | T5/2026 sp nao lai gop nhieu nhat?
SELECT product FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(amount-cost) DESC,pid ASC LIMIT 1;

-- q_95a45f58351b | Hnay tổng bnhiu đh z?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-05-10' AND '2025-05-10' AND valid=1 AND 1=1;

-- q_976e38598dde | Th7/2026 nhóm khách thân thiết mang về dthu bnhiu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND valid=1 AND customer_group IN ('thân thiết');

-- q_9ab76e4d9f5e | Tuần rồi 3 khách nào mua nhiều tiền nhất vậy?
SELECT customer FROM orders WHERE day BETWEEN '2025-09-15' AND '2025-09-21' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY SUM(amount) DESC,customer_id LIMIT 3;

-- q_9d8949165b5e | Khách sộp nhất tháng 5/2026 là ai?
SELECT customer FROM orders WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id HAVING COUNT(*)>=3 ORDER BY AVG(amount) DESC,customer_id LIMIT 1;

-- q_9ed7874d83b8 | quy 2/2025 doanh thu tiem minh duoc bao nhieu
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-06-30' AND valid=1 AND 1=1;

-- q_a0046e6fede0 | 2/2026 nhóm giảm đau hạ sốt dthu bnhiu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND category IN ('giảm đau hạ sốt');

-- q_a91c8a25a22f | Dthu thuốc kê đơn tháng 12 năm 2025 là bnhui?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND COALESCE(prescription,0)=1;

-- q_ae44d3539448 | T3/2026 Diệp Hồng Hồng ghi nợ thêm nhiêu, trả nợ lại nhiêu vậy?
SELECT COALESCE(SUM(MAX(o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day=o.day),0),0)),0) FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND o.day BETWEEN '2026-03-01' AND '2026-03-31' AND customer IN ('Diệp Hồng Hồng') UNION ALL SELECT COALESCE(SUM(p.amount),0) FROM payments p JOIN orders o USING(oid) WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2026-03-01' AND '2026-03-31' AND customer IN ('Diệp Hồng Hồng');

-- q_b01bee67cde2 | Hết ngày hôm nay tiệm đang đứt hàng mấy mặt hàng?
WITH ranked AS (SELECT MaHangHoa pid,TonCuoi stock,ROW_NUMBER() OVER(PARTITION BY MaHangHoa ORDER BY NgayGioPhatSinh DESC,MaGiaoDichKho DESC) rn FROM raw_the_kho WHERE SUBSTR(NgayGioPhatSinh,1,10)<='2025-10-25') SELECT COUNT(*) FROM ranked WHERE rn=1 AND stock=0;

-- q_b189b9465fe7 | 2/26 ngày nào dthu cao nhất z?
SELECT day FROM orders WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1 GROUP BY day ORDER BY SUM(amount) DESC,day LIMIT 1;

-- q_b24515210e17 | Th 6/25 lãi gộp được nhiêu vậy?
SELECT COALESCE(SUM(amount-cost),0) FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1;

-- q_b6f52d2a9ace | Chị cho em hỏi th 8/25 nhóm dụng cụ y tế bán được bao nhiêu tiền ạ?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND category IN ('dụng cụ y tế');

-- q_bb4017bc0666 | 09/2025 tỉ lệ huỷ đơn là bnhiu %?
SELECT ROUND(100.0*SUM(cancel)/NULLIF(COUNT(*),0),2) FROM orders WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND 1=1;

-- q_bbfddbd1d363 | Tính đến hết 10/10/2025, các khoản nợ có tuổi nợ quá 7 ngày còn bnhiu tiền?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2025-10-10'),0) remaining,CAST(JULIANDAY('2025-10-10')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-10-10') SELECT COALESCE(SUM(remaining),0) FROM debt WHERE remaining>0 AND age>7;

-- q_bd0fbda87c14 | Tháng 11/25 thuốc có hoạt chất Loratadin bán được bnhiu tiền?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND ingredient IN ('Loratadin');

-- q_beeab8ab97fc | Tuần trước trung bìh 1 đơn giá trị bao nhiêu?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2026-02-09' AND '2026-02-15' AND valid=1 AND 1=1 GROUP BY oid);

-- q_c0f375f0d480 | Th 5/26 co bao nhieu phan tram don bi huy vay?
SELECT ROUND(100.0*SUM(cancel)/NULLIF(COUNT(*),0),2) FROM orders WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND 1=1;

-- q_c1a3be0d7376 | Cuoi ngay 01/06/2025 tiem co may mat hang het hang?
WITH ranked AS (SELECT MaHangHoa pid,TonCuoi stock,ROW_NUMBER() OVER(PARTITION BY MaHangHoa ORDER BY NgayGioPhatSinh DESC,MaGiaoDichKho DESC) rn FROM raw_the_kho WHERE SUBSTR(NgayGioPhatSinh,1,10)<='2025-06-01') SELECT COUNT(*) FROM ranked WHERE rn=1 AND stock=0;

-- q_c3439f11c9b0 | Hàng sẽ hết hạn trong 180 ngày tới còn tồn bao nhiêu tiền vốn?
SELECT ROUND(COALESCE(SUM(remaining*cost),0),0) FROM lots WHERE remaining>0 AND expiry BETWEEN '2026-08-08' AND '2027-02-04';

-- q_c788ebe0ce0b | Th9/2025 Hagifen 400mg DHG hộp 10 vỉ x 10 viên, số viên nhập trừ số viên bán ra chênh bnhiu?
SELECT (SELECT COALESCE(SUM(qty),0) FROM imports JOIN products USING(pid) WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND cancel=0 AND product IN ('Hagifen 400mg DHG hộp 10 vỉ x 10 viên'))-(SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND product IN ('Hagifen 400mg DHG hộp 10 vỉ x 10 viên'));

-- q_ca9e9c233325 | Tháng 9/2025 tiệm thu được bao nhiêu tiền khách trả nợ cho các đơn bán thiếu?
SELECT COALESCE(SUM(p.amount),0) FROM payments p JOIN orders o USING(oid) WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2025-09-01' AND '2025-09-30';

-- q_cfa36137a14a | Th4 dthu khách nhóm thân thiết chiếm mấy phần trăm dthu cả tiệm z?
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND customer_group IN ('thân thiết'))/NULLIF((SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1),0),2);

-- q_d1e7b2bde646 | 6/2025 thuốc kê đơn đem về bao nhiêu doanh thu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND COALESCE(prescription,0)=1;

-- q_d3ed369d528c | Đếm dúp các khách còn thiếu tiền đến hết 16/11/2025 được bao nhiêu người nhé?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2025-11-16'),0) remaining,CAST(JULIANDAY('2025-11-16')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-11-16') SELECT COUNT(DISTINCT customer_id) FROM debt WHERE remaining>0;

-- q_d41b61e31b85 | Tháng 6/25, tháng 7/25 hay tháng 8/25, tháng nào dthu cao nhất?
SELECT month FROM (SELECT '2025-06' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-07' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-08' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1) v) ORDER BY v DESC,month LIMIT 1;

-- q_d721d81da2d5 | Tới hết ngày 28/12/2025, anh xem giúp em tổng tiền khách còn nợ ở các đơn đã đặt quá 7 ngày là bao nhiêu ạ?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2025-12-28'),0) remaining,CAST(JULIANDAY('2025-12-28')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-12-28') SELECT COALESCE(SUM(remaining),0) FROM debt WHERE remaining>0 AND age>7;

-- q_d76d6563e547 | 11/25 tiem lai gop bao nhieu z?
SELECT COALESCE(SUM(amount-cost),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1;

-- q_d770b2c75598 | Biosubtyl-II hộp 25 gói T11/2025: tổng gói nhập trừ tổng gói bán?
SELECT (SELECT COALESCE(SUM(qty),0) FROM imports JOIN products USING(pid) WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND cancel=0 AND product IN ('Biosubtyl-II hộp 25 gói'))-(SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND product IN ('Biosubtyl-II hộp 25 gói'));

-- q_d8706faef72f | Hqua bán được nhiêu tiền z?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-06-17' AND '2026-06-17' AND valid=1 AND 1=1;

-- q_e5fc1ce4c0a1 | hom nay doanh thu cua hang bao nhieu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-06' AND '2025-07-06' AND valid=1 AND 1=1;

-- q_e97f2c304dc0 | 3-2026 nhom ho cam cum chiem may phan tram tong doanh thu?
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND category IN ('ho cảm cúm'))/NULLIF((SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1),0),2);

-- q_ee2df6a3e957 | tíh tới ngày 8/5/2026, 3 khách nợ nhìu nhứt là ai, từg ngừi kòn nợ bnhiu giùm nhoa
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2026-05-08'),0) remaining,CAST(JULIANDAY('2026-05-08')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-05-08') SELECT customer khach_hang,SUM(remaining) so_tien_no FROM debt WHERE remaining>0 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY so_tien_no DESC,customer_id LIMIT 3;

-- q_f1c0ff1d2330 | Hết ngày 08/08/2026, hàng tồn trong kho tính giá vốn là bao nhiêu tiền?
WITH ranked AS (SELECT MaHangHoa pid,TonCuoi stock,ROW_NUMBER() OVER(PARTITION BY MaHangHoa ORDER BY NgayGioPhatSinh DESC,MaGiaoDichKho DESC) rn FROM raw_the_kho WHERE SUBSTR(NgayGioPhatSinh,1,10)<='2026-08-08') SELECT ROUND(COALESCE(SUM(stock*cost),0),0) FROM ranked JOIN products USING(pid) WHERE rn=1 AND stock>0;

-- q_f20f4f3ec923 | 5-2025 tiệm bán ra bnhiu viên Panadol 500mg hộp 10 vỉ x 12 viên?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND product IN ('Panadol 500mg hộp 10 vỉ x 12 viên');

-- q_f264ab49a2c8 | Nature's Bounty Vitamin E 400 IU chai 30 viên T5/2026 bán được mấy chai?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND product IN ('Nature''s Bounty Vitamin E 400 IU chai 30 viên');

-- q_f823bf8a8442 | Doanh thu T10/2025 được bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1;

-- q_f9182884552a | Tien hang nhap vo thang nay tong la bao nhieu z?
SELECT COALESCE(SUM(amount),0) FROM imports WHERE day BETWEEN '2026-08-01' AND '2026-08-08' AND cancel=0;

-- q_f9912ee059c9 | Th6/2026 các đơn nhân viên Võ Trung Hoa bán cộng lại được bnhiu tiền hàng?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND valid=1 AND staff IN ('Võ Trung Hoa');

-- q_f9f2c930f630 | 7 ngày gần nhất cửa hàng bán được mấy đơn?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2026-03-17' AND '2026-03-23' AND valid=1 AND 1=1;

-- q_fa1084dc1d3f | Bà bầu dùng Acemuc Kids 200mg hộp 30 gói được không?
-- UNANSWERABLE: Dữ liệu bán hàng không ghi chỉ định hoặc an toàn dùng thuốc trong thai kỳ.

-- q_fb409424a396 | nè mik hỏi xíu, hiện kòn bn lô chua ban het mà hạn dùng rơi zô 120 ngay toi
SELECT COUNT(*) FROM lots WHERE remaining>0 AND expiry BETWEEN '2026-08-08' AND '2026-12-06';

-- q_fbaf2023cfb6 | Thang 6 nam 2025 nhap ve bnhiu vien Tiffy Dey hop 25 vi x 4 vien?
SELECT COALESCE(SUM(qty),0) FROM imports JOIN products USING(pid) WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND cancel=0 AND product IN ('Tiffy Dey hộp 25 vỉ x 4 viên');

-- q_fbe115817066 | Tính tới ngày 16/06/2025, còn bnhiu khách thiếu tiền tiệm z?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2025-06-16'),0) remaining,CAST(JULIANDAY('2025-06-16')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-06-16') SELECT COUNT(DISTINCT customer_id) FROM debt WHERE remaining>0;

-- q_fc8cdf9ab156 | Tháng 10 năm 2025 có mấy đơn tiền hàng từ 280.000đ trở lên vậy?
SELECT COUNT(*) FROM (SELECT oid FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1 GROUP BY oid HAVING SUM(amount)>=280000);

-- q_ff354156a3c4 | Dthu nhóm khách sỉ chiếm mấy % tổng dthu tháng 6/26?
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND valid=1 AND customer_group IN ('sỉ'))/NULLIF((SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND valid=1 AND 1=1),0),2);

-- q_ffd749264313 | Doanh thu tháng 9/2025 so dới tháng trước lên hay xuống bao nhiêu % dậy?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;