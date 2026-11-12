-- Run against dev_004.sqlite, not the raw source schema.

-- q_009187cd2960 | Tháng 5/2026 bán ra bao nhiêu cây Ống PVC Bình Minh D50 cây 4m?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND product IN ('Ống PVC Bình Minh D50 cây 4m');

-- q_013b4ff35811 | Cho tôi biết doanh thu tuần này.
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-10' AND '2025-11-16' AND valid=1 AND 1=1;

-- q_02feb595d6b7 | Tháng 3/2026 bán ra bao nhiêu cây Ống PVC Bình Minh D32 cây 4m?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND product IN ('Ống PVC Bình Minh D32 cây 4m');

-- q_03622bae312b | Th6/2025 khách có từ 4 đơn trở lên chiếm mấy % tổng số khách mua?
SELECT ROUND(100.0*SUM(CASE WHEN n>=4 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id);

-- q_10831a6f3a2b | Tới hnay, mấy đơn bán chịu ghi ngày phải trả còn sau hôm nay vậy?
SELECT COUNT(*) FROM due_dates JOIN orders USING(oid) WHERE cancel=0 AND day<='2025-12-10' AND due>'2025-12-10';

-- q_169a123623e6 | Trong so khach mua th6/2025, may % co tu 3 don tro len?
SELECT ROUND(100.0*SUM(CASE WHEN n>=3 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id);

-- q_1a312c2f71ac | Nước kiềm Ion Life 19L lên giá 79.500đ ngày 18/10/2025; lượng bình bán trong 30 ngày kể từ 18/10/2025 thay đổi bao nhiêu phần trăm so với 30 ngày liền trước?
WITH a(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Nước kiềm Ion Life 19L') AND day BETWEEN '2025-10-18' AND '2025-11-16'),b(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Nước kiềm Ion Life 19L') AND day>='2025-09-18' AND day<'2025-10-18') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_1adddf599009 | Tới hôm nay, có mấy đơn bán chịu ghi ngày phải trả muộn hơn hôm nay (hạn đúng hôm nay không tính)?
SELECT COUNT(*) FROM due_dates JOIN orders USING(oid) WHERE cancel=0 AND day<='2025-03-02' AND due>'2025-03-02';

-- q_20221903b95b | Th3/2025 có mấy đơn bị huỷ vì giao trễ z?
-- UNANSWERABLE: Không ghi lý do huỷ đơn.

-- q_203767dd52af | Trong tháng 3/2026, giờ cao điểm trong ngày của cửa hàng là mấy giờ?
SELECT hour FROM orders WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1 GROUP BY hour ORDER BY COUNT(*) DESC,hour LIMIT 1;

-- q_22a7258b62bf | Dthu thang nay tinh toi hom nay so cung ky thang truoc hon kem may % z?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-29' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-29' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_2927db159ea7 | 30 ngày gần nhất được bnhiu đh nhỉ?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-09-30' AND '2025-10-29' AND valid=1 AND 1=1;

-- q_30b4b858e958 | Tóp 5 sp bán nhiều nhất tuần rồi là gì z?
SELECT product FROM sales WHERE day BETWEEN '2025-05-05' AND '2025-05-11' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 5;

-- q_32ee3f6d23b0 | Doanh thu tháng 11/2025, 12/2025 và 1/2026 từng tháng là bao nhiêu?
SELECT v FROM (SELECT '2025-11' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-12' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-01' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1) v) ORDER BY month;

-- q_334da0ba920d | 7 ngày gần nhất có mấy mặt hàng ế, không bán được cái nào?
SELECT COUNT(*) FROM (SELECT pid FROM sales WHERE valid=1 AND day<'2026-02-09' AND product!='Phí phục vụ' EXCEPT SELECT pid FROM sales WHERE day BETWEEN '2026-02-09' AND '2026-02-15' AND valid=1 AND 1=1);

-- q_36182821dc30 | 03/2026 khach o duong Mai Chi Tho mua het bao nhieu tien?
-- UNANSWERABLE: Không có địa chỉ khách hàng.

-- q_3992410a9fd6 | 30 ngày gần nhất bán được bao nhiêu tiền
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-11' AND '2026-05-10' AND valid=1 AND 1=1;

-- q_3b30972705b7 | T1/2025 ban duoc bao nhieu tien?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND valid=1 AND 1=1;

-- q_3dd4582ecb10 | Doanh thu th 2/26 so tháng trước lên hay xuống bao nhiêu % z?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_41922e7c51ec | Tháng 1 năm 2026 dthu ca chiều so với ca sáng chênh bao nhiêu %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND hour BETWEEN 14 AND 21),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_48964017991a | Cho tôi hỏi tháng 6/2025 trung bình mội đơn hàng mang lại bao nhiêu doanh thu?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1 GROUP BY oid);

-- q_4cb8711073bd | Tuan truoc so don ca chieu hon hay kem ca sang bnhiu %?
WITH a(v) AS (SELECT COUNT(*) FROM orders WHERE day BETWEEN '2025-02-03' AND '2025-02-09' AND valid=1 AND hour BETWEEN 14 AND 21),b(v) AS (SELECT COUNT(*) FROM orders WHERE day BETWEEN '2025-02-03' AND '2025-02-09' AND valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_52dfb164f8ad | Trong T5/2026, ngày mô dthu lên cao nhất?
SELECT day FROM orders WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1 GROUP BY day ORDER BY SUM(amount) DESC,day LIMIT 1;

-- q_59f27903845e | Tới hôm nay, xe đã giao tổng cộng mấy cuộn Dây điện Cadivi VCmd 2x2.5 cuộn 100m cho khách đặt tháng 4/2025?
SELECT COALESCE(SUM(d.qty),0) FROM deliveries d JOIN orders o USING(oid) WHERE o.day BETWEEN '2025-04-01' AND '2025-04-30' AND d.day<='2025-05-01' AND d.product IN ('Dây điện Cadivi VCmd 2x2.5 cuộn 100m');

-- q_5c681795e6a0 | Trong các đơn đặt tháng 11/2025, tính tới hôm nay có bao nhiêu đơn đã được giao từ 2 đợt trở lên?
SELECT COUNT(*) FROM (SELECT d.oid FROM deliveries d JOIN orders o USING(oid) WHERE o.day BETWEEN '2025-11-01' AND '2025-11-30' AND d.day<='2025-12-01' GROUP BY d.oid HAVING COUNT(DISTINCT trip)>=2);

-- q_5d6f195dd3e7 | Hồi tháng 1 năm 2025 bình quân mỗi đơn đem về bao nhiêu doanh thu thế?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND valid=1 AND 1=1 GROUP BY oid);

-- q_5da7465fcd06 | Th1/2025 nhập hàng tổng bnhiu tiền?
SELECT COALESCE(SUM(amount),0) FROM imports WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND cancel=0;

-- q_6019a30cd4fe | Tu dau nam toi nay duoc bnhiu don?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-10-05' AND valid=1 AND 1=1;

-- q_617cccfd98d1 | Hồi T3/2025 bị huỷ mấy đơn vậy?
SELECT SUM(cancel) FROM orders WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND 1=1;

-- q_618001244985 | 8-2025 bi huy may don?
SELECT SUM(cancel) FROM orders WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND 1=1;

-- q_621a456cc773 | T1/2026 khách mua từ 2 đơn trở lên là mấy người z?
SELECT COUNT(*) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id) WHERE n>=2;

-- q_62ec9b7dc79b | Cho tôi 5 mặt hàng bán chạy nhất trong tháng 3/2025.
SELECT product FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 5;

-- q_69dbf1d3cdc5 | 5-2026 khách nào mua nhiều đơn nhất hả?
SELECT customer FROM orders WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY COUNT(*) DESC,customer LIMIT 1;

-- q_6bd9c92d0d7e | Doanh thu tháng 2/2026 lên hay xuống mấy % so với cùng kỳ năm rồi?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_6f1b365ba206 | Sản phẩm bán được nhiều nhất tuần rồi là gì?
SELECT product FROM sales WHERE day BETWEEN '2025-10-20' AND '2025-10-26' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 1;

-- q_6fbb662472fc | Tuần trước bán được bao nhiêu tiền z?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-12-08' AND '2025-12-14' AND valid=1 AND 1=1;

-- q_6fe399991adb | Tháng 8/2025 có bao nhiêu khách mua từ 4 đơn trở lên?
SELECT COUNT(*) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id) WHERE n>=4;

-- q_71ead7c337f8 | Từ đầu năm đến hết hnay tổng cộng mấy đh rồi?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-05-12' AND valid=1 AND 1=1;

-- q_7305db18bf51 | Tính đến hôm nay, trong mọi đơn bán chịu, có mấy đơn ghi ngày phải trả trong tháng 4/2026?
SELECT COUNT(*) FROM due_dates JOIN orders USING(oid) WHERE cancel=0 AND day<='2026-03-02' AND due BETWEEN '2026-04-01' AND '2026-04-30';

-- q_76edb5c73d98 | Các đơn đặt tháng 3/2026, tới hôm nay đã chở đi bao nhiêu thùng Sơn Dulux Weathershield Powerflexx 5L?
SELECT COALESCE(SUM(d.qty),0) FROM deliveries d JOIN orders o USING(oid) WHERE o.day BETWEEN '2026-03-01' AND '2026-03-31' AND d.day<='2026-04-01' AND d.product IN ('Sơn Dulux Weathershield Powerflexx 5L');

-- q_7be6937cf882 | Tới hôm nay, mấy đơn đặt tháng 6/2025 đã được chở thành 2 đợt trở lên?
SELECT COUNT(*) FROM (SELECT d.oid FROM deliveries d JOIN orders o USING(oid) WHERE o.day BETWEEN '2025-06-01' AND '2025-06-30' AND d.day<='2025-06-30' GROUP BY d.oid HAVING COUNT(DISTINCT trip)>=2);

-- q_7c851b82747f | Dthu tu dau nam toi het hom nay la bao nhieu z?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-10-28' AND valid=1 AND 1=1;

-- q_8046cdbac1d4 | Thang 1/2026 co may ngay dthu tu 40.000.000 dong tro len?
SELECT COUNT(*) FROM (SELECT day FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1 GROUP BY day HAVING SUM(amount)>=40000000);

-- q_837cd5892764 | Doanh thu tháng này so với cùng số ngày đầu tháng rồi tăng hay giảm mấy %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-22' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-22' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_8f668570af59 | Tuan truoc tinh trung binh 1 don duoc bao nhieu tien?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2026-02-09' AND '2026-02-15' AND valid=1 AND 1=1 GROUP BY oid);

-- q_90375e5beeab | Tuần này tiệm bán được bao nhiêu đơn rồi nhỉ?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-04-07' AND '2025-04-09' AND valid=1 AND 1=1;

-- q_91a333e16eae | Dthu tháng 3/26 cao hơn tháng 2/26 và tháng 4/26 cũng cao hơn tháng 3/26, phải ko?
WITH m AS (SELECT '2026-02' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-03' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-04' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END FROM x;

-- q_936c6ef612b2 | Tới hnay, đơn đặt th3/2026 có mấy đơn đã giao từ 2 đợt trở lên?
SELECT COUNT(*) FROM (SELECT d.oid FROM deliveries d JOIN orders o USING(oid) WHERE o.day BETWEEN '2026-03-01' AND '2026-03-31' AND d.day<='2026-03-31' GROUP BY d.oid HAVING COUNT(DISTINCT trip)>=2);

-- q_9bcd14f14b1f | Tháng 4/2026 khách mua từ 3 đơn trở lên chiếm bao nhiêu % số khách đã mua?
SELECT ROUND(100.0*SUM(CASE WHEN n>=3 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id);

-- q_9eddae22a244 | Tính đến hôm nay, trong mọi đơn bán chịu, có bao nhiêu đơn có ngày phải trả ghi trên sổ muộn hơn hôm nay?
SELECT COUNT(*) FROM due_dates JOIN orders USING(oid) WHERE cancel=0 AND day<='2025-04-15' AND due>'2025-04-15';

-- q_a05a32f136e4 | Từ đầu năm tới bây chừ cửa hàng lên được tổng cộng bao nhiêu đơn?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-05-18' AND valid=1 AND 1=1;

-- q_a119f396d2af | 2-2025 bao nhieu phan tram don bi huy?
SELECT ROUND(100.0*SUM(cancel)/NULLIF(COUNT(*),0),2) FROM orders WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND 1=1;

-- q_a18fefbb07ad | Tính tới hôm nay, có bao nhiêu đơn bán chịu có ngày phải trả ghi trên sổ rơi vào tháng 11/2025?
SELECT COUNT(*) FROM due_dates JOIN orders USING(oid) WHERE cancel=0 AND day<='2025-10-02' AND due BETWEEN '2025-11-01' AND '2025-11-30';

-- q_ab1417ed8c1b | Tháng 5/2026 có bao nhiêu đơn hàng có doanh thu từ 1.800.000 đồng trở lên?
SELECT COUNT(*) FROM (SELECT oid FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1 GROUP BY oid HAVING SUM(amount)>=1800000);

-- q_ab952d97e345 | Trong 7 ngày gần nhất có bao nhiêu mặt hàng không bán được cái nào?
SELECT COUNT(*) FROM (SELECT pid FROM sales WHERE valid=1 AND day<'2026-02-11' AND product!='Phí phục vụ' EXCEPT SELECT pid FROM sales WHERE day BETWEEN '2026-02-11' AND '2026-02-17' AND valid=1 AND 1=1);

-- q_ad782d8acb44 | Doanh thu tu dau thang den het hom nay so voi cung ky thang truoc chenh bao nhieu phan tram, tang hay giam?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-14' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-14' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_ae7e44a0dc30 | Thang nay tiem giao hang tong cong may dot?
SELECT COUNT(*) FROM (SELECT DISTINCT oid,trip FROM deliveries WHERE day BETWEEN '2026-06-01' AND '2026-06-10');

-- q_af96aaf1f4e2 | Tính tới hnay, có mấy đơn bán chịu ghi ngày phải trả trong th2/2026?
SELECT COUNT(*) FROM due_dates JOIN orders USING(oid) WHERE cancel=0 AND day<='2026-01-05' AND due BETWEEN '2026-02-01' AND '2026-02-28';

-- q_afc5f7f5f476 | Hnay dthu duoc bnhiu roi?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-06' AND '2026-04-06' AND valid=1 AND 1=1;

-- q_b290d99f9130 | alo, dthu shop mik th4/2026 tăng hay giảm bnhiu % so vs th4/2025 zạ
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_b47894fc33f6 | dthu shop mik th5/2025, th6/2025, th7/2025 lần lượt bnhiu zậy nè
SELECT v FROM (SELECT '2025-05' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-06' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-07' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1) v) ORDER BY month;

-- q_b82c713cb7b5 | thang 10 nam 2025 co bao nhieu don doanh thu tu 550.000 dong tro len
SELECT COUNT(*) FROM (SELECT oid FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1 GROUP BY oid HAVING SUM(amount)>=550000);

-- q_ba1f08439ec8 | Giua th1/2026, th2/2026 va th3/2026 thi thang nao doanh thu cao nhat z?
SELECT month FROM (SELECT '2026-01' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-02' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-03' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1) v) ORDER BY v DESC,month LIMIT 1;

-- q_ba477e8e6161 | 04/2025 dthu so voi thang truoc tang hay giam may %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_bf178ff24ac3 | doanh thu lần lượt các tháng 10, 11, 12 năm 2025 là bao nhiêu
SELECT v FROM (SELECT '2025-10' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-11' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-12' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND 1=1) v) ORDER BY month;

-- q_bfe72da5b2f7 | 08/2025 dthu bình quân mỗi đơn được bnhiu?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1 GROUP BY oid);

-- q_c03e79a805ac | Th9/2025 tiem tong doanh thu duoc bao nhieu vay?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1;

-- q_c1976ad22afb | Th9/2025 có mấy ngày dthu từ 43 triệu trở lên vậy?
SELECT COUNT(*) FROM (SELECT day FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1 GROUP BY day HAVING SUM(amount)>=43000000);

-- q_c34ede239480 | Trong tháng 5 năm 2026 cửa hàng bán được mấy cây Ống PVC Bình Minh D90 cây 4m?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND product IN ('Ống PVC Bình Minh D90 cây 4m');

-- q_c78fdf218577 | T7/2025 tiem giao duoc bao nhieu dot hang?
SELECT COUNT(*) FROM (SELECT DISTINCT oid,trip FROM deliveries WHERE day BETWEEN '2025-07-01' AND '2025-07-31');

-- q_c8fde55544b6 | Có mấy đợt giao hàng trong 11/2025?
SELECT COUNT(*) FROM (SELECT DISTINCT oid,trip FROM deliveries WHERE day BETWEEN '2025-11-01' AND '2025-11-30');

-- q_cdf9857d8c64 | th1/2026 shop mik nhap tien hang kủa ncc nào lớn nhứt z hen
SELECT supplier FROM imports WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND cancel=0 GROUP BY supplier ORDER BY SUM(amount) DESC,supplier LIMIT 1;

-- q_ce3bd6c20b25 | Tu 15/02/2026 den het 21/02/2026 co bnhiu mat hang e han, khong ai mua cai nao?
SELECT COUNT(*) FROM (SELECT pid FROM sales WHERE valid=1 AND day<'2026-02-15' AND product!='Phí phục vụ' EXCEPT SELECT pid FROM sales WHERE day BETWEEN '2026-02-15' AND '2026-02-21' AND valid=1 AND 1=1);

-- q_cf2c969d8471 | Các đơn đặt tháng 5/2025, tới hôm nay đã chở đi bao nhiêu thùng Gạch ốp tường Viglacera 30x60 thùng 8 viên?
SELECT COALESCE(SUM(d.qty),0) FROM deliveries d JOIN orders o USING(oid) WHERE o.day BETWEEN '2025-05-01' AND '2025-05-31' AND d.day<='2025-06-01' AND d.product IN ('Gạch ốp tường Viglacera 30x60 thùng 8 viên');

-- q_d3390eedd851 | Rieng ca sang th 5/25 ban duoc tong cong bao nhieu tien?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND hour BETWEEN 6 AND 13;

-- q_d62edb3b5bc6 | Mình đang xem lại mùa hè, giựa tháng 6/2025, 7/2025 và 8/2025 thì tháng nào doanh thu cao nhất?
SELECT month FROM (SELECT '2025-06' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-07' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-08' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1) v) ORDER BY v DESC,month LIMIT 1;

-- q_d6ff23824813 | 08/2025 ai mua nhieu don nhat?
SELECT customer FROM orders WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY COUNT(*) DESC,customer LIMIT 1;

-- q_d790faf2293a | Tu dau nam den hom nay bna duoc bnhiu tien roi?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-08-18' AND valid=1 AND 1=1;

-- q_d965d0bc2205 | 03/2025 doanh thu tang hay giam may % so voi thang lien truoc?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_db10e5d30a18 | Binh quan don hang tuan truoc gia tri bnhiu z?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-01-27' AND '2025-02-02' AND valid=1 AND 1=1 GROUP BY oid);

-- q_dcb25c39e1cc | 02/2025 ca chieu len duoc bao nhieu don?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND valid=1 AND hour BETWEEN 14 AND 21;

-- q_de45f4311dbe | ad oi th5/2026 shop mik bn don dthu dat tu 3tr7 tro len z ha
SELECT COUNT(*) FROM (SELECT oid FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1 GROUP BY oid HAVING SUM(amount)>=3700000);

-- q_e634d19ed4f2 | Gas Petrolimex 12kg đổi giá từ 520.000đ lên 546.000đ vào ngày 31/10/2025. 30 ngày kể từ ngày đó bán được nhiều hay ít hơn 30 ngày liền trước bao nhiêu %, tính theo bình?
WITH a(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Gas Petrolimex 12kg') AND day BETWEEN '2025-10-31' AND '2025-11-29'),b(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Gas Petrolimex 12kg') AND day>='2025-10-01' AND day<'2025-10-31') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_e93bd9fb7c9a | 08/2025 co bao nhieu ngay ban duoc tu 39.000.000 dong tro len?
SELECT COUNT(*) FROM (SELECT day FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1 GROUP BY day HAVING SUM(amount)>=39000000);

-- q_ec61b4f5b9ab | tuần trước số đơn ca chiều cao hay thấp hơn ca sáng bao nhiêu phần trăm?
WITH a(v) AS (SELECT COUNT(*) FROM orders WHERE day BETWEEN '2025-05-05' AND '2025-05-11' AND valid=1 AND hour BETWEEN 14 AND 21),b(v) AS (SELECT COUNT(*) FROM orders WHERE day BETWEEN '2025-05-05' AND '2025-05-11' AND valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_ed4d0362d039 | Mặt hàng có doanh thu cao nhất của nhóm sơn trong tháng 11/2025 là mặt hàng nào?
-- UNANSWERABLE: Không có cột nhóm hàng trong danh mục phát hành.

-- q_edb6d4859798 | 10/2025 khách nào có nhiều đơn nhất?
SELECT customer FROM orders WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY COUNT(*) DESC,customer LIMIT 1;

-- q_ef77106ccec0 | Tỉ trọng của nhóm điện trong doanh thu tháng 11/2025 là bao nhiêu %?
-- UNANSWERABLE: Không có cột nhóm hàng trong danh mục phát hành.

-- q_f156d23d04fe | Tuần này tổng cộng mấy đơn rồi z?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2026-06-01' AND '2026-06-04' AND valid=1 AND 1=1;

-- q_f274c9241995 | Thang 5/25 ti le don bi huy la may phan tram z?
SELECT ROUND(100.0*SUM(cancel)/NULLIF(COUNT(*),0),2) FROM orders WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND 1=1;

-- q_f56deeb4120b | Tính 3 tháng 12/2025, 1/2026, 2/2026, tháng nào doanh thu cao nhất vậy?
SELECT month FROM (SELECT '2025-12' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-01' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-02' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1) v) ORDER BY v DESC,month LIMIT 1;

-- q_f75e58af3bcb | Bao nhiêu khách mua ít nhất 4 đơn trong tháng 10 năm 2025?
SELECT COUNT(*) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id) WHERE n>=4;

-- q_f82dc784b8c9 | 4/26 doanh thu đạt bao nhiêu ạ?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1;

-- q_f963e5fc774c | Cát xây trát lên 315.000đ từ ngày 22/06/2025, số m3 bán trong 14 ngày kể từ hôm đó tăng hay giảm mấy % so với 14 ngày trước đó?
WITH a(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Cát xây tô') AND day BETWEEN '2025-06-22' AND '2025-07-05'),b(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Cát xây tô') AND day>='2025-06-08' AND day<'2025-06-22') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_fcc5aeef7f8d | Tháng 9/2025 có bao nhiêu đơn mua hàng nhóm điện?
-- UNANSWERABLE: Không có cột nhóm hàng trong danh mục phát hành.

-- q_ffbacc923206 | Tuần trước bình quân mỗi đơn bnhiu tiền?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-12-22' AND '2025-12-28' AND valid=1 AND 1=1 GROUP BY oid);