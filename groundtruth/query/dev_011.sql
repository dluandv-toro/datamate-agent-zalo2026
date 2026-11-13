-- dev_011: DuckDB SQL over the tables exposed to the pipeline LLM.
-- Load with src.ingest.load_business(public_test, business_id, canon=False).
-- Every question is one standalone read-only SELECT/WITH.
-- CTEs normalize the original columns inside each query; no reference tables are required.
-- Schema sources: sobanhang_ghi_tat, sobanhang_so_ban_hang, calendar

-- id: q_0a3308eb76bb | index: 0 | as_of_date: 2026-06-10
-- question: Hom qua tiem ban dc may don?
-- TYPE: number
-- result: 10
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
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
FROM orders
WHERE day BETWEEN '2026-06-09' AND '2026-06-09' AND is_valid=1 AND 1=1;

-- id: q_1040545087b6 | index: 1 | as_of_date: 2026-07-31
-- question: Thang nay tien thu may cu tru vao don cong lai la bao nhieu?
-- TYPE: number
-- result: 55500000
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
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
SELECT COALESCE(SUM(trade_in),0)
FROM orders
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND 1=1;

-- id: q_12712b3cc328 | index: 2 | as_of_date: 2026-07-31
-- question: Xiaomi Redmi Note 14 th này bán được bnhiu chiếc?
-- TYPE: number
-- result: 6
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND model='Xiaomi Redmi Note 14';

-- id: q_30afaf6d51ca | index: 3 | as_of_date: 2026-07-31
-- question: Thang 11 nam 2025 ngay nao doanh thu cao nhta?
-- TYPE: date
-- result: "2025-11-12"
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT day
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day ASC
LIMIT 1;

-- id: q_3176702f9d3e | index: 4 | as_of_date: 2026-07-31
-- question: Tháng 1/26 sp nào bán chạy nhất?
-- TYPE: string
-- result: "Kính cường lực 9D"
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1 AND product!='Phí phục vụ'
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 1;

-- id: q_358aa8d56087 | index: 5 | as_of_date: 2026-07-31
-- question: Quý 4/2025 tiệm bán được bao nhiêu đơn vậy?
-- TYPE: number
-- result: 771
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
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
FROM orders
WHERE day BETWEEN '2025-10-01' AND '2025-12-31' AND is_valid=1 AND 1=1;

-- id: q_3766bf6cf1c6 | index: 6 | as_of_date: 2026-07-31
-- question: Q1/2026 tiem co tat ca bao nhieu don?
-- TYPE: number
-- result: 842
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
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
FROM orders
WHERE day BETWEEN '2026-01-01' AND '2026-03-31' AND is_valid=1 AND 1=1;

-- id: q_3ef55d803554 | index: 7 | as_of_date: 2025-11-07
-- question: Số đh hqua?
-- TYPE: number
-- result: 5
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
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
FROM orders
WHERE day BETWEEN '2025-11-06' AND '2025-11-06' AND is_valid=1 AND 1=1;

-- id: q_4e7e3bde5a15 | index: 8 | as_of_date: 2026-07-31
-- question: Cho em xin tỗng doanh thu quý 3/2025 cũa cửa hàng ạ.
-- TYPE: number
-- result: 3195242500
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-09-30' AND is_valid=1 AND 1=1;

-- id: q_51621c1657c5 | index: 9 | as_of_date: 2026-07-31
-- question: 3-2026 nhom may moi ban duoc bnhiu tien the?
-- TYPE: number
-- result: 1074473000
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND category='máy mới';

-- id: q_5bfa542cd172 | index: 10 | as_of_date: 2026-07-31
-- question: 6-2025 tổng tiền khách phải trả là bnhiu nhỉ?
-- TYPE: number
-- result: 871448000
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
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
SELECT COALESCE(SUM(payable),0)
FROM orders
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1;

-- id: q_622165f81458 | index: 11 | as_of_date: 2025-09-27
-- question: Hôm nay tiệm bán được bao nhiêu đơn rồi nhỉ?
-- TYPE: number
-- result: 8
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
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
FROM orders
WHERE day BETWEEN '2025-09-27' AND '2025-09-27' AND is_valid=1 AND 1=1;

-- id: q_650a53225054 | index: 12 | as_of_date: 2026-07-31
-- question: Tổng tiền thu mua máy cũ của khách 6-2025 là bao nhiêu?
-- TYPE: number
-- result: 31100000
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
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
SELECT COALESCE(SUM(trade_in),0)
FROM orders
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1;

-- id: q_69a3f480bb53 | index: 13 | as_of_date: 2026-07-28
-- question: Hqua dthu bnhiu thế?
-- TYPE: number
-- result: 6542000
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-07-27' AND '2026-07-27' AND is_valid=1 AND 1=1;

-- id: q_701bf339bd9e | index: 14 | as_of_date: 2026-07-31
-- question: Tháng 11 năm 2025 tiền thu máy cũ đã trừ vào các đơn cộng lại được bnhiu?
-- TYPE: number
-- result: 49300000
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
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
SELECT COALESCE(SUM(trade_in),0)
FROM orders
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1;

-- id: q_83e204622a9f | index: 15 | as_of_date: 2026-07-31
-- question: Tháng 7/2026 bán Cốc sạc nhanh 20W Type-C được bao nhiêu tiền?
-- TYPE: number
-- result: 6825000
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND product='Củ sạc nhanh 20W Type-C';

-- id: q_8960949c2614 | index: 16 | as_of_date: 2025-09-12
-- question: Hqua được bnhiu đơn hàng thế?
-- TYPE: number
-- result: 7
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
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
FROM orders
WHERE day BETWEEN '2025-09-11' AND '2025-09-11' AND is_valid=1 AND 1=1;

-- id: q_8a1878ffe6e6 | index: 17 | as_of_date: 2026-07-31
-- question: 06/2026 ban dc bnhiu may Samsung Galaxy A56 5G?
-- TYPE: number
-- result: 6
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND model='Samsung Galaxy A56 5G';

-- id: q_8cb214a6bdcd | index: 18 | as_of_date: 2026-07-31
-- question: Tháng 5/2026 báng đượt mấy máy, không kể phụ kiện nha?
-- TYPE: number
-- result: 94
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND category IN ('máy mới','máy cũ');

-- id: q_8db0ee0aa5d1 | index: 19 | as_of_date: 2026-07-31
-- question: Tháng ni khách phãi trả tổng bao nhiêu?
-- TYPE: number
-- result: 926729000
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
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
SELECT COALESCE(SUM(payable),0)
FROM orders
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND 1=1;

-- id: q_97a88c5a5568 | index: 20 | as_of_date: 2026-07-31
-- question: Mình đang tính nhập thêm máy cũ, tháng này bán ra được bao nhiêu điện thoại cũ gồi?
-- TYPE: number
-- result: 26
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND category='máy cũ';

-- id: q_9ee4a6de0ca1 | index: 21 | as_of_date: 2026-07-31
-- question: Tháng 1/2026 tiệm bán Kệ điện thoại để bàn được bao nhiêu tiền?
-- TYPE: number
-- result: 300000
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND product='Giá đỡ điện thoại để bàn';

-- id: q_9f4af1e4fecd | index: 22 | as_of_date: 2026-07-31
-- question: 06/2025 nhóm máy cũ bán được bnhiu tiền?
-- TYPE: number
-- result: 168700000
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND category='máy cũ';

-- id: q_a29355405c06 | index: 23 | as_of_date: 2026-07-31
-- question: 6-2025 tiệm bán được mấy chiếc điện thoại, gộp cả máy mới với máy cũ nhé?
-- TYPE: number
-- result: 82
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND category IN ('máy mới','máy cũ');

-- id: q_a652f5fcb0fe | index: 24 | as_of_date: 2026-07-31
-- question: Điện thoại cũ tháng 6/26 bán ra mấy máy thế?
-- TYPE: number
-- result: 34
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND category='máy cũ';

-- id: q_a85371a13fe2 | index: 25 | as_of_date: 2026-07-31
-- question: Th7/2026 mat hang nao ban chay nhat the?
-- TYPE: string
-- result: "Cáp Type-C 1m"
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND 1=1 AND product!='Phí phục vụ'
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 1;

-- id: q_bae86e8e80f2 | index: 26 | as_of_date: 2026-07-31
-- question: Tiền bán 06/2026, nhiêu z?
-- TYPE: number
-- result: 1061632500
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1;

-- id: q_c90bed5d2614 | index: 27 | as_of_date: 2026-07-31
-- question: Tháng 4/2026 bữa nào tiệm bán được nhiều tiền nhứt?
-- TYPE: date
-- result: "2026-04-02"
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT day
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day ASC
LIMIT 1;

-- id: q_c9afaa1f4f9e | index: 28 | as_of_date: 2026-07-31
-- question: Tháng 10 năm 2025 Thẻ nhớ microSD 64GB bán ra mấy cái?
-- TYPE: number
-- result: 11
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND product='Thẻ nhớ microSD 64GB';

-- id: q_d622b78573c8 | index: 29 | as_of_date: 2026-07-31
-- question: Tháng này bán được bao nhiêu chiếc iPhone 16 Pro Max?
-- TYPE: number
-- result: 7
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND model='iPhone 16 Pro Max';

-- id: q_d99e832f3190 | index: 30 | as_of_date: 2026-07-31
-- question: Th7/2025 ban ra tat ca bao nhieu chiec dien thoai, ca may moi lan may cu?
-- TYPE: number
-- result: 82
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND category IN ('máy mới','máy cũ');

-- id: q_df258c67efec | index: 31 | as_of_date: 2026-07-31
-- question: Th4/2026 ban ra may chiec dien thoai cu?
-- TYPE: number
-- result: 19
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND category='máy cũ';

-- id: q_e2a2674f8f4d | index: 32 | as_of_date: 2026-03-09
-- question: Doanh thu hom nay bao nhieu z?
-- TYPE: number
-- result: 85964500
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-09' AND '2026-03-09' AND is_valid=1 AND 1=1;

-- id: q_e53ff8441ef1 | index: 33 | as_of_date: 2026-07-31
-- question: Tiem ban th7/2025 duoc tong cong bao nhieu tien nhi?
-- TYPE: number
-- result: 897850000
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1;

-- id: q_e9bb51886662 | index: 34 | as_of_date: 2026-07-31
-- question: Th11/2025 tổng cộng bán đc bnhiu tiền?
-- TYPE: number
-- result: 1024950500
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1;

-- id: q_ed841139ac0a | index: 35 | as_of_date: 2026-06-18
-- question: Bữa ni tiệm bán được bao nhiêu tiền rồi?
-- TYPE: number
-- result: 29100500
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-18' AND '2026-06-18' AND is_valid=1 AND 1=1;

-- id: q_edce3c50d4f7 | index: 36 | as_of_date: 2026-07-31
-- question: Khách phải trả hết bao nhiêu tiền trong 12-2025 vậy?
-- TYPE: number
-- result: 1260328000
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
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
SELECT COALESCE(SUM(payable),0)
FROM orders
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1;

-- id: q_ee860111a8df | index: 37 | as_of_date: 2026-04-10
-- question: Hôm qua cửa hàng mình doanh thu được bao nhiêu nhỉ?
-- TYPE: number
-- result: 7000000
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-09' AND '2026-04-09' AND is_valid=1 AND 1=1;

-- id: q_f0c8b2fbb77f | index: 38 | as_of_date: 2026-01-12
-- question: Hom qua tiem ban duoc bao nhieu tien?
-- TYPE: number
-- result: 42609000
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-11' AND '2026-01-11' AND is_valid=1 AND 1=1;

-- id: q_f1772e835811 | index: 39 | as_of_date: 2026-07-31
-- question: Nhóm phụ kiện 9/2025 bán được nhiêu tiền rứa?
-- TYPE: number
-- result: 65110500
WITH "_aliases" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Ghi tắt" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,"Tên hàng" product,"Loại" category
FROM "sobanhang_ghi_tat" UNION SELECT trim(regexp_replace(replace(strip_accents(lower(CAST("Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),"Tên hàng","Loại"
FROM "sobanhang_ghi_tat"
),
"_products" AS (
SELECT k,ANY_VALUE(product) product,ANY_VALUE(category) category
FROM _aliases
GROUP BY k
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE(r."Thu máy cũ",0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_so_ban_hang" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND category='phụ kiện';
