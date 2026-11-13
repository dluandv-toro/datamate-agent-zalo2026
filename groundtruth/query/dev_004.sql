-- dev_004: DuckDB SQL over the tables exposed to the pipeline LLM.
-- Load with src.ingest.load_business(public_test, business_id, canon=False).
-- Every question is one standalone read-only SELECT/WITH.
-- CTEs normalize the original columns inside each query; no reference tables are required.
-- Schema sources: banggia, danhmuc, sogiaohang, sohanno, sonhaphang, tonkho, calendar, sobanhang_all

-- id: q_009187cd2960 | index: 0 | as_of_date: 2026-06-10
-- question: Tháng 5/2026 bán ra bao nhiêu cây Ống PVC Bình Minh D50 cây 4m?
-- TYPE: number
-- result: 77
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND product IN ('Ống PVC Bình Minh D50 cây 4m');

-- id: q_013b4ff35811 | index: 1 | as_of_date: 2025-11-16
-- question: Cho tôi biết doanh thu tuần này.
-- TYPE: number
-- result: 230034300
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-10' AND '2025-11-16' AND is_valid=1 AND 1=1;

-- id: q_02feb595d6b7 | index: 2 | as_of_date: 2026-06-10
-- question: Tháng 3/2026 bán ra bao nhiêu cây Ống PVC Bình Minh D32 cây 4m?
-- TYPE: number
-- result: 123
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND product IN ('Ống PVC Bình Minh D32 cây 4m');

-- id: q_03622bae312b | index: 3 | as_of_date: 2026-06-10
-- question: Th6/2025 khách có từ 4 đơn trở lên chiếm mấy % tổng số khách mua?
-- TYPE: percent
-- result: 25.71
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
)
SELECT ROUND(100.0*SUM(CASE WHEN n>=4 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2)
FROM (SELECT customer_id,COUNT(*) n
FROM orders
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id);

-- id: q_10831a6f3a2b | index: 4 | as_of_date: 2025-12-10
-- question: Tới hnay, mấy đơn bán chịu ghi ngày phải trả còn sau hôm nay vậy?
-- TYPE: number
-- result: 152
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
),
"due_dates" AS (
SELECT r."Mã đơn hàng" AS "oid", CAST(r."Ngày phải trả" AS DATE) AS "due"
FROM "sohanno" r
WHERE TRUE
)
SELECT COUNT(*)
FROM due_dates
JOIN orders USING(oid)
WHERE cancel=0 AND day<='2025-12-10' AND due>'2025-12-10';

-- id: q_169a123623e6 | index: 5 | as_of_date: 2026-06-10
-- question: Trong so khach mua th6/2025, may % co tu 3 don tro len?
-- TYPE: percent
-- result: 49.71
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
)
SELECT ROUND(100.0*SUM(CASE WHEN n>=3 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2)
FROM (SELECT customer_id,COUNT(*) n
FROM orders
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id);

-- id: q_1a312c2f71ac | index: 6 | as_of_date: 2026-06-10
-- question: Nước kiềm Ion Life 19L lên giá 79.500đ ngày 18/10/2025; lượng bình bán trong 30 ngày kể từ 18/10/2025 thay đổi bao nhiêu phần trăm so với 30 ngày liền trước?
-- TYPE: percent
-- result: 33.33
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Nước kiềm Ion Life 19L') AND day BETWEEN '2025-10-18' AND '2025-11-16'),b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Nước kiềm Ion Life 19L') AND day>='2025-09-18' AND day<'2025-10-18') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_1adddf599009 | index: 7 | as_of_date: 2025-03-02
-- question: Tới hôm nay, có mấy đơn bán chịu ghi ngày phải trả muộn hơn hôm nay (hạn đúng hôm nay không tính)?
-- TYPE: number
-- result: 145
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
),
"due_dates" AS (
SELECT r."Mã đơn hàng" AS "oid", CAST(r."Ngày phải trả" AS DATE) AS "due"
FROM "sohanno" r
WHERE TRUE
)
SELECT COUNT(*)
FROM due_dates
JOIN orders USING(oid)
WHERE cancel=0 AND day<='2025-03-02' AND due>'2025-03-02';

-- id: q_20221903b95b | index: 8 | as_of_date: 2026-06-10
-- question: Th3/2025 có mấy đơn bị huỷ vì giao trễ z?
-- TYPE: unanswerable
-- unanswerable: Không ghi lý do huỷ đơn.

-- id: q_203767dd52af | index: 9 | as_of_date: 2026-06-10
-- question: Trong tháng 3/2026, giờ cao điểm trong ngày của cửa hàng là mấy giờ?
-- TYPE: number
-- result: 8
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
)
SELECT hour
FROM orders
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1
GROUP BY hour
ORDER BY COUNT(*) DESC,hour
LIMIT 1;

-- id: q_22a7258b62bf | index: 10 | as_of_date: 2025-10-29
-- question: Dthu thang nay tinh toi hom nay so cung ky thang truoc hon kem may % z?
-- TYPE: percent
-- result: -5.38
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-29' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-29' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_2927db159ea7 | index: 11 | as_of_date: 2025-10-29
-- question: 30 ngày gần nhất được bnhiu đh nhỉ?
-- TYPE: number
-- result: 832
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-09-30' AND '2025-10-29' AND is_valid=1 AND 1=1;

-- id: q_30b4b858e958 | index: 12 | as_of_date: 2025-05-15
-- question: Tóp 5 sp bán nhiều nhất tuần rồi là gì z?
-- TYPE: list
-- result: ["Kẽm buộc 1mm", "Thép hộp 40x80 dày 1.4mm cây 6m", "Xi măng INSEE Power-S bao 50kg", "Đinh 5 phân", "Xi măng Hà Tiên PCB40 bao 50kg"]
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-05-05' AND '2025-05-11' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 5;

-- id: q_32ee3f6d23b0 | index: 13 | as_of_date: 2026-06-10
-- question: Doanh thu tháng 11/2025, 12/2025 và 1/2026 từng tháng là bao nhiêu?
-- TYPE: list
-- result: [1082991000, 1220545900, 1066528100]
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT v
FROM (SELECT '2025-11' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-12' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-01' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1) v)
ORDER BY month;

-- id: q_334da0ba920d | index: 14 | as_of_date: 2026-02-15
-- question: 7 ngày gần nhất có mấy mặt hàng ế, không bán được cái nào?
-- TYPE: number
-- result: 6
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT pid
FROM sales
WHERE is_valid=1 AND day<'2026-02-09' AND product!='Phí phục vụ' EXCEPT SELECT pid
FROM sales
WHERE day BETWEEN '2026-02-09' AND '2026-02-15' AND is_valid=1 AND 1=1);

-- id: q_36182821dc30 | index: 15 | as_of_date: 2026-06-10
-- question: 03/2026 khach o duong Mai Chi Tho mua het bao nhieu tien?
-- TYPE: unanswerable
-- unanswerable: Không có địa chỉ khách hàng.

-- id: q_3992410a9fd6 | index: 16 | as_of_date: 2026-05-10
-- question: 30 ngày gần nhất bán được bao nhiêu tiền
-- TYPE: number
-- result: 1155251700
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-11' AND '2026-05-10' AND is_valid=1 AND 1=1;

-- id: q_3b30972705b7 | index: 17 | as_of_date: 2026-06-10
-- question: T1/2025 ban duoc bao nhieu tien?
-- TYPE: number
-- result: 1006269600
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND is_valid=1 AND 1=1;

-- id: q_3dd4582ecb10 | index: 18 | as_of_date: 2026-06-10
-- question: Doanh thu th 2/26 so tháng trước lên hay xuống bao nhiêu % z?
-- TYPE: percent
-- result: -36.85
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_41922e7c51ec | index: 19 | as_of_date: 2026-06-10
-- question: Tháng 1 năm 2026 dthu ca chiều so với ca sáng chênh bao nhiêu %?
-- TYPE: percent
-- result: -51.33
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND hour BETWEEN 14 AND 21),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_48964017991a | index: 20 | as_of_date: 2026-06-10
-- question: Cho tôi hỏi tháng 6/2025 trung bình mội đơn hàng mang lại bao nhiêu doanh thu?
-- TYPE: number
-- result: 1320514
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_4cb8711073bd | index: 21 | as_of_date: 2025-02-11
-- question: Tuan truoc so don ca chieu hon hay kem ca sang bnhiu %?
-- TYPE: percent
-- result: -86.79
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
),
a(v) AS (SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2025-02-03' AND '2025-02-09' AND is_valid=1 AND hour BETWEEN 14 AND 21),b(v) AS (SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2025-02-03' AND '2025-02-09' AND is_valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_52dfb164f8ad | index: 22 | as_of_date: 2026-06-10
-- question: Trong T5/2026, ngày mô dthu lên cao nhất?
-- TYPE: date
-- result: "2026-05-04"
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
)
SELECT day
FROM orders
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day
LIMIT 1;

-- id: q_59f27903845e | index: 23 | as_of_date: 2025-05-01
-- question: Tới hôm nay, xe đã giao tổng cộng mấy cuộn Dây điện Cadivi VCmd 2x2.5 cuộn 100m cho khách đặt tháng 4/2025?
-- TYPE: number
-- result: 37
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
),
"deliveries" AS (
SELECT r."Số đơn" AS "oid", CAST(r."Thời gian giao" AS DATE) AS "day", r."Lượt giao" AS "trip", p.product AS "product", r."Số lượng giao" AS "qty"
FROM "sogiaohang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
)
SELECT COALESCE(SUM(d.qty),0)
FROM deliveries d
JOIN orders o USING(oid)
WHERE o.day BETWEEN '2025-04-01' AND '2025-04-30' AND d.day<='2025-05-01' AND d.product IN ('Dây điện Cadivi VCmd 2x2.5 cuộn 100m');

-- id: q_5c681795e6a0 | index: 24 | as_of_date: 2025-12-01
-- question: Trong các đơn đặt tháng 11/2025, tính tới hôm nay có bao nhiêu đơn đã được giao từ 2 đợt trở lên?
-- TYPE: number
-- result: 105
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
),
"deliveries" AS (
SELECT r."Số đơn" AS "oid", CAST(r."Thời gian giao" AS DATE) AS "day", r."Lượt giao" AS "trip", p.product AS "product", r."Số lượng giao" AS "qty"
FROM "sogiaohang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
)
SELECT COUNT(*)
FROM (SELECT d.oid
FROM deliveries d
JOIN orders o USING(oid)
WHERE o.day BETWEEN '2025-11-01' AND '2025-11-30' AND d.day<='2025-12-01'
GROUP BY d.oid
HAVING COUNT(DISTINCT trip)>=2);

-- id: q_5d6f195dd3e7 | index: 25 | as_of_date: 2026-06-10
-- question: Hồi tháng 1 năm 2025 bình quân mỗi đơn đem về bao nhiêu doanh thu thế?
-- TYPE: number
-- result: 1256267
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_5da7465fcd06 | index: 26 | as_of_date: 2026-06-10
-- question: Th1/2025 nhập hàng tổng bnhiu tiền?
-- TYPE: number
-- result: 1637142000
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"imports" AS (
SELECT r."Số phiếu" AS "iid", p.pid AS "pid", CAST(r."Ngày nhập" AS DATE) AS "day", r."Thành tiền" AS "amount", r."SL nhập"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Nhà cung cấp" AS "supplier", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "sonhaphang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Product" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM imports
WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND cancel=0;

-- id: q_6019a30cd4fe | index: 27 | as_of_date: 2025-10-05
-- question: Tu dau nam toi nay duoc bnhiu don?
-- TYPE: number
-- result: 7707
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-10-05' AND is_valid=1 AND 1=1;

-- id: q_617cccfd98d1 | index: 28 | as_of_date: 2026-06-10
-- question: Hồi T3/2025 bị huỷ mấy đơn vậy?
-- TYPE: number
-- result: 19
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
)
SELECT SUM(cancel)
FROM orders
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND 1=1;

-- id: q_618001244985 | index: 29 | as_of_date: 2026-06-10
-- question: 8-2025 bi huy may don?
-- TYPE: number
-- result: 16
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
)
SELECT SUM(cancel)
FROM orders
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND 1=1;

-- id: q_621a456cc773 | index: 30 | as_of_date: 2026-06-10
-- question: T1/2026 khách mua từ 2 đơn trở lên là mấy người z?
-- TYPE: number
-- result: 143
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
)
SELECT COUNT(*)
FROM (SELECT customer_id,COUNT(*) n
FROM orders
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id)
WHERE n>=2;

-- id: q_62ec9b7dc79b | index: 31 | as_of_date: 2026-06-10
-- question: Cho tôi 5 mặt hàng bán chạy nhất trong tháng 3/2025.
-- TYPE: list
-- result: ["Xi măng Hà Tiên PCB40 bao 50kg", "Xi măng INSEE Power-S bao 50kg", "Cát xây tô", "Gạch ống 8x8x18 Tuynel", "Ống PVC Bình Minh D32 cây 4m"]
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 5;

-- id: q_69dbf1d3cdc5 | index: 32 | as_of_date: 2026-06-10
-- question: 5-2026 khách nào mua nhiều đơn nhất hả?
-- TYPE: string
-- result: "Mai Hoa Anh"
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
)
SELECT ANY_VALUE(customer) AS customer
FROM orders
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY COUNT(*) DESC,customer
LIMIT 1;

-- id: q_6bd9c92d0d7e | index: 33 | as_of_date: 2026-06-10
-- question: Doanh thu tháng 2/2026 lên hay xuống mấy % so với cùng kỳ năm rồi?
-- TYPE: percent
-- result: -31.89
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_6f1b365ba206 | index: 34 | as_of_date: 2025-10-28
-- question: Sản phẩm bán được nhiều nhất tuần rồi là gì?
-- TYPE: string
-- result: "Ống PVC Bình Minh D90 cây 4m"
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-10-20' AND '2025-10-26' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 1;

-- id: q_6fbb662472fc | index: 35 | as_of_date: 2025-12-21
-- question: Tuần trước bán được bao nhiêu tiền z?
-- TYPE: number
-- result: 242092100
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-08' AND '2025-12-14' AND is_valid=1 AND 1=1;

-- id: q_6fe399991adb | index: 36 | as_of_date: 2026-06-10
-- question: Tháng 8/2025 có bao nhiêu khách mua từ 4 đơn trở lên?
-- TYPE: number
-- result: 52
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
)
SELECT COUNT(*)
FROM (SELECT customer_id,COUNT(*) n
FROM orders
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id)
WHERE n>=4;

-- id: q_71ead7c337f8 | index: 37 | as_of_date: 2025-05-12
-- question: Từ đầu năm đến hết hnay tổng cộng mấy đh rồi?
-- TYPE: number
-- result: 3631
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-05-12' AND is_valid=1 AND 1=1;

-- id: q_7305db18bf51 | index: 38 | as_of_date: 2026-03-02
-- question: Tính đến hôm nay, trong mọi đơn bán chịu, có mấy đơn ghi ngày phải trả trong tháng 4/2026?
-- TYPE: number
-- result: 19
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
),
"due_dates" AS (
SELECT r."Mã đơn hàng" AS "oid", CAST(r."Ngày phải trả" AS DATE) AS "due"
FROM "sohanno" r
WHERE TRUE
)
SELECT COUNT(*)
FROM due_dates
JOIN orders USING(oid)
WHERE cancel=0 AND day<='2026-03-02' AND due BETWEEN '2026-04-01' AND '2026-04-30';

-- id: q_76edb5c73d98 | index: 39 | as_of_date: 2026-04-01
-- question: Các đơn đặt tháng 3/2026, tới hôm nay đã chở đi bao nhiêu thùng Sơn Dulux Weathershield Powerflexx 5L?
-- TYPE: number
-- result: 23
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
),
"deliveries" AS (
SELECT r."Số đơn" AS "oid", CAST(r."Thời gian giao" AS DATE) AS "day", r."Lượt giao" AS "trip", p.product AS "product", r."Số lượng giao" AS "qty"
FROM "sogiaohang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
)
SELECT COALESCE(SUM(d.qty),0)
FROM deliveries d
JOIN orders o USING(oid)
WHERE o.day BETWEEN '2026-03-01' AND '2026-03-31' AND d.day<='2026-04-01' AND d.product IN ('Sơn Dulux Weathershield Powerflexx 5L');

-- id: q_7be6937cf882 | index: 40 | as_of_date: 2025-06-30
-- question: Tới hôm nay, mấy đơn đặt tháng 6/2025 đã được chở thành 2 đợt trở lên?
-- TYPE: number
-- result: 96
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
),
"deliveries" AS (
SELECT r."Số đơn" AS "oid", CAST(r."Thời gian giao" AS DATE) AS "day", r."Lượt giao" AS "trip", p.product AS "product", r."Số lượng giao" AS "qty"
FROM "sogiaohang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
)
SELECT COUNT(*)
FROM (SELECT d.oid
FROM deliveries d
JOIN orders o USING(oid)
WHERE o.day BETWEEN '2025-06-01' AND '2025-06-30' AND d.day<='2025-06-30'
GROUP BY d.oid
HAVING COUNT(DISTINCT trip)>=2);

-- id: q_7c851b82747f | index: 41 | as_of_date: 2025-10-28
-- question: Dthu tu dau nam toi het hom nay la bao nhieu z?
-- TYPE: number
-- result: 11376591900
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-10-28' AND is_valid=1 AND 1=1;

-- id: q_8046cdbac1d4 | index: 42 | as_of_date: 2026-06-10
-- question: Thang 1/2026 co may ngay dthu tu 40.000.000 dong tro len?
-- TYPE: number
-- result: 7
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT day
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1
GROUP BY day
HAVING SUM(amount)>=40000000);

-- id: q_837cd5892764 | index: 43 | as_of_date: 2025-10-22
-- question: Doanh thu tháng này so với cùng số ngày đầu tháng rồi tăng hay giảm mấy %?
-- TYPE: percent
-- result: 0.49
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-22' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-22' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_8f668570af59 | index: 44 | as_of_date: 2026-02-17
-- question: Tuan truoc tinh trung binh 1 don duoc bao nhieu tien?
-- TYPE: number
-- result: 1631631
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2026-02-09' AND '2026-02-15' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_90375e5beeab | index: 45 | as_of_date: 2025-04-09
-- question: Tuần này tiệm bán được bao nhiêu đơn rồi nhỉ?
-- TYPE: number
-- result: 75
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-04-07' AND '2025-04-09' AND is_valid=1 AND 1=1;

-- id: q_91a333e16eae | index: 46 | as_of_date: 2026-06-10
-- question: Dthu tháng 3/26 cao hơn tháng 2/26 và tháng 4/26 cũng cao hơn tháng 3/26, phải ko?
-- TYPE: boolean
-- result: false
SELECT CAST(result AS BOOLEAN)
FROM (WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
m AS (SELECT '2026-02' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-03' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-04' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev
FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END
FROM x) q(result);

-- id: q_936c6ef612b2 | index: 47 | as_of_date: 2026-03-31
-- question: Tới hnay, đơn đặt th3/2026 có mấy đơn đã giao từ 2 đợt trở lên?
-- TYPE: number
-- result: 106
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
),
"deliveries" AS (
SELECT r."Số đơn" AS "oid", CAST(r."Thời gian giao" AS DATE) AS "day", r."Lượt giao" AS "trip", p.product AS "product", r."Số lượng giao" AS "qty"
FROM "sogiaohang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
)
SELECT COUNT(*)
FROM (SELECT d.oid
FROM deliveries d
JOIN orders o USING(oid)
WHERE o.day BETWEEN '2026-03-01' AND '2026-03-31' AND d.day<='2026-03-31'
GROUP BY d.oid
HAVING COUNT(DISTINCT trip)>=2);

-- id: q_9bcd14f14b1f | index: 48 | as_of_date: 2026-06-10
-- question: Tháng 4/2026 khách mua từ 3 đơn trở lên chiếm bao nhiêu % số khách đã mua?
-- TYPE: percent
-- result: 60.66
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
)
SELECT ROUND(100.0*SUM(CASE WHEN n>=3 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2)
FROM (SELECT customer_id,COUNT(*) n
FROM orders
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id);

-- id: q_9eddae22a244 | index: 49 | as_of_date: 2025-04-15
-- question: Tính đến hôm nay, trong mọi đơn bán chịu, có bao nhiêu đơn có ngày phải trả ghi trên sổ muộn hơn hôm nay?
-- TYPE: number
-- result: 164
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
),
"due_dates" AS (
SELECT r."Mã đơn hàng" AS "oid", CAST(r."Ngày phải trả" AS DATE) AS "due"
FROM "sohanno" r
WHERE TRUE
)
SELECT COUNT(*)
FROM due_dates
JOIN orders USING(oid)
WHERE cancel=0 AND day<='2025-04-15' AND due>'2025-04-15';

-- id: q_a05a32f136e4 | index: 50 | as_of_date: 2026-05-18
-- question: Từ đầu năm tới bây chừ cửa hàng lên được tổng cộng bao nhiêu đơn?
-- TYPE: number
-- result: 3545
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-05-18' AND is_valid=1 AND 1=1;

-- id: q_a119f396d2af | index: 51 | as_of_date: 2026-06-10
-- question: 2-2025 bao nhieu phan tram don bi huy?
-- TYPE: percent
-- result: 1.81
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
)
SELECT ROUND(100.0*SUM(cancel)/NULLIF(COUNT(*),0),2)
FROM orders
WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND 1=1;

-- id: q_a18fefbb07ad | index: 52 | as_of_date: 2025-10-02
-- question: Tính tới hôm nay, có bao nhiêu đơn bán chịu có ngày phải trả ghi trên sổ rơi vào tháng 11/2025?
-- TYPE: number
-- result: 21
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
),
"due_dates" AS (
SELECT r."Mã đơn hàng" AS "oid", CAST(r."Ngày phải trả" AS DATE) AS "due"
FROM "sohanno" r
WHERE TRUE
)
SELECT COUNT(*)
FROM due_dates
JOIN orders USING(oid)
WHERE cancel=0 AND day<='2025-10-02' AND due BETWEEN '2025-11-01' AND '2025-11-30';

-- id: q_ab1417ed8c1b | index: 53 | as_of_date: 2026-06-10
-- question: Tháng 5/2026 có bao nhiêu đơn hàng có doanh thu từ 1.800.000 đồng trở lên?
-- TYPE: number
-- result: 208
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT oid
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1
GROUP BY oid
HAVING SUM(amount)>=1800000);

-- id: q_ab952d97e345 | index: 54 | as_of_date: 2026-02-17
-- question: Trong 7 ngày gần nhất có bao nhiêu mặt hàng không bán được cái nào?
-- TYPE: number
-- result: 5
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT pid
FROM sales
WHERE is_valid=1 AND day<'2026-02-11' AND product!='Phí phục vụ' EXCEPT SELECT pid
FROM sales
WHERE day BETWEEN '2026-02-11' AND '2026-02-17' AND is_valid=1 AND 1=1);

-- id: q_ad782d8acb44 | index: 55 | as_of_date: 2025-08-14
-- question: Doanh thu tu dau thang den het hom nay so voi cung ky thang truoc chenh bao nhieu phan tram, tang hay giam?
-- TYPE: percent
-- result: -8.31
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-14' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-14' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_ae7e44a0dc30 | index: 56 | as_of_date: 2026-06-10
-- question: Thang nay tiem giao hang tong cong may dot?
-- TYPE: number
-- result: 249
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"deliveries" AS (
SELECT r."Số đơn" AS "oid", CAST(r."Thời gian giao" AS DATE) AS "day", r."Lượt giao" AS "trip", p.product AS "product", r."Số lượng giao" AS "qty"
FROM "sogiaohang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
)
SELECT COUNT(*)
FROM (SELECT DISTINCT oid,trip
FROM deliveries
WHERE day BETWEEN '2026-06-01' AND '2026-06-10');

-- id: q_af96aaf1f4e2 | index: 57 | as_of_date: 2026-01-05
-- question: Tính tới hnay, có mấy đơn bán chịu ghi ngày phải trả trong th2/2026?
-- TYPE: number
-- result: 35
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
),
"due_dates" AS (
SELECT r."Mã đơn hàng" AS "oid", CAST(r."Ngày phải trả" AS DATE) AS "due"
FROM "sohanno" r
WHERE TRUE
)
SELECT COUNT(*)
FROM due_dates
JOIN orders USING(oid)
WHERE cancel=0 AND day<='2026-01-05' AND due BETWEEN '2026-02-01' AND '2026-02-28';

-- id: q_afc5f7f5f476 | index: 58 | as_of_date: 2026-04-06
-- question: Hnay dthu duoc bnhiu roi?
-- TYPE: number
-- result: 50275700
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-06' AND '2026-04-06' AND is_valid=1 AND 1=1;

-- id: q_b290d99f9130 | index: 59 | as_of_date: 2026-06-10
-- question: alo, dthu shop mik th4/2026 tăng hay giảm bnhiu % so vs th4/2025 zạ
-- TYPE: percent
-- result: -6.15
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_b47894fc33f6 | index: 60 | as_of_date: 2026-06-10
-- question: dthu shop mik th5/2025, th6/2025, th7/2025 lần lượt bnhiu zậy nè
-- TYPE: list
-- result: [1373960500, 1060372900, 1252698200]
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT v
FROM (SELECT '2025-05' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-06' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-07' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1) v)
ORDER BY month;

-- id: q_b82c713cb7b5 | index: 61 | as_of_date: 2026-06-10
-- question: thang 10 nam 2025 co bao nhieu don doanh thu tu 550.000 dong tro len
-- TYPE: number
-- result: 430
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT oid
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1
GROUP BY oid
HAVING SUM(amount)>=550000);

-- id: q_ba1f08439ec8 | index: 62 | as_of_date: 2026-06-10
-- question: Giua th1/2026, th2/2026 va th3/2026 thi thang nao doanh thu cao nhat z?
-- TYPE: date
-- result: "2026-03"
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT month
FROM (SELECT '2026-01' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-02' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-03' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1) v)
ORDER BY v DESC,month
LIMIT 1;

-- id: q_ba477e8e6161 | index: 63 | as_of_date: 2026-06-10
-- question: 04/2025 dthu so voi thang truoc tang hay giam may %?
-- TYPE: percent
-- result: -4.27
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_bf178ff24ac3 | index: 64 | as_of_date: 2026-06-10
-- question: doanh thu lần lượt các tháng 10, 11, 12 năm 2025 là bao nhiêu
-- TYPE: list
-- result: [1063063100, 1082991000, 1220545900]
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT v
FROM (SELECT '2025-10' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-11' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-12' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1) v)
ORDER BY month;

-- id: q_bfe72da5b2f7 | index: 65 | as_of_date: 2026-06-10
-- question: 08/2025 dthu bình quân mỗi đơn được bnhiu?
-- TYPE: number
-- result: 1356573
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_c03e79a805ac | index: 66 | as_of_date: 2026-06-10
-- question: Th9/2025 tiem tong doanh thu duoc bao nhieu vay?
-- TYPE: number
-- result: 1117983600
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND 1=1;

-- id: q_c1976ad22afb | index: 67 | as_of_date: 2026-06-10
-- question: Th9/2025 có mấy ngày dthu từ 43 triệu trở lên vậy?
-- TYPE: number
-- result: 7
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT day
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND 1=1
GROUP BY day
HAVING SUM(amount)>=43000000);

-- id: q_c34ede239480 | index: 68 | as_of_date: 2026-06-10
-- question: Trong tháng 5 năm 2026 cửa hàng bán được mấy cây Ống PVC Bình Minh D90 cây 4m?
-- TYPE: number
-- result: 74
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND product IN ('Ống PVC Bình Minh D90 cây 4m');

-- id: q_c78fdf218577 | index: 69 | as_of_date: 2026-06-10
-- question: T7/2025 tiem giao duoc bao nhieu dot hang?
-- TYPE: number
-- result: 792
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"deliveries" AS (
SELECT r."Số đơn" AS "oid", CAST(r."Thời gian giao" AS DATE) AS "day", r."Lượt giao" AS "trip", p.product AS "product", r."Số lượng giao" AS "qty"
FROM "sogiaohang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
)
SELECT COUNT(*)
FROM (SELECT DISTINCT oid,trip
FROM deliveries
WHERE day BETWEEN '2025-07-01' AND '2025-07-31');

-- id: q_c8fde55544b6 | index: 70 | as_of_date: 2026-06-10
-- question: Có mấy đợt giao hàng trong 11/2025?
-- TYPE: number
-- result: 671
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"deliveries" AS (
SELECT r."Số đơn" AS "oid", CAST(r."Thời gian giao" AS DATE) AS "day", r."Lượt giao" AS "trip", p.product AS "product", r."Số lượng giao" AS "qty"
FROM "sogiaohang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
)
SELECT COUNT(*)
FROM (SELECT DISTINCT oid,trip
FROM deliveries
WHERE day BETWEEN '2025-11-01' AND '2025-11-30');

-- id: q_cdf9857d8c64 | index: 71 | as_of_date: 2026-06-10
-- question: th1/2026 shop mik nhap tien hang kủa ncc nào lớn nhứt z hen
-- TYPE: string
-- result: "Cty Nguyễn Hương"
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"imports" AS (
SELECT r."Số phiếu" AS "iid", p.pid AS "pid", CAST(r."Ngày nhập" AS DATE) AS "day", r."Thành tiền" AS "amount", r."SL nhập"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Nhà cung cấp" AS "supplier", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "sonhaphang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Product" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
)
SELECT supplier
FROM imports
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND cancel=0
GROUP BY supplier
ORDER BY SUM(amount) DESC,supplier
LIMIT 1;

-- id: q_ce3bd6c20b25 | index: 72 | as_of_date: 2026-06-10
-- question: Tu 15/02/2026 den het 21/02/2026 co bnhiu mat hang e han, khong ai mua cai nao?
-- TYPE: number
-- result: 6
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT pid
FROM sales
WHERE is_valid=1 AND day<'2026-02-15' AND product!='Phí phục vụ' EXCEPT SELECT pid
FROM sales
WHERE day BETWEEN '2026-02-15' AND '2026-02-21' AND is_valid=1 AND 1=1);

-- id: q_cf2c969d8471 | index: 73 | as_of_date: 2025-06-01
-- question: Các đơn đặt tháng 5/2025, tới hôm nay đã chở đi bao nhiêu thùng Gạch ốp tường Viglacera 30x60 thùng 8 viên?
-- TYPE: number
-- result: 39
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
),
"deliveries" AS (
SELECT r."Số đơn" AS "oid", CAST(r."Thời gian giao" AS DATE) AS "day", r."Lượt giao" AS "trip", p.product AS "product", r."Số lượng giao" AS "qty"
FROM "sogiaohang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
)
SELECT COALESCE(SUM(d.qty),0)
FROM deliveries d
JOIN orders o USING(oid)
WHERE o.day BETWEEN '2025-05-01' AND '2025-05-31' AND d.day<='2025-06-01' AND d.product IN ('Gạch ốp tường Viglacera 30x60 thùng 8 viên');

-- id: q_d3390eedd851 | index: 74 | as_of_date: 2026-06-10
-- question: Rieng ca sang th 5/25 ban duoc tong cong bao nhieu tien?
-- TYPE: number
-- result: 946996800
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND hour BETWEEN 6 AND 13;

-- id: q_d62edb3b5bc6 | index: 75 | as_of_date: 2026-06-10
-- question: Mình đang xem lại mùa hè, giựa tháng 6/2025, 7/2025 và 8/2025 thì tháng nào doanh thu cao nhất?
-- TYPE: date
-- result: "2025-07"
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT month
FROM (SELECT '2025-06' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-07' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-08' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1) v)
ORDER BY v DESC,month
LIMIT 1;

-- id: q_d6ff23824813 | index: 76 | as_of_date: 2026-06-10
-- question: 08/2025 ai mua nhieu don nhat?
-- TYPE: string
-- result: "Thân Khánh Hoàng"
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
)
SELECT ANY_VALUE(customer) AS customer
FROM orders
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY COUNT(*) DESC,customer
LIMIT 1;

-- id: q_d790faf2293a | index: 77 | as_of_date: 2025-08-18
-- question: Tu dau nam den hom nay bna duoc bnhiu tien roi?
-- TYPE: number
-- result: 8794578200
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-08-18' AND is_valid=1 AND 1=1;

-- id: q_d965d0bc2205 | index: 78 | as_of_date: 2026-06-10
-- question: 03/2025 doanh thu tang hay giam may % so voi thang lien truoc?
-- TYPE: percent
-- result: 24.59
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_db10e5d30a18 | index: 79 | as_of_date: 2025-02-04
-- question: Binh quan don hang tuan truoc gia tri bnhiu z?
-- TYPE: number
-- result: 1164278
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-01-27' AND '2025-02-02' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_dcb25c39e1cc | index: 80 | as_of_date: 2026-06-10
-- question: 02/2025 ca chieu len duoc bao nhieu don?
-- TYPE: number
-- result: 169
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND is_valid=1 AND hour BETWEEN 14 AND 21;

-- id: q_de45f4311dbe | index: 81 | as_of_date: 2026-06-10
-- question: ad oi th5/2026 shop mik bn don dthu dat tu 3tr7 tro len z ha
-- TYPE: number
-- result: 85
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT oid
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1
GROUP BY oid
HAVING SUM(amount)>=3700000);

-- id: q_e634d19ed4f2 | index: 82 | as_of_date: 2026-06-10
-- question: Gas Petrolimex 12kg đổi giá từ 520.000đ lên 546.000đ vào ngày 31/10/2025. 30 ngày kể từ ngày đó bán được nhiều hay ít hơn 30 ngày liền trước bao nhiêu %, tính theo bình?
-- TYPE: percent
-- result: 5.43
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Gas Petrolimex 12kg') AND day BETWEEN '2025-10-31' AND '2025-11-29'),b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Gas Petrolimex 12kg') AND day>='2025-10-01' AND day<'2025-10-31') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_e93bd9fb7c9a | index: 83 | as_of_date: 2026-06-10
-- question: 08/2025 co bao nhieu ngay ban duoc tu 39.000.000 dong tro len?
-- TYPE: number
-- result: 15
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT day
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1
GROUP BY day
HAVING SUM(amount)>=39000000);

-- id: q_ec61b4f5b9ab | index: 84 | as_of_date: 2025-05-18
-- question: tuần trước số đơn ca chiều cao hay thấp hơn ca sáng bao nhiêu phần trăm?
-- TYPE: percent
-- result: -53.1
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
),
a(v) AS (SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2025-05-05' AND '2025-05-11' AND is_valid=1 AND hour BETWEEN 14 AND 21),b(v) AS (SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2025-05-05' AND '2025-05-11' AND is_valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_ed4d0362d039 | index: 85 | as_of_date: 2026-06-10
-- question: Mặt hàng có doanh thu cao nhất của nhóm sơn trong tháng 11/2025 là mặt hàng nào?
-- TYPE: unanswerable
-- unanswerable: Không có cột nhóm hàng trong danh mục phát hành.

-- id: q_edb6d4859798 | index: 86 | as_of_date: 2026-06-10
-- question: 10/2025 khách nào có nhiều đơn nhất?
-- TYPE: string
-- result: "Tô Dũng Quang"
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
)
SELECT ANY_VALUE(customer) AS customer
FROM orders
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY COUNT(*) DESC,customer
LIMIT 1;

-- id: q_ef77106ccec0 | index: 87 | as_of_date: 2026-06-10
-- question: Tỉ trọng của nhóm điện trong doanh thu tháng 11/2025 là bao nhiêu %?
-- TYPE: unanswerable
-- unanswerable: Không có cột nhóm hàng trong danh mục phát hành.

-- id: q_f156d23d04fe | index: 88 | as_of_date: 2026-06-04
-- question: Tuần này tổng cộng mấy đơn rồi z?
-- TYPE: number
-- result: 139
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-04' AND is_valid=1 AND 1=1;

-- id: q_f274c9241995 | index: 89 | as_of_date: 2026-06-10
-- question: Thang 5/25 ti le don bi huy la may phan tram z?
-- TYPE: percent
-- result: 1.52
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
)
SELECT ROUND(100.0*SUM(cancel)/NULLIF(COUNT(*),0),2)
FROM orders
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND 1=1;

-- id: q_f56deeb4120b | index: 90 | as_of_date: 2026-06-10
-- question: Tính 3 tháng 12/2025, 1/2026, 2/2026, tháng nào doanh thu cao nhất vậy?
-- TYPE: date
-- result: "2025-12"
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT month
FROM (SELECT '2025-12' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-01' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-02' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1) v)
ORDER BY v DESC,month
LIMIT 1;

-- id: q_f75e58af3bcb | index: 91 | as_of_date: 2026-06-10
-- question: Bao nhiêu khách mua ít nhất 4 đơn trong tháng 10 năm 2025?
-- TYPE: number
-- result: 48
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"orders" AS (
SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid
)
SELECT COUNT(*)
FROM (SELECT customer_id,COUNT(*) n
FROM orders
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id)
WHERE n>=4;

-- id: q_f82dc784b8c9 | index: 92 | as_of_date: 2026-06-10
-- question: 4/26 doanh thu đạt bao nhiêu ạ?
-- TYPE: number
-- result: 1106943600
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1;

-- id: q_f963e5fc774c | index: 93 | as_of_date: 2026-06-10
-- question: Cát xây trát lên 315.000đ từ ngày 22/06/2025, số m3 bán trong 14 ngày kể từ hôm đó tăng hay giảm mấy % so với 14 ngày trước đó?
-- TYPE: percent
-- result: 127.59
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Cát xây tô') AND day BETWEEN '2025-06-22' AND '2025-07-05'),b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Cát xây tô') AND day>='2025-06-08' AND day<'2025-06-22') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_fcc5aeef7f8d | index: 94 | as_of_date: 2026-06-10
-- question: Tháng 9/2025 có bao nhiêu đơn mua hàng nhóm điện?
-- TYPE: unanswerable
-- unanswerable: Không có cột nhóm hàng trong danh mục phát hành.

-- id: q_ffbacc923206 | index: 95 | as_of_date: 2025-12-30
-- question: Tuần trước bình quân mỗi đơn bnhiu tiền?
-- TYPE: number
-- result: 1391098
WITH "products" AS (
SELECT r."Tên sản phẩm" AS "pid", r."Tên sản phẩm" AS "product", r."ĐV gốc" AS "unit", r."Tồn cuối" AS "stock"
FROM "tonkho" r
WHERE TRUE
),
"_conversion" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Loại ĐV" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", r."Hệ số" AS "factor"
FROM "danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv"/(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "price", NULL AS "cost", NULL AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Ma don" AS VARCHAR) AS "oid", CAST(r."Thời gian" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL bán"*(CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='bo' AND starts_with(p.product,'Ống PVC Bình Minh') THEN 10 ELSE c.factor END) AS "qty", r."Amount" AS "amount", r."Khách hàng (tên)" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng (tên)" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."SL bán"<0 AS INTEGER)) AS "returned"
FROM "sobanhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng bán" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversion c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."dvt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-12-22' AND '2025-12-28' AND is_valid=1 AND 1=1
GROUP BY oid);
