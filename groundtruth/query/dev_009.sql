-- dev_009: DuckDB SQL over the tables exposed to the pipeline LLM.
-- Load with src.ingest.load_business(public_test, business_id, canon=False).
-- Every question is one standalone read-only SELECT/WITH.
-- CTEs normalize the original columns inside each query; no reference tables are required.
-- Schema sources: danh_sach_hoa_don, calendar

-- id: q_0329c9711c55 | index: 0 | as_of_date: 2026-02-25
-- question: Bữa nay tiệm có bao nhiêu đơn rồi nè?
-- TYPE: number
-- result: 108
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2026-02-25' AND '2026-02-25' AND is_valid=1 AND 1=1;

-- id: q_0b0081426a17 | index: 1 | as_of_date: 2025-02-25
-- question: Riêng hôm nay cửa hàng có doanh thu bao nhiêu?
-- TYPE: number
-- result: 12823000
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COALESCE(SUM(amount),0)
FROM orders
WHERE day BETWEEN '2025-02-25' AND '2025-02-25' AND is_valid=1 AND 1=1;

-- id: q_0bac8c88238d | index: 2 | as_of_date: 2026-04-20
-- question: Ngày hôm qua tiệm đạt doanh thu bao nhiêu?
-- TYPE: number
-- result: 15535000
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COALESCE(SUM(amount),0)
FROM orders
WHERE day BETWEEN '2026-04-19' AND '2026-04-19' AND is_valid=1 AND 1=1;

-- id: q_128fd07d838e | index: 3 | as_of_date: 2025-08-18
-- question: Tổng cộng hôm qua được mấy đơn?
-- TYPE: number
-- result: 44
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2025-08-17' AND '2025-08-17' AND is_valid=1 AND 1=1;

-- id: q_318e4b474262 | index: 4 | as_of_date: 2025-08-23
-- question: Bữa qua tiệm bán được bao nhiêu tiền dzậy?
-- TYPE: number
-- result: 15753000
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COALESCE(SUM(amount),0)
FROM orders
WHERE day BETWEEN '2025-08-22' AND '2025-08-22' AND is_valid=1 AND 1=1;

-- id: q_37a4aca072a6 | index: 5 | as_of_date: 2026-06-24
-- question: Quý 4 năm 2025 tiệm chốt được bao nhiêu o đờ hả?
-- TYPE: number
-- result: 3316
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2025-10-01' AND '2025-12-31' AND is_valid=1 AND 1=1;

-- id: q_48469d4fc5d1 | index: 6 | as_of_date: 2026-06-24
-- question: Th8/2025 doanh thu ngay nao cao nhat?
-- TYPE: date
-- result: "2025-08-30"
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT day
FROM orders
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day ASC
LIMIT 1;

-- id: q_545c34b86eb0 | index: 7 | as_of_date: 2026-06-24
-- question: Chong quý 1/2025 tiệm bán được bao nhiêu đơn?
-- TYPE: number
-- result: 4080
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2025-01-01' AND '2025-03-31' AND is_valid=1 AND 1=1;

-- id: q_599dbed4790f | index: 8 | as_of_date: 2026-04-05
-- question: Hôm qua tiệm có bao nhiêu đơn hàng?
-- TYPE: number
-- result: 39
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2026-04-04' AND '2026-04-04' AND is_valid=1 AND 1=1;

-- id: q_5cb9576befc6 | index: 9 | as_of_date: 2026-06-24
-- question: Tong cong thang 5 nam 2025 tiem ban duoc bao nhieu tien?
-- TYPE: number
-- result: 500782000
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COALESCE(SUM(amount),0)
FROM orders
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1;

-- id: q_66ee0467ce9e | index: 10 | as_of_date: 2025-03-30
-- question: Hqua có bnhiu đh z?
-- TYPE: number
-- result: 55
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2025-03-29' AND '2025-03-29' AND is_valid=1 AND 1=1;

-- id: q_7dbd343490cd | index: 11 | as_of_date: 2026-06-24
-- question: Quy 1/2026 tong cong co bao nhieu don?
-- TYPE: number
-- result: 4205
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2026-01-01' AND '2026-03-31' AND is_valid=1 AND 1=1;

-- id: q_8620011d3670 | index: 12 | as_of_date: 2026-06-24
-- question: Dthu th2/2025 bnhiu?
-- TYPE: number
-- result: 611276000
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COALESCE(SUM(amount),0)
FROM orders
WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND is_valid=1 AND 1=1;

-- id: q_88aeb2f7b1a7 | index: 13 | as_of_date: 2026-06-20
-- question: Hqua có dthu tổng bnhiu?
-- TYPE: number
-- result: 17912000
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COALESCE(SUM(amount),0)
FROM orders
WHERE day BETWEEN '2026-06-19' AND '2026-06-19' AND is_valid=1 AND 1=1;

-- id: q_a13017cca903 | index: 14 | as_of_date: 2026-06-24
-- question: Quý 1/2026 tiệm có tổng doanh thu bao nhiêu?
-- TYPE: number
-- result: 2007153000
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COALESCE(SUM(amount),0)
FROM orders
WHERE day BETWEEN '2026-01-01' AND '2026-03-31' AND is_valid=1 AND 1=1;

-- id: q_acfd51bb9870 | index: 15 | as_of_date: 2025-09-02
-- question: Cả ngày hôm nay doanh thu được bao nhiêu?
-- TYPE: number
-- result: 10706000
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COALESCE(SUM(amount),0)
FROM orders
WHERE day BETWEEN '2025-09-02' AND '2025-09-02' AND is_valid=1 AND 1=1;

-- id: q_c04e8d3d46b0 | index: 16 | as_of_date: 2026-06-24
-- question: Tháng 3/2026 tiệm bán được bao nhiêu tiềng?
-- TYPE: number
-- result: 558558500
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COALESCE(SUM(amount),0)
FROM orders
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1;

-- id: q_c4b294bc0479 | index: 17 | as_of_date: 2026-06-24
-- question: Tong tien ban quy 2/2025 la bao nhieu?
-- TYPE: number
-- result: 1480662000
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COALESCE(SUM(amount),0)
FROM orders
WHERE day BETWEEN '2025-04-01' AND '2025-06-30' AND is_valid=1 AND 1=1;

-- id: q_d29c19d6d13e | index: 18 | as_of_date: 2026-06-24
-- question: Tiền bán hàng của cửa hàng trong quý 1 năm 2025 là bao nhiêu?
-- TYPE: number
-- result: 1815020000
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT COALESCE(SUM(amount),0)
FROM orders
WHERE day BETWEEN '2025-01-01' AND '2025-03-31' AND is_valid=1 AND 1=1;

-- id: q_dfe6c970b819 | index: 19 | as_of_date: 2026-06-24
-- question: T1/2025 ngày bán nhiều tiền nhất là ngày mô?
-- TYPE: date
-- result: "2025-01-29"
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT day
FROM orders
WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day ASC
LIMIT 1;

-- id: q_eb7f3881e7e9 | index: 20 | as_of_date: 2026-06-24
-- question: Trong tháng 6 năm 2025, tiệm bán được nhiều tiền nhất vào ngày nào?
-- TYPE: date
-- result: "2025-06-28"
WITH "_o" AS (
SELECT CAST(r."Mã hóa đơn" AS VARCHAR) AS "oid", CAST(r."Ngày tháng" AS DATE) AS "day", NULL AS "product", NULL AS "pid", NULL AS "qty", r."Giá trị hàng" AS "amount", r."Đối tác" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Đối tác" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."TongTien" AS "total", r."Nợ" AS "remaining"
FROM "danh_sach_hoa_don" r
WHERE TRUE
),
"orders" AS (
SELECT *,CAST(cancel=0 AND returned=0 AS INTEGER) AS is_valid
FROM _o
)
SELECT day
FROM orders
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day ASC
LIMIT 1;
