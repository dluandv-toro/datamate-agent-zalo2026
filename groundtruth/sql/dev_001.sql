-- Run against dev_001.sqlite, not the raw source schema.

-- q_01d1fc600b26 | Doanh thu của Bia Heineken 330ml trong tháng 7 năm 2025 là bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND product IN ('Bia Heineken 330ml');

-- q_0537f6e4f5ab | So sánh 3/25, 4/25 và 5/25 xem tháng nào cửa hàng bán đc nhiều tiền nhất
SELECT month FROM (SELECT '2025-03' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-04' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-05' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1) v) ORDER BY v DESC,month LIMIT 1;

-- q_05ab1c71dcaa | Ai là khách có số đơn mua nhiều nhất trong tháng 4 năm 2025?
SELECT customer FROM orders WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY COUNT(*) DESC,customer LIMIT 1;

-- q_08f075b54698 | Từ đầu năm tới hết hnay tiệm có tổng cộng bnhiu đh rồi?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-09-12' AND valid=1 AND 1=1;

-- q_09e3efc66c68 | T5/2025 trung bình mỗi đơn giá trị bnhiu?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1 GROUP BY oid);

-- q_0ed1ebc4fe4d | Khách mua ít nhất 4 đơng trong tháng 11/2025 có mấy người?
SELECT COUNT(*) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id) WHERE n>=4;

-- q_0f59f61affd1 | Tu dau nam toi nay co bao nhieu don roi?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-03-12' AND valid=1 AND 1=1;

-- q_11c915f78c7e | Tuần này tiệm có bnhiu đh rồi?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2026-06-29' AND '2026-07-02' AND valid=1 AND 1=1;

-- q_1618b7c50ae7 | Trong khách mua th7/2025, mấy % mua từ 3 đh trở lên?
SELECT ROUND(100.0*SUM(CASE WHEN n>=3 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id);

-- q_18b0cb2e9c4c | 8/2025 đếm giùm mấy đh dthu từ 180.000đ trở lên
SELECT COUNT(*) FROM (SELECT oid FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1 GROUP BY oid HAVING SUM(amount)>=180000);

-- q_1e3b66ee62f2 | Thang ni doanh thu ban tai quay voi ban qua dien thoai lan luot la bao nhieu dong vay?
-- UNANSWERABLE: Không có thông tin kênh bán hàng.

-- q_23f483dd4193 | Tuần này cửa hàng có mấy đơn thế?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-11-10' AND '2025-11-14' AND valid=1 AND 1=1;

-- q_262952036572 | 3 mặt hàng bán chạy nhất tuần rồi là những mặt hàng nào?
SELECT product FROM sales WHERE day BETWEEN '2026-01-19' AND '2026-01-25' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 3;

-- q_278b0742d740 | Th4/2026 có bao nhiêu mặt hàng có mặt trong từ 84 đơn khác nhau trở lên?
SELECT COUNT(*) FROM (SELECT pid FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1 AND product!='Phí phục vụ' GROUP BY pid HAVING COUNT(DISTINCT oid)>=84);

-- q_279180641d59 | Tháng 7/2025 có bao nhiêu mặt hàng xuất hiện trong ít nhất 74 đơn hàng?
SELECT COUNT(*) FROM (SELECT pid FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1 AND product!='Phí phục vụ' GROUP BY pid HAVING COUNT(DISTINCT oid)>=74);

-- q_29e1057e3fbd | Doanh thu thang nay tang hay giam may % so voi cung so ngay thang truoc?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-11' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-11' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_33dcfa1e37c9 | Th7/2025 đh bị huỹ chiếm bnhiu %?
SELECT ROUND(100.0*SUM(cancel)/NULLIF(COUNT(*),0),2) FROM orders WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND 1=1;

-- q_37d9de7f49d9 | Dthu T4/2026 thay đổi mấy % so với tháng liền trước z?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_3b20bc6d6427 | Lạc rang muối 200g lên giá 21.000đ từ ngày 01/09/2025; so 30 ngày kể từ ngày tăng giá với 30 ngày ngay trước, số gói bán ra tăng hay giảm bao nhiêu phần trăm?
WITH a(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Đậu phộng rang muối 200g') AND day BETWEEN '2025-09-01' AND '2025-09-30'),b(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Đậu phộng rang muối 200g') AND day>='2025-08-02' AND day<'2025-09-01') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_3cac54cdb967 | Dthu 7 ngay gan nhat bnhiu z?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-02-05' AND '2025-02-11' AND valid=1 AND 1=1;

-- q_49b8346acb90 | Th11/2025 doanh thu tiệm được bao nhiêu vậy?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1;

-- q_4cffc6443c2c | Dthu th1/2026 đc bnhiu z?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1;

-- q_4f77d67fdf9c | T11/2025 bao nhieu ngay doanh thu tu 9.500.000d tro lne?
SELECT COUNT(*) FROM (SELECT day FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1 GROUP BY day HAVING SUM(amount)>=9500000);

-- q_5415c46d8a2e | Th2/2026 có mấy ngày dthu từ 18 triệu trở lên z?
SELECT COUNT(*) FROM (SELECT day FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1 GROUP BY day HAVING SUM(amount)>=18000000);

-- q_55929bed8ced | mk tinh set nguog tang qa ne, th2/2025 bn don tien hang tu 190k tro len gium mik nha
SELECT COUNT(*) FROM (SELECT oid FROM sales WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND valid=1 AND 1=1 GROUP BY oid HAVING SUM(amount)>=190000);

-- q_55e2e56d2787 | Thang 5 nam 2026 ngay nao tiem ban duoc nhieu tien nhat vay?
SELECT day FROM orders WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1 GROUP BY day ORDER BY SUM(amount) DESC,day LIMIT 1;

-- q_5860bae9659f | Dthu th này so với cùng số ngày đầu th trước hơn hay kém mấy % z?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-28' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-28' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_5aef26f2ebb6 | Th4/2026 khách nữ mua tổng cộng bnhiu tiền z?
-- UNANSWERABLE: Không có thông tin giới tính khách hàng.

-- q_5dce492e5f1a | Dthu T3/2026 tăng hay giảm mấy % so cùng kỳ năm trước?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_625ec1abde64 | Hnay tiệm bán đc bnhiu tiền rồi?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-06-26' AND '2026-06-26' AND valid=1 AND 1=1;

-- q_6c9f50b55906 | Khách mua từ 5 đh trở lên th6/2025 chiếm bnhiu % tất cả khách đạ mua tháng đó?
SELECT ROUND(100.0*SUM(CASE WHEN n>=5 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id);

-- q_6dd1a1921d60 | Tuần trước bình quân mỗi o đờ mang về bao nhiêu doanh thu?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-09-22' AND '2025-09-28' AND valid=1 AND 1=1 GROUP BY oid);

-- q_6ed01172bd03 | 3/26 khách đường Lý Thường Kiệt với khách đường Nguyễn Văn Nghi, bên nào mua nhiều tiền hơn z?
-- UNANSWERABLE: Không có địa chỉ khách hàng.

-- q_7196b4e35b1b | 9/2025 binh quan 1 don dc bao nhieu doanh thu?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1 GROUP BY oid);

-- q_72e220b80878 | Th 9/25 ai là khách mua nhiêuf lần nhất, đếm theo số đơn?
SELECT customer FROM orders WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY COUNT(*) DESC,customer LIMIT 1;

-- q_7dff48b107f0 | Nhom thuc pham thang 2/25 ban duoc bao nhieu tien?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND valid=1 AND category IN ('thực phẩm');

-- q_8426163ea7bd | Tuan truoc tong doanh thu duoc bao nhieu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-07' AND valid=1 AND 1=1;

-- q_8694ac4443ef | Tháng 1/2026 có bao nhiêu đơn mua hàng nhóm bia?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND category IN ('bia');

-- q_8728cb609428 | 2/26 so với cùng kỳ năm trước, doanh thu lên hay xuống bao nhiêu % vậy?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_8fef6f1e6ff0 | Hôm nay bán đc mấy đơn rồi ta?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2026-02-20' AND '2026-02-20' AND valid=1 AND 1=1;

-- q_92c6660df209 | T2/2025 tiem co bao nhieu don bi huy?
SELECT SUM(cancel) FROM orders WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND 1=1;

-- q_95427850405e | 30 ngày gần nhất tiệm bán tổng cộng mấy gói z?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2026-04-16' AND '2026-05-15' AND valid=1 AND unit IN ('gói');

-- q_9d4a0d4b4bcd | cko xin dthu th7/2025, th8/2025, th9/2025 nhé 🙏
SELECT v FROM (SELECT '2025-07' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-08' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-09' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1) v) ORDER BY month;

-- q_9e28638a40cb | Từ đầu năm tới chừ tiệm bán được bao nhiêu tiền rồi?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-04-04' AND valid=1 AND 1=1;

-- q_9e82414141dd | Th1/2025 khách nào mua nhiều đơn nhất z?
SELECT customer FROM orders WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY COUNT(*) DESC,customer LIMIT 1;

-- q_a5c0d50944b4 | Tháng 9/2025 số đơn có mua hàng nhóm bánh kẹo là bao nhiêu?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND category IN ('bánh kẹo');

-- q_a6cf2d550014 | Tháng 11 năm 2025, nhóm gạo có mặt hàng nào bán được nhiều kg nhất?
SELECT product FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND category IN ('gạo') AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 1;

-- q_a8da9136963f | 7 ngay gan nhat tiem co bnhiu don?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-03-31' AND '2025-04-06' AND valid=1 AND 1=1;

-- q_aa7c51569962 | Dthu th2/2025 so tháng liền trước lên hay xuống bnhiu %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_ab14596b6b93 | T10/2025 dthu hơn hay kém th trước nhiêu %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_ab595fc253e0 | Tuần trước khách mua trung bình mội đơn hết bao nhiêu tiền?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2026-01-26' AND '2026-02-01' AND valid=1 AND 1=1 GROUP BY oid);

-- q_af1b6f2ebf9b | Từ đầu năm tới nay dthu đc bnhiu z?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-11-22' AND valid=1 AND 1=1;

-- q_b1ee04ab9d3f | Th2, th3, th4/2026 tháng nào tiệm bán được nhiều tiền nhất z?
SELECT month FROM (SELECT '2026-02' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-03' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-04' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1) v) ORDER BY v DESC,month LIMIT 1;

-- q_b3c49510b3b7 | 04/2025 nhóm hoá phẩm chiếm bnhiu % dthu cả tiệm?
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND category IN ('hoá phẩm'))/NULLIF((SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1),0),2);

-- q_b3c5bd56d757 | 5-2026 huỷ mất mấy đơn z?
SELECT SUM(cancel) FROM orders WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND 1=1;

-- q_b723bbe29e20 | T11/2025 có mấy đh dthu từ 400.000đ trở lên?
SELECT COUNT(*) FROM (SELECT oid FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1 GROUP BY oid HAVING SUM(amount)>=400000);

-- q_b7ad6a55cf62 | Trong tháng 9 năm 2025, bao nhiêu đơn có ít nhất một mặt hàng nhóm đồ ăn vặt?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND category IN ('đồ ăn vặt');

-- q_b963dcade0d3 | 4/2026 có mấy đh bị huỷ hả?
SELECT SUM(cancel) FROM orders WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND 1=1;

-- q_b9de131bae7d | chị ơi mik mún bít xíu, trog th8/2025 khach nao tong tien mua hang cao nhut, thanks e nha
SELECT customer FROM orders WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY SUM(amount) DESC,customer LIMIT 1;

-- q_be8b3469756d | Trong 3 tháng 6/2025 qua 7/2025 rồi 8/2025, doanh thu có tăng liên tục không?
WITH m AS (SELECT '2025-06' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-07' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-08' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END FROM x;

-- q_bf314c953c1e | Nhóm bánh kẹo tháng 10 năm 2025 dthu nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND category IN ('bánh kẹo');

-- q_c0287211ca77 | 10/2025 trong so khach co mua, bao nhieu % khach mua tu 3 don tro len?
SELECT ROUND(100.0*SUM(CASE WHEN n>=3 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id);

-- q_c0a590d269df | Tuần trước bán đc tổng mấy chai, tính hết các mặt hàng bán theo chai?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2026-03-23' AND '2026-03-29' AND valid=1 AND unit IN ('chai');

-- q_c2eaa7985cf2 | T5/2026 doanh thu so voi T5/2025 len hay xuong bao nhieu % z?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_c33e026f59e7 | Trong nhóm gia vị, mặt hàng nào có doanh thu cao nhất tháng 11/2025?
SELECT product FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND category IN ('gia vị') AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(amount) DESC,pid ASC LIMIT 1;

-- q_c3652d93727e | Th12/2025 tiệm bán đc tổng cộng bnhiu tiền z?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND 1=1;

-- q_c4fc35ebf2ee | Mặt hàng có chất lượng tốt nhất tháng 10/2025 là gì?
-- UNANSWERABLE: Không có dữ liệu đánh giá chất lượng mặt hàng.

-- q_c6bfd1c2506f | Tat ca mat hang tinh theo goi, tuan truoc ban ra duoc may goi?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2026-03-02' AND '2026-03-08' AND valid=1 AND unit IN ('gói');

-- q_c8f95328ca75 | hoi nhanh xiu, dau goi clear 630g len 152k tu 28/5/2025 a, mun bit so chai ban 30 ngay tu bua do so vs 30 ngay trc do tang hay giam bn %
WITH a(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Dầu gội Clear 630g') AND day BETWEEN '2025-05-28' AND '2025-06-26'),b(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Dầu gội Clear 630g') AND day>='2025-04-28' AND day<'2025-05-28') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_caba1ee84f03 | Dthu từng tháng từ 02/2025 tới 04/2025 lần lượt bnhiu giùm?
SELECT v FROM (SELECT '2025-02' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-03' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2025-04' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1) v) ORDER BY month;

-- q_cc893126c047 | Tháng 11 năm 2025, nhóm chăm sóc cá nhân thì mặt hàng nào thu về nhiều tiền nhất?
SELECT product FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND category IN ('chăm sóc cá nhân') AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(amount) DESC,pid ASC LIMIT 1;

-- q_d4b2f0aaf69a | Tháng 8/2025 bán Bia Sài Gòn Special 330ml được bao nhiêu tiền?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND product IN ('Bia Sài Gòn Special 330ml');

-- q_d52c9b04ca54 | Dthu th1/2026, th2/2026, th3/2026 có tăng liên tục ko ha?
WITH m AS (SELECT '2026-01' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-02' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-03' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END FROM x;

-- q_d95266d008e5 | Tiền bán Sữa đặc Ông Thọ 380g tháng 5/2025 là bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND product IN ('Sữa đặc Ông Thọ 380g');

-- q_d9f743469198 | Sua dac Ong Tho 380g len 26k tu 13/11/2025, so hop ban 30 ngay tu hom do so voi 30 ngay truoc tang hay giam bnhiu % nhi?
WITH a(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Sữa đặc Ông Thọ 380g') AND day BETWEEN '2025-11-13' AND '2025-12-12'),b(v) AS (SELECT COALESCE(SUM(qty),0) FROM sales WHERE valid=1 AND product IN ('Sữa đặc Ông Thọ 380g') AND day>='2025-10-14' AND day<'2025-11-13') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_dad922a3924a | Tuần trước dthu được bnhiu z?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-06-16' AND '2025-06-22' AND valid=1 AND 1=1;

-- q_dce7cb2e38a8 | Thang 10 nam 2025 co may khach mua tu 5 don tro len?
SELECT COUNT(*) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id) WHERE n>=5;

-- q_e2bfd7f28a9a | Từ đầu tháng này đến hết hôm nay, doanh thu hơn hay kém cùng kỳ tháng rồi mấy %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-06-01' AND '2026-06-13' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-13' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_e3f5a85b72b4 | 3 thang 4/2026, 5/2026, 6/2026 tung thang doanh thu bao nhieu, ke lan luot?
SELECT v FROM (SELECT '2026-04' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-05' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-06' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND valid=1 AND 1=1) v) ORDER BY month;

-- q_e966e0e6802e | T3/2026 tới T5/2026, tháng nào dthu caonhất trong 3 tháng đó?
SELECT month FROM (SELECT '2026-03' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-04' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-05' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND valid=1 AND 1=1) v) ORDER BY v DESC,month LIMIT 1;

-- q_e9eeeaa6cb03 | Th4/2025 bnhiu khách mua từ 3 đh trở lên?
SELECT COUNT(*) FROM (SELECT customer_id,COUNT(*) n FROM orders WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id) WHERE n>=3;

-- q_eced47bf8f4b | Tuần rồi doanh thu trung bình một đơn là bao nhiêu vậy?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2026-05-11' AND '2026-05-17' AND valid=1 AND 1=1 GROUP BY oid);

-- q_f09bd63b0751 | Doanh thu tu 12/25 den 2/26 co thang sau luon cao hon thang truoc khong?
WITH m AS (SELECT '2025-12' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-01' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1) v UNION ALL SELECT '2026-02' month,(SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END FROM x;

-- q_f5fae09ccd1e | Tháng 8/2025 có mấy bữa tiệm bán được từ 10 củ trở lên?
SELECT COUNT(*) FROM (SELECT day FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1 GROUP BY day HAVING SUM(amount)>=10000000);

-- q_f66f667088cb | T6/2026 3 mặt hàng nào bán chạy nhất?
SELECT product FROM sales WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 3;

-- q_fa3b2b76f9b3 | 01/2026 co bao nhieu mat hang co mat trong tu 79 don khac nhau tro len?
SELECT COUNT(*) FROM (SELECT pid FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1 AND product!='Phí phục vụ' GROUP BY pid HAVING COUNT(DISTINCT oid)>=79);

-- q_fa92cbe8434c | Tháng 6/25 mỗi đơn trung bình đem về bao nhiêu doanh thu vậy?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1 GROUP BY oid);