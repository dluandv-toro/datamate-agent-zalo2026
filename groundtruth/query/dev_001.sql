-- dev_001: DuckDB SQL over the tables exposed to the pipeline LLM.
-- Load with src.ingest.load_business(public_test, business_id, canon=False).
-- Every question is one standalone read-only SELECT/WITH.
-- CTEs normalize the original columns inside each query; no reference tables are required.
-- Schema sources: danh_sach_hang_hoa, so_chi_tiet_ban_hang, calendar

-- id: q_01d1fc600b26 | index: 0 | as_of_date: 2026-07-08
-- question: Doanh thu của Bia Heineken 330ml trong tháng 7 năm 2025 là bao nhiêu?
-- TYPE: number
-- result: 3142000
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND product IN ('Bia Heineken 330ml');

-- id: q_0537f6e4f5ab | index: 1 | as_of_date: 2026-07-08
-- question: So sánh 3/25, 4/25 và 5/25 xem tháng nào cửa hàng bán đc nhiều tiền nhất
-- TYPE: date
-- result: "2025-05"
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT month
FROM (SELECT '2025-03' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-04' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-05' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1) v)
ORDER BY v DESC,month
LIMIT 1;

-- id: q_05ab1c71dcaa | index: 2 | as_of_date: 2026-07-08
-- question: Ai là khách có số đơn mua nhiều nhất trong tháng 4 năm 2025?
-- TYPE: string
-- result: "La Minh Dương"
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY COUNT(*) DESC,customer
LIMIT 1;

-- id: q_08f075b54698 | index: 3 | as_of_date: 2025-09-12
-- question: Từ đầu năm tới hết hnay tiệm có tổng cộng bnhiu đh rồi?
-- TYPE: number
-- result: 14783
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-09-12' AND is_valid=1 AND 1=1;

-- id: q_09e3efc66c68 | index: 4 | as_of_date: 2026-07-08
-- question: T5/2025 trung bình mỗi đơn giá trị bnhiu?
-- TYPE: number
-- result: 169866
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_0ed1ebc4fe4d | index: 5 | as_of_date: 2026-07-08
-- question: Khách mua ít nhất 4 đơng trong tháng 11/2025 có mấy người?
-- TYPE: number
-- result: 153
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id)
WHERE n>=4;

-- id: q_0f59f61affd1 | index: 6 | as_of_date: 2025-03-12
-- question: Tu dau nam toi nay co bao nhieu don roi?
-- TYPE: number
-- result: 4947
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-03-12' AND is_valid=1 AND 1=1;

-- id: q_11c915f78c7e | index: 7 | as_of_date: 2026-07-02
-- question: Tuần này tiệm có bnhiu đh rồi?
-- TYPE: number
-- result: 312
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2026-06-29' AND '2026-07-02' AND is_valid=1 AND 1=1;

-- id: q_1618b7c50ae7 | index: 8 | as_of_date: 2026-07-08
-- question: Trong khách mua th7/2025, mấy % mua từ 3 đh trở lên?
-- TYPE: percent
-- result: 69.31
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id);

-- id: q_18b0cb2e9c4c | index: 9 | as_of_date: 2026-07-08
-- question: 8/2025 đếm giùm mấy đh dthu từ 180.000đ trở lên
-- TYPE: number
-- result: 428
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT oid
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1
GROUP BY oid
HAVING SUM(amount)>=180000);

-- id: q_1e3b66ee62f2 | index: 10 | as_of_date: 2026-07-08
-- question: Thang ni doanh thu ban tai quay voi ban qua dien thoai lan luot la bao nhieu dong vay?
-- TYPE: unanswerable
-- unanswerable: Không có thông tin kênh bán hàng.

-- id: q_23f483dd4193 | index: 11 | as_of_date: 2025-11-14
-- question: Tuần này cửa hàng có mấy đơn thế?
-- TYPE: number
-- result: 279
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-11-10' AND '2025-11-14' AND is_valid=1 AND 1=1;

-- id: q_262952036572 | index: 12 | as_of_date: 2026-01-27
-- question: 3 mặt hàng bán chạy nhất tuần rồi là những mặt hàng nào?
-- TYPE: list
-- result: ["Mì Hảo Hảo tôm chua cay", "Sữa tươi Vinamilk 180ml", "Snack Oishi tôm cay 40g"]
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-01-19' AND '2026-01-25' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 3;

-- id: q_278b0742d740 | index: 13 | as_of_date: 2026-07-08
-- question: Th4/2026 có bao nhiêu mặt hàng có mặt trong từ 84 đơn khác nhau trở lên?
-- TYPE: number
-- result: 27
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT pid
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1 AND product!='Phí phục vụ'
GROUP BY pid
HAVING COUNT(DISTINCT oid)>=84);

-- id: q_279180641d59 | index: 14 | as_of_date: 2026-07-08
-- question: Tháng 7/2025 có bao nhiêu mặt hàng xuất hiện trong ít nhất 74 đơn hàng?
-- TYPE: number
-- result: 29
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT pid
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1 AND product!='Phí phục vụ'
GROUP BY pid
HAVING COUNT(DISTINCT oid)>=74);

-- id: q_29e1057e3fbd | index: 15 | as_of_date: 2026-03-11
-- question: Doanh thu thang nay tang hay giam may % so voi cung so ngay thang truoc?
-- TYPE: percent
-- result: -24.18
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-11' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-11' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_33dcfa1e37c9 | index: 16 | as_of_date: 2026-07-08
-- question: Th7/2025 đh bị huỹ chiếm bnhiu %?
-- TYPE: percent
-- result: 3.33
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND 1=1;

-- id: q_37d9de7f49d9 | index: 17 | as_of_date: 2026-07-08
-- question: Dthu T4/2026 thay đổi mấy % so với tháng liền trước z?
-- TYPE: percent
-- result: -4.14
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_3b20bc6d6427 | index: 18 | as_of_date: 2026-07-08
-- question: Lạc rang muối 200g lên giá 21.000đ từ ngày 01/09/2025; so 30 ngày kể từ ngày tăng giá với 30 ngày ngay trước, số gói bán ra tăng hay giảm bao nhiêu phần trăm?
-- TYPE: percent
-- result: 32.35
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Đậu phộng rang muối 200g') AND day BETWEEN '2025-09-01' AND '2025-09-30'),b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Đậu phộng rang muối 200g') AND day>='2025-08-02' AND day<'2025-09-01') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_3cac54cdb967 | index: 19 | as_of_date: 2025-02-11
-- question: Dthu 7 ngay gan nhat bnhiu z?
-- TYPE: number
-- result: 93247100
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-02-05' AND '2025-02-11' AND is_valid=1 AND 1=1;

-- id: q_49b8346acb90 | index: 20 | as_of_date: 2026-07-08
-- question: Th11/2025 doanh thu tiệm được bao nhiêu vậy?
-- TYPE: number
-- result: 288326400
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1;

-- id: q_4cffc6443c2c | index: 21 | as_of_date: 2026-07-08
-- question: Dthu th1/2026 đc bnhiu z?
-- TYPE: number
-- result: 283530300
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1;

-- id: q_4f77d67fdf9c | index: 22 | as_of_date: 2026-07-08
-- question: T11/2025 bao nhieu ngay doanh thu tu 9.500.000d tro lne?
-- TYPE: number
-- result: 13
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT day
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1
GROUP BY day
HAVING SUM(amount)>=9500000);

-- id: q_5415c46d8a2e | index: 23 | as_of_date: 2026-07-08
-- question: Th2/2026 có mấy ngày dthu từ 18 triệu trở lên z?
-- TYPE: number
-- result: 13
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT day
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1
GROUP BY day
HAVING SUM(amount)>=18000000);

-- id: q_55929bed8ced | index: 24 | as_of_date: 2026-07-08
-- question: mk tinh set nguog tang qa ne, th2/2025 bn don tien hang tu 190k tro len gium mik nha
-- TYPE: number
-- result: 501
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT oid
FROM sales
WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND is_valid=1 AND 1=1
GROUP BY oid
HAVING SUM(amount)>=190000);

-- id: q_55e2e56d2787 | index: 25 | as_of_date: 2026-07-08
-- question: Thang 5 nam 2026 ngay nao tiem ban duoc nhieu tien nhat vay?
-- TYPE: date
-- result: "2026-05-30"
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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

-- id: q_5860bae9659f | index: 26 | as_of_date: 2026-01-28
-- question: Dthu th này so với cùng số ngày đầu th trước hơn hay kém mấy % z?
-- TYPE: percent
-- result: -2.72
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-28' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-28' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_5aef26f2ebb6 | index: 27 | as_of_date: 2026-07-08
-- question: Th4/2026 khách nữ mua tổng cộng bnhiu tiền z?
-- TYPE: unanswerable
-- unanswerable: Không có thông tin giới tính khách hàng.

-- id: q_5dce492e5f1a | index: 28 | as_of_date: 2026-07-08
-- question: Dthu T3/2026 tăng hay giảm mấy % so cùng kỳ năm trước?
-- TYPE: percent
-- result: 19.19
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_625ec1abde64 | index: 29 | as_of_date: 2026-06-26
-- question: Hnay tiệm bán đc bnhiu tiền rồi?
-- TYPE: number
-- result: 10056100
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-26' AND '2026-06-26' AND is_valid=1 AND 1=1;

-- id: q_6c9f50b55906 | index: 30 | as_of_date: 2026-07-08
-- question: Khách mua từ 5 đh trở lên th6/2025 chiếm bnhiu % tất cả khách đạ mua tháng đó?
-- TYPE: percent
-- result: 25.26
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
SELECT ROUND(100.0*SUM(CASE WHEN n>=5 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2)
FROM (SELECT customer_id,COUNT(*) n
FROM orders
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id);

-- id: q_6dd1a1921d60 | index: 31 | as_of_date: 2025-09-30
-- question: Tuần trước bình quân mỗi o đờ mang về bao nhiêu doanh thu?
-- TYPE: number
-- result: 157125
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-09-22' AND '2025-09-28' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_6ed01172bd03 | index: 32 | as_of_date: 2026-07-08
-- question: 3/26 khách đường Lý Thường Kiệt với khách đường Nguyễn Văn Nghi, bên nào mua nhiều tiền hơn z?
-- TYPE: unanswerable
-- unanswerable: Không có địa chỉ khách hàng.

-- id: q_7196b4e35b1b | index: 33 | as_of_date: 2026-07-08
-- question: 9/2025 binh quan 1 don dc bao nhieu doanh thu?
-- TYPE: number
-- result: 173361
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_72e220b80878 | index: 34 | as_of_date: 2026-07-08
-- question: Th 9/25 ai là khách mua nhiêuf lần nhất, đếm theo số đơn?
-- TYPE: string
-- result: "Đoàn Bảo Thu"
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY COUNT(*) DESC,customer
LIMIT 1;

-- id: q_7dff48b107f0 | index: 35 | as_of_date: 2026-07-08
-- question: Nhom thuc pham thang 2/25 ban duoc bao nhieu tien?
-- TYPE: number
-- result: 9763000
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND is_valid=1 AND category IN ('thực phẩm');

-- id: q_8426163ea7bd | index: 36 | as_of_date: 2025-12-08
-- question: Tuan truoc tong doanh thu duoc bao nhieu?
-- TYPE: number
-- result: 67776600
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-07' AND is_valid=1 AND 1=1;

-- id: q_8694ac4443ef | index: 37 | as_of_date: 2026-07-08
-- question: Tháng 1/2026 có bao nhiêu đơn mua hàng nhóm bia?
-- TYPE: number
-- result: 265
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND category IN ('bia');

-- id: q_8728cb609428 | index: 38 | as_of_date: 2026-07-08
-- question: 2/26 so với cùng kỳ năm trước, doanh thu lên hay xuống bao nhiêu % vậy?
-- TYPE: percent
-- result: 45.88
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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

-- id: q_8fef6f1e6ff0 | index: 39 | as_of_date: 2026-02-20
-- question: Hôm nay bán đc mấy đơn rồi ta?
-- TYPE: number
-- result: 128
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2026-02-20' AND '2026-02-20' AND is_valid=1 AND 1=1;

-- id: q_92c6660df209 | index: 40 | as_of_date: 2026-07-08
-- question: T2/2025 tiem co bao nhieu don bi huy?
-- TYPE: number
-- result: 48
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND 1=1;

-- id: q_95427850405e | index: 41 | as_of_date: 2026-05-15
-- question: 30 ngày gần nhất tiệm bán tổng cộng mấy gói z?
-- TYPE: number
-- result: 5322
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-04-16' AND '2026-05-15' AND is_valid=1 AND unit IN ('gói');

-- id: q_9d4a0d4b4bcd | index: 42 | as_of_date: 2026-07-08
-- question: cko xin dthu th7/2025, th8/2025, th9/2025 nhé 🙏
-- TYPE: list
-- result: [300865900, 277772000, 285872900]
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT v
FROM (SELECT '2025-07' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-08' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-09' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND 1=1) v)
ORDER BY month;

-- id: q_9e28638a40cb | index: 43 | as_of_date: 2026-04-04
-- question: Từ đầu năm tới chừ tiệm bán được bao nhiêu tiền rồi?
-- TYPE: number
-- result: 1123614700
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-04-04' AND is_valid=1 AND 1=1;

-- id: q_9e82414141dd | index: 44 | as_of_date: 2026-07-08
-- question: Th1/2025 khách nào mua nhiều đơn nhất z?
-- TYPE: string
-- result: "Tô Giang Hồng"
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY COUNT(*) DESC,customer
LIMIT 1;

-- id: q_a5c0d50944b4 | index: 45 | as_of_date: 2026-07-08
-- question: Tháng 9/2025 số đơn có mua hàng nhóm bánh kẹo là bao nhiêu?
-- TYPE: number
-- result: 229
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND category IN ('bánh kẹo');

-- id: q_a6cf2d550014 | index: 46 | as_of_date: 2026-07-08
-- question: Tháng 11 năm 2025, nhóm gạo có mặt hàng nào bán được nhiều kg nhất?
-- TYPE: string
-- result: "Gạo ST25"
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND category IN ('gạo') AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 1;

-- id: q_a8da9136963f | index: 47 | as_of_date: 2025-04-06
-- question: 7 ngay gan nhat tiem co bnhiu don?
-- TYPE: number
-- result: 359
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-03-31' AND '2025-04-06' AND is_valid=1 AND 1=1;

-- id: q_aa7c51569962 | index: 48 | as_of_date: 2026-07-08
-- question: Dthu th2/2025 so tháng liền trước lên hay xuống bnhiu %?
-- TYPE: percent
-- result: -9.01
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_ab14596b6b93 | index: 49 | as_of_date: 2026-07-08
-- question: T10/2025 dthu hơn hay kém th trước nhiêu %?
-- TYPE: percent
-- result: -1.22
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_ab595fc253e0 | index: 50 | as_of_date: 2026-02-03
-- question: Tuần trước khách mua trung bình mội đơn hết bao nhiêu tiền?
-- TYPE: number
-- result: 141073
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2026-01-26' AND '2026-02-01' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_af1b6f2ebf9b | index: 51 | as_of_date: 2025-11-22
-- question: Từ đầu năm tới nay dthu đc bnhiu z?
-- TYPE: number
-- result: 3084538200
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-11-22' AND is_valid=1 AND 1=1;

-- id: q_b1ee04ab9d3f | index: 52 | as_of_date: 2026-07-08
-- question: Th2, th3, th4/2026 tháng nào tiệm bán được nhiều tiền nhất z?
-- TYPE: date
-- result: "2026-02"
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT month
FROM (SELECT '2026-02' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-03' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-04' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1) v)
ORDER BY v DESC,month
LIMIT 1;

-- id: q_b3c49510b3b7 | index: 53 | as_of_date: 2026-07-08
-- question: 04/2025 nhóm hoá phẩm chiếm bnhiu % dthu cả tiệm?
-- TYPE: percent
-- result: 16.59
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND is_valid=1 AND category IN ('hoá phẩm'))/NULLIF((SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND is_valid=1 AND 1=1),0),2);

-- id: q_b3c5bd56d757 | index: 54 | as_of_date: 2026-07-08
-- question: 5-2026 huỷ mất mấy đơn z?
-- TYPE: number
-- result: 52
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND 1=1;

-- id: q_b723bbe29e20 | index: 55 | as_of_date: 2026-07-08
-- question: T11/2025 có mấy đh dthu từ 400.000đ trở lên?
-- TYPE: number
-- result: 181
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT oid
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1
GROUP BY oid
HAVING SUM(amount)>=400000);

-- id: q_b7ad6a55cf62 | index: 56 | as_of_date: 2026-07-08
-- question: Trong tháng 9 năm 2025, bao nhiêu đơn có ít nhất một mặt hàng nhóm đồ ăn vặt?
-- TYPE: number
-- result: 263
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND category IN ('đồ ăn vặt');

-- id: q_b963dcade0d3 | index: 57 | as_of_date: 2026-07-08
-- question: 4/2026 có mấy đh bị huỷ hả?
-- TYPE: number
-- result: 56
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND 1=1;

-- id: q_b9de131bae7d | index: 58 | as_of_date: 2026-07-08
-- question: chị ơi mik mún bít xíu, trog th8/2025 khach nao tong tien mua hang cao nhut, thanks e nha
-- TYPE: string
-- result: "Lâm Mai Hiếu"
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
ORDER BY SUM(amount) DESC,customer
LIMIT 1;

-- id: q_be8b3469756d | index: 59 | as_of_date: 2026-07-08
-- question: Trong 3 tháng 6/2025 qua 7/2025 rồi 8/2025, doanh thu có tăng liên tục không?
-- TYPE: boolean
-- result: false
SELECT CAST(result AS BOOLEAN)
FROM (WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
m AS (SELECT '2025-06' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-07' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-08' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev
FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END
FROM x) q(result);

-- id: q_bf314c953c1e | index: 60 | as_of_date: 2026-07-08
-- question: Nhóm bánh kẹo tháng 10 năm 2025 dthu nhiêu?
-- TYPE: number
-- result: 18794000
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND category IN ('bánh kẹo');

-- id: q_c0287211ca77 | index: 61 | as_of_date: 2026-07-08
-- question: 10/2025 trong so khach co mua, bao nhieu % khach mua tu 3 don tro len?
-- TYPE: percent
-- result: 66.67
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id);

-- id: q_c0a590d269df | index: 62 | as_of_date: 2026-04-02
-- question: Tuần trước bán đc tổng mấy chai, tính hết các mặt hàng bán theo chai?
-- TYPE: number
-- result: 699
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-03-23' AND '2026-03-29' AND is_valid=1 AND unit IN ('chai');

-- id: q_c2eaa7985cf2 | index: 63 | as_of_date: 2026-07-08
-- question: T5/2026 doanh thu so voi T5/2025 len hay xuong bao nhieu % z?
-- TYPE: percent
-- result: 6.91
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_c33e026f59e7 | index: 64 | as_of_date: 2026-07-08
-- question: Trong nhóm gia vị, mặt hàng nào có doanh thu cao nhất tháng 11/2025?
-- TYPE: string
-- result: "Dầu ăn Simply 2L"
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND category IN ('gia vị') AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(amount) DESC,pid ASC
LIMIT 1;

-- id: q_c3652d93727e | index: 65 | as_of_date: 2026-07-08
-- question: Th12/2025 tiệm bán đc tổng cộng bnhiu tiền z?
-- TYPE: number
-- result: 282622500
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1;

-- id: q_c4fc35ebf2ee | index: 66 | as_of_date: 2026-07-08
-- question: Mặt hàng có chất lượng tốt nhất tháng 10/2025 là gì?
-- TYPE: unanswerable
-- unanswerable: Không có dữ liệu đánh giá chất lượng mặt hàng.

-- id: q_c6bfd1c2506f | index: 67 | as_of_date: 2026-03-10
-- question: Tat ca mat hang tinh theo goi, tuan truoc ban ra duoc may goi?
-- TYPE: number
-- result: 1282
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-03-02' AND '2026-03-08' AND is_valid=1 AND unit IN ('gói');

-- id: q_c8f95328ca75 | index: 68 | as_of_date: 2026-07-08
-- question: hoi nhanh xiu, dau goi clear 630g len 152k tu 28/5/2025 a, mun bit so chai ban 30 ngay tu bua do so vs 30 ngay trc do tang hay giam bn %
-- TYPE: percent
-- result: 17.5
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Dầu gội Clear 630g') AND day BETWEEN '2025-05-28' AND '2025-06-26'),b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Dầu gội Clear 630g') AND day>='2025-04-28' AND day<'2025-05-28') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_caba1ee84f03 | index: 69 | as_of_date: 2026-07-08
-- question: Dthu từng tháng từ 02/2025 tới 04/2025 lần lượt bnhiu giùm?
-- TYPE: list
-- result: [319121500, 273997500, 253600200]
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT v
FROM (SELECT '2025-02' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-03' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-04' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND is_valid=1 AND 1=1) v)
ORDER BY month;

-- id: q_cc893126c047 | index: 70 | as_of_date: 2026-07-08
-- question: Tháng 11 năm 2025, nhóm chăm sóc cá nhân thì mặt hàng nào thu về nhiều tiền nhất?
-- TYPE: string
-- result: "Dầu gội Clear 630g"
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND category IN ('chăm sóc cá nhân') AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(amount) DESC,pid ASC
LIMIT 1;

-- id: q_d4b2f0aaf69a | index: 71 | as_of_date: 2026-07-08
-- question: Tháng 8/2025 bán Bia Sài Gòn Special 330ml được bao nhiêu tiền?
-- TYPE: number
-- result: 2516000
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND product IN ('Bia Sài Gòn Special 330ml');

-- id: q_d52c9b04ca54 | index: 72 | as_of_date: 2026-07-08
-- question: Dthu th1/2026, th2/2026, th3/2026 có tăng liên tục ko ha?
-- TYPE: boolean
-- result: false
SELECT CAST(result AS BOOLEAN)
FROM (WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
m AS (SELECT '2026-01' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-02' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-03' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev
FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END
FROM x) q(result);

-- id: q_d95266d008e5 | index: 73 | as_of_date: 2026-07-08
-- question: Tiền bán Sữa đặc Ông Thọ 380g tháng 5/2025 là bao nhiêu?
-- TYPE: number
-- result: 6565000
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND product IN ('Sữa đặc Ông Thọ 380g');

-- id: q_d9f743469198 | index: 74 | as_of_date: 2026-07-08
-- question: Sua dac Ong Tho 380g len 26k tu 13/11/2025, so hop ban 30 ngay tu hom do so voi 30 ngay truoc tang hay giam bnhiu % nhi?
-- TYPE: percent
-- result: 175.44
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Sữa đặc Ông Thọ 380g') AND day BETWEEN '2025-11-13' AND '2025-12-12'),b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Sữa đặc Ông Thọ 380g') AND day>='2025-10-14' AND day<'2025-11-13') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_dad922a3924a | index: 75 | as_of_date: 2025-06-23
-- question: Tuần trước dthu được bnhiu z?
-- TYPE: number
-- result: 52408300
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-16' AND '2025-06-22' AND is_valid=1 AND 1=1;

-- id: q_dce7cb2e38a8 | index: 76 | as_of_date: 2026-07-08
-- question: Thang 10 nam 2025 co may khach mua tu 5 don tro len?
-- TYPE: number
-- result: 85
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
WHERE n>=5;

-- id: q_e2bfd7f28a9a | index: 77 | as_of_date: 2026-06-13
-- question: Từ đầu tháng này đến hết hôm nay, doanh thu hơn hay kém cùng kỳ tháng rồi mấy %?
-- TYPE: percent
-- result: -3.27
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-13' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-13' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_e3f5a85b72b4 | index: 78 | as_of_date: 2026-07-08
-- question: 3 thang 4/2026, 5/2026, 6/2026 tung thang doanh thu bao nhieu, ke lan luot?
-- TYPE: list
-- result: [313077600, 300911000, 305639200]
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT v
FROM (SELECT '2026-04' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-05' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-06' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1) v)
ORDER BY month;

-- id: q_e966e0e6802e | index: 79 | as_of_date: 2026-07-08
-- question: T3/2026 tới T5/2026, tháng nào dthu caonhất trong 3 tháng đó?
-- TYPE: date
-- result: "2026-03"
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT month
FROM (SELECT '2026-03' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-04' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-05' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1) v)
ORDER BY v DESC,month
LIMIT 1;

-- id: q_e9eeeaa6cb03 | index: 80 | as_of_date: 2026-07-08
-- question: Th4/2025 bnhiu khách mua từ 3 đh trở lên?
-- TYPE: number
-- result: 171
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id)
WHERE n>=3;

-- id: q_eced47bf8f4b | index: 81 | as_of_date: 2026-05-19
-- question: Tuần rồi doanh thu trung bình một đơn là bao nhiêu vậy?
-- TYPE: number
-- result: 166285
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2026-05-11' AND '2026-05-17' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_f09bd63b0751 | index: 82 | as_of_date: 2026-07-08
-- question: Doanh thu tu 12/25 den 2/26 co thang sau luon cao hon thang truoc khong?
-- TYPE: boolean
-- result: true
SELECT CAST(result AS BOOLEAN)
FROM (WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
m AS (SELECT '2025-12' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-01' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-02' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev
FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END
FROM x) q(result);

-- id: q_f5fae09ccd1e | index: 83 | as_of_date: 2026-07-08
-- question: Tháng 8/2025 có mấy bữa tiệm bán được từ 10 củ trở lên?
-- TYPE: number
-- result: 7
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
HAVING SUM(amount)>=10000000);

-- id: q_f66f667088cb | index: 84 | as_of_date: 2026-07-08
-- question: T6/2026 3 mặt hàng nào bán chạy nhất?
-- TYPE: list
-- result: ["Mì Hảo Hảo tôm chua cay", "Nước suối Aquafina 500ml", "Trứng gà so"]
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 3;

-- id: q_fa3b2b76f9b3 | index: 85 | as_of_date: 2026-07-08
-- question: 01/2026 co bao nhieu mat hang co mat trong tu 79 don khac nhau tro len?
-- TYPE: number
-- result: 27
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT pid
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1 AND product!='Phí phục vụ'
GROUP BY pid
HAVING COUNT(DISTINCT oid)>=79);

-- id: q_fa92cbe8434c | index: 86 | as_of_date: 2026-07-08
-- question: Tháng 6/25 mỗi đơn trung bình đem về bao nhiêu doanh thu vậy?
-- TYPE: number
-- result: 161771
WITH "products" AS (
SELECT r."Mã hàng hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng hóa" AS "category", r."Đơn vị tính" AS "unit"
FROM "danh_sach_hang_hoa" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng quy đổi" AS "qty", r."Thành tiền" AS "amount", r."Khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "so_chi_tiet_ban_hang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng hóa" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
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
