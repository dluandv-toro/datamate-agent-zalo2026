-- Run against dev_005.sqlite, not the raw source schema.

-- q_01d1099489a0 | Từ đầu tháng này tới hết hnay, dthu cao hay thấp hơn cùng kỳ tháng trước mấy %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-18' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-02-01' AND '2025-02-18' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_037178b58fcc | Từ đầu năm tới hnay tiệm có bnhiu đơn hàng rồi?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-03-16' AND valid=1 AND 1=1;

-- q_03bee605bf7f | Tổng tiền bán tháng 10/25?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1;

-- q_05421814d0e3 | Thuốc kê đơn th này bán được bnhiu tiền gồi?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-10' AND valid=1 AND COALESCE(prescription,0)=1;

-- q_0da15db21978 | Th5/2025 thuốc kê đơn chiếm bao nhiêu % tổng dthu?
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND COALESCE(prescription,0)=1)/NULLIF((SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1),0),2);

-- q_0dff1966b7c3 | Tuần trước bình quân 1 đơn được bnhiu dthu?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-07-28' AND '2025-08-03' AND valid=1 AND 1=1 GROUP BY oid);

-- q_0ea6fdb19b86 | So số lọ Efticol 0,9% lốc 10 lọ x 10ml bán ra trong 30 ngày kể từ ngày 26/01/2026, ngày tăng giá lên 2.800đ, với 30 ngày ngay trước ngày đó: tăng hay giảm bao nhiêu %?
WITH a(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Efticol 0,9% lốc 10 lọ x 10ml') AND day BETWEEN '2026-01-26' AND '2026-02-24'),b(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Efticol 0,9% lốc 10 lọ x 10ml') AND day>='2025-12-27' AND day<'2026-01-26') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_105bc863feea | 4/2026 tiệm bán hàng ko kê đơn được nhiêu tiền z?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND COALESCE(prescription,0)=0;

-- q_107e86e608dc | Th6/2025 hàng ko kê đơn bán đc bnhiu tiền ha?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND COALESCE(prescription,0)=0;

-- q_1473ee8c46fd | So với cùng số ngày đầu tháng trước, dthu tháng này hơn hay kém bao nhiêu phần trăm ha?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-17' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-17' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_15dd37187b0d | Khách có mua hồi th6/2025, bao nhiêu % mua ít nhất 4 đơn z?
SELECT ROUND(100.0*SUM(CASE WHEN n>=4 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id);

-- q_18d3b12b578f | Tiffy Dey hộp 25 vỉ x 4 viên lên giá 1.200đ từ ngày 02/06/2025; so 14 ngày kể từ ngày tăng giá với 14 ngày ngay trước, lượng bán tính theo viên tăng hay giảm bao nhiêu phần trăm?
WITH a(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Tiffy Dey hộp 25 vỉ x 4 viên') AND day BETWEEN '2025-06-02' AND '2025-06-15'),b(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Tiffy Dey hộp 25 vỉ x 4 viên') AND day>='2025-05-19' AND day<'2025-06-02') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_1bd68f25b288 | Tiệm mình thường đông khách nhất dào mấy giờ z?
-- UNANSWERABLE: Không ghi giờ đặt đơn.

-- q_1fafcc702c72 | Tháng 2 năm 2026, nhóm vitamin khoáng chất thì mặt hàng nào thu về nhiều tiền nhất?
SELECT product FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND category IN ('vitamin khoáng chất') AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(amount) DESC,pid ASC LIMIT 1;

-- q_2199b91fe707 | T3/2025 ngay nao doanh thu cao nhta?
SELECT day FROM orders WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1 GROUP BY day ORDER BY SUM(amount) DESC,day LIMIT 1;

-- q_21c1f1a2bf98 | Dthu thang 2 nam 2026 so cung ky nam ngoai tang hay giam bnhiu %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_2362d5a2c101 | So cùng kỳ năm trước, doanh thu tháng 4/2026 tăng/giảm mấy phần trăm?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_32235635199c | Doanh thu tháng 1/2025 của sốp mình được nhiêu ha?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND valid=1 AND 1=1;

-- q_34e7f4ed662a | Tháng 8/25 tiệm bị huỷ mấy % đơn rứa?
SELECT ROUND(100.0*SUM(cancel)/NULLIF(COUNT(*),0),2) FROM orders WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND 1=1;

-- q_378a68e7ff82 | Tiffy Dey hộp 25 vỉ x 4 viên đổi giá từ 1.200đ lên 1.300đ vào ngày 16/10/2025. 30 ngày kể từ ngày đó bán được nhiều hay ít hơn 30 ngày liền trước bao nhiêu %, tính theo viên?
WITH a(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Tiffy Dey hộp 25 vỉ x 4 viên') AND day BETWEEN '2025-10-16' AND '2025-11-14'),b(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Tiffy Dey hộp 25 vỉ x 4 viên') AND day>='2025-09-16' AND day<'2025-10-16') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_382bb57c049d | Th3/2025 khách nào mua nhiều đơn nhất ha?
SELECT customer FROM orders WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY COUNT(*) DESC,customer LIMIT 1;

-- q_38b56b8238b5 | Cửa hàng bán được bao nhiêu đơn trong 7 ngày gần nhất?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-07-03' AND '2025-07-09' AND valid=1 AND 1=1;

-- q_3af7b33f08a6 | Doanh thu T11/2025, T12/2025, T1/2026, ghi theo dung thu tu do giup minh
SELECT v FROM (SELECT '2025-11' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-12' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-01' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1) v) ORDER BY month;

-- q_3ed8a306be83 | Bìn quân 1 đơn th3/2026 bao nhiêu tiền?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1 GROUP BY oid);

-- q_409bb74c67b4 | 06/2025 khách mua từ 6 đơn trở lên chiếm mấy % số khách có mua?
SELECT ROUND(100.0*SUM(CASE WHEN n>=6 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id);

-- q_44ae4ba9010d | 05/2025 co bao nhieu don bi huy?
SELECT SUM(cancel) FROM orders WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND 1=1;

-- q_4633acb03075 | Tháng này tới giờ dthu so với tháng trước tăng hay giảm mấy % z?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-13' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-13' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_47d9c87fa49d | Tháng 2/2026 trong nhóm mắt mũi họng, mặt hàng nào bán được nhiều tiền nhất?
SELECT product FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND category IN ('mắt mũi họng') AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(amount) DESC,pid ASC LIMIT 1;

-- q_4812f4775924 | Th3/2025 bao nhieu khach mua it nhat 6 don?
SELECT COUNT(*) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id) WHERE n>=6;

-- q_4dff582efe40 | Tuần trước, 5 sản phẩm nào bán chạy nhất?
SELECT product FROM sales WHERE day BETWEEN '2025-09-15' AND '2025-09-21' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 5;

-- q_4eb97c2cc49a | Th2/2026 trung bình 1 đơn mang về bnhiu dthu?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1 GROUP BY oid);

-- q_5529c849e209 | T5/2025 bao nhieu % khach mua tu 6 don tro len, tinh tren so khach co mua?
SELECT ROUND(100.0*SUM(CASE WHEN n>=6 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id);

-- q_576830198619 | 5-2025 khách nữ mua bnhiu tiền?
-- UNANSWERABLE: Không ghi giới tính khách hàng.

-- q_5aad27b686f6 | Tuan truoc trung binh 1 don hang co doanh thu bao nhieu?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-12-15' AND '2025-12-21' AND valid=1 AND 1=1 GROUP BY oid);

-- q_5b50ea8b0bae | Tiền bán Savi Losartan 50mg hộp 3 vỉ x 10 viên tháng 2/2025 là bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND valid=1 AND product IN ('Savi Losartan 50mg hộp 3 vỉ x 10 viên');

-- q_5e570feb5c4c | So với cùng tháng năm trước, doanh thu tháng 3 năm 2026 thay đổi mấy phần trăm?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_6066d5e1f466 | 12-2025 có mấy khách mua từ 6 đơn trở lên nhỉ?
SELECT COUNT(*) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id) WHERE n>=6;

-- q_60f97553a06e | coi jùm mik, từ đầu năm nay tới hết hôm nay dthu kủa shop đc bnhiu rooif đó??
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-05-02' AND valid=1 AND 1=1;

-- q_62cb89435b45 | T6/2025 thuoc ke don ban duoc bao nhieu tien?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND COALESCE(prescription,0)=1;

-- q_632bc2910cb3 | Dthu các thuốc có hoạt chất Povidon iod tháng 7/25 bnhiu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND ingredient IN ('Povidon iod');

-- q_69cc1e2a87ca | Tháng 3/2025 có mấy ngày doanh thu đạt 10.000.000 đồng trở lên?
SELECT COUNT(*) FROM (SELECT day FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1 GROUP BY day HAVING SUM(amount)>=10000000);

-- q_6cd986ac9717 | Số đơn huỷ th2/2025?
SELECT SUM(cancel) FROM orders WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND 1=1;

-- q_766d53528ee4 | Tháng 2/25 qua tháng 3/25 rồi tháng 4/25, dthu có tăng liên tục ko ta?
WITH m AS (SELECT '2025-02' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-03' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-04' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END FROM x;

-- q_7672cf2a7ca9 | Năm ni, tính từ đầu năm đến hết hôm nay, doanh thu của tiệm được bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-04-03' AND valid=1 AND 1=1;

-- q_7d043dbd4908 | Dthu 3 tháng 7/2025, 8/2025, 9/2025 lần lượt từng tháng là bnhiu?
SELECT v FROM (SELECT '2025-07' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-08' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-09' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1) v) ORDER BY month;

-- q_7f61dbb4d934 | 8-2025 có bnhiu đơn doanh thu từ 40.000 đồng trở lên?
SELECT COUNT(*) FROM (SELECT oid FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1 GROUP BY oid HAVING SUM(amount)>=40000);

-- q_7f8c9bee1754 | Thang 6/25 tiem ban duoc bao nhieu tien?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1;

-- q_81ad9f46a16d | Top 5 khách hàng mua nhiều tiền nhất tuần rồi là ai?
SELECT customer FROM orders WHERE day BETWEEN '2025-12-22' AND '2025-12-28' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY SUM(amount) DESC,customer LIMIT 5;

-- q_827cb0083082 | Đếm giùm mấy ngày trong th1/2026 dthu cả ngày từ 9.300.000 đồng trở lên nha
SELECT COUNT(*) FROM (SELECT day FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1 GROUP BY day HAVING SUM(amount)>=9300000);

-- q_83107c3303b5 | Tuần trước bán được bao nhiêu tền ha?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-21' AND '2025-04-27' AND valid=1 AND 1=1;

-- q_89d88aa1eae8 | th9/2025 khach nao mua nhìu đơn nhứt á
SELECT customer FROM orders WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY COUNT(*) DESC,customer LIMIT 1;

-- q_8c680cbcf6b0 | Trong 3 tháng 4/2025, 5/2025, 6/2025 tháng nào bán được nhiều tiền nhất ha?
SELECT month FROM (SELECT '2025-04' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-05' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-06' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1) v) ORDER BY v DESC,month LIMIT 1;

-- q_8caa49a3fc7d | Tháng này các thuốc có hoạt chất Vitamin C bán được bnhiu tiền?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-10' AND valid=1 AND ingredient IN ('Vitamin C');

-- q_8eacb946fa1a | Tien ban hang 7 ngay gan nhat duoc bao nhieu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-07' AND valid=1 AND 1=1;

-- q_8ef1f824e97e | Trong tháng 1 năm 2026, bao nhiêu đơn có ít nhất một mặt hàng nhóm dùng ngoài?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND category IN ('dùng ngoài');

-- q_8fafcdce942f | Từ đầu năm tới hnay tiệm bán được bnhiu tiền rồi?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-09-23' AND valid=1 AND 1=1;

-- q_9498d6b37278 | thang nay thuoc ke don chiem bn % dthu kua shop mik
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-10' AND valid=1 AND COALESCE(prescription,0)=1)/NULLIF((SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-10' AND valid=1 AND 1=1),0),2);

-- q_9692709e7d81 | Tiền bán thuốc kê đơn th11/2025 là bnhiu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND COALESCE(prescription,0)=1;

-- q_978b7f61250e | T11/2025 nhóm thực phẩm chức năng chiếm mấy % dthu?
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND category IN ('thực phẩm chức năng'))/NULLIF((SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1),0),2);

-- q_9a905959d8ff | tu dau nam den het hom nay cua hang co tong cong bao nhieu don hang
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-06-28' AND valid=1 AND 1=1;

-- q_a010ef0a217f | Tháng 3/2026 có bao nhiêu bữa doanh thu của tiệm đạt từ 11 củ trở lên?
SELECT COUNT(*) FROM (SELECT day FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1 GROUP BY day HAVING SUM(amount)>=11000000);

-- q_a0b76dd10f70 | Tuần rồi mỗi đơn trung bình mang về bnhiu dthu z?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-02-24' AND '2025-03-02' AND valid=1 AND 1=1 GROUP BY oid);

-- q_a1195f9fe04c | Tháng 7/2025 thuốc kê đơn chiếm bao nhiêu phần trăm doanh thu của nhà thuốc?
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND COALESCE(prescription,0)=1)/NULLIF((SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1),0),2);

-- q_a1deeb0f213d | Dem so don th12/2025 co tien hang dat 130.000 dong tro len
SELECT COUNT(*) FROM (SELECT oid FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND 1=1 GROUP BY oid HAVING SUM(amount)>=130000);

-- q_a418a876f69f | T9/2025 ngàynào dthu cao nhất?
SELECT day FROM orders WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1 GROUP BY day ORDER BY SUM(amount) DESC,day LIMIT 1;

-- q_b3c75e9f2c97 | Tuần trước tổng bnhiu đh z?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-02-17' AND '2025-02-23' AND valid=1 AND 1=1;

-- q_b9c6ed02f53d | Tháng 1/2026 tiền bán hàng không cần đơn bác sĩ được mấy đồng?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND COALESCE(prescription,0)=0;

-- q_be70a1626009 | Cho xin doanh thu lần lượt từng T2/2026, T3/2026, T4/2026 nha
SELECT v FROM (SELECT '2026-02' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-03' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-04' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1) v) ORDER BY month;

-- q_bff16856342f | Tuần này tính tới hôm nay doanh thu cửa hàng là bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-04' AND '2026-05-08' AND valid=1 AND 1=1;

-- q_c011cf38470d | Tháng 11 năm 2025 mỗi đơn bình quân được bao nhiêu doanh thu ha?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1 GROUP BY oid);

-- q_c0d31d97c743 | Trong dthu T11/2025, nhóm ho cảm cúm được bao nhiêu phần trăm?
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND category IN ('ho cảm cúm'))/NULLIF((SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1),0),2);

-- q_c65b4afeafd1 | e ơi dthu shop mik th5/2025 so vs thang lien trc do tang hay giam mí % z nghen
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_c8c553b90c18 | T3/2026 có mấy đơn tiền hàng từ 42.000 đồng trở lên z?
SELECT COUNT(*) FROM (SELECT oid FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1 GROUP BY oid HAVING SUM(amount)>=42000);

-- q_ca85266e5cfa | Minh muon tang qua khach quen, dem giup so khach mua tu 6 don tro len trong th3/2026.
SELECT COUNT(*) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id) WHERE n>=6;

-- q_cc69cb411f24 | có bao nhiêu đơn huỷ trong th10/2025
SELECT SUM(cancel) FROM orders WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND 1=1;

-- q_cd3203f2d813 | Tháng 9 năm 2025 Nurofen for Children hỗn dịch chai 60ml bán được mấy chai vậy?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND product IN ('Nurofen for Children hỗn dịch chai 60ml');

-- q_d5157cc4acfe | Tháng 10/25 nhóm mắt mũi họng thu được bnhiu tiền?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND category IN ('mắt mũi họng');

-- q_d62189fd9ee2 | Doanh thu 3 thang tu th3/2025 den th5/2025, thang nao cao nhat?
SELECT month FROM (SELECT '2025-03' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-04' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-05' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1) v) ORDER BY v DESC,month LIMIT 1;

-- q_da623a004480 | Tháng 3/2025 bán Prednisolon 5mg Boston chai 500 viên được bao nhiêu tiền?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND product IN ('Prednisolon 5mg Boston chai 500 viên');

-- q_e39bf5fd32c6 | Tuần ni khách mô mua nhiều tiền nhất?
SELECT customer FROM orders WHERE day BETWEEN '2025-08-25' AND '2025-08-28' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY SUM(amount) DESC,customer LIMIT 1;

-- q_e6ffb654ce0b | Tháng này đơn huỷ chiếm nhiêu % toàn bộ đơn z?
SELECT ROUND(100.0*SUM(cancel)/NULLIF(COUNT(*),0),2) FROM orders WHERE day BETWEEN '2026-05-01' AND '2026-05-10' AND 1=1;

-- q_f0bb331484b7 | 7 ngày gần nhất được bnhiu đơn gồi?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2026-03-12' AND '2026-03-18' AND valid=1 AND 1=1;

-- q_f18a6235b749 | Th 4/25 ai mua nhieu don nhat?
SELECT customer FROM orders WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY COUNT(*) DESC,customer LIMIT 1;

-- q_f4a5eee7f524 | Từ th 1/25 tới th 3/25, dthu tháng sau đều cao hơn tháng trước hả?
WITH m AS (SELECT '2025-01' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-02' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-03' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END FROM x;

-- q_f8715dcf6ad0 | Tu 1/1 nam nay toi het hom nay ban ra duoc may don roi?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-10-10' AND valid=1 AND 1=1;

-- q_fc4f06f3006b | Dthu T6/2025 so tháng liền trước tăng hay giảm mấy %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_fda16d2c768c | Doanh thu thuốc hoạt chất Paracetamol + Phenylephrin + Clorpheniramin tháng này là bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-10' AND valid=1 AND ingredient IN ('Paracetamol + Phenylephrin + Clorpheniramin');