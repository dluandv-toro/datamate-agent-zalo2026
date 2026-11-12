-- Run against dev_002.sqlite, not the raw source schema.

-- q_008fdebb6ec9 | Tháng 11 năm 2025, nhóm trà có mặt hàng nào bán được nhiều ly nhất?
-- UNANSWERABLE: Không có danh mục hoặc cột nhóm hàng; không tự suy nhóm từ tên.

-- q_00bf8df3ea0b | Rieng ngay hom nay doanh thu quan la bao nhieu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-04' AND '2025-03-04' AND valid=1 AND 1=1;

-- q_03bbdfa6e0d5 | Hom ni quan duoc may don roi?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-09-09' AND '2025-09-09' AND valid=1 AND 1=1;

-- q_040d437fdf09 | trung binh moi don shop mik th1/2025 gia tri dc bnhiu z nhi
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND valid=1 AND 1=1 GROUP BY oid);

-- q_04e55a8f8c0c | 6-2025 trung binh 1 don dem ve bao nhieu doanh thu?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1 GROUP BY oid);

-- q_0ac818a0f5f2 | T2/2026 don huy chiem bao nhieu phan tram?
SELECT ROUND(100.0*SUM(cancel)/NULLIF(COUNT(*),0),2) FROM orders WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND 1=1;

-- q_0c62d2078959 | Thang 6 nam 2025 quan co may don bi huy?
SELECT SUM(cancel) FROM orders WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND 1=1;

-- q_0ef28ee17f12 | Số ly Nước ép cam (M) bán được trong tháng 3/2025 là bao nhiêu?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND product IN ('Nước ép cam (M)');

-- q_1f1a1f45b377 | Hôm qua quán bán được nhiêu tiền rứa?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-21' AND '2026-02-21' AND valid=1 AND 1=1;

-- q_2ac539902fe6 | Thang 2/26 so voi cung thang nam truoc, doanh thu thay doi bao nhieu %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_2ed4740ec705 | Dthu th 3/26 tang truong bnhiu % so th 3/25?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_363b113bf3bd | T11/2025 trung binh 1 don gia tri bao nhieu?
SELECT ROUND(AVG(v),0) FROM (SELECT SUM(amount) v FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1 GROUP BY oid);

-- q_459109bda652 | Tháng 10/2025 nhóm cà phê chiếm bao nhiêu % doanh thu?
-- UNANSWERABLE: Không có danh mục hoặc cột nhóm hàng; không tự suy nhóm từ tên.

-- q_45cb42f4dc7b | Doanh thu th8/2025 so voi thang lien truoc thay doi may %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_4847f9b75280 | Tháng 11/25 ngày mô quán bná nhiều tiền nhất?
SELECT day FROM orders WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND valid=1 AND 1=1 GROUP BY day ORDER BY SUM(amount) DESC,day LIMIT 1;

-- q_4ef479fd4803 | So voi thang lien truoc, th10/2025 doanh thu len xuong bao nhieu %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_54bbf080f0cd | Liệt kê 3 mặt hàng bán chạy nhất tháng 6/2025.
SELECT product FROM sales WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 3;

-- q_585664a97754 | Hôm qua có mấy đơn rứa?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-11-01' AND '2025-11-01' AND valid=1 AND 1=1;

-- q_5896bf2cce00 | Tỉ lệ đh huỷ T4/2025 bnhiu % z?
SELECT ROUND(100.0*SUM(cancel)/NULLIF(COUNT(*),0),2) FROM orders WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND 1=1;

-- q_61cfc26159fa | Doanh thu bữa qua của quán tổng cộng được bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-02' AND '2025-05-02' AND valid=1 AND 1=1;

-- q_663c209f7209 | Hom qua chot duoc may don?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2026-05-19' AND '2026-05-19' AND valid=1 AND 1=1;

-- q_735ea0888aab | Tháng 3/2025, trong các khách hàng, ai trung thành nhất?
SELECT customer FROM orders WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY COUNT(DISTINCT day) DESC,customer LIMIT 1;

-- q_7616f1a1f0ee | Doanh thu T1/2026 quán được bao nhiêu hỉ?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND valid=1 AND 1=1;

-- q_9b5377726889 | Quý 2/2025 quán có mấy đơn rứa?
SELECT COUNT(DISTINCT oid) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-06-30' AND valid=1 AND 1=1;

-- q_a77ff9dcc3e7 | be oi th10/2025 top 3 mon ban nhiu nhut la j z ha
SELECT product FROM sales WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ') GROUP BY pid ORDER BY SUM(qty) DESC,pid ASC LIMIT 3;

-- q_a79c3c340077 | So voi T4/2025 thi T4/2026 doanh thu tang truong bao nhieu %?
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_ae10c252dc7a | Tháng 9/2025 nhóm trà sữa bán được bao nhiêu ly?
-- UNANSWERABLE: Không có danh mục hoặc cột nhóm hàng; không tự suy nhóm từ tên.

-- q_b2bbe9c1e9fc | Tháng 2/2025 bán ra bao nhiêu ly Cà phê sữa (M)?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND valid=1 AND product IN ('Cà phê sữa (M)');

-- q_c120861e5dd1 | Tổng doanh thu hôm qua quán được bao nhiêu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-08' AND '2025-07-08' AND valid=1 AND 1=1;

-- q_c2ba3823e50f | Ti le huy don T2/2025 bao nhieu %?
SELECT ROUND(100.0*SUM(cancel)/NULLIF(COUNT(*),0),2) FROM orders WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND 1=1;

-- q_c64c6d29f583 | Tháng này quán bán ra tổng cộng mấy ly size M, cộng tất cả các món?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-24' AND valid=1 AND LOWER(product) LIKE '%(m)';

-- q_cfcb5f8a241f | Thang ni quan ban duoc may ly size L, tinh tat ca do uong?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2026-05-01' AND '2026-05-24' AND valid=1 AND LOWER(product) LIKE '%(l)';

-- q_d857fdab9c0a | ủa th4/2026 dthu shop mik tăng hay giảm mí % so vs thang trc zị hen 😅
WITH a(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2) FROM a,b;

-- q_dbb084b9361d | 5/25 quan thu ve bao nhieu doanh thu?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND valid=1 AND 1=1;

-- q_dec759a2f085 | Tháng 4/2026 bán ra bao nhiêu ly Latte (M)?
SELECT COALESCE(SUM(qty),0) FROM sales WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND valid=1 AND product IN ('Latte (M)');

-- q_e6c703f05070 | th4/2025 kó bnhiu đơn bị huỷ zậy?
SELECT SUM(cancel) FROM orders WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND 1=1;

-- q_e76cb855b50c | 2/25 bi huy bao nhieu don?
SELECT SUM(cancel) FROM orders WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND 1=1;

-- q_ede70b7f6c13 | Th9/2025 3 khach nao chi nhieu tien nhat?
SELECT customer FROM orders WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND valid=1 AND 1=1 AND customer_id IS NOT NULL GROUP BY customer_id ORDER BY SUM(amount) DESC,customer LIMIT 3;

-- q_f118a00dc479 | Thang 7 nam 2025 ngay nao ban dat nhat, tinh theo doanh thu?
SELECT day FROM orders WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND valid=1 AND 1=1 GROUP BY day ORDER BY SUM(amount) DESC,day LIMIT 1;

-- q_f4e0630ebcb1 | Bữa nay quán bán được bao nhiêu tiền rồi?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-07-26' AND '2025-07-26' AND valid=1 AND 1=1;

-- q_fe5788dae82e | Th 12/25 doanh thu cua quan duoc bao nhieu vay?
SELECT COALESCE(SUM(amount),0) FROM sales WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND valid=1 AND 1=1;