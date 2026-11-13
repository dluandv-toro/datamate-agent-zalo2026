-- dev_014: DuckDB SQL over the tables exposed to the pipeline LLM.
-- Load with src.ingest.load_business(public_test, business_id, canon=False).
-- Every question is one standalone read-only SELECT/WITH.
-- CTEs normalize the original columns inside each query; no reference tables are required.
-- Schema sources: sobanhang_ghi_tat, sono_so_no, sono_tra_gop, sono_bao_hanh, thumaycu, calendar, sobanhang_all

-- id: q_0594583b3d46 | index: 0 | as_of_date: 2025-10-18
-- question: Đến hết hôm nay, các hợp đồng trả góp còn lại bao nhiêu tiền chưa góp, tính cả kỳ chưa tới hạn?
-- TYPE: number
-- result: 400700000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
"contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"installment_payments" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày góp" AS DATE) AS "day", r."Đã góp" AS "amount"
FROM "sono_tra_gop" r
WHERE r."Đã góp" IS NOT NULL
),
balances AS (SELECT c.*,GREATEST((c.total-c.upfront)-COALESCE((SELECT SUM(p.amount)
FROM installment_payments p
WHERE p.oid=c.oid AND p.day<='2025-10-18'),0),0) AS remaining
FROM contracts c
JOIN orders o USING(oid)
WHERE c.day<='2025-10-18' AND o.cancel=0) SELECT COALESCE(SUM(remaining),0)
FROM balances;

-- id: q_0b854610073b | index: 1 | as_of_date: 2026-09-30
-- question: 9/2025 cộng các khoản tiền thu máy cũ trừ vào đơn, hết nhiêu tiền z?
-- TYPE: number
-- result: 36300000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND 1=1;

-- id: q_0d23cc65cc7a | index: 2 | as_of_date: 2025-11-08
-- question: So với cùng kỳ tháng trước, doanh thu từ đầu tháng này đến hết hôm nay tăng hay giảm bao nhiêu %?
-- TYPE: percent
-- result: -12.82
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-08' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-08' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_1019063a351e | index: 3 | as_of_date: 2026-09-30
-- question: Tổng tiền thu máy cũ của khách 02/2026?
-- TYPE: number
-- result: 54100000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1;

-- id: q_101a2b744e56 | index: 4 | as_of_date: 2026-09-19
-- question: Hết hnay, khách Tạ Dũng Long góp tới hạn mấy kỳ rồi, tính luôn kỳ hạn hôm nay nha?
-- TYPE: number
-- result: 4
WITH "contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"schedule" AS (
SELECT oid,CAST(date_trunc('month',day)+n*INTERVAL '1 month'+(due_day-1)*INTERVAL '1 day' AS DATE) due,installment amount,n period
FROM contracts,LATERAL range(1,CAST(periods AS BIGINT)+1) x(n)
)
SELECT COUNT(*)
FROM schedule
JOIN contracts USING(oid)
WHERE due<='2026-09-19' AND customer_id='ta_dung_long';

-- id: q_16852a1ac5f7 | index: 5 | as_of_date: 2026-03-13
-- question: Den ngay 13/03/2026 co may khach tra gop con no ky gop qua han?
-- TYPE: number
-- result: 16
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
"contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"installment_payments" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày góp" AS DATE) AS "day", r."Đã góp" AS "amount"
FROM "sono_tra_gop" r
WHERE r."Đã góp" IS NOT NULL
),
"schedule" AS (
SELECT oid,CAST(date_trunc('month',day)+n*INTERVAL '1 month'+(due_day-1)*INTERVAL '1 day' AS DATE) due,installment amount,n period
FROM contracts,LATERAL range(1,CAST(periods AS BIGINT)+1) x(n)
),
balances AS (SELECT c.*,GREATEST((COALESCE((SELECT SUM(s.amount)
FROM schedule s
WHERE s.oid=c.oid AND s.due<'2026-03-13'),0))-COALESCE((SELECT SUM(p.amount)
FROM installment_payments p
WHERE p.oid=c.oid AND p.day<='2026-03-13'),0),0) AS remaining
FROM contracts c
JOIN orders o USING(oid)
WHERE c.day<='2026-03-13' AND o.cancel=0) SELECT COUNT(DISTINCT customer_id)
FROM balances
WHERE remaining>0;

-- id: q_220b5f8bc174 | index: 6 | as_of_date: 2026-09-30
-- question: ad oi th3/2026 tien ban shop mik cao hay thap hon thang trc do bnhiu %
-- TYPE: percent
-- result: -3.37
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_25af2ef67065 | index: 7 | as_of_date: 2026-09-30
-- question: Quý 3/2026 lượt bảo hành so với số máy bán đc chiếm bnhiu %?
-- TYPE: percent
-- result: 13.08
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"warranty" AS (
SELECT CAST(r."Ngày nhận" AS DATE) AS "day", CAST(r."IMEI" AS VARCHAR) AS "imei", r."Máy" AS "model"
FROM "sono_bao_hanh" r
WHERE TRUE
),
a(v) AS (SELECT COUNT(*)
FROM warranty
WHERE day BETWEEN '2026-07-01' AND '2026-09-30'), b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-09-30' AND is_valid=1 AND category IN ('máy mới','máy cũ')) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_2710e38fa0d6 | index: 8 | as_of_date: 2026-09-30
-- question: Tháng 2/2026 mặt hàng Cốc sạc nhanh 25W Samsung thu về bao nhiêu tiền?
-- TYPE: number
-- result: 10440000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND product='Củ sạc nhanh 25W Samsung';

-- id: q_2f8852d2a6bc | index: 9 | as_of_date: 2026-03-23
-- question: Từ 1/1 đến hết hnay dthu năm nay đc bnhiu?
-- TYPE: number
-- result: 4959714000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-03-23' AND is_valid=1 AND 1=1;

-- id: q_31dad3219917 | index: 10 | as_of_date: 2026-02-20
-- question: Năm nay tính tới hôm nay bán được tổng cộng bao nhiêu tiền?
-- TYPE: number
-- result: 3116557000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-02-20' AND is_valid=1 AND 1=1;

-- id: q_32b653051a42 | index: 11 | as_of_date: 2026-09-30
-- question: Máy cũ 8/25 bán đc mấy chiếc vậy?
-- TYPE: number
-- result: 59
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND category='máy cũ';

-- id: q_338d0179f66d | index: 12 | as_of_date: 2026-02-08
-- question: nè, hết ngày 8/2/2026 shop mik kó mí ngừi trả góp kòn kỳ quá hạn chưa đóng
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
"contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"installment_payments" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày góp" AS DATE) AS "day", r."Đã góp" AS "amount"
FROM "sono_tra_gop" r
WHERE r."Đã góp" IS NOT NULL
),
"schedule" AS (
SELECT oid,CAST(date_trunc('month',day)+n*INTERVAL '1 month'+(due_day-1)*INTERVAL '1 day' AS DATE) due,installment amount,n period
FROM contracts,LATERAL range(1,CAST(periods AS BIGINT)+1) x(n)
),
balances AS (SELECT c.*,GREATEST((COALESCE((SELECT SUM(s.amount)
FROM schedule s
WHERE s.oid=c.oid AND s.due<'2026-02-08'),0))-COALESCE((SELECT SUM(p.amount)
FROM installment_payments p
WHERE p.oid=c.oid AND p.day<='2026-02-08'),0),0) AS remaining
FROM contracts c
JOIN orders o USING(oid)
WHERE c.day<='2026-02-08' AND o.cancel=0) SELECT COUNT(DISTINCT customer_id)
FROM balances
WHERE remaining>0;

-- id: q_3751b6361499 | index: 13 | as_of_date: 2026-09-30
-- question: Trong tháng 5/2026, bao nhiêu đơn có tiền hàng đạt 340.000 đồng trở lên?
-- TYPE: number
-- result: 224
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND amount>=340000;

-- id: q_3a9665052018 | index: 14 | as_of_date: 2026-09-30
-- question: Đơn có thu lại máy cũ 4-2026 chiếm mấy % tổng đơn?
-- TYPE: percent
-- result: 4.6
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
a(v) AS (SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND trade_in>0), b(v) AS (SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_3ac94b30991c | index: 15 | as_of_date: 2026-09-30
-- question: Th4/2026 máy mới chiếm mấy % tiền bán máy?
-- TYPE: percent
-- result: 77.26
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND category='máy mới'), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND category IN ('máy mới','máy cũ')) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_3fb7bbc8ec8a | index: 16 | as_of_date: 2026-09-30
-- question: Th8/2025 bán được bao nhiêu máy không tính phụ kiện?
-- TYPE: number
-- result: 167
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND category IN ('máy mới','máy cũ');

-- id: q_408c2137f088 | index: 17 | as_of_date: 2026-09-30
-- question: 02/2026 mặt hàng nào lời nhiều nhất z?
-- TYPE: unanswerable
-- unanswerable: Dữ liệu phát hành không ghi thông tin hoặc tiêu chí khách quan cần để trả lời câu hỏi này.

-- id: q_4162fa76a222 | index: 18 | as_of_date: 2026-09-30
-- question: iPhone 13 th này bán đc mấy chiếc rồi?
-- TYPE: number
-- result: 9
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-09-01' AND '2026-09-30' AND is_valid=1 AND model='iPhone 13';

-- id: q_435a38fb843b | index: 19 | as_of_date: 2026-03-13
-- question: Đến hết hôm nay, khách Ông Hiếu Anh còn thiếu bao nhiêu tiền góp, tính cả kỳ chưa tới hạn?
-- TYPE: number
-- result: 900000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
"contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"installment_payments" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày góp" AS DATE) AS "day", r."Đã góp" AS "amount"
FROM "sono_tra_gop" r
WHERE r."Đã góp" IS NOT NULL
),
balances AS (SELECT c.*,GREATEST((c.total-c.upfront)-COALESCE((SELECT SUM(p.amount)
FROM installment_payments p
WHERE p.oid=c.oid AND p.day<='2026-03-13'),0),0) AS remaining
FROM contracts c
JOIN orders o USING(oid)
WHERE c.day<='2026-03-13' AND o.cancel=0) SELECT COALESCE(SUM(remaining),0)
FROM balances
WHERE customer_id='ong_hieu_anh';

-- id: q_473593cb045c | index: 20 | as_of_date: 2026-09-30
-- question: Quy 1/2026, 3 dong may nao ban duoc nhieu may nhat, xep tu nhieu den it?
-- TYPE: list
-- result: ["Xiaomi Redmi Note 14", "iPhone 16", "iPhone 16 Pro Max"]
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT model
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-03-31' AND is_valid=1 AND category IN ('máy mới','máy cũ')
GROUP BY model
ORDER BY SUM(qty) DESC,model ASC
LIMIT 3;

-- id: q_4b82c6814a0d | index: 21 | as_of_date: 2026-09-30
-- question: Bỏ phụ kiện ra thì dthu máy mới th này chiếm bnhiu % tổng dthu máy?
-- TYPE: percent
-- result: 78.49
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-09-01' AND '2026-09-30' AND is_valid=1 AND category='máy mới'), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-09-01' AND '2026-09-30' AND is_valid=1 AND category IN ('máy mới','máy cũ')) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_4c24acd737a8 | index: 22 | as_of_date: 2026-09-30
-- question: Đơn bán 02/2026, trừ tiền bớt với tiền máy cũ thu lại rồi, khách phải trả tổng cộng bao nhiêu vậy?
-- TYPE: number
-- result: 1706335000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1;

-- id: q_4e1c4ca89508 | index: 23 | as_of_date: 2026-09-30
-- question: Dịp Tết Nguyên đán 2026 mặt hàng chi bán chạy nhất rứa?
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-02-10' AND '2026-02-26' AND is_valid=1 AND 1=1 AND product!='Phí phục vụ'
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 1;

-- id: q_5176249df658 | index: 24 | as_of_date: 2026-02-03
-- question: Doanh thu trung bình trên một đơn tuần trước là bao nhiêu?
-- TYPE: number
-- result: 3624621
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
SELECT ROUND(AVG(amount),0)
FROM orders
WHERE day BETWEEN '2026-01-26' AND '2026-02-01' AND is_valid=1 AND 1=1;

-- id: q_51b4d4e4e063 | index: 25 | as_of_date: 2025-09-30
-- question: Hết ngày hôm nay, tổng số tiền góp khách chưa trả, kể cả các kỳ chưa tới hạn, là bao nhiêu?
-- TYPE: number
-- result: 314300000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
"contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"installment_payments" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày góp" AS DATE) AS "day", r."Đã góp" AS "amount"
FROM "sono_tra_gop" r
WHERE r."Đã góp" IS NOT NULL
),
balances AS (SELECT c.*,GREATEST((c.total-c.upfront)-COALESCE((SELECT SUM(p.amount)
FROM installment_payments p
WHERE p.oid=c.oid AND p.day<='2025-09-30'),0),0) AS remaining
FROM contracts c
JOIN orders o USING(oid)
WHERE c.day<='2025-09-30' AND o.cancel=0) SELECT COALESCE(SUM(remaining),0)
FROM balances;

-- id: q_527c4e439966 | index: 26 | as_of_date: 2026-09-02
-- question: Tại ngày 02/09/2026 có bnhiu khách quá hạn góp z?
-- TYPE: number
-- result: 17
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
"contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"installment_payments" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày góp" AS DATE) AS "day", r."Đã góp" AS "amount"
FROM "sono_tra_gop" r
WHERE r."Đã góp" IS NOT NULL
),
"schedule" AS (
SELECT oid,CAST(date_trunc('month',day)+n*INTERVAL '1 month'+(due_day-1)*INTERVAL '1 day' AS DATE) due,installment amount,n period
FROM contracts,LATERAL range(1,CAST(periods AS BIGINT)+1) x(n)
),
balances AS (SELECT c.*,GREATEST((COALESCE((SELECT SUM(s.amount)
FROM schedule s
WHERE s.oid=c.oid AND s.due<'2026-09-02'),0))-COALESCE((SELECT SUM(p.amount)
FROM installment_payments p
WHERE p.oid=c.oid AND p.day<='2026-09-02'),0),0) AS remaining
FROM contracts c
JOIN orders o USING(oid)
WHERE c.day<='2026-09-02' AND o.cancel=0) SELECT COUNT(DISTINCT customer_id)
FROM balances
WHERE remaining>0;

-- id: q_5a9e0b8dce13 | index: 27 | as_of_date: 2026-09-30
-- question: Quý 1/2026 tiệm nhận bảo hành bnhiu lượt máy hả?
-- TYPE: number
-- result: 47
WITH "warranty" AS (
SELECT CAST(r."Ngày nhận" AS DATE) AS "day", CAST(r."IMEI" AS VARCHAR) AS "imei", r."Máy" AS "model"
FROM "sono_bao_hanh" r
WHERE TRUE
)
SELECT COUNT(*)
FROM warranty
WHERE day BETWEEN '2026-01-01' AND '2026-03-31';

-- id: q_5c0acaa8786b | index: 28 | as_of_date: 2026-08-01
-- question: Đến hết hôm nay, khách Ngô Nam Ngân còn thiếu bao nhiêu tiền góp, tính cả kỳ chưa tới hạn?
-- TYPE: number
-- result: 24000000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
"contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"installment_payments" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày góp" AS DATE) AS "day", r."Đã góp" AS "amount"
FROM "sono_tra_gop" r
WHERE r."Đã góp" IS NOT NULL
),
balances AS (SELECT c.*,GREATEST((c.total-c.upfront)-COALESCE((SELECT SUM(p.amount)
FROM installment_payments p
WHERE p.oid=c.oid AND p.day<='2026-08-01'),0),0) AS remaining
FROM contracts c
JOIN orders o USING(oid)
WHERE c.day<='2026-08-01' AND o.cancel=0) SELECT COALESCE(SUM(remaining),0)
FROM balances
WHERE customer_id='ngo_nam_ngan';

-- id: q_603c21ebef86 | index: 29 | as_of_date: 2026-09-30
-- question: Th này bnhiu % đh có thu máy cũ của khách z?
-- TYPE: percent
-- result: 3.81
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
a(v) AS (SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2026-09-01' AND '2026-09-30' AND is_valid=1 AND trade_in>0), b(v) AS (SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2026-09-01' AND '2026-09-30' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_6a138cfe1257 | index: 30 | as_of_date: 2026-09-30
-- question: Th8/2025 dthu tăng hay giãm mấy % so với tháng trước đó?
-- TYPE: percent
-- result: 36.18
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_6d42e3d7b79b | index: 31 | as_of_date: 2026-06-01
-- question: Den het ngay 01/06/2026, khach con chua dong bao nhieu tien thuoc cac ky gop da qua han?
-- TYPE: number
-- result: 40200000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
"contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"installment_payments" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày góp" AS DATE) AS "day", r."Đã góp" AS "amount"
FROM "sono_tra_gop" r
WHERE r."Đã góp" IS NOT NULL
),
"schedule" AS (
SELECT oid,CAST(date_trunc('month',day)+n*INTERVAL '1 month'+(due_day-1)*INTERVAL '1 day' AS DATE) due,installment amount,n period
FROM contracts,LATERAL range(1,CAST(periods AS BIGINT)+1) x(n)
),
balances AS (SELECT c.*,GREATEST((COALESCE((SELECT SUM(s.amount)
FROM schedule s
WHERE s.oid=c.oid AND s.due<'2026-06-01'),0))-COALESCE((SELECT SUM(p.amount)
FROM installment_payments p
WHERE p.oid=c.oid AND p.day<='2026-06-01'),0),0) AS remaining
FROM contracts c
JOIN orders o USING(oid)
WHERE c.day<='2026-06-01' AND o.cancel=0) SELECT COALESCE(SUM(remaining),0)
FROM balances;

-- id: q_733500e5c7a7 | index: 32 | as_of_date: 2026-09-30
-- question: Ngày 01/12/2025 Cáp Type-C sang Lightning 1m tăng giá từ 150.000đ lên 157.500đ. Số cái bán được trong 14 ngày kể từ ngày đó so với 14 ngày trước đó thay đổi bao nhiêu %?
-- TYPE: percent
-- result: -26.32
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-14' AND is_valid=1 AND product='Cáp Type-C sang Lightning 1m'), b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-11-17' AND '2025-11-30' AND is_valid=1 AND product='Cáp Type-C sang Lightning 1m') SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_763243ad81fd | index: 33 | as_of_date: 2026-09-30
-- question: thang 12/25 cac don ban ra tru tien bot va tien may cu thu lai thi khach phai tra tong cong bao nhieu
-- TYPE: number
-- result: 1546763000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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

-- id: q_7826ef06d11c | index: 34 | as_of_date: 2026-09-30
-- question: Top 3 dòng máy bán nhiều máy nhất th1/2026, xếp từ cao xuống thấp giúp mình?
-- TYPE: list
-- result: ["iPhone 16 Pro Max", "iPhone 15", "Xiaomi Redmi Note 14"]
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT model
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND category IN ('máy mới','máy cũ')
GROUP BY model
ORDER BY SUM(qty) DESC,model ASC
LIMIT 3;

-- id: q_78b9ca050ca1 | index: 35 | as_of_date: 2026-09-30
-- question: Th này khách phải trả tiệm tổng cộng bnhiu, xau khi trừ tiền bớt và tiền thu máy cũ?
-- TYPE: number
-- result: 1564120000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
WHERE day BETWEEN '2026-09-01' AND '2026-09-30' AND is_valid=1 AND 1=1;

-- id: q_792e1070baaf | index: 36 | as_of_date: 2026-09-30
-- question: T10/2025 máy Samsung chiếm bnhiu % tổng số máy bán ra?
-- TYPE: percent
-- result: 27.82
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND product LIKE 'Samsung %' AND category IN ('máy mới','máy cũ')), b(v) AS (SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND category IN ('máy mới','máy cũ')) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_7c6452fd1c4b | index: 37 | as_of_date: 2026-09-30
-- question: Tiem co bao nhieu khach o duong Nguyen Van Linh?
-- TYPE: unanswerable
-- unanswerable: Dữ liệu phát hành không ghi thông tin hoặc tiêu chí khách quan cần để trả lời câu hỏi này.

-- id: q_7c8c12f20aa2 | index: 38 | as_of_date: 2025-10-01
-- question: Máy bán ra tháng 8/2025, tới hnay có bao nhiêu máy đã mang lại bảo hành rồi?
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"warranty" AS (
SELECT CAST(r."Ngày nhận" AS DATE) AS "day", CAST(r."IMEI" AS VARCHAR) AS "imei", r."Máy" AS "model"
FROM "sono_bao_hanh" r
WHERE TRUE
)
SELECT COUNT(DISTINCT w.imei)
FROM sales s
JOIN warranty w ON instr('/'||replace(s.imei,' ','')||'/', '/'||w.imei||'/')>0
WHERE s.day BETWEEN '2025-08-01' AND '2025-08-31' AND s.is_valid=1 AND w.day<='2025-10-01';

-- id: q_7cba4252429f | index: 39 | as_of_date: 2026-07-21
-- question: Trung bình mỗi đơn tuần trước mang về bao nhiêu doanh thu?
-- TYPE: number
-- result: 5228708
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
SELECT ROUND(AVG(amount),0)
FROM orders
WHERE day BETWEEN '2026-07-13' AND '2026-07-19' AND is_valid=1 AND 1=1;

-- id: q_86a32a09633a | index: 40 | as_of_date: 2026-09-30
-- question: 8-2025 cộng tiền thu máy cũ của khách được bnhiu?
-- TYPE: number
-- result: 117000000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1;

-- id: q_8e44f654589f | index: 41 | as_of_date: 2026-08-03
-- question: Tới bữa ni khách Triệu Thu Trang tới hạn mấy kỳ góp rồi, tính cả kỳ hạn đúng bữa ni?
-- TYPE: number
-- result: 3
WITH "contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"schedule" AS (
SELECT oid,CAST(date_trunc('month',day)+n*INTERVAL '1 month'+(due_day-1)*INTERVAL '1 day' AS DATE) due,installment amount,n period
FROM contracts,LATERAL range(1,CAST(periods AS BIGINT)+1) x(n)
)
SELECT COUNT(*)
FROM schedule
JOIN contracts USING(oid)
WHERE due<='2026-08-03' AND customer_id='trieu_thu_trang';

-- id: q_8e50e264d157 | index: 42 | as_of_date: 2026-09-30
-- question: Th này ko tính phụ kiện, trung bình 1 máy đt bán đc bnhiu tiền?
-- TYPE: number
-- result: 9563422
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(1.0*SUM(amount)/SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-09-01' AND '2026-09-30' AND is_valid=1 AND category IN ('máy mới','máy cũ');

-- id: q_917d6af4418e | index: 43 | as_of_date: 2026-09-30
-- question: e ơi check jùm, quý 2/2026 bên mik dòng máy nào kó nhìu lượt bảo hành nhứt á 🤔
-- TYPE: string
-- result: "Xiaomi Redmi Note 14"
WITH "warranty" AS (
SELECT CAST(r."Ngày nhận" AS DATE) AS "day", CAST(r."IMEI" AS VARCHAR) AS "imei", r."Máy" AS "model"
FROM "sono_bao_hanh" r
WHERE TRUE
)
SELECT model
FROM warranty
WHERE day BETWEEN '2026-04-01' AND '2026-06-30'
GROUP BY model
ORDER BY COUNT(*) DESC,model
LIMIT 1;

-- id: q_94f634ace6b1 | index: 44 | as_of_date: 2026-09-30
-- question: 08/2025 tinh tien khach phai tra sau khi tru bot va tien may cu thu lai, binh quan mot don la may dong?
-- TYPE: number
-- result: 4325306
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
SELECT ROUND(AVG(payable),0)
FROM orders
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1;

-- id: q_9c2c85d9330d | index: 45 | as_of_date: 2026-09-30
-- question: So với 17 ngày ngay trước Tết, doanh thu dịp Tết 2026 thay đổi bao nhiêu phần trăm?
-- TYPE: percent
-- result: 46.33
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-10' AND '2026-02-26' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-24' AND '2026-02-09' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_a883b37bc197 | index: 46 | as_of_date: 2026-09-30
-- question: Quý 4/2025 có mấy lượt khách đem máy tới bảo hành z?
-- TYPE: number
-- result: 31
WITH "warranty" AS (
SELECT CAST(r."Ngày nhận" AS DATE) AS "day", CAST(r."IMEI" AS VARCHAR) AS "imei", r."Máy" AS "model"
FROM "sono_bao_hanh" r
WHERE TRUE
)
SELECT COUNT(*)
FROM warranty
WHERE day BETWEEN '2025-10-01' AND '2025-12-31';

-- id: q_a8d7ce013c6d | index: 47 | as_of_date: 2025-11-26
-- question: Hết ngày 26/11/2025 tiền chậm góp của khách trả góp tổng cộng bnhiu?
-- TYPE: number
-- result: 28600000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
"contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"installment_payments" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày góp" AS DATE) AS "day", r."Đã góp" AS "amount"
FROM "sono_tra_gop" r
WHERE r."Đã góp" IS NOT NULL
),
"schedule" AS (
SELECT oid,CAST(date_trunc('month',day)+n*INTERVAL '1 month'+(due_day-1)*INTERVAL '1 day' AS DATE) due,installment amount,n period
FROM contracts,LATERAL range(1,CAST(periods AS BIGINT)+1) x(n)
),
balances AS (SELECT c.*,GREATEST((COALESCE((SELECT SUM(s.amount)
FROM schedule s
WHERE s.oid=c.oid AND s.due<'2025-11-26'),0))-COALESCE((SELECT SUM(p.amount)
FROM installment_payments p
WHERE p.oid=c.oid AND p.day<='2025-11-26'),0),0) AS remaining
FROM contracts c
JOIN orders o USING(oid)
WHERE c.day<='2025-11-26' AND o.cancel=0) SELECT COALESCE(SUM(remaining),0)
FROM balances;

-- id: q_b2eb16844a32 | index: 48 | as_of_date: 2026-09-09
-- question: Tính đến hôm nay, bao nhiêu máy bán tháng 7/2026 đã được mang tới bảo hành ít nhất một lần?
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"warranty" AS (
SELECT CAST(r."Ngày nhận" AS DATE) AS "day", CAST(r."IMEI" AS VARCHAR) AS "imei", r."Máy" AS "model"
FROM "sono_bao_hanh" r
WHERE TRUE
)
SELECT COUNT(DISTINCT w.imei)
FROM sales s
JOIN warranty w ON instr('/'||replace(s.imei,' ','')||'/', '/'||w.imei||'/')>0
WHERE s.day BETWEEN '2026-07-01' AND '2026-07-31' AND s.is_valid=1 AND w.day<='2026-09-09';

-- id: q_b33016c0dd71 | index: 49 | as_of_date: 2025-12-15
-- question: Tính tới hôm nay, tiền góp quá hạn khách chưa trả là bao nhiêu?
-- TYPE: number
-- result: 20000000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
"contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"installment_payments" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày góp" AS DATE) AS "day", r."Đã góp" AS "amount"
FROM "sono_tra_gop" r
WHERE r."Đã góp" IS NOT NULL
),
"schedule" AS (
SELECT oid,CAST(date_trunc('month',day)+n*INTERVAL '1 month'+(due_day-1)*INTERVAL '1 day' AS DATE) due,installment amount,n period
FROM contracts,LATERAL range(1,CAST(periods AS BIGINT)+1) x(n)
),
balances AS (SELECT c.*,GREATEST((COALESCE((SELECT SUM(s.amount)
FROM schedule s
WHERE s.oid=c.oid AND s.due<'2025-12-15'),0))-COALESCE((SELECT SUM(p.amount)
FROM installment_payments p
WHERE p.oid=c.oid AND p.day<='2025-12-15'),0),0) AS remaining
FROM contracts c
JOIN orders o USING(oid)
WHERE c.day<='2025-12-15' AND o.cancel=0) SELECT COALESCE(SUM(remaining),0)
FROM balances;

-- id: q_b6abccb6b3cb | index: 50 | as_of_date: 2026-09-30
-- question: Th1/2026 Ốp lưng silicon iPhone bán roa tổng cộng bnhiu cái?
-- TYPE: number
-- result: 86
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND product='Ốp lưng silicon iPhone';

-- id: q_b9aab5c81568 | index: 51 | as_of_date: 2026-09-30
-- question: Dthu th7, th8, th9/2026 lần lượt mỗi tháng bao nhiêu z?
-- TYPE: list
-- result: [1991699500, 1551523500, 1628303500]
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND 1=1
UNION ALL SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND is_valid=1 AND 1=1
UNION ALL SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-09-01' AND '2026-09-30' AND is_valid=1 AND 1=1;

-- id: q_c4da058cd902 | index: 52 | as_of_date: 2026-09-30
-- question: Tháng 2/2026 trong nhóm máy mới, mặt hàng nào bán được nhiều máy nhất?
-- TYPE: string
-- result: "iPhone 16 128GB Đen"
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND category='máy mới' AND product!='Phí phục vụ'
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 1;

-- id: q_d08785ea5577 | index: 53 | as_of_date: 2026-09-30
-- question: 12-2025 tiem ban dien thoai, tinh ca may moi lan may cu, trung binh moi may gia bao nhieu vay?
-- TYPE: number
-- result: 11025908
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(1.0*SUM(amount)/SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND category IN ('máy mới','máy cũ');

-- id: q_de76013dcb99 | index: 54 | as_of_date: 2026-09-30
-- question: Dthu dịp Tết âm lịch 2026 bnhiu z?
-- TYPE: number
-- result: 1246188000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-10' AND '2026-02-26' AND is_valid=1 AND 1=1;

-- id: q_e0ac213834f6 | index: 55 | as_of_date: 2026-09-30
-- question: Cho tôi hỏi 6-2026 trung bình mỗi đơn khách phải trả bao nhiêu?
-- TYPE: number
-- result: 4259801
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
SELECT ROUND(AVG(payable),0)
FROM orders
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1;

-- id: q_e2ad9e83d06a | index: 56 | as_of_date: 2026-09-27
-- question: chị ơi, tih toi het ngay 27/9/2026 tong tien khach kòn nợ shop mik bnhiu đó ha chị
-- TYPE: number
-- result: 825818668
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
"credit" AS (
SELECT regexp_extract(r."Ghi chú", 'STT\s*([0-9]+)', 1) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Nợ" AS "initial"
FROM "sono_so_no" r
WHERE r."Nợ" IS NOT NULL
),
"credit_payments" AS (
SELECT regexp_extract(r."Ghi chú", 'STT\s*([0-9]+)', 1) AS "oid", CAST(r."Ngày trả" AS DATE) AS "day", r."Đã trả" AS "amount"
FROM "sono_so_no" r
WHERE r."Đã trả" IS NOT NULL
),
"contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"installment_payments" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày góp" AS DATE) AS "day", r."Đã góp" AS "amount"
FROM "sono_tra_gop" r
WHERE r."Đã góp" IS NOT NULL
),
balances AS (
      SELECT c.oid,c.day,c.customer_id,c.customer,c.initial-COALESCE((SELECT SUM(p.amount)
FROM credit_payments p
WHERE p.oid=c.oid AND p.day<='2026-09-27'),0) AS remaining
FROM credit c
JOIN orders o USING(oid)
WHERE c.day<='2026-09-27' AND o.cancel=0
UNION ALL SELECT c.oid,c.day,c.customer_id,c.customer,c.total-c.upfront-COALESCE((SELECT SUM(p.amount)
FROM installment_payments p
WHERE p.oid=c.oid AND p.day<='2026-09-27'),0) AS remaining
FROM contracts c
JOIN orders o USING(oid)
WHERE c.day<='2026-09-27' AND o.cancel=0
    ),debt AS (SELECT *,CAST(date_diff('day',CAST(day AS DATE),DATE '2026-09-27') AS INTEGER) AS age
FROM balances)
    SELECT COALESCE(SUM(remaining),0)
FROM debt
WHERE remaining>0;

-- id: q_e4fc0d18d409 | index: 57 | as_of_date: 2026-09-30
-- question: 1-2026 bán được bao nhiêu chiếc Xiaomi Redmi Note 14?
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND model='Xiaomi Redmi Note 14';

-- id: q_e734e6e62c7c | index: 58 | as_of_date: 2026-04-23
-- question: Tới hôm nay, khoản trả góp của khách Lương Khoa Hoàng còn lại bao nhiêu tiền chưa góp, kể cả kỳ chưa tới hạn?
-- TYPE: number
-- result: 900000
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
"contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"installment_payments" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày góp" AS DATE) AS "day", r."Đã góp" AS "amount"
FROM "sono_tra_gop" r
WHERE r."Đã góp" IS NOT NULL
),
balances AS (SELECT c.*,GREATEST((c.total-c.upfront)-COALESCE((SELECT SUM(p.amount)
FROM installment_payments p
WHERE p.oid=c.oid AND p.day<='2026-04-23'),0),0) AS remaining
FROM contracts c
JOIN orders o USING(oid)
WHERE c.day<='2026-04-23' AND o.cancel=0) SELECT COALESCE(SUM(remaining),0)
FROM balances
WHERE customer_id='luong_khoa_hoang';

-- id: q_f30748b72898 | index: 59 | as_of_date: 2026-09-30
-- question: 8-2026 mỗi đơn khách phải trả trung bình bnhiu, đã trừ bớt và máy cũ thu lại?
-- TYPE: number
-- result: 3702376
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
SELECT ROUND(AVG(payable),0)
FROM orders
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND is_valid=1 AND 1=1;

-- id: q_f37ffc2cfd0c | index: 60 | as_of_date: 2026-09-23
-- question: Đến ngày 23/09/2026 tiền khách còn nợ chia theo tuổi nợ 0–7, 8–15 và trên 15 ngày, mỗi nhóm bnhiu?
-- TYPE: list
-- result: [30052000, 29811500, 785559168]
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
"credit" AS (
SELECT regexp_extract(r."Ghi chú", 'STT\s*([0-9]+)', 1) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Nợ" AS "initial"
FROM "sono_so_no" r
WHERE r."Nợ" IS NOT NULL
),
"credit_payments" AS (
SELECT regexp_extract(r."Ghi chú", 'STT\s*([0-9]+)', 1) AS "oid", CAST(r."Ngày trả" AS DATE) AS "day", r."Đã trả" AS "amount"
FROM "sono_so_no" r
WHERE r."Đã trả" IS NOT NULL
),
"contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"installment_payments" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày góp" AS DATE) AS "day", r."Đã góp" AS "amount"
FROM "sono_tra_gop" r
WHERE r."Đã góp" IS NOT NULL
),
balances AS (
      SELECT c.oid,c.day,c.customer_id,c.customer,c.initial-COALESCE((SELECT SUM(p.amount)
FROM credit_payments p
WHERE p.oid=c.oid AND p.day<='2026-09-23'),0) AS remaining
FROM credit c
JOIN orders o USING(oid)
WHERE c.day<='2026-09-23' AND o.cancel=0
UNION ALL SELECT c.oid,c.day,c.customer_id,c.customer,c.total-c.upfront-COALESCE((SELECT SUM(p.amount)
FROM installment_payments p
WHERE p.oid=c.oid AND p.day<='2026-09-23'),0) AS remaining
FROM contracts c
JOIN orders o USING(oid)
WHERE c.day<='2026-09-23' AND o.cancel=0
    ),debt AS (SELECT *,CAST(date_diff('day',CAST(day AS DATE),DATE '2026-09-23') AS INTEGER) AS age
FROM balances)
    SELECT COALESCE(SUM(remaining),0)
FROM debt
WHERE remaining>0 AND age BETWEEN 0 AND 7
UNION ALL SELECT COALESCE(SUM(remaining),0)
FROM debt
WHERE remaining>0 AND age BETWEEN 8 AND 15
UNION ALL SELECT COALESCE(SUM(remaining),0)
FROM debt
WHERE remaining>0 AND age>15;

-- id: q_fd38dda74f47 | index: 61 | as_of_date: 2026-09-30
-- question: Tổng dthu T1/2026 đc bnhiu?
-- TYPE: number
-- result: 1823098500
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
JOIN _products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Hàng" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=p.k
WHERE r."Hàng" IS NOT NULL
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1;

-- id: q_ff9f21f3aa6c | index: 62 | as_of_date: 2026-06-02
-- question: Chéc giùm tại ngày 02/06/2026 tiệm còn mấy khách có công nợ?
-- TYPE: number
-- result: 115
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
"trade_ins" AS (
SELECT CAST(TRY_CAST(r."Trừ vào (STT sổ bán)" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Giá thu" AS "amount"
FROM "thumaycu" r
WHERE TRUE
),
"_lines" AS (
SELECT NULL AS "customer_group", NULL AS "channel", NULL AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", NULL AS "total", r."Khách trả" AS "payable", COALESCE(r."Bớt",0) AS "discount", COALESCE((SELECT SUM(amount)
FROM trade_ins x
WHERE x.oid=CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR)),0) AS "trade_in", r."Giá" AS "price", NULL AS "cost", p.category AS "category", NULL AS "unit", NULL AS "ingredient", NULL AS "prescription", regexp_replace(p.product, '\s+[0-9]+GB\b.*$', '') AS "model", NULL AS "note", CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", p.product AS "product", p.product AS "pid", r."SL" AS "qty", r."Thành tiền" AS "amount", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", CAST(r."IMEI" AS VARCHAR) AS "imei"
FROM "sobanhang_all" r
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
),
"credit" AS (
SELECT regexp_extract(r."Ghi chú", 'STT\s*([0-9]+)', 1) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Nợ" AS "initial"
FROM "sono_so_no" r
WHERE r."Nợ" IS NOT NULL
),
"credit_payments" AS (
SELECT regexp_extract(r."Ghi chú", 'STT\s*([0-9]+)', 1) AS "oid", CAST(r."Ngày trả" AS DATE) AS "day", r."Đã trả" AS "amount"
FROM "sono_so_no" r
WHERE r."Đã trả" IS NOT NULL
),
"contracts" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày" AS DATE) AS "day", r."Khách" AS "customer", CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') IN ('','khach_le','kl','le','vang_lai','khach_vang_lai') THEN NULL ELSE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(CAST(r."Khách" AS VARCHAR), '\s*[-(]?\s*0?\d[\d .-]{7,}\)?\s*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') END AS "customer_id", r."Giá" AS "total", r."Trả trước" AS "upfront", r."Số kỳ" AS "periods", r."Góp/tháng" AS "installment", r."Hạn góp (ngày)" AS "due_day"
FROM "sono_tra_gop" r
WHERE r."Giá" IS NOT NULL
),
"installment_payments" AS (
SELECT CAST(TRY_CAST(r."STT" AS BIGINT) AS VARCHAR) AS "oid", CAST(r."Ngày góp" AS DATE) AS "day", r."Đã góp" AS "amount"
FROM "sono_tra_gop" r
WHERE r."Đã góp" IS NOT NULL
),
balances AS (
      SELECT c.oid,c.day,c.customer_id,c.customer,c.initial-COALESCE((SELECT SUM(p.amount)
FROM credit_payments p
WHERE p.oid=c.oid AND p.day<='2026-06-02'),0) AS remaining
FROM credit c
JOIN orders o USING(oid)
WHERE c.day<='2026-06-02' AND o.cancel=0
UNION ALL SELECT c.oid,c.day,c.customer_id,c.customer,c.total-c.upfront-COALESCE((SELECT SUM(p.amount)
FROM installment_payments p
WHERE p.oid=c.oid AND p.day<='2026-06-02'),0) AS remaining
FROM contracts c
JOIN orders o USING(oid)
WHERE c.day<='2026-06-02' AND o.cancel=0
    ),debt AS (SELECT *,CAST(date_diff('day',CAST(day AS DATE),DATE '2026-06-02') AS INTEGER) AS age
FROM balances)
    SELECT COUNT(DISTINCT customer_id)
FROM debt
WHERE remaining>0;
