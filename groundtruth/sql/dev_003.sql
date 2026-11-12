-- Run against dev_003.sqlite, not the raw source schema.

-- q_01ac0fc9f2a2 | Tuần rồi trung bình mổi đơn quán bán được nhiêu tiền vậy?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2026-08-10' AND '2026-08-16' AND valid=1 AND 1=1 GROUP BY oid);

-- q_06dfe652d857 | Lãi ròng của quán trong 10/2025 là bao nhiêu?
SELECT (SELECT COALESCE(SUM(amount-cost),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1)-COALESCE((SELECT SUM(amount) FROM expenses WHERE day BETWEEN '2025-10-01' AND '2025-10-31'),0);

-- q_07ceefc30333 | T4/2026 tính cả tháng thì sp nào lãi gộp nhiều nhất?
SELECT product FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(amount-cost) DESC,pid ASC LIMIT 1;

-- q_08b923f3c5c5 | Xem giúp mình tháng 12/2025, nhà cung cấp chính của cửa hàng là ai?
SELECT supplier FROM imports WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND cancel=0 GROUP BY supplier ORDER BY COUNT(DISTINCT iid) DESC,supplier LIMIT 1;

-- q_09542f67d04a | Dthu bình quân mỗi đơn tuần trước là bnhiu z?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2026-03-23' AND '2026-03-29' AND valid=1 AND 1=1 GROUP BY oid);

-- q_0cb6a1a6f1ef | Th6/2025 ai là khách mua nhiềuđơn nhất quán z?
SELECT customer FROM orders WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY COUNT(*) DESC,customer_id LIMIT 1;

-- q_101e84f9b702 | trog tháng 6 wán mik lãi gộp đc bnhiu dzạ 🤔
SELECT COALESCE(SUM(amount-cost),0) FROM sales WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND valid=1 AND 1=1;

-- q_10a0c4fec3d2 | Từ th5/2025 đến th7/2025 dthu tháng sau có luôn hơn tháng trước hông?
WITH m AS (SELECT '2025-05' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-06' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-07' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END FROM x;

-- q_12d78074f059 | Khách nhóm thân thiết tháng 12/2025 mua trung bình bao nhiêu tiền hàng mỗi đơn?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND customer_group IN ('thân thiết') GROUP BY oid);

-- q_1341cdede99a | T5/2025 co may mat hang nam trong it nhat 122 don khac nhau?
SELECT COUNT(*) FROM (SELECT pid FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1 AND product!='Phí phục vụ' GROUP BY pid HAVING COUNT(DISTINCT oid)>=122);

-- q_1602cfcc7d42 | 3/2026 quán bán được mấy ly size M nè?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND LOWER(product) LIKE '%(m)';

-- q_16fc554b8db0 | Th7/2026 ca sáng có tổng cộng mấy đơn?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND valid=1 AND hour BETWEEN 6 AND 13;

-- q_188436bf8db3 | Quý 2/2025 quán có tổng cộng bao nhiêu đơn hàng?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-06-30' AND valid=1 AND 1=1;

-- q_1a5c000274ee | Tuan nay quan ban duoc may don roi?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-11-03' AND '2025-11-09' AND valid=1 AND 1=1;

-- q_1c0ec38b3d82 | Dịp Tết 2026 quán có doanh thu bao nhiêu thế?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-10' AND '2026-02-26' AND valid=1 AND 1=1;

-- q_27b5996a5f4c | 7 ngay qua tinh ca hom nay ban duoc may don?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-10-03' AND '2025-10-09' AND valid=1 AND 1=1;

-- q_28f2fdb96198 | Doanh thu của nhân viên mã NV005 tháng 3/2026 là bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND staff_id IN ('NV005');

-- q_29f0281751c0 | 7/25 nhóm nước ép chiếm mấy % dthu cả quán?
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND category IN ('nước ép'))/NULLIF((SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1),0),2);

-- q_2c8d4481ca57 | Dịp Tết âm lịch 2026 so với 17 ngày trước Tết, dthu cao hay thấp hơn mấy %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-10' AND '2026-02-26' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-24' AND '2026-02-09' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_2fba3cf485d7 | So với cùng tháng năm rồi, doanh thu tháng 5/2026 của quán thay đổi mấy %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_30934dcc3831 | Tu dau nam den hom nay quan ban duco bao nhieu tien roi z?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-02-18' AND valid=1 AND 1=1;

-- q_30f08ce67f3e | check jum th6/2025 wan mik nhap hang cuar ncc nao nhiu tien nhut do ha
SELECT supplier FROM imports WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND cancel=0 GROUP BY supplier ORDER BY SUM(amount) DESC,supplier LIMIT 1;

-- q_31ee2863c718 | Cho em hỏi từ đầu năm đến hết hôm nay quán đã có tổng cộng bao nhiêu đơn hàng ạ?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-03-24' AND valid=1 AND 1=1;

-- q_32201ceda2ad | Tổng dthu th3/2025 của quán là nhiêu z?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1;

-- q_36f612a6b301 | Th4/2025 rieng ca chieu ban duoc tong bao nhieu tien vay?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND hour BETWEEN 14 AND 21;

-- q_373a4857ee55 | Thang 3 nam 2025 co may ngay quan ban duoc tu 7.600.000 dong tro len?
SELECT COUNT(*) FROM (SELECT day FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1 GROUP BY day HAVING SUM(amount)>=7600000);

-- q_383e2d2f282a | T6/2025 mặt hàng mô cho lời nhiều nhất?
SELECT product FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(amount-cost) DESC,pid ASC LIMIT 1;

-- q_38c42c83e2ff | Nhóm đá xay th5/2025 chiếm bao nhiêu phần trăm doanh thu của quán ạ?
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND category IN ('đá xay'))/NULLIF((SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1),0),2);

-- q_39b7dafd15a3 | 5-2025 quan ban ra bao nhieu ly size L, cong het cac mon?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND LOWER(product) LIKE '%(l)';

-- q_3d231754f550 | So với tháng ngay trước đó, dthu th4/2026 lên xuống mấy % vậy?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_3e30ac2f9cc9 | Đến hết ngày 15/05/2026, cửa hàng còn bao nhiêu khách hàng chưa trả hết nợ?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2026-05-15'),0) remaining,CAST(JULIANDAY('2026-05-15')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-05-15') SELECT COUNT(DISTINCT customer_id) FROM debt WHERE remaining>0;

-- q_3f0d7d1b1eb1 | 9/2025 khach Ha Duy Trung no them bao nhieu tien, tra bot duoc bao nhieu?
SELECT COALESCE(SUM(MAX(o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day=o.day),0),0)),0) FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND o.day BETWEEN '2025-09-01' AND '2025-09-30' AND customer IN ('Hà Duy Trung - 0938 711 545') UNION ALL SELECT COALESCE(SUM(p.amount),0) FROM payments p JOIN orders o USING(oid) WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2025-09-01' AND '2025-09-30' AND customer IN ('Hà Duy Trung - 0938 711 545');

-- q_403bdc83bc9c | Top 5 khách hàng có công nợ lớn nhất đến hết ngày 12/05/2026 và số nợ của từng người?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2026-05-12'),0) remaining,CAST(JULIANDAY('2026-05-12')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-05-12') SELECT customer khach_hang,SUM(remaining) so_tien_no FROM debt WHERE remaining>0 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY so_tien_no DESC,customer_id LIMIT 5;

-- q_4217e6c4305e | Th11/2025 Bánh tiramisu bán đc mấy cái?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND product IN ('Bánh tiramisu');

-- q_42f82d1abde5 | Th1/2026 so don ca chieu cao hay thap hon ca sang bao nhieu %?
WITH a(v) AS (SELECT COUNT(*) FROM orders WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND hour BETWEEN 14 AND 21),b(v) AS (SELECT COUNT(*) FROM orders WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_44f5bc574708 | Tinh den het ngay 22/04/2026, khach con no o cac don dat qua 7 ngay tong bao nhieu tien?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2026-04-22'),0) remaining,CAST(JULIANDAY('2026-04-22')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-04-22') SELECT COALESCE(SUM(remaining),0) FROM debt WHERE remaining>0 AND age>7;

-- q_45d6cbc135b3 | Từ hồi Trà vải (L) lên giá 47.000đ, so 30 ngày kể từ ngày đổi giá với 30 ngày trước đó, trung bình mỗi ngày số ly bán ra tăng hay giảm bao nhiêu %?
WITH change(d) AS (SELECT MIN(day) FROM price_history JOIN products USING(pid) WHERE price=47000 AND price>old AND product IN ('Trà vải (L)')),q AS (SELECT SUM(CASE WHEN day>=d AND day<DATE(d,'+30 days') THEN qty ELSE 0 END) after_qty,SUM(CASE WHEN day>=DATE(d,'-30 days') AND day<d THEN qty ELSE 0 END) before_qty FROM sales,change WHERE valid=1 AND product IN ('Trà vải (L)')) SELECT ROUND(100.0*(after_qty-before_qty)/NULLIF(before_qty,0),2) FROM q;

-- q_4809f845893d | Tháng 10/2025 có mấy bữa quán bán được từ 9.100.000 đồng trở lên?
SELECT COUNT(*) FROM (SELECT day FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1 GROUP BY day HAVING SUM(amount)>=9100000);

-- q_481f40acc2f3 | Lai gop th6/2025 duoc bao nhieu z?
SELECT COALESCE(SUM(amount-cost),0) FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1;

-- q_49286a4905a7 | Dthu th 7/26 được nhiêu z?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND valid=1 AND 1=1;

-- q_49f27251c376 | 30 ngày gần nhất doanh thu được bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-05' AND '2026-04-03' AND valid=1 AND 1=1;

-- q_4b260819febf | Trong T5/2025, trung bình một đơn có doanh thu bao nhiêu?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1 GROUP BY oid);

-- q_4c849b6df27d | Có bao nhiêu khách mua từ 9 đơn trở lên trong th12/2025 z?
SELECT COUNT(*) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id) WHERE n>=9;

-- q_50152c2cebd6 | Đầu năm tới chừ quán được tổng cộng mấy đơn rồi?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-05-03' AND valid=1 AND 1=1;

-- q_51ba2dc4fd49 | Tuần trước doanh thu bình quân mỗi đơn hàng là bao nhiêu?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-07' AND valid=1 AND 1=1 GROUP BY oid);

-- q_54e2a0754e8b | Tháng 1/2026 nhóm cà phê bán được bao nhiêu ly?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND category IN ('cà phê');

-- q_596f5cfa121c | Tháng 5/2026 bán Cà phê muối (M) được bao nhiêu tiền?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND product IN ('Cà phê muối (M)');

-- q_59b28582f30e | Đến ngày 06/07/2025 tiền khách còn nợ chia theo tuổi nợ 0–7, 8–15 và trên 15 ngày thì mỗi nhóm nhiêu z?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2025-07-06'),0) remaining,CAST(JULIANDAY('2025-07-06')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-07-06') SELECT COALESCE(SUM(CASE WHEN age BETWEEN 0 AND 7 THEN remaining ELSE 0 END),0) FROM debt WHERE remaining>0 UNION ALL SELECT COALESCE(SUM(CASE WHEN age BETWEEN 8 AND 15 THEN remaining ELSE 0 END),0) FROM debt WHERE remaining>0 UNION ALL SELECT COALESCE(SUM(CASE WHEN age>15 THEN remaining ELSE 0 END),0) FROM debt WHERE remaining>0;

-- q_5d05956fc827 | Dthu ca chiều 3-2026 cao hay thấp hơn ca sáng bnhiu %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND hour BETWEEN 14 AND 21),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_5f2d481dc5d4 | Từ đầu tháng này đến hết hôm nay, doanh thu thay đổi bao nhiêu % so với cùng kỳ tháng trước?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-09' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-09' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_6022f2c64913 | Tháng 7/26 trừ hết chi phí quán còn lãi ròng bnhiu?
SELECT (SELECT COALESCE(SUM(amount-cost),0) FROM sales WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND valid=1 AND 1=1)-COALESCE((SELECT SUM(amount) FROM expenses WHERE day BETWEEN '2026-07-01' AND '2026-07-31'),0);

-- q_62010007db00 | Dthu th4, th5, th6 mỗi tháng được nhiêu z?
SELECT v FROM (SELECT '2026-04' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-05' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-06' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND valid=1 AND 1=1) v) ORDER BY month;

-- q_6396e1b202a6 | Dthu th7, th8, th9/2025 lan luot moi thang bao nhieu?
SELECT v FROM (SELECT '2025-07' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-08' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-09' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1) v) ORDER BY month;

-- q_63cf15f33b1c | Tháng 11 năm 2025, nhóm sinh tố có mặt hàng nào bán được nhiều ly nhất?
SELECT product FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND category IN ('sinh tố') AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 1;

-- q_64045044c253 | Th 3/25 quan ban ra bao nhieu cai Banh croissant?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND product IN ('Bánh croissant');

-- q_656e9a89ca5d | Khach mua tu 12 don tro len trong thang 12 nam 2025, dem duoc bao nhieu nguoi?
SELECT COUNT(*) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id) WHERE n>=12;

-- q_65b2eba9c91c | Laix gộp 5/2025 bnhiu?
SELECT COALESCE(SUM(amount-cost),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1;

-- q_665fbfdbfb70 | Đơn bán tại quầy tháng ni, doanh thu mấy đồng?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-08-01' AND '2026-08-21' AND valid=1 AND channel IN ('store');

-- q_6779a7bd2b29 | Trong nhửng khách có mua tháng 9/2025, khách mua ít nhất 12 đơn chiếm bao nhiêu phần trăm?
SELECT ROUND(100.0*SUM(CASE WHEN n>=12 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id);

-- q_6a752a1d37b5 | Tháng 2/2026 trong nhóm bánh, mặt hàng nào bán được nhiều tiền nhất?
SELECT product FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND category IN ('bánh') AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(amount) DESC,pid ASC LIMIT 1;

-- q_6e929cf36203 | Khách trung thực nhất tháng 10/2025 là ai?
-- UNANSWERABLE: Không có đánh giá tính trung thực của khách.

-- q_6eb11974483f | Dthu năm nay tính từ ngày 1/1 đến hết hnay là bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-04-12' AND valid=1 AND 1=1;

-- q_715e82ce7602 | Tính đến hết 11/07/2026, đơn đặt hơn 7 ngày khách chưa trả xong còn nợ quán bnhiu?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2026-07-11'),0) remaining,CAST(JULIANDAY('2026-07-11')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-07-11') SELECT COALESCE(SUM(remaining),0) FROM debt WHERE remaining>0 AND age>7;

-- q_7470c487f115 | Khách Lưu Sơn Hằng tháng 10 năm 2025 nợ thêm bnhiu, trả đc bnhiu? Cho số nợ thêm trước rồi số trả được.
SELECT COALESCE(SUM(MAX(o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day=o.day),0),0)),0) FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND o.day BETWEEN '2025-10-01' AND '2025-10-31' AND customer IN ('Lưu Sơn Hằng') UNION ALL SELECT COALESCE(SUM(p.amount),0) FROM payments p JOIN orders o USING(oid) WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2025-10-01' AND '2025-10-31' AND customer IN ('Lưu Sơn Hằng');

-- q_7584b6b0ebbb | Dthu th8, th9, th10/2025 có tăng liên tục hông?
WITH m AS (SELECT '2025-08' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-09' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-10' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END FROM x;

-- q_77264ae59960 | Trong tháng 7/2025 quán thu được bao nhiêu tiền khách trả bớt nợ cho các đơn mua thiếu?
SELECT COALESCE(SUM(p.amount),0) FROM payments p JOIN orders o USING(oid) WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2025-07-01' AND '2025-07-31';

-- q_77ce65543f25 | T12/2025 dthu trung bình mỗi đơn bnhiu?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND 1=1 GROUP BY oid);

-- q_780126890512 | 7-2025 quán có mấy khách mua từ 11 đơn trở lên nhỉ?
SELECT COUNT(*) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id) WHERE n>=11;

-- q_78360acadac0 | 7/2026 có bnhiu ngày dthu đạt từ 8.900.000 đồng trở lên?
SELECT COUNT(*) FROM (SELECT day FROM sales WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND valid=1 AND 1=1 GROUP BY day HAVING SUM(amount)>=8900000);

-- q_78a7454fde5d | Từ đầu tháng này tới hết hôm nay, tiền bán so cùng kỳ tháng trước lên hay xuống mấy % z?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-19' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-19' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_7ab1e13137e3 | Nợ còn lại đến ngày 17/06/2026, tách theo tuổi nợ 0–7, 8–15 và trên 15 ngày, mỗi nhóm bnhiu tiền?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2026-06-17'),0) remaining,CAST(JULIANDAY('2026-06-17')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-06-17') SELECT COALESCE(SUM(CASE WHEN age BETWEEN 0 AND 7 THEN remaining ELSE 0 END),0) FROM debt WHERE remaining>0 UNION ALL SELECT COALESCE(SUM(CASE WHEN age BETWEEN 8 AND 15 THEN remaining ELSE 0 END),0) FROM debt WHERE remaining>0 UNION ALL SELECT COALESCE(SUM(CASE WHEN age>15 THEN remaining ELSE 0 END),0) FROM debt WHERE remaining>0;

-- q_7d4d7cb3aa73 | Tính luôn hnay thì 7 ngày gần nhất quán có bnhiu đơn z?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2026-02-08' AND '2026-02-14' AND valid=1 AND 1=1;

-- q_7d7ea7cccf26 | Top 3 khách hàng có công nợ lớn nhất đến hết ngày 12/06/2026 và số nợ của từng người?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2026-06-12'),0) remaining,CAST(JULIANDAY('2026-06-12')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-06-12') SELECT customer khach_hang,SUM(remaining) so_tien_no FROM debt WHERE remaining>0 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY so_tien_no DESC,customer_id LIMIT 3;

-- q_82bbd52c42dc | Nhân viên mã NV001 tháng này bán được tổng cộng bao nhiêu tiền?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-08-01' AND '2026-08-21' AND valid=1 AND staff_id IN ('NV001');

-- q_84201f553dff | Tháng 2 năm 2026 có bnhiu đơn bị huỷ z?
SELECT SUM(cancel) FROM orders WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND 1=1;

-- q_848a1bcdb5f9 | Tháng 9/2025 số đơn có mua hàng nhóm trà là bao nhiêu?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND category IN ('trà');

-- q_84edb29b003b | T3/2025 trong so khach da mua, khach mua tu 11 don tro len chiem bao nhieu %?
SELECT ROUND(100.0*SUM(CASE WHEN n>=11 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id);

-- q_8df7e247960b | Doanh thu tháng 4/2026 so với cùng kỳ năm ngoái thay đổi bao nhiêu phần trăm?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_8ee6eb9187d0 | Trong th8/2025, đơn có doanh thu từ 52.000đ trở lên đếm được mấy đơn vậy?
SELECT COUNT(*) FROM (SELECT oid FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1 GROUP BY oid HAVING SUM(amount)>=52000);

-- q_900c545f4ed7 | 07/2026 doanh thu binh quan 1 don dc bao nhieu
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND valid=1 AND 1=1 GROUP BY oid);

-- q_9142ba5ec94a | xem jup mik, dthu shop mk tu mung 1 toi het hom nay so vs cung ky thang trc cao hay thap hon bnhiu %
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-08' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-08' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_92353891a456 | Dthu ca sáng tháng 3 năm 2025 đc bnhiu z?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND hour BETWEEN 6 AND 13;

-- q_929a9dcb0a38 | Trong tháng 9 năm 2025, các mặt hàng nhóm trà sữa bán ra tổng cộng bao nhiêu ly?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND category IN ('trà sữa');

-- q_935d887c9cd9 | Tính đến hết ngày 16/07/2025, có bao nhiêu khách còn nợ cửa hàng?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2025-07-16'),0) remaining,CAST(JULIANDAY('2025-07-16')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-07-16') SELECT COUNT(DISTINCT customer_id) FROM debt WHERE remaining>0;

-- q_93ff6d28c50b | ad ơi tíh tới hết ngày 9/6/2025 á, tien khach kòn nợ o nhug don dat hon 7 ngay chua tra het la bnhiu
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2025-06-09'),0) remaining,CAST(JULIANDAY('2025-06-09')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-06-09') SELECT COALESCE(SUM(remaining),0) FROM debt WHERE remaining>0 AND age>7;

-- q_94cca7f32768 | Th5/2026 có bnhiu món góp mặt trong ít nhất 152 đơn?
SELECT COUNT(*) FROM (SELECT pid FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1 AND product!='Phí phục vụ' GROUP BY pid HAVING COUNT(DISTINCT oid)>=152);

-- q_99045ceea1f1 | Dthu 3 thang 11/2025, 12/2025, 1/2026 co tang lien tuc ko?
WITH m AS (SELECT '2025-11' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-12' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-01' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END FROM x;

-- q_9956cc60cbb1 | Th 11/25 doanh thu tang hay giam bao nhieu % so voi thang truoc?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_9ff971a2b435 | Th5/2025 có bnhiu đơn tiền hàng từ 130.000đ trở lên?
SELECT COUNT(*) FROM (SELECT oid FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1 GROUP BY oid HAVING SUM(amount)>=130000);

-- q_a420c0b8ca8a | Doanh thu từ đầu năm tới hết hôm nay là bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-02-10' AND valid=1 AND 1=1;

-- q_a57177cbc6da | 30 ngày qua kể cả hôm nay dthu đc bnhiu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-19' AND '2026-03-20' AND valid=1 AND 1=1;

-- q_a897b21c864d | T9/2025 có mấy đơn khách trả lại vì gọi nhầm món?
-- UNANSWERABLE: Không có lý do trả hàng trong dữ liệu phát hành.

-- q_aa47ce3a127a | Tinh den het ngay 05/04/2026, no con lai xep theo 3 nhom tuoi no 0–7 ngay, 8–15 ngay, tren 15 ngay thi tung nhom bao nhieu tien?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2026-04-05'),0) remaining,CAST(JULIANDAY('2026-04-05')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-04-05') SELECT COALESCE(SUM(CASE WHEN age BETWEEN 0 AND 7 THEN remaining ELSE 0 END),0) FROM debt WHERE remaining>0 UNION ALL SELECT COALESCE(SUM(CASE WHEN age BETWEEN 8 AND 15 THEN remaining ELSE 0 END),0) FROM debt WHERE remaining>0 UNION ALL SELECT COALESCE(SUM(CASE WHEN age>15 THEN remaining ELSE 0 END),0) FROM debt WHERE remaining>0;

-- q_b0ce2336c79b | 2-2026 tong doanh thu duoc bao nheiu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1;

-- q_b40a1380b99c | Khách mua từ 12 đơn trở lên T4/2026, chiếm bnhiu % số khách có mua tháng đó?
SELECT ROUND(100.0*SUM(CASE WHEN n>=12 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id);

-- q_b4171cc74531 | nhờ xíu nha, trog th3/2026 shop mik banh croissant nhập zìa tru so ban ra thi dc bnhiu cai luôn đi e
SELECT (SELECT COALESCE(SUM(qty),0) FROM imports JOIN products USING(pid) WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND cancel=0 AND product IN ('Bánh croissant'))-(SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND product IN ('Bánh croissant'));

-- q_b4ad3b8d023f | Tháng 9/2025 mặt hàng Topping Thạch cà phê bán được tổng cộng bao nhiêu phần?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND product IN ('Topping Thạch cà phê');

-- q_b53e7cf12ac2 | Tháng 7/2025 top 5 hàng bán chạy nhất là gì?
SELECT product FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 5;

-- q_b5e65648c9dc | Th5/2026 khách huỷ đơn chủ yếu vì sao z?
-- UNANSWERABLE: Không có lý do huỷ đơn trong dữ liệu phát hành.

-- q_b621b30b4b22 | Th nay khach tra no cho quan duoc bnhiu tien roi?
SELECT COALESCE(SUM(p.amount),0) FROM payments p JOIN orders o USING(oid) WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2026-08-01' AND '2026-08-21';

-- q_b7bc96270d9f | Đến hết ngày 02/07/2025, số khách còn công nợ với cửa hàng là bao nhiêu?
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2025-07-02'),0) remaining,CAST(JULIANDAY('2025-07-02')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-07-02') SELECT COUNT(DISTINCT customer_id) FROM debt WHERE remaining>0;

-- q_b88ec465ade3 | Th7/2025 có mấy món có mặt trong ít nhất 128 đơn vậy?
SELECT COUNT(*) FROM (SELECT pid FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1 AND product!='Phí phục vụ' GROUP BY pid HAVING COUNT(DISTINCT oid)>=128);

-- q_ba2fc11fac40 | Dthu khách nhóm thân thiết 08/2025, nhiêu z?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND customer_group IN ('thân thiết');

-- q_bfbe25641230 | 06/2026 khach tra bot no mua chiu duoc bnhiu tien?
SELECT COALESCE(SUM(p.amount),0) FROM payments p JOIN orders o USING(oid) WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2026-06-01' AND '2026-06-30';

-- q_c28a03d7a959 | Tính luôn hôm nay thì 7 ngày gần nhất quán bán ra được bao nhiêu ly z?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-06-17' AND '2025-06-23' AND valid=1 AND unit IN ('ly');

-- q_c4eef10ab4ae | 1-2026 món nào đem về lãi gộp cao nhất?
SELECT product FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(amount-cost) DESC,pid ASC LIMIT 1;

-- q_c810dcd56aa3 | Sau lần tăng giá Topping Thạch cà phê lên 7.400 đồng, số phần bán ra trong 30 ngày kể từ ngày tăng thay đổi bao nhiêu % so với 30 ngày liền trước?
WITH change(d) AS (SELECT MIN(day) FROM price_history JOIN products USING(pid) WHERE price=7400 AND price>old AND product IN ('Topping Thạch cà phê')),q AS (SELECT SUM(CASE WHEN day>=d AND day<DATE(d,'+30 days') THEN qty ELSE 0 END) after_qty,SUM(CASE WHEN day>=DATE(d,'-30 days') AND day<d THEN qty ELSE 0 END) before_qty FROM sales,change WHERE valid=1 AND product IN ('Topping Thạch cà phê')) SELECT ROUND(100.0*(after_qty-before_qty)/NULLIF(before_qty,0),2) FROM q;

-- q_ca1e5f9e682b | Giửa tháng 3/2025, tháng 4/2025 và tháng 5/2025, tháng nào quán có doanh thu cao nhất ạ?
SELECT month FROM (SELECT '2025-03' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-04' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-05' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1) v) ORDER BY v DESC,month LIMIT 1;

-- q_cbf274008dc9 | T1/2026 tới T3/2026, tháng nào quán bán đc nhiều tiền nhất?
SELECT month FROM (SELECT '2026-01' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-02' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-03' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1) v) ORDER BY v DESC,month LIMIT 1;

-- q_cda272637d58 | Tháng này doanh thu các đơn trả bằng chuyển khoản được bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-08-01' AND '2026-08-21' AND valid=1 AND payment IN ('Chuyển khoản');

-- q_ce16270f4c20 | 30 ngay gan nhat quan ban duoc tat ca bao nheiu ly?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-11-28' AND '2025-12-27' AND valid=1 AND unit IN ('ly');

-- q_ce8675d1ef06 | Chênh lệch nhập trừ bán Bánh tiramisu T10/2025 là bao nhiêu cái?
SELECT (SELECT COALESCE(SUM(qty),0) FROM imports JOIN products USING(pid) WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND cancel=0 AND product IN ('Bánh tiramisu'))-(SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND product IN ('Bánh tiramisu'));

-- q_cf5c5dac1b20 | Tháng 7/2026 bán Topping Trân châu đen được bao nhiêu tiền?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND valid=1 AND product IN ('Topping Trân châu đen');

-- q_d5d84e9e6570 | 11-2025 nhóm trà bán đc bnhiu tiền?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND category IN ('trà');

-- q_dd2362109dd4 | Từ khi Bạc xỉu (M) lên 35.000 đồng/ly, 14 ngày đầu bán nhiều hay ít ly hơn 14 ngày liền trước mấy % z?
WITH change(d) AS (SELECT MIN(day) FROM price_history JOIN products USING(pid) WHERE price=35000 AND price>old AND product IN ('Bạc xỉu (M)')),q AS (SELECT SUM(CASE WHEN day>=d AND day<DATE(d,'+14 days') THEN qty ELSE 0 END) after_qty,SUM(CASE WHEN day>=DATE(d,'-14 days') AND day<d THEN qty ELSE 0 END) before_qty FROM sales,change WHERE valid=1 AND product IN ('Bạc xỉu (M)')) SELECT ROUND(100.0*(after_qty-before_qty)/NULLIF(before_qty,0),2) FROM q;

-- q_de25e5a7e1c6 | Tuần này doanh thu được bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-23' AND '2025-06-28' AND valid=1 AND 1=1;

-- q_e0e7974d6923 | Th4/2025 dthu hơn hay kém tháng trước mấy %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_e47610290a38 | Top năm món bán chayj nhất tuần này là những món nào?
SELECT product FROM sales WHERE day BETWEEN '2026-05-11' AND '2026-05-16' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 5;

-- q_e4f0a9bdf74b | Dip Tet 2026 hang ban nhieu nhat la hang chi?
SELECT product FROM sales WHERE day BETWEEN '2026-02-10' AND '2026-02-26' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 1;

-- q_e768afaaf811 | Doanh thu cao nhất rơi vào tháng nào trong 3 tháng từ th12/2025 đến th2/2026?
SELECT month FROM (SELECT '2025-12' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-01' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-02' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1) v) ORDER BY v DESC,month LIMIT 1;

-- q_ef01edd61255 | Tháng ba quán có tất cả bao nhiêu đơn bị huỷ thế?
SELECT SUM(cancel) FROM orders WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND 1=1;

-- q_effb17cba303 | Dem giup minh so don T9/2025 co tien hang tu 55.000d tro len nhe
SELECT COUNT(*) FROM (SELECT oid FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1 GROUP BY oid HAVING SUM(amount)>=55000);

-- q_f04b126554e3 | Thang 5 nam 2025 quan co bao nhieu don bi huy?
SELECT SUM(cancel) FROM orders WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND 1=1;

-- q_f539cf51f360 | Doanh thu của nhân viên mã NV004 tháng này là bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-08-01' AND '2026-08-21' AND valid=1 AND staff_id IN ('NV004');

-- q_f86ac4d1df98 | Trong tháng 7, quán đạt doanh thu cao nhất vào ngày nào ạ?
SELECT day FROM orders WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND valid=1 AND 1=1 GROUP BY day ORDER BY SUM(amount) DESC,day LIMIT 1;

-- q_f98cecea1595 | Khach nhom than thiet th 1/26 dong gop bao nhieu % tong doanh thu nhi?
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND customer_group IN ('thân thiết'))/NULLIF((SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1),0),2);

-- q_f9fee7c180b4 | 1-2026 tru chi phi xong quan loi that duoc bao nhieu?
SELECT (SELECT COALESCE(SUM(amount-cost),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1)-COALESCE((SELECT SUM(amount) FROM expenses WHERE day BETWEEN '2026-01-01' AND '2026-01-31'),0);

-- q_fbb0ba502475 | Liệt kê 5 khách nợ nhiều nhất tính đến hết ngày 30/06/2025, kèm số tiền còn nợ.
WITH debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.oid=o.oid AND p.day<='2025-06-30'),0) remaining,CAST(JULIANDAY('2025-06-30')-JULIANDAY(o.day) AS INTEGER) age FROM orders o WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-06-30') SELECT customer khach_hang,SUM(remaining) so_tien_no FROM debt WHERE remaining>0 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY so_tien_no DESC,customer_id LIMIT 5;

-- q_fe36c469e9f8 | Th7/2025 dthu đơn trả bằng ví điện tử với đơn trả bằng tiền mặt lần nượt bnhiu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND payment IN ('Ví điện tử') UNION ALL SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND payment IN ('Tiền mặt');