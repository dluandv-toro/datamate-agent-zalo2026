-- dev_013: DuckDB SQL over the tables exposed to the pipeline LLM.
-- Load with src.ingest.load_business(public_test, business_id, canon=False).
-- Every question is one standalone read-only SELECT/WITH.
-- CTEs normalize the original columns inside each query; no reference tables are required.
-- Schema sources: quanly_danhmuc, quanly_khachhang, quanly_nhaphang, quanly_khuyenmai, calendar, banhang_all

-- id: q_00c4e24fa228 | index: 0 | as_of_date: 2026-06-30
-- question: Nhóm đồ dùng tháng 6/2026 bán được bao nhiêu tiền?
-- TYPE: number
-- result: 16226000
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND category='đồ dùng';

-- id: q_07b7be37628b | index: 1 | as_of_date: 2026-06-30
-- question: Tháng này tới hôm nay, doanh thu so với cùng kỳ tháng trước thay đổi bao nhiêu phần trăm?
-- TYPE: percent
-- result: -8.16
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-30' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_099a18d1ed60 | index: 2 | as_of_date: 2026-06-30
-- question: Nho xem 8/2025 doanh thu tiem minh duoc bao nhieu?
-- TYPE: number
-- result: 466616500
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1;

-- id: q_102720daf6a9 | index: 3 | as_of_date: 2026-02-15
-- question: Năm nay, tính từ đầu năm đến hết hôm nay, doanh thu của cửa hàng là bao nhiêu?
-- TYPE: number
-- result: 685034500
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-02-15' AND is_valid=1 AND 1=1;

-- id: q_14a10f251fd0 | index: 4 | as_of_date: 2026-06-30
-- question: cko mik bít xíu, trog th3/2026 sữa bột số 2 kủa hãng nào bán đc nhìu lon nhứt jùm nha
-- TYPE: string
-- result: "Vinamilk"
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT brand
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND category='sữa bột' AND size='Số 2'
GROUP BY brand
ORDER BY SUM(qty) DESC,brand ASC
LIMIT 1;

-- id: q_162c076a350d | index: 5 | as_of_date: 2026-04-10
-- question: Doanh thu từ đầu năm tới hết hôm nay của tiệm là bao nhiêu nhỉ?
-- TYPE: number
-- result: 1529866500
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-04-10' AND is_valid=1 AND 1=1;

-- id: q_1af400957d96 | index: 6 | as_of_date: 2026-06-30
-- question: Đếm giùm t5/2025 có mấy đơng tiền hàng từ 760.000đ trở lên nha
-- TYPE: number
-- result: 211
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"_adjust" AS (
SELECT r."HĐ" AS "oid", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='voucher' THEN r."TT" ELSE 0 END AS "voucher", CASE WHEN starts_with(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'dung_') THEN r."TT" ELSE 0 END AS "points", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='phi_ship' THEN r."TT" ELSE 0 END AS "shipping"
FROM "banhang_all" r
WHERE TRUE
),
"orders" AS (
SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping
FROM (SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid) o
LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping
FROM _adjust
GROUP BY oid) a USING(oid)
)
SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND amount>=760000;

-- id: q_1c7bef344864 | index: 7 | as_of_date: 2026-06-30
-- question: th6/2026 shop mik giam voucher cko khach het bnhiu tieenf?
-- TYPE: number
-- result: 5500000
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"_adjust" AS (
SELECT r."HĐ" AS "oid", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='voucher' THEN r."TT" ELSE 0 END AS "voucher", CASE WHEN starts_with(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'dung_') THEN r."TT" ELSE 0 END AS "points", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='phi_ship' THEN r."TT" ELSE 0 END AS "shipping"
FROM "banhang_all" r
WHERE TRUE
),
"orders" AS (
SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping
FROM (SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid) o
LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping
FROM _adjust
GROUP BY oid) a USING(oid)
)
SELECT COALESCE(SUM(-voucher),0)
FROM orders
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1;

-- id: q_1d7f8fb3a5df | index: 8 | as_of_date: 2026-06-30
-- question: Tháng 8/2025 khách ở Trường Chinh mua nhiều tiềng hơn hay khách ở Lạc Long Quân?
-- TYPE: unanswerable
-- unanswerable: Dữ liệu phát hành không ghi thông tin hoặc tiêu chí khách quan cần để trả lời câu hỏi này.

-- id: q_1fc8004b6900 | index: 9 | as_of_date: 2026-06-30
-- question: Th này sốp bán ra bnhiu lon sữa bột số 4 z, gộp hết mọi hãng?
-- TYPE: number
-- result: 44
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND category='sữa bột' AND size='Số 4' AND unit='lon';

-- id: q_24a84f354ed0 | index: 10 | as_of_date: 2026-06-30
-- question: Thang nay tiem ban duoc may lon sua bot so 2, tat ca cac hang?
-- TYPE: number
-- result: 75
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND category='sữa bột' AND size='Số 2' AND unit='lon';

-- id: q_2767f0fad8f7 | index: 11 | as_of_date: 2026-06-30
-- question: Tháng 6/2026 cửa hàng bán được tổng cộng bao nhiêu tiền?
-- TYPE: number
-- result: 432382000
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1;

-- id: q_2dc771b39303 | index: 12 | as_of_date: 2026-06-30
-- question: Tháng 6/2026 có bao nhiêu ngày bán được từ 15 triệu trở lên ha?
-- TYPE: number
-- result: 12
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT day,SUM(amount) v
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1
GROUP BY day)
WHERE v>=15000000;

-- id: q_344459d9755f | index: 13 | as_of_date: 2025-11-23
-- question: Doanh thu từ đầu tháng này đến hết hôm nay hơn hay kém cùng kỳ tháng trước bao nhiêu phần trăm?
-- TYPE: percent
-- result: -0.32
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-23' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-23' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_3e36677e62a9 | index: 14 | as_of_date: 2026-06-30
-- question: Tháng 6/2026 nhóm sữa bột chiếm bao nhiêu % doanh thu?
-- TYPE: percent
-- result: 44.07
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND category='sữa bột'), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_4263ec258265 | index: 15 | as_of_date: 2026-06-30
-- question: Giá trị trung bình một đơn tháng 6/2026 là bao nhiêu?
-- TYPE: number
-- result: 553626
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"_adjust" AS (
SELECT r."HĐ" AS "oid", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='voucher' THEN r."TT" ELSE 0 END AS "voucher", CASE WHEN starts_with(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'dung_') THEN r."TT" ELSE 0 END AS "points", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='phi_ship' THEN r."TT" ELSE 0 END AS "shipping"
FROM "banhang_all" r
WHERE TRUE
),
"orders" AS (
SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping
FROM (SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid) o
LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping
FROM _adjust
GROUP BY oid) a USING(oid)
)
SELECT ROUND(AVG(amount),0)
FROM orders
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1;

-- id: q_4497ce0830d8 | index: 16 | as_of_date: 2026-06-30
-- question: 5/26 tiem thu phi ship duoc bao nhieu tien?
-- TYPE: number
-- result: 4825000
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"_adjust" AS (
SELECT r."HĐ" AS "oid", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='voucher' THEN r."TT" ELSE 0 END AS "voucher", CASE WHEN starts_with(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'dung_') THEN r."TT" ELSE 0 END AS "points", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='phi_ship' THEN r."TT" ELSE 0 END AS "shipping"
FROM "banhang_all" r
WHERE TRUE
),
"orders" AS (
SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping
FROM (SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid) o
LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping
FROM _adjust
GROUP BY oid) a USING(oid)
)
SELECT COALESCE(SUM(shipping),0)
FROM orders
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1;

-- id: q_48958d7402b0 | index: 17 | as_of_date: 2026-06-30
-- question: So với tháng trước đó, doanh thu tháng 6/2026 tăng hay giảm mấy phần trăm?
-- TYPE: percent
-- result: -11.54
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_49a2ce6052b9 | index: 18 | as_of_date: 2026-06-30
-- question: Trong tháng 5/2026, bỉm size XL của mọi hãng bán được tổng cộng mấy bịch?
-- TYPE: number
-- result: 96
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND category='bỉm tã' AND unit='bịch' AND size='Size XL';

-- id: q_51b767a7dd05 | index: 19 | as_of_date: 2026-06-30
-- question: Từ ngày 07/06/2025, Pho mát Con Bò Cười hộp 8 miếng tăng giá lên 38.000đ. So 30 ngày kể từ ngày 07/06/2025 với 30 ngày ngay trước đó, số hộp bán ra thay đổi bao nhiêu phần trăm?
-- TYPE: percent
-- result: -19.23
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-06-07' AND '2025-07-06' AND is_valid=1 AND product='Phô mai Con Bò Cười hộp 8 miếng'), b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-05-08' AND '2025-06-06' AND is_valid=1 AND product='Phô mai Con Bò Cười hộp 8 miếng') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_5355ac6722f8 | index: 20 | as_of_date: 2026-06-30
-- question: Tháng 6/2026 tổng tiền phí ship là bao nhiêu?
-- TYPE: number
-- result: 4350000
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"_adjust" AS (
SELECT r."HĐ" AS "oid", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='voucher' THEN r."TT" ELSE 0 END AS "voucher", CASE WHEN starts_with(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'dung_') THEN r."TT" ELSE 0 END AS "points", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='phi_ship' THEN r."TT" ELSE 0 END AS "shipping"
FROM "banhang_all" r
WHERE TRUE
),
"orders" AS (
SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping
FROM (SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid) o
LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping
FROM _adjust
GROUP BY oid) a USING(oid)
)
SELECT COALESCE(SUM(shipping),0)
FROM orders
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1;

-- id: q_53b6abf6f47b | index: 21 | as_of_date: 2026-03-31
-- question: Cho tôi hỏi doanh thu trung bình mỗi đơn của tuần trước là bao nhiêu?
-- TYPE: number
-- result: 534377
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"_adjust" AS (
SELECT r."HĐ" AS "oid", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='voucher' THEN r."TT" ELSE 0 END AS "voucher", CASE WHEN starts_with(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'dung_') THEN r."TT" ELSE 0 END AS "points", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='phi_ship' THEN r."TT" ELSE 0 END AS "shipping"
FROM "banhang_all" r
WHERE TRUE
),
"orders" AS (
SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping
FROM (SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid) o
LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping
FROM _adjust
GROUP BY oid) a USING(oid)
)
SELECT ROUND(AVG(amount),0)
FROM orders
WHERE day BETWEEN '2026-03-23' AND '2026-03-29' AND is_valid=1 AND 1=1;

-- id: q_5599ff7c9e28 | index: 22 | as_of_date: 2026-06-30
-- question: Từ đầu năm nay đến hôm nay, tổng doanh thu cửa hàng là bao nhiêu?
-- TYPE: number
-- result: 2740224000
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-06-30' AND is_valid=1 AND 1=1;

-- id: q_5cd8a3c09d08 | index: 23 | as_of_date: 2026-06-30
-- question: Tháng 12/2025 vâu chơ giảm cho khách tổng bao nhiêu?
-- TYPE: number
-- result: 5880000
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"_adjust" AS (
SELECT r."HĐ" AS "oid", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='voucher' THEN r."TT" ELSE 0 END AS "voucher", CASE WHEN starts_with(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'dung_') THEN r."TT" ELSE 0 END AS "points", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='phi_ship' THEN r."TT" ELSE 0 END AS "shipping"
FROM "banhang_all" r
WHERE TRUE
),
"orders" AS (
SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping
FROM (SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid) o
LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping
FROM _adjust
GROUP BY oid) a USING(oid)
)
SELECT COALESCE(SUM(-voucher),0)
FROM orders
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1;

-- id: q_5fcac0749f24 | index: 24 | as_of_date: 2025-09-27
-- question: 7 ngày gần nhất shop mik kó bnhiu món hok bán ra đc cái nào zị, coi nha e
-- TYPE: number
-- result: 4
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT DISTINCT pid
FROM sales
WHERE day<'2025-09-21' AND is_valid=1 EXCEPT SELECT pid
FROM sales
WHERE day BETWEEN '2025-09-21' AND '2025-09-27' AND is_valid=1);

-- id: q_6830bf77b8c5 | index: 25 | as_of_date: 2026-06-30
-- question: Trong tháng 11/2025, ai là nhà cung cấp đáng tin cậy của cửa hàng?
-- TYPE: unanswerable
-- unanswerable: Dữ liệu phát hành không ghi thông tin hoặc tiêu chí khách quan cần để trả lời câu hỏi này.

-- id: q_6c89c24d2349 | index: 26 | as_of_date: 2026-06-30
-- question: Tháng 7/2025 có mấy đơn tiền hàng từ 780.000đ trở lên?
-- TYPE: number
-- result: 207
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"_adjust" AS (
SELECT r."HĐ" AS "oid", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='voucher' THEN r."TT" ELSE 0 END AS "voucher", CASE WHEN starts_with(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'dung_') THEN r."TT" ELSE 0 END AS "points", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='phi_ship' THEN r."TT" ELSE 0 END AS "shipping"
FROM "banhang_all" r
WHERE TRUE
),
"orders" AS (
SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping
FROM (SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid) o
LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping
FROM _adjust
GROUP BY oid) a USING(oid)
)
SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND amount>=780000;

-- id: q_6d9ad1c46242 | index: 27 | as_of_date: 2026-06-04
-- question: Tuần trước tổng doanh thu được bao nhiêu nhỉ?
-- TYPE: number
-- result: 122462500
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-25' AND '2026-05-31' AND is_valid=1 AND 1=1;

-- id: q_77c3255f0d26 | index: 28 | as_of_date: 2026-06-15
-- question: Thang nay voucher giam cho khach het bao nhieu tien vay?
-- TYPE: number
-- result: 2900000
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"_adjust" AS (
SELECT r."HĐ" AS "oid", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='voucher' THEN r."TT" ELSE 0 END AS "voucher", CASE WHEN starts_with(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'dung_') THEN r."TT" ELSE 0 END AS "points", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='phi_ship' THEN r."TT" ELSE 0 END AS "shipping"
FROM "banhang_all" r
WHERE TRUE
),
"orders" AS (
SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping
FROM (SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid) o
LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping
FROM _adjust
GROUP BY oid) a USING(oid)
)
SELECT COALESCE(SUM(-voucher),0)
FROM orders
WHERE day BETWEEN '2026-06-01' AND '2026-06-15' AND is_valid=1 AND 1=1;

-- id: q_78f694893432 | index: 29 | as_of_date: 2026-06-30
-- question: Thang nay bim size L, tinh tat ca cac hang, ban duoc bao nhieu bich?
-- TYPE: number
-- result: 166
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND category='bỉm tã' AND unit='bịch' AND size='Size L';

-- id: q_7d236c308111 | index: 30 | as_of_date: 2026-06-30
-- question: Bỉm Bobby tháng này chiếm bao nhiêu phần trăm tổng số bịch bỉm bán ra, gộp mọi size?
-- TYPE: percent
-- result: 36.47
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND category='bỉm tã' AND unit='bịch' AND brand='Bobby'), b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND category='bỉm tã' AND unit='bịch' AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_94a2e7ebecc0 | index: 31 | as_of_date: 2026-06-30
-- question: Thang nay bim size XL chiem bao nhieu % so bich bim ban ra?
-- TYPE: percent
-- result: 16.11
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND category='bỉm tã' AND unit='bịch' AND size='Size XL'), b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND category='bỉm tã' AND unit='bịch' AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_95f39e8f5fd0 | index: 32 | as_of_date: 2026-06-30
-- question: 01/2026 tính tất cả các hãng, bỉm size NB được mấy % tổng số bịch bỉm bán ra nhỉ?
-- TYPE: percent
-- result: 15.87
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND category='bỉm tã' AND unit='bịch' AND size='Size NB'), b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND category='bỉm tã' AND unit='bịch' AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_9f57a164d2b7 | index: 33 | as_of_date: 2026-06-30
-- question: Doanh thu từng tháng của 3 tháng 1/2026, 2/2026, 3/2026 lần lượt là bao nhiêu?
-- TYPE: list
-- result: [431915500, 513220500, 442066500]
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1
UNION ALL SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1
UNION ALL SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1;

-- id: q_ab0d1507c71c | index: 34 | as_of_date: 2026-06-30
-- question: Th này bỉm Moony chiếm mấy % số bịch bỉm bán ra, tính hết các size?
-- TYPE: percent
-- result: 5.15
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND category='bỉm tã' AND unit='bịch' AND brand='Moony'), b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND category='bỉm tã' AND unit='bịch' AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_aea7033d3c8c | index: 35 | as_of_date: 2026-06-30
-- question: alo, th5/2026 đơn bán trên sàn thương mại điện tử với đơn bán wa Zalo OA, tung ben dthu bnhiu
-- TYPE: list
-- result: [82653000, 105299000]
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND channel='Sàn TMĐT'
UNION ALL SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND channel='Zalo';

-- id: q_b362a46fa102 | index: 36 | as_of_date: 2026-06-30
-- question: Thang 5/2026 bim size M ban duoc may bich nhi, gop tat ca cac hang?
-- TYPE: number
-- result: 153
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND category='bỉm tã' AND unit='bịch' AND size='Size M';

-- id: q_b5034a203b3b | index: 37 | as_of_date: 2026-05-23
-- question: Tu dau thang nay toi het hom nay doanh thu tang hay giam bao nhieu % so voi cung ky thang truoc?
-- TYPE: percent
-- result: 4.39
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-23' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-23' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_b6d81403be69 | index: 38 | as_of_date: 2026-06-30
-- question: Doanh thu nhóm hàng bình sữa tháng 6 năm 2026 là bao nhiêu?
-- TYPE: number
-- result: 33985000
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND category='bình sữa';

-- id: q_ba2c318fc2be | index: 39 | as_of_date: 2026-06-30
-- question: 11/2025 tien cac don ban tai quay chiem may % tong doanh thu ca thang vay?
-- TYPE: percent
-- result: 58.72
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND channel='Tại tiệm'), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_c4f79f600dc0 | index: 40 | as_of_date: 2026-05-08
-- question: 30 ngay gan nhat doanhthu duoc bao nhieu?
-- TYPE: number
-- result: 448338500
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-09' AND '2026-05-08' AND is_valid=1 AND 1=1;

-- id: q_c9c0246005b6 | index: 41 | as_of_date: 2026-06-30
-- question: Có mấy ngày trong tháng 9/2025 cửa hàng bán được từ 15.000.000 đồng trở lên?
-- TYPE: number
-- result: 13
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT day,SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1
GROUP BY day)
WHERE v>=15000000;

-- id: q_d0fb06a1ebb2 | index: 42 | as_of_date: 2026-06-30
-- question: 11-2025 khách nam đóng góp bao nhiêu phần trăm doanh thu?
-- TYPE: unanswerable
-- unanswerable: Dữ liệu phát hành không ghi thông tin hoặc tiêu chí khách quan cần để trả lời câu hỏi này.

-- id: q_d4d9ce010db3 | index: 43 | as_of_date: 2026-06-30
-- question: Tháng 6/2026 có mấy đơn có tiền hàng từ 450.000 đồng trở lên?
-- TYPE: number
-- result: 390
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"_adjust" AS (
SELECT r."HĐ" AS "oid", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='voucher' THEN r."TT" ELSE 0 END AS "voucher", CASE WHEN starts_with(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'dung_') THEN r."TT" ELSE 0 END AS "points", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='phi_ship' THEN r."TT" ELSE 0 END AS "shipping"
FROM "banhang_all" r
WHERE TRUE
),
"orders" AS (
SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping
FROM (SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid) o
LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping
FROM _adjust
GROUP BY oid) a USING(oid)
)
SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND amount>=450000;

-- id: q_dae1955698d3 | index: 44 | as_of_date: 2026-06-15
-- question: Th này phí ship tổng cộng bnhiu?
-- TYPE: number
-- result: 2125000
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"_adjust" AS (
SELECT r."HĐ" AS "oid", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='voucher' THEN r."TT" ELSE 0 END AS "voucher", CASE WHEN starts_with(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'dung_') THEN r."TT" ELSE 0 END AS "points", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='phi_ship' THEN r."TT" ELSE 0 END AS "shipping"
FROM "banhang_all" r
WHERE TRUE
),
"orders" AS (
SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping
FROM (SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid) o
LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping
FROM _adjust
GROUP BY oid) a USING(oid)
)
SELECT COALESCE(SUM(shipping),0)
FROM orders
WHERE day BETWEEN '2026-06-01' AND '2026-06-15' AND is_valid=1 AND 1=1;

-- id: q_dbb9f4aff4c3 | index: 45 | as_of_date: 2026-06-30
-- question: 06/2026 khach dung diem tru duoc bao nhieu tien?
-- TYPE: number
-- result: 2220000
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"_adjust" AS (
SELECT r."HĐ" AS "oid", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='voucher' THEN r."TT" ELSE 0 END AS "voucher", CASE WHEN starts_with(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'dung_') THEN r."TT" ELSE 0 END AS "points", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='phi_ship' THEN r."TT" ELSE 0 END AS "shipping"
FROM "banhang_all" r
WHERE TRUE
),
"orders" AS (
SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping
FROM (SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid) o
LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping
FROM _adjust
GROUP BY oid) a USING(oid)
)
SELECT COALESCE(SUM(-points),0)
FROM orders
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1;

-- id: q_dcd34fbf05f0 | index: 46 | as_of_date: 2026-06-30
-- question: T2/2026, tính theo số bịch, bỉm Huggies chiếm bao nhiêu % lượng bỉm tiệm bán?
-- TYPE: percent
-- result: 29.25
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND category='bỉm tã' AND unit='bịch' AND brand='Huggies'), b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND category='bỉm tã' AND unit='bịch' AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_e36c0b269181 | index: 47 | as_of_date: 2026-06-30
-- question: Số khách thành viên đăng ký mới th 5/26?
-- TYPE: number
-- result: 15
WITH "members" AS (
SELECT r."Tên KH" AS "customer", CAST(r."Ngày đăng ký" AS DATE) AS "day"
FROM "quanly_khachhang" r
WHERE TRUE
)
SELECT COUNT(*)
FROM members
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND 1=1 AND 1=1;

-- id: q_e4641e459f38 | index: 48 | as_of_date: 2025-09-09
-- question: Tuần rồi, 5 khách nào chi tiêu nhiều nhất?
-- TYPE: list
-- result: ["Đàm Dũng Khánh", "Đinh Thảo Thanh", "Lương Anh Thảo", "Lê Đức Lan", "Tăng Hạnh Long"]
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"_adjust" AS (
SELECT r."HĐ" AS "oid", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='voucher' THEN r."TT" ELSE 0 END AS "voucher", CASE WHEN starts_with(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'dung_') THEN r."TT" ELSE 0 END AS "points", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='phi_ship' THEN r."TT" ELSE 0 END AS "shipping"
FROM "banhang_all" r
WHERE TRUE
),
"orders" AS (
SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping
FROM (SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid) o
LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping
FROM _adjust
GROUP BY oid) a USING(oid)
)
SELECT ANY_VALUE(customer) AS customer
FROM orders
WHERE day BETWEEN '2025-09-01' AND '2025-09-07' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY SUM(amount) DESC,customer_id ASC
LIMIT 5;

-- id: q_ec9ca5f0dec1 | index: 49 | as_of_date: 2026-06-30
-- question: Cho tôi biết doanh thu tháng 12/2025.
-- TYPE: number
-- result: 448559000
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1;

-- id: q_ed68b2a7cb63 | index: 50 | as_of_date: 2026-06-30
-- question: Trong tổng số bịch bỉm bán tháng này, bỉm size M chiếm bao nhiêu %?
-- TYPE: percent
-- result: 31.32
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND category='bỉm tã' AND unit='bịch' AND size='Size M'), b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND category='bỉm tã' AND unit='bịch' AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_ee58dba4a73e | index: 51 | as_of_date: 2026-05-26
-- question: Tuần trước mỗi đơn bình quân được bao nhiêu doanh thu nhỉ?
-- TYPE: number
-- result: 557246
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"_adjust" AS (
SELECT r."HĐ" AS "oid", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='voucher' THEN r."TT" ELSE 0 END AS "voucher", CASE WHEN starts_with(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'dung_') THEN r."TT" ELSE 0 END AS "points", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='phi_ship' THEN r."TT" ELSE 0 END AS "shipping"
FROM "banhang_all" r
WHERE TRUE
),
"orders" AS (
SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping
FROM (SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid) o
LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping
FROM _adjust
GROUP BY oid) a USING(oid)
)
SELECT ROUND(AVG(amount),0)
FROM orders
WHERE day BETWEEN '2026-05-18' AND '2026-05-24' AND is_valid=1 AND 1=1;

-- id: q_ef32b18b17d5 | index: 52 | as_of_date: 2026-06-30
-- question: Dthu tháng 5, 6, 7/2025 lần lượt bnhiu?
-- TYPE: list
-- result: [444818000, 450559500, 466935000]
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1
UNION ALL SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1
UNION ALL SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1;

-- id: q_f83c96ab5362 | index: 53 | as_of_date: 2026-06-30
-- question: Thang nay don ban tren san thuong mai dien tu dong gop may phan tram tong doanh thu?
-- TYPE: percent
-- result: 17.67
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND channel='Sàn TMĐT'), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_facbc1f20a16 | index: 54 | as_of_date: 2026-06-30
-- question: Dthu th9, th10, th11/2025 lan luot bnhiu?
-- TYPE: list
-- result: [427810500, 486590500, 456510000]
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND 1=1
UNION ALL SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1
UNION ALL SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1;

-- id: q_fe2a9de157ee | index: 55 | as_of_date: 2026-06-30
-- question: Tháng 12/2025 có bao nhiêu ngày đạt doanh thu từ 18.000.000 đồng trở lên?
-- TYPE: number
-- result: 7
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT day,SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1
GROUP BY day)
WHERE v>=18000000;

-- id: q_ffaf8aecc5ea | index: 56 | as_of_date: 2026-04-28
-- question: Gia tri binh quan 1 don tuan truoc duoc bao nhieu the?
-- TYPE: number
-- result: 544455
WITH "products" AS (
SELECT r."Tên hàng" AS "pid", r."Tên hàng" AS "product", r."Nhóm" AS "category", r."Hãng" AS "brand", r."Số / Size" AS "size", r."ĐVT" AS "unit", r."Quy đổi" AS "conversion"
FROM "quanly_danhmuc" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", r."Kênh" AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."HĐ" AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE TRY_CAST(regexp_extract(p.conversion, '1 '||CAST(r."ĐVT" AS VARCHAR)||' = ([0-9]+)', 1) AS DOUBLE) END AS "qty", r."TT" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.brand AS "brand", p.size AS "size"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"_adjust" AS (
SELECT r."HĐ" AS "oid", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='voucher' THEN r."TT" ELSE 0 END AS "voucher", CASE WHEN starts_with(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'dung_') THEN r."TT" ELSE 0 END AS "points", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')='phi_ship' THEN r."TT" ELSE 0 END AS "shipping"
FROM "banhang_all" r
WHERE TRUE
),
"orders" AS (
SELECT o.*,COALESCE(a.voucher,0) voucher,COALESCE(a.points,0) points,COALESCE(a.shipping,0) shipping
FROM (SELECT oid,MIN(day) AS day,SUM(amount) AS amount,MAX(cancel) AS cancel,MAX(returned) AS returned,MIN(is_valid) AS is_valid,ANY_VALUE("customer_id") AS "customer_id",ANY_VALUE("customer") AS "customer",ANY_VALUE("customer_group") AS "customer_group",ANY_VALUE("channel") AS "channel",ANY_VALUE("payment") AS "payment",ANY_VALUE("employee") AS "employee",ANY_VALUE("staff_id") AS "staff_id",ANY_VALUE("staff") AS "staff",ANY_VALUE("hour") AS "hour",ANY_VALUE("total") AS "total",ANY_VALUE("payable") AS "payable",ANY_VALUE("discount") AS "discount",ANY_VALUE("trade_in") AS "trade_in"
FROM sales
GROUP BY oid) o
LEFT JOIN (SELECT oid,SUM(voucher) voucher,SUM(points) points,SUM(shipping) shipping
FROM _adjust
GROUP BY oid) a USING(oid)
)
SELECT ROUND(AVG(amount),0)
FROM orders
WHERE day BETWEEN '2026-04-20' AND '2026-04-26' AND is_valid=1 AND 1=1;
