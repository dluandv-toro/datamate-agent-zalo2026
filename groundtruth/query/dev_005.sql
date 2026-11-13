-- dev_005: DuckDB SQL over the tables exposed to the pipeline LLM.
-- Load with src.ingest.load_business(public_test, business_id, canon=False).
-- Every question is one standalone read-only SELECT/WITH.
-- CTEs normalize the original columns inside each query; no reference tables are required.
-- Schema sources: danhsachquydoi, danhsachsanpham, danhsachthuoc, donhang_lo, donnhaphang, donnhaphang_chitiet, calendar, banhang_all

-- id: q_01d1099489a0 | index: 0 | as_of_date: 2025-03-18
-- question: Từ đầu tháng này tới hết hnay, dthu cao hay thấp hơn cùng kỳ tháng trước mấy %?
-- TYPE: percent
-- result: -2.94
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-18' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-02-01' AND '2025-02-18' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_037178b58fcc | index: 1 | as_of_date: 2026-03-16
-- question: Từ đầu năm tới hnay tiệm có bnhiu đơn hàng rồi?
-- TYPE: number
-- result: 6134
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-03-16' AND is_valid=1 AND 1=1;

-- id: q_03bee605bf7f | index: 2 | as_of_date: 2026-05-10
-- question: Tổng tiền bán tháng 10/25?
-- TYPE: number
-- result: 281304400
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1;

-- id: q_05421814d0e3 | index: 3 | as_of_date: 2026-05-10
-- question: Thuốc kê đơn th này bán được bnhiu tiền gồi?
-- TYPE: number
-- result: 2826100
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-10' AND is_valid=1 AND COALESCE(prescription,0)=1;

-- id: q_0da15db21978 | index: 4 | as_of_date: 2026-05-10
-- question: Th5/2025 thuốc kê đơn chiếm bao nhiêu % tổng dthu?
-- TYPE: percent
-- result: 3.28
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND COALESCE(prescription,0)=1)/NULLIF((SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1),0),2);

-- id: q_0dff1966b7c3 | index: 5 | as_of_date: 2025-08-05
-- question: Tuần trước bình quân 1 đơn được bnhiu dthu?
-- TYPE: number
-- result: 106712
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-07-28' AND '2025-08-03' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_0ea6fdb19b86 | index: 6 | as_of_date: 2026-05-10
-- question: So số lọ Efticol 0,9% lốc 10 lọ x 10ml bán ra trong 30 ngày kể từ ngày 26/01/2026, ngày tăng giá lên 2.800đ, với 30 ngày ngay trước ngày đó: tăng hay giảm bao nhiêu %?
-- TYPE: percent
-- result: -27.94
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Efticol 0,9% lốc 10 lọ x 10ml') AND day BETWEEN '2026-01-26' AND '2026-02-24'),b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Efticol 0,9% lốc 10 lọ x 10ml') AND day>='2025-12-27' AND day<'2026-01-26') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_105bc863feea | index: 7 | as_of_date: 2026-05-10
-- question: 4/2026 tiệm bán hàng ko kê đơn được nhiêu tiền z?
-- TYPE: number
-- result: 267653200
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND COALESCE(prescription,0)=0;

-- id: q_107e86e608dc | index: 8 | as_of_date: 2026-05-10
-- question: Th6/2025 hàng ko kê đơn bán đc bnhiu tiền ha?
-- TYPE: number
-- result: 264831100
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND COALESCE(prescription,0)=0;

-- id: q_1473ee8c46fd | index: 9 | as_of_date: 2025-04-17
-- question: So với cùng số ngày đầu tháng trước, dthu tháng này hơn hay kém bao nhiêu phần trăm ha?
-- TYPE: percent
-- result: -14.34
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-04-17' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-17' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_15dd37187b0d | index: 10 | as_of_date: 2026-05-10
-- question: Khách có mua hồi th6/2025, bao nhiêu % mua ít nhất 4 đơn z?
-- TYPE: percent
-- result: 62.8
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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

-- id: q_18d3b12b578f | index: 11 | as_of_date: 2026-05-10
-- question: Tiffy Dey hộp 25 vỉ x 4 viên lên giá 1.200đ từ ngày 02/06/2025; so 14 ngày kể từ ngày tăng giá với 14 ngày ngay trước, lượng bán tính theo viên tăng hay giảm bao nhiêu phần trăm?
-- TYPE: percent
-- result: -33.51
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Tiffy Dey hộp 25 vỉ x 4 viên') AND day BETWEEN '2025-06-02' AND '2025-06-15'),b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Tiffy Dey hộp 25 vỉ x 4 viên') AND day>='2025-05-19' AND day<'2025-06-02') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_1bd68f25b288 | index: 12 | as_of_date: 2026-05-10
-- question: Tiệm mình thường đông khách nhất dào mấy giờ z?
-- TYPE: unanswerable
-- unanswerable: Không ghi giờ đặt đơn.

-- id: q_1fafcc702c72 | index: 13 | as_of_date: 2026-05-10
-- question: Tháng 2 năm 2026, nhóm vitamin khoáng chất thì mặt hàng nào thu về nhiều tiền nhất?
-- TYPE: string
-- result: "Pharmaton Essential hộp 30 viên"
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND category IN ('vitamin khoáng chất') AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(amount) DESC,pid ASC
LIMIT 1;

-- id: q_2199b91fe707 | index: 14 | as_of_date: 2026-05-10
-- question: T3/2025 ngay nao doanh thu cao nhta?
-- TYPE: date
-- result: "2025-03-14"
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day
LIMIT 1;

-- id: q_21c1f1a2bf98 | index: 15 | as_of_date: 2026-05-10
-- question: Dthu thang 2 nam 2026 so cung ky nam ngoai tang hay giam bnhiu %?
-- TYPE: percent
-- result: -7.53
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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

-- id: q_2362d5a2c101 | index: 16 | as_of_date: 2026-05-10
-- question: So cùng kỳ năm trước, doanh thu tháng 4/2026 tăng/giảm mấy phần trăm?
-- TYPE: percent
-- result: 10.71
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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

-- id: q_32235635199c | index: 17 | as_of_date: 2026-05-10
-- question: Doanh thu tháng 1/2025 của sốp mình được nhiêu ha?
-- TYPE: number
-- result: 308369100
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND is_valid=1 AND 1=1;

-- id: q_34e7f4ed662a | index: 18 | as_of_date: 2026-05-10
-- question: Tháng 8/25 tiệm bị huỷ mấy % đơn rứa?
-- TYPE: percent
-- result: 1.02
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND 1=1;

-- id: q_378a68e7ff82 | index: 19 | as_of_date: 2026-05-10
-- question: Tiffy Dey hộp 25 vỉ x 4 viên đổi giá từ 1.200đ lên 1.300đ vào ngày 16/10/2025. 30 ngày kể từ ngày đó bán được nhiều hay ít hơn 30 ngày liền trước bao nhiêu %, tính theo viên?
-- TYPE: percent
-- result: -5.4
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Tiffy Dey hộp 25 vỉ x 4 viên') AND day BETWEEN '2025-10-16' AND '2025-11-14'),b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE is_valid=1 AND product IN ('Tiffy Dey hộp 25 vỉ x 4 viên') AND day>='2025-09-16' AND day<'2025-10-16') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_382bb57c049d | index: 20 | as_of_date: 2026-05-10
-- question: Th3/2025 khách nào mua nhiều đơn nhất ha?
-- TYPE: string
-- result: "Đoàn Bình Huy"
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY COUNT(*) DESC,customer
LIMIT 1;

-- id: q_38b56b8238b5 | index: 21 | as_of_date: 2025-07-09
-- question: Cửa hàng bán được bao nhiêu đơn trong 7 ngày gần nhất?
-- TYPE: number
-- result: 547
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-07-03' AND '2025-07-09' AND is_valid=1 AND 1=1;

-- id: q_3af7b33f08a6 | index: 22 | as_of_date: 2026-05-10
-- question: Doanh thu T11/2025, T12/2025, T1/2026, ghi theo dung thu tu do giup minh
-- TYPE: list
-- result: [276978800, 280423600, 301403900]
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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

-- id: q_3ed8a306be83 | index: 23 | as_of_date: 2026-05-10
-- question: Bìn quân 1 đơn th3/2026 bao nhiêu tiền?
-- TYPE: number
-- result: 120115
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_409bb74c67b4 | index: 24 | as_of_date: 2026-05-10
-- question: 06/2025 khách mua từ 6 đơn trở lên chiếm mấy % số khách có mua?
-- TYPE: percent
-- result: 26.52
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
SELECT ROUND(100.0*SUM(CASE WHEN n>=6 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2)
FROM (SELECT customer_id,COUNT(*) n
FROM orders
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id);

-- id: q_44ae4ba9010d | index: 25 | as_of_date: 2026-05-10
-- question: 05/2025 co bao nhieu don bi huy?
-- TYPE: number
-- result: 24
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND 1=1;

-- id: q_4633acb03075 | index: 26 | as_of_date: 2025-05-13
-- question: Tháng này tới giờ dthu so với tháng trước tăng hay giảm mấy % z?
-- TYPE: percent
-- result: 15.6
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-13' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-04-13' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_47d9c87fa49d | index: 27 | as_of_date: 2026-05-10
-- question: Tháng 2/2026 trong nhóm mắt mũi họng, mặt hàng nào bán được nhiều tiền nhất?
-- TYPE: string
-- result: "Betadine Gargle súc họng chai 125ml"
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND category IN ('mắt mũi họng') AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(amount) DESC,pid ASC
LIMIT 1;

-- id: q_4812f4775924 | index: 28 | as_of_date: 2026-05-10
-- question: Th3/2025 bao nhieu khach mua it nhat 6 don?
-- TYPE: number
-- result: 87
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id)
WHERE n>=6;

-- id: q_4dff582efe40 | index: 29 | as_of_date: 2025-09-26
-- question: Tuần trước, 5 sản phẩm nào bán chạy nhất?
-- TYPE: list
-- result: ["Smecta hộp 30 gói", "Khẩu trang y tế 4 lớp Khánh An hộp 50 cái", "Panadol Extra hộp 15 vỉ x 12 viên", "Salonpas cao dán hộp 24 gói x 10 miếng", "Cetirizin 10mg Domesco hộp 10 vỉ x 10 viên"]
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-09-15' AND '2025-09-21' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 5;

-- id: q_4eb97c2cc49a | index: 30 | as_of_date: 2026-05-10
-- question: Th2/2026 trung bình 1 đơn mang về bnhiu dthu?
-- TYPE: number
-- result: 105907
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_5529c849e209 | index: 31 | as_of_date: 2026-05-10
-- question: T5/2025 bao nhieu % khach mua tu 6 don tro len, tinh tren so khach co mua?
-- TYPE: percent
-- result: 33.84
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
SELECT ROUND(100.0*SUM(CASE WHEN n>=6 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2)
FROM (SELECT customer_id,COUNT(*) n
FROM orders
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id);

-- id: q_576830198619 | index: 32 | as_of_date: 2026-05-10
-- question: 5-2025 khách nữ mua bnhiu tiền?
-- TYPE: unanswerable
-- unanswerable: Không ghi giới tính khách hàng.

-- id: q_5aad27b686f6 | index: 33 | as_of_date: 2025-12-23
-- question: Tuan truoc trung binh 1 don hang co doanh thu bao nhieu?
-- TYPE: number
-- result: 125072
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-12-15' AND '2025-12-21' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_5b50ea8b0bae | index: 34 | as_of_date: 2026-05-10
-- question: Tiền bán Savi Losartan 50mg hộp 3 vỉ x 10 viên tháng 2/2025 là bao nhiêu?
-- TYPE: number
-- result: 741400
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND is_valid=1 AND product IN ('Savi Losartan 50mg hộp 3 vỉ x 10 viên');

-- id: q_5e570feb5c4c | index: 35 | as_of_date: 2026-05-10
-- question: So với cùng tháng năm trước, doanh thu tháng 3 năm 2026 thay đổi mấy phần trăm?
-- TYPE: percent
-- result: 6.51
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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

-- id: q_6066d5e1f466 | index: 36 | as_of_date: 2026-05-10
-- question: 12-2025 có mấy khách mua từ 6 đơn trở lên nhỉ?
-- TYPE: number
-- result: 92
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id)
WHERE n>=6;

-- id: q_60f97553a06e | index: 37 | as_of_date: 2025-05-02
-- question: coi jùm mik, từ đầu năm nay tới hết hôm nay dthu kủa shop đc bnhiu rooif đó??
-- TYPE: number
-- result: 1117431900
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-05-02' AND is_valid=1 AND 1=1;

-- id: q_62cb89435b45 | index: 38 | as_of_date: 2026-05-10
-- question: T6/2025 thuoc ke don ban duoc bao nhieu tien?
-- TYPE: number
-- result: 7260700
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND COALESCE(prescription,0)=1;

-- id: q_632bc2910cb3 | index: 39 | as_of_date: 2026-05-10
-- question: Dthu các thuốc có hoạt chất Povidon iod tháng 7/25 bnhiu?
-- TYPE: number
-- result: 7255000
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND ingredient IN ('Povidon iod');

-- id: q_69cc1e2a87ca | index: 40 | as_of_date: 2026-05-10
-- question: Tháng 3/2025 có mấy ngày doanh thu đạt 10.000.000 đồng trở lên?
-- TYPE: number
-- result: 10
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT day
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND 1=1
GROUP BY day
HAVING SUM(amount)>=10000000);

-- id: q_6cd986ac9717 | index: 41 | as_of_date: 2026-05-10
-- question: Số đơn huỷ th2/2025?
-- TYPE: number
-- result: 20
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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

-- id: q_766d53528ee4 | index: 42 | as_of_date: 2026-05-10
-- question: Tháng 2/25 qua tháng 3/25 rồi tháng 4/25, dthu có tăng liên tục ko ta?
-- TYPE: boolean
-- result: false
SELECT CAST(result AS BOOLEAN)
FROM (WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
m AS (SELECT '2025-02' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-03' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-04' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND is_valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev
FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END
FROM x) q(result);

-- id: q_7672cf2a7ca9 | index: 43 | as_of_date: 2026-04-03
-- question: Năm ni, tính từ đầu năm đến hết hôm nay, doanh thu của tiệm được bao nhiêu?
-- TYPE: number
-- result: 877769700
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-04-03' AND is_valid=1 AND 1=1;

-- id: q_7d043dbd4908 | index: 44 | as_of_date: 2026-05-10
-- question: Dthu 3 tháng 7/2025, 8/2025, 9/2025 lần lượt từng tháng là bnhiu?
-- TYPE: list
-- result: [288932500, 294011600, 267298900]
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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

-- id: q_7f61dbb4d934 | index: 45 | as_of_date: 2026-05-10
-- question: 8-2025 có bnhiu đơn doanh thu từ 40.000 đồng trở lên?
-- TYPE: number
-- result: 1210
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
HAVING SUM(amount)>=40000);

-- id: q_7f8c9bee1754 | index: 46 | as_of_date: 2026-05-10
-- question: Thang 6/25 tiem ban duoc bao nhieu tien?
-- TYPE: number
-- result: 272091800
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1;

-- id: q_81ad9f46a16d | index: 47 | as_of_date: 2025-12-31
-- question: Top 5 khách hàng mua nhiều tiền nhất tuần rồi là ai?
-- TYPE: list
-- result: ["Kiều Hà Minh", "Quách Hồng Thanh", "Đặng Hoa Trang", "Diệp Đức Lan", "Đoàn Quang Dương"]
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
WHERE day BETWEEN '2025-12-22' AND '2025-12-28' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY SUM(amount) DESC,customer
LIMIT 5;

-- id: q_827cb0083082 | index: 48 | as_of_date: 2026-05-10
-- question: Đếm giùm mấy ngày trong th1/2026 dthu cả ngày từ 9.300.000 đồng trở lên nha
-- TYPE: number
-- result: 14
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
HAVING SUM(amount)>=9300000);

-- id: q_83107c3303b5 | index: 49 | as_of_date: 2025-05-04
-- question: Tuần trước bán được bao nhiêu tền ha?
-- TYPE: number
-- result: 57891900
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-21' AND '2025-04-27' AND is_valid=1 AND 1=1;

-- id: q_89d88aa1eae8 | index: 50 | as_of_date: 2026-05-10
-- question: th9/2025 khach nao mua nhìu đơn nhứt á
-- TYPE: string
-- result: "Tạ Nhung Loan"
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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

-- id: q_8c680cbcf6b0 | index: 51 | as_of_date: 2026-05-10
-- question: Trong 3 tháng 4/2025, 5/2025, 6/2025 tháng nào bán được nhiều tiền nhất ha?
-- TYPE: date
-- result: "2025-05"
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT month
FROM (SELECT '2025-04' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-05' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-06' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1) v)
ORDER BY v DESC,month
LIMIT 1;

-- id: q_8caa49a3fc7d | index: 52 | as_of_date: 2026-05-10
-- question: Tháng này các thuốc có hoạt chất Vitamin C bán được bnhiu tiền?
-- TYPE: number
-- result: 702100
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-10' AND is_valid=1 AND ingredient IN ('Vitamin C');

-- id: q_8eacb946fa1a | index: 53 | as_of_date: 2026-04-07
-- question: Tien ban hang 7 ngay gan nhat duoc bao nhieu?
-- TYPE: number
-- result: 76743200
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-07' AND is_valid=1 AND 1=1;

-- id: q_8ef1f824e97e | index: 54 | as_of_date: 2026-05-10
-- question: Trong tháng 1 năm 2026, bao nhiêu đơn có ít nhất một mặt hàng nhóm dùng ngoài?
-- TYPE: number
-- result: 414
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND category IN ('dùng ngoài');

-- id: q_8fafcdce942f | index: 55 | as_of_date: 2025-09-23
-- question: Từ đầu năm tới hnay tiệm bán được bnhiu tiền rồi?
-- TYPE: number
-- result: 2454954900
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-09-23' AND is_valid=1 AND 1=1;

-- id: q_9498d6b37278 | index: 56 | as_of_date: 2026-05-10
-- question: thang nay thuoc ke don chiem bn % dthu kua shop mik
-- TYPE: percent
-- result: 2.65
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-10' AND is_valid=1 AND COALESCE(prescription,0)=1)/NULLIF((SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-10' AND is_valid=1 AND 1=1),0),2);

-- id: q_9692709e7d81 | index: 57 | as_of_date: 2026-05-10
-- question: Tiền bán thuốc kê đơn th11/2025 là bnhiu?
-- TYPE: number
-- result: 7504200
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND COALESCE(prescription,0)=1;

-- id: q_978b7f61250e | index: 58 | as_of_date: 2026-05-10
-- question: T11/2025 nhóm thực phẩm chức năng chiếm mấy % dthu?
-- TYPE: percent
-- result: 24.91
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND category IN ('thực phẩm chức năng'))/NULLIF((SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1),0),2);

-- id: q_9a905959d8ff | index: 59 | as_of_date: 2025-06-28
-- question: tu dau nam den het hom nay cua hang co tong cong bao nhieu don hang
-- TYPE: number
-- result: 14263
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-06-28' AND is_valid=1 AND 1=1;

-- id: q_a010ef0a217f | index: 60 | as_of_date: 2026-05-10
-- question: Tháng 3/2026 có bao nhiêu bữa doanh thu của tiệm đạt từ 11 củ trở lên?
-- TYPE: number
-- result: 9
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT day
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1
GROUP BY day
HAVING SUM(amount)>=11000000);

-- id: q_a0b76dd10f70 | index: 61 | as_of_date: 2025-03-04
-- question: Tuần rồi mỗi đơn trung bình mang về bnhiu dthu z?
-- TYPE: number
-- result: 99192
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-02-24' AND '2025-03-02' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_a1195f9fe04c | index: 62 | as_of_date: 2026-05-10
-- question: Tháng 7/2025 thuốc kê đơn chiếm bao nhiêu phần trăm doanh thu của nhà thuốc?
-- TYPE: percent
-- result: 2.43
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND COALESCE(prescription,0)=1)/NULLIF((SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1),0),2);

-- id: q_a1deeb0f213d | index: 63 | as_of_date: 2026-05-10
-- question: Dem so don th12/2025 co tien hang dat 130.000 dong tro len
-- TYPE: number
-- result: 631
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT oid
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1
GROUP BY oid
HAVING SUM(amount)>=130000);

-- id: q_a418a876f69f | index: 64 | as_of_date: 2026-05-10
-- question: T9/2025 ngàynào dthu cao nhất?
-- TYPE: date
-- result: "2025-09-02"
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day
LIMIT 1;

-- id: q_b3c75e9f2c97 | index: 65 | as_of_date: 2025-03-01
-- question: Tuần trước tổng bnhiu đh z?
-- TYPE: number
-- result: 520
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-02-17' AND '2025-02-23' AND is_valid=1 AND 1=1;

-- id: q_b9c6ed02f53d | index: 66 | as_of_date: 2026-05-10
-- question: Tháng 1/2026 tiền bán hàng không cần đơn bác sĩ được mấy đồng?
-- TYPE: number
-- result: 291328400
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND COALESCE(prescription,0)=0;

-- id: q_be70a1626009 | index: 67 | as_of_date: 2026-05-10
-- question: Cho xin doanh thu lần lượt từng T2/2026, T3/2026, T4/2026 nha
-- TYPE: list
-- result: [241785400, 298124200, 277089300]
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT v
FROM (SELECT '2026-02' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-03' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-04' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1) v)
ORDER BY month;

-- id: q_bff16856342f | index: 68 | as_of_date: 2026-05-08
-- question: Tuần này tính tới hôm nay doanh thu cửa hàng là bao nhiêu?
-- TYPE: number
-- result: 48274000
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-04' AND '2026-05-08' AND is_valid=1 AND 1=1;

-- id: q_c011cf38470d | index: 69 | as_of_date: 2026-05-10
-- question: Tháng 11 năm 2025 mỗi đơn bình quân được bao nhiêu doanh thu ha?
-- TYPE: number
-- result: 117613
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_c0d31d97c743 | index: 70 | as_of_date: 2026-05-10
-- question: Trong dthu T11/2025, nhóm ho cảm cúm được bao nhiêu phần trăm?
-- TYPE: percent
-- result: 8.99
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND category IN ('ho cảm cúm'))/NULLIF((SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1),0),2);

-- id: q_c65b4afeafd1 | index: 71 | as_of_date: 2026-05-10
-- question: e ơi dthu shop mik th5/2025 so vs thang lien trc do tang hay giam mí % z nghen
-- TYPE: percent
-- result: 16.18
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_c8c553b90c18 | index: 72 | as_of_date: 2026-05-10
-- question: T3/2026 có mấy đơn tiền hàng từ 42.000 đồng trở lên z?
-- TYPE: number
-- result: 1246
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT oid
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1
GROUP BY oid
HAVING SUM(amount)>=42000);

-- id: q_ca85266e5cfa | index: 73 | as_of_date: 2026-05-10
-- question: Minh muon tang qua khach quen, dem giup so khach mua tu 6 don tro len trong th3/2026.
-- TYPE: number
-- result: 100
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id)
WHERE n>=6;

-- id: q_cc69cb411f24 | index: 74 | as_of_date: 2026-05-10
-- question: có bao nhiêu đơn huỷ trong th10/2025
-- TYPE: number
-- result: 27
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND 1=1;

-- id: q_cd3203f2d813 | index: 75 | as_of_date: 2026-05-10
-- question: Tháng 9 năm 2025 Nurofen for Children hỗn dịch chai 60ml bán được mấy chai vậy?
-- TYPE: number
-- result: 120
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND product IN ('Nurofen for Children hỗn dịch chai 60ml');

-- id: q_d5157cc4acfe | index: 76 | as_of_date: 2026-05-10
-- question: Tháng 10/25 nhóm mắt mũi họng thu được bnhiu tiền?
-- TYPE: number
-- result: 19008100
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND category IN ('mắt mũi họng');

-- id: q_d62189fd9ee2 | index: 77 | as_of_date: 2026-05-10
-- question: Doanh thu 3 thang tu th3/2025 den th5/2025, thang nao cao nhat?
-- TYPE: date
-- result: "2025-05"
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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

-- id: q_da623a004480 | index: 78 | as_of_date: 2026-05-10
-- question: Tháng 3/2025 bán Prednisolon 5mg Boston chai 500 viên được bao nhiêu tiền?
-- TYPE: number
-- result: 55000
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND product IN ('Prednisolon 5mg Boston chai 500 viên');

-- id: q_e39bf5fd32c6 | index: 79 | as_of_date: 2025-08-28
-- question: Tuần ni khách mô mua nhiều tiền nhất?
-- TYPE: string
-- result: "Phùng Thắng Bảo"
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
WHERE day BETWEEN '2025-08-25' AND '2025-08-28' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY SUM(amount) DESC,customer
LIMIT 1;

-- id: q_e6ffb654ce0b | index: 80 | as_of_date: 2026-05-10
-- question: Tháng này đơn huỷ chiếm nhiêu % toàn bộ đơn z?
-- TYPE: percent
-- result: 0.8
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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
WHERE day BETWEEN '2026-05-01' AND '2026-05-10' AND 1=1;

-- id: q_f0bb331484b7 | index: 81 | as_of_date: 2026-03-18
-- question: 7 ngày gần nhất được bnhiu đơn gồi?
-- TYPE: number
-- result: 575
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2026-03-12' AND '2026-03-18' AND is_valid=1 AND 1=1;

-- id: q_f18a6235b749 | index: 82 | as_of_date: 2026-05-10
-- question: Th 4/25 ai mua nhieu don nhat?
-- TYPE: string
-- result: "Phùng Ngọc Thu"
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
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

-- id: q_f4a5eee7f524 | index: 83 | as_of_date: 2026-05-10
-- question: Từ th 1/25 tới th 3/25, dthu tháng sau đều cao hơn tháng trước hả?
-- TYPE: boolean
-- result: false
SELECT CAST(result AS BOOLEAN)
FROM (WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
m AS (SELECT '2025-01' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-01-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-02' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-03' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev
FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END
FROM x) q(result);

-- id: q_f8715dcf6ad0 | index: 84 | as_of_date: 2025-10-10
-- question: Tu 1/1 nam nay toi het hom nay ban ra duoc may don roi?
-- TYPE: number
-- result: 22448
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-01-01' AND '2025-10-10' AND is_valid=1 AND 1=1;

-- id: q_fc4f06f3006b | index: 85 | as_of_date: 2026-05-10
-- question: Dthu T6/2025 so tháng liền trước tăng hay giảm mấy %?
-- TYPE: percent
-- result: -6.43
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_fda16d2c768c | index: 86 | as_of_date: 2026-05-10
-- question: Doanh thu thuốc hoạt chất Paracetamol + Phenylephrin + Clorpheniramin tháng này là bao nhiêu?
-- TYPE: number
-- result: 1461800
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Tên sản phẩm" AS "product", r."Loại sản phẩm" AS "category", r."Đơn vị" AS "unit"
FROM "danhsachsanpham" r
WHERE TRUE
),
"_conversion0" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "p", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "u", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "base", CAST(r."Tỉ lệ quy đổi" AS DOUBLE) AS "factor", COALESCE(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tỉ lệ quy đổi (đơn vị ghi kèm)" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị cơ bản" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')) AS "next_unit"
FROM "danhsachquydoi" r
WHERE TRUE
),
"_conversions" AS (
WITH RECURSIVE walk AS (SELECT p,u,next_unit,base,factor,1 depth
FROM _conversion0
UNION ALL SELECT w.p,w.u,b.next_unit,w.base,w.factor*b.factor,w.depth+1
FROM walk w
JOIN _conversion0 b ON w.p=b.p AND w.next_unit=b.u
WHERE w.next_unit<>w.base AND w.depth<10) SELECT p,u,factor
FROM walk
WHERE next_unit=base
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", m."Hoạt chất" AS "ingredient", CAST(CAST(m."Thuốc kê đơn" AS BOOLEAN) AS INTEGER) AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE c.factor END AS "qty", r."Tổng tiền" AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."Mã đơn hàng" IN (SELECT "Mã đơn hàng"
FROM "donhang_lo"
WHERE "Số lượng trả">0) AS INTEGER)) AS "returned"
FROM "banhang_all" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN _conversions c ON c.p=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AND c.u=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "danhsachthuoc" m ON p.pid=m."Mã SKU"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-10' AND is_valid=1 AND ingredient IN ('Paracetamol + Phenylephrin + Clorpheniramin');
