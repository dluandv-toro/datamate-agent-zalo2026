-- dev_002: DuckDB SQL over the tables exposed to the pipeline LLM.
-- Load with src.ingest.load_business(public_test, business_id, canon=False).
-- Every question is one standalone read-only SELECT/WITH.
-- CTEs normalize the original columns inside each query; no reference tables are required.
-- Schema sources: danhsachquydoi, calendar, banhang_all

-- id: q_008fdebb6ec9 | index: 0 | as_of_date: 2026-05-24
-- question: Tháng 11 năm 2025, nhóm trà có mặt hàng nào bán được nhiều ly nhất?
-- TYPE: unanswerable
-- unanswerable: Không có danh mục hoặc cột nhóm hàng; không tự suy nhóm từ tên.

-- id: q_00bf8df3ea0b | index: 1 | as_of_date: 2025-03-04
-- question: Rieng ngay hom nay doanh thu quan la bao nhieu?
-- TYPE: number
-- result: 4533000
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-03-04' AND '2025-03-04' AND is_valid=1 AND 1=1;

-- id: q_03bbdfa6e0d5 | index: 2 | as_of_date: 2025-09-09
-- question: Hom ni quan duoc may don roi?
-- TYPE: number
-- result: 68
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-09-09' AND '2025-09-09' AND is_valid=1 AND 1=1;

-- id: q_040d437fdf09 | index: 3 | as_of_date: 2026-05-24
-- question: trung binh moi don shop mik th1/2025 gia tri dc bnhiu z nhi
-- TYPE: number
-- result: 70324
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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

-- id: q_04e55a8f8c0c | index: 4 | as_of_date: 2026-05-24
-- question: 6-2025 trung binh 1 don dem ve bao nhieu doanh thu?
-- TYPE: number
-- result: 69630
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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

-- id: q_0ac818a0f5f2 | index: 5 | as_of_date: 2026-05-24
-- question: T2/2026 don huy chiem bao nhieu phan tram?
-- TYPE: percent
-- result: 2.15
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND 1=1;

-- id: q_0c62d2078959 | index: 6 | as_of_date: 2026-05-24
-- question: Thang 6 nam 2025 quan co may don bi huy?
-- TYPE: number
-- result: 76
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND 1=1;

-- id: q_0ef28ee17f12 | index: 7 | as_of_date: 2026-05-24
-- question: Số ly Nước ép cam (M) bán được trong tháng 3/2025 là bao nhiêu?
-- TYPE: number
-- result: 151
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND product IN ('Nước ép cam (M)');

-- id: q_1f1a1f45b377 | index: 8 | as_of_date: 2026-02-22
-- question: Hôm qua quán bán được nhiêu tiền rứa?
-- TYPE: number
-- result: 6601500
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-21' AND '2026-02-21' AND is_valid=1 AND 1=1;

-- id: q_2ac539902fe6 | index: 9 | as_of_date: 2026-05-24
-- question: Thang 2/26 so voi cung thang nam truoc, doanh thu thay doi bao nhieu %?
-- TYPE: percent
-- result: -19.98
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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

-- id: q_2ed4740ec705 | index: 10 | as_of_date: 2026-05-24
-- question: Dthu th 3/26 tang truong bnhiu % so th 3/25?
-- TYPE: percent
-- result: -8.88
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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

-- id: q_363b113bf3bd | index: 11 | as_of_date: 2026-05-24
-- question: T11/2025 trung binh 1 don gia tri bao nhieu?
-- TYPE: number
-- result: 72304
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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

-- id: q_459109bda652 | index: 12 | as_of_date: 2026-05-24
-- question: Tháng 10/2025 nhóm cà phê chiếm bao nhiêu % doanh thu?
-- TYPE: unanswerable
-- unanswerable: Không có danh mục hoặc cột nhóm hàng; không tự suy nhóm từ tên.

-- id: q_45cb42f4dc7b | index: 13 | as_of_date: 2026-05-24
-- question: Doanh thu th8/2025 so voi thang lien truoc thay doi may %?
-- TYPE: percent
-- result: 4.48
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_4847f9b75280 | index: 14 | as_of_date: 2026-05-24
-- question: Tháng 11/25 ngày mô quán bná nhiều tiền nhất?
-- TYPE: date
-- result: "2025-11-02"
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day
LIMIT 1;

-- id: q_4ef479fd4803 | index: 15 | as_of_date: 2026-05-24
-- question: So voi thang lien truoc, th10/2025 doanh thu len xuong bao nhieu %?
-- TYPE: percent
-- result: 4.67
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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

-- id: q_54bbf080f0cd | index: 16 | as_of_date: 2026-05-24
-- question: Liệt kê 3 mặt hàng bán chạy nhất tháng 6/2025.
-- TYPE: list
-- result: ["Cà phê sữa (M)", "Trà đào cam sả (M)", "Cà phê đen (M)"]
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 3;

-- id: q_585664a97754 | index: 17 | as_of_date: 2025-11-02
-- question: Hôm qua có mấy đơn rứa?
-- TYPE: number
-- result: 135
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-01' AND is_valid=1 AND 1=1;

-- id: q_5896bf2cce00 | index: 18 | as_of_date: 2026-05-24
-- question: Tỉ lệ đh huỷ T4/2025 bnhiu % z?
-- TYPE: percent
-- result: 1.87
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND 1=1;

-- id: q_61cfc26159fa | index: 19 | as_of_date: 2025-05-03
-- question: Doanh thu bữa qua của quán tổng cộng được bao nhiêu?
-- TYPE: number
-- result: 8999000
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-02' AND '2025-05-02' AND is_valid=1 AND 1=1;

-- id: q_663c209f7209 | index: 20 | as_of_date: 2026-05-20
-- question: Hom qua chot duoc may don?
-- TYPE: number
-- result: 73
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2026-05-19' AND '2026-05-19' AND is_valid=1 AND 1=1;

-- id: q_735ea0888aab | index: 21 | as_of_date: 2026-05-24
-- question: Tháng 3/2025, trong các khách hàng, ai trung thành nhất?
-- TYPE: string
-- result: "Giang Phương Hùng"
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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
ORDER BY COUNT(DISTINCT day) DESC,customer
LIMIT 1;

-- id: q_7616f1a1f0ee | index: 22 | as_of_date: 2026-05-24
-- question: Doanh thu T1/2026 quán được bao nhiêu hỉ?
-- TYPE: number
-- result: 222284500
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1;

-- id: q_9b5377726889 | index: 23 | as_of_date: 2026-05-24
-- question: Quý 2/2025 quán có mấy đơn rứa?
-- TYPE: number
-- result: 9935
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-06-30' AND is_valid=1 AND 1=1;

-- id: q_a77ff9dcc3e7 | index: 24 | as_of_date: 2026-05-24
-- question: be oi th10/2025 top 3 mon ban nhiu nhut la j z ha
-- TYPE: list
-- result: ["Cà phê sữa (M)", "Cà phê đen (M)", "Bạc xỉu (M)"]
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 3;

-- id: q_a79c3c340077 | index: 25 | as_of_date: 2026-05-24
-- question: So voi T4/2025 thi T4/2026 doanh thu tang truong bao nhieu %?
-- TYPE: percent
-- result: -9.67
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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

-- id: q_ae10c252dc7a | index: 26 | as_of_date: 2026-05-24
-- question: Tháng 9/2025 nhóm trà sữa bán được bao nhiêu ly?
-- TYPE: unanswerable
-- unanswerable: Không có danh mục hoặc cột nhóm hàng; không tự suy nhóm từ tên.

-- id: q_b2bbe9c1e9fc | index: 27 | as_of_date: 2026-05-24
-- question: Tháng 2/2025 bán ra bao nhiêu ly Cà phê sữa (M)?
-- TYPE: number
-- result: 272
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND is_valid=1 AND product IN ('Cà phê sữa (M)');

-- id: q_c120861e5dd1 | index: 28 | as_of_date: 2025-07-09
-- question: Tổng doanh thu hôm qua quán được bao nhiêu?
-- TYPE: number
-- result: 5851000
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-08' AND '2025-07-08' AND is_valid=1 AND 1=1;

-- id: q_c2ba3823e50f | index: 29 | as_of_date: 2026-05-24
-- question: Ti le huy don T2/2025 bao nhieu %?
-- TYPE: percent
-- result: 1.98
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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

-- id: q_c64c6d29f583 | index: 30 | as_of_date: 2026-05-24
-- question: Tháng này quán bán ra tổng cộng mấy ly size M, cộng tất cả các món?
-- TYPE: number
-- result: 2583
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-24' AND is_valid=1 AND LOWER(product) LIKE '%(m)';

-- id: q_cfcb5f8a241f | index: 31 | as_of_date: 2026-05-24
-- question: Thang ni quan ban duoc may ly size L, tinh tat ca do uong?
-- TYPE: number
-- result: 1350
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-24' AND is_valid=1 AND LOWER(product) LIKE '%(l)';

-- id: q_d857fdab9c0a | index: 32 | as_of_date: 2026-05-24
-- question: ủa th4/2026 dthu shop mik tăng hay giảm mí % so vs thang trc zị hen 😅
-- TYPE: percent
-- result: -5.94
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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

-- id: q_dbb084b9361d | index: 33 | as_of_date: 2026-05-24
-- question: 5/25 quan thu ve bao nhieu doanh thu?
-- TYPE: number
-- result: 245571500
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1;

-- id: q_dec759a2f085 | index: 34 | as_of_date: 2026-05-24
-- question: Tháng 4/2026 bán ra bao nhiêu ly Latte (M)?
-- TYPE: number
-- result: 121
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND product IN ('Latte (M)');

-- id: q_e6c703f05070 | index: 35 | as_of_date: 2026-05-24
-- question: th4/2025 kó bnhiu đơn bị huỷ zậy?
-- TYPE: number
-- result: 63
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND 1=1;

-- id: q_e76cb855b50c | index: 36 | as_of_date: 2026-05-24
-- question: 2/25 bi huy bao nhieu don?
-- TYPE: number
-- result: 57
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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

-- id: q_ede70b7f6c13 | index: 37 | as_of_date: 2026-05-24
-- question: Th9/2025 3 khach nao chi nhieu tien nhat?
-- TYPE: list
-- result: ["Châu Quang Khánh", "Đặng Trung Huy", "Vũ Bích Phong"]
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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
ORDER BY SUM(amount) DESC,customer
LIMIT 3;

-- id: q_f118a00dc479 | index: 38 | as_of_date: 2026-05-24
-- question: Thang 7 nam 2025 ngay nao ban dat nhat, tinh theo doanh thu?
-- TYPE: date
-- result: "2025-07-27"
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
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
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day
LIMIT 1;

-- id: q_f4e0630ebcb1 | index: 39 | as_of_date: 2025-07-26
-- question: Bữa nay quán bán được bao nhiêu tiền rồi?
-- TYPE: number
-- result: 9485500
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-26' AND '2025-07-26' AND is_valid=1 AND 1=1;

-- id: q_fe5788dae82e | index: 40 | as_of_date: 2026-05-24
-- question: Th 12/25 doanh thu cua quan duoc bao nhieu vay?
-- TYPE: number
-- result: 224943500
WITH "_base" AS (
SELECT *,split_part("Tên sản phẩm", ' + ', 1) base_product
FROM "banhang_all"
),
"products" AS (
SELECT trim(regexp_replace(replace(strip_accents(lower(CAST(base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') k,mode(base_product) product,mode(base_product) pid,CASE WHEN regexp_matches(lower(mode(base_product)), '\((m|l|single|double)\)$') THEN 'ly' ELSE 'cái' END unit,NULL::VARCHAR category
FROM _base
GROUP BY 1
),
"_extras" AS (
SELECT r.*,part
FROM _base r,unnest(string_split("Tên sản phẩm",' + ')) WITH ORDINALITY x(part,n)
WHERE n>1
),
"_toppings" AS (
SELECT *,CASE WHEN regexp_matches(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr[0-9]+$') THEN TRY_CAST(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), 'tr', 1) AS DOUBLE)*1000000+TRY_CAST(rpad(split_part(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr',2),3,'0') AS DOUBLE)*1000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'tr') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000000 WHEN ends_with(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''),'k') THEN TRY_CAST(replace(regexp_extract(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '^([+-]?[0-9]+[.,]?[0-9]*)', 1), ',', '.') AS DOUBLE)*1000 ELSE TRY_CAST(regexp_replace(replace(replace(replace(lower(trim(regexp_extract(part,'\(([^()]+)\)',1))), 'nghìn', 'k'), 'đ', ''), ' ', ''), '[.,]', '', 'g') AS DOUBLE) END topping_amount
FROM _extras
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng sản phẩm"*COALESCE(c."Tỉ lệ quy đổi",1) AS "qty", r."Tổng tiền"-COALESCE((SELECT SUM(topping_amount)
FROM _toppings x
WHERE x."Mã đơn hàng"=r."Mã đơn hàng" AND x."Tên sản phẩm"=r."Tên sản phẩm"),0) AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", p.unit AS "unit"
FROM _base r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r.base_product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
LEFT JOIN "danhsachquydoi" c ON trim(regexp_replace(replace(strip_accents(lower(CAST(c."Tên sản phẩm" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k AND trim(regexp_replace(replace(strip_accents(lower(CAST(c."Đơn vị quy đổi" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(r."Đơn vị tính" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
UNION ALL SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", NULL AS "category", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã đơn hàng" AS VARCHAR) AS "oid", CAST(r."Ngày đặt hàng" AS DATE) AS "day", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "product", 'Topping '||regexp_replace(regexp_replace(part,'^[0-9]+\s+',''),'\s*\([^()]+\)$','') AS "pid", COALESCE(TRY_CAST(regexp_extract(part,'^([0-9]+)\s+',1) AS DOUBLE),1) AS "qty", topping_amount AS "amount", r."Tên khách hàng" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Tên khách hàng" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái đơn hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", 'phần' AS "unit"
FROM _toppings r
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1;
