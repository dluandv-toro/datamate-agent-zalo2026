-- dev_007: DuckDB SQL over the tables exposed to the pipeline LLM.
-- Load with src.ingest.load_business(public_test, business_id, canon=False).
-- Every question is one standalone read-only SELECT/WITH.
-- CTEs normalize the original columns inside each query; no reference tables are required.
-- Schema sources: chi_tiet_hoa_don, chi_tiet_nhap_hang, danh_muc_hang, calendar

-- id: q_014cdcc1da6e | index: 0 | as_of_date: 2026-09-19
-- question: 8/26 tiền bán ca chiều là bnhiu?
-- TYPE: number
-- result: 459334000
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND is_valid=1 AND hour BETWEEN 14 AND 21;

-- id: q_0acdf488056e | index: 1 | as_of_date: 2026-09-19
-- question: Thang 4 nam 2026 so thang truoc tien ban len hay xuong bao nhieu % z?
-- TYPE: percent
-- result: -6.28
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_0f7d15097a8c | index: 2 | as_of_date: 2026-09-19
-- question: Quý 3/2025 quán bán được bnhiu đh?
-- TYPE: number
-- result: 4917
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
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
FROM orders
WHERE day BETWEEN '2025-07-01' AND '2025-09-30' AND is_valid=1 AND 1=1;

-- id: q_14565ad8b459 | index: 3 | as_of_date: 2025-08-10
-- question: Hôm qua cửa hàng bán được bao nhiêu tiền?
-- TYPE: number
-- result: 26744500
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-09' AND '2025-08-09' AND is_valid=1 AND 1=1;

-- id: q_20fc83f06434 | index: 4 | as_of_date: 2026-09-19
-- question: Quý 3 năm 2025 cửa hàng bán được tổng cộng bao nhiêu tiền?
-- TYPE: number
-- result: 2568866500
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-09-30' AND is_valid=1 AND 1=1;

-- id: q_244e072341dc | index: 5 | as_of_date: 2026-09-19
-- question: Tiền nhập hàng th này, tổng bnhiu?
-- TYPE: number
-- result: 209655700
WITH "imports" AS (
SELECT r."Mã phiếu nhập" AS "iid", CAST(r."Ngày nhập" AS DATE) AS "day", r."Thành tiền" AS "amount", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái phiếu" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "chi_tiet_nhap_hang" r
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM imports
WHERE day BETWEEN '2026-09-01' AND '2026-09-19' AND 1=1 AND cancel=0;

-- id: q_27e230ca0ed6 | index: 6 | as_of_date: 2026-09-19
-- question: T8/2025 tỉ trọng nhóm khai vị trong dthu là bnhiu %?
-- TYPE: percent
-- result: 6.64
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND category='khai vị'), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_2e131da8a651 | index: 7 | as_of_date: 2026-09-19
-- question: Th6/2026 đơn bị huỷ chiếm mấy % z?
-- TYPE: percent
-- result: 2.15
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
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
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND 1=1 AND cancel=1), b(v) AS (SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND 1=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_38f7a53691b3 | index: 8 | as_of_date: 2026-09-19
-- question: 1/2026 dthu hơn hay kém th trước bnhiu %?
-- TYPE: percent
-- result: 6.65
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_393d0d4ee0e2 | index: 9 | as_of_date: 2026-04-16
-- question: Bữa qua bán ra được nhiêu lon vậy?
-- TYPE: number
-- result: 81
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-04-15' AND '2026-04-15' AND is_valid=1 AND unit='lon';

-- id: q_39f9f14db2a0 | index: 10 | as_of_date: 2026-09-19
-- question: Th2/2026 có mấy đơn huỷ z?
-- TYPE: number
-- result: 25
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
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
FROM orders
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND 1=1 AND cancel=1;

-- id: q_3a7a64626d2d | index: 11 | as_of_date: 2026-09-19
-- question: Dthu từ khách nhóm thân thiết th này chiếm mấy % tổng dthu?
-- TYPE: percent
-- result: 15.25
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-09-01' AND '2026-09-19' AND is_valid=1 AND customer_group='thân thiết'), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-09-01' AND '2026-09-19' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_3b67b4302890 | index: 12 | as_of_date: 2026-09-19
-- question: 05/2026 nhóm hải sản chiếm mấy % dthu cả quán?
-- TYPE: percent
-- result: 8.21
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND category='hải sản'), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_3cd196c4dc4d | index: 13 | as_of_date: 2026-09-19
-- question: 7/2026 quan bi huy bao nhieu don?
-- TYPE: number
-- result: 29
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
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
FROM orders
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND 1=1 AND cancel=1;

-- id: q_3d519482d665 | index: 14 | as_of_date: 2026-04-10
-- question: Bữa nay quán bán được mấy đơn rồi?
-- TYPE: number
-- result: 61
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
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
FROM orders
WHERE day BETWEEN '2026-04-10' AND '2026-04-10' AND is_valid=1 AND 1=1;

-- id: q_3f807c338eb9 | index: 15 | as_of_date: 2026-09-19
-- question: Nhóm gỏi T12/2025 bán được tổng cộng bnhiu tiền?
-- TYPE: number
-- result: 80336000
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND category='gỏi';

-- id: q_4ad0311ba5f9 | index: 16 | as_of_date: 2025-08-15
-- question: Tien ban hom qua, tong bao nhieu nhi?
-- TYPE: number
-- result: 25753000
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-14' AND '2025-08-14' AND is_valid=1 AND 1=1;

-- id: q_4bb10819b3a3 | index: 17 | as_of_date: 2026-09-19
-- question: alo th3/2025 wan mik huy bnhiu don z ta
-- TYPE: number
-- result: 33
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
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
FROM orders
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND 1=1 AND cancel=1;

-- id: q_4e331ce1a042 | index: 18 | as_of_date: 2025-10-25
-- question: Tuần trước ca sáng bán được bao nhiêu tiền?
-- TYPE: number
-- result: 72476500
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-13' AND '2025-10-19' AND is_valid=1 AND hour BETWEEN 6 AND 13;

-- id: q_4fe561cc6493 | index: 19 | as_of_date: 2026-09-19
-- question: 07/2025 tỉ lệ đơn huỷ bnhiu %?
-- TYPE: percent
-- result: 1.91
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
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
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND 1=1 AND cancel=1), b(v) AS (SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND 1=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_520e8c3f5c02 | index: 20 | as_of_date: 2026-09-10
-- question: dthu cua don ban qua Zalo OA thang nay bnhiu?
-- TYPE: number
-- result: 11245500
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-09-01' AND '2026-09-10' AND is_valid=1 AND channel='zalo_oa';

-- id: q_5336ec08027b | index: 21 | as_of_date: 2026-05-10
-- question: Cho tôi biết doanh thu hôm qua.
-- TYPE: number
-- result: 31809500
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-09' AND '2026-05-09' AND is_valid=1 AND 1=1;

-- id: q_55cfcde4c03f | index: 22 | as_of_date: 2026-02-22
-- question: tuần trc ca chiều dduowcj mí đơn tổg cộg zị ha
-- TYPE: number
-- result: 116
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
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
FROM orders
WHERE day BETWEEN '2026-02-09' AND '2026-02-15' AND is_valid=1 AND hour BETWEEN 14 AND 21;

-- id: q_575157e63e1c | index: 23 | as_of_date: 2026-09-19
-- question: 5 khách mua nhiều tiền nhất th3/2025 là ai z?
-- TYPE: list
-- result: ["Doãn Khoa Cường 0356763236", "Lê Long Khoa", "Ngô Hồng Duy - 0915 114 316", "Cao Huy Hương (0935179084)", "Phạm Bình Sơn - 0328 228 462"]
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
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
ORDER BY SUM(amount) DESC,customer_id ASC
LIMIT 5;

-- id: q_588a7c489b8e | index: 24 | as_of_date: 2026-09-19
-- question: Tien ban th8/2026 so th8/2025, cao hay thap hon bnhiu %?
-- TYPE: percent
-- result: -6.26
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_599716cf226a | index: 25 | as_of_date: 2026-09-19
-- question: Dthu nhân viên mã NV004 th3/2026, bnhiu?
-- TYPE: number
-- result: 158517500
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND employee='NV004';

-- id: q_5e195033ee9d | index: 26 | as_of_date: 2026-09-19
-- question: Doanh thu của Bia Sài Gòn Special lon trong tháng 8 năm 2025 là bao nhiêu?
-- TYPE: number
-- result: 8624000
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND product='Bia Sài Gòn Special lon';

-- id: q_6172ede181a5 | index: 27 | as_of_date: 2026-09-19
-- question: Dthu tháng 3 năm 2026 của đơn bán qua Zalo OA và của đơn bán qua điện thoại, mỗi kênh bnhiu?
-- TYPE: list
-- result: [41119000, 41361000]
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND channel='zalo_oa'
UNION ALL SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND channel='phone';

-- id: q_699d8e8772a3 | index: 28 | as_of_date: 2026-09-19
-- question: Th2/2026 nhân viên mã NV001 bán tổng cộng nhiêu tiền?
-- TYPE: number
-- result: 136837500
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND employee='NV001';

-- id: q_6a52cddced60 | index: 29 | as_of_date: 2026-09-19
-- question: Doanh thu của Sụn gà rang muối trong tháng 8 năm 2026 là bao nhiêu?
-- TYPE: number
-- result: 21805000
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND is_valid=1 AND product='Sụn gà rang muối';

-- id: q_6b6025944b9d | index: 30 | as_of_date: 2026-09-19
-- question: Doanh thu của Trứng chiên thịt bằm trong tháng 7 năm 2025 là bao nhiêu?
-- TYPE: number
-- result: 9180000
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND product='Trứng chiên thịt bằm';

-- id: q_6b9c81934530 | index: 31 | as_of_date: 2026-09-19
-- question: T10/2025 quan ban duoc bao nhieu tien?
-- TYPE: number
-- result: 861691500
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1;

-- id: q_75f74a3060c8 | index: 32 | as_of_date: 2026-09-19
-- question: Th2/2026 trung binh mot don duoc bao nhieu doanh thu?
-- TYPE: number
-- result: 533470
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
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
SELECT ROUND(AVG(amount),0)
FROM orders
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1;

-- id: q_77085d36e011 | index: 33 | as_of_date: 2026-09-19
-- question: Cuối ngày 19/09/2026, hàng còn dư trong kho tính theo giá vốn đáng bao nhiêu tiền?
-- TYPE: number
-- result: 146562947
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
)
SELECT ROUND(SUM(stock*cost),0)
FROM products
WHERE stock>0;

-- id: q_791de98789d5 | index: 34 | as_of_date: 2026-09-19
-- question: Th7/2026 nhân diên nào bán giỏi nhất?
-- TYPE: string
-- result: "NV005"
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT employee
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND 1=1
GROUP BY employee
ORDER BY SUM(amount) DESC,employee ASC
LIMIT 1;

-- id: q_79a79df3f048 | index: 35 | as_of_date: 2026-09-19
-- question: Dthu tháng 8/25 so với th trước tăng hay giảm mấy %?
-- TYPE: percent
-- result: -3.44
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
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

-- id: q_8103cddd9040 | index: 36 | as_of_date: 2026-09-19
-- question: 3 món bán chạy nhất tháng 8 năm 2026 là món nào?
-- TYPE: list
-- result: ["Bia Tiger lon", "Bia Sài Gòn Special lon", "Bia Heineken lon"]
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND is_valid=1 AND 1=1 AND product!='Phí phục vụ'
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 3;

-- id: q_859861209455 | index: 37 | as_of_date: 2026-09-19
-- question: Tháng 8/2026 quán cất hàng hết bao nhiêu tiền?
-- TYPE: number
-- result: 323760800
WITH "imports" AS (
SELECT r."Mã phiếu nhập" AS "iid", CAST(r."Ngày nhập" AS DATE) AS "day", r."Thành tiền" AS "amount", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái phiếu" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "chi_tiet_nhap_hang" r
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM imports
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND 1=1 AND cancel=0;

-- id: q_8818447349a6 | index: 38 | as_of_date: 2026-09-19
-- question: Th này đơn bán qua Zalo OA dthu bnhiu, còn đơn bán tại quầy bnhiu?
-- TYPE: list
-- result: [26841000, 450312500]
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-09-01' AND '2026-09-19' AND is_valid=1 AND channel='zalo_oa'
UNION ALL SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-09-01' AND '2026-09-19' AND is_valid=1 AND channel='store';

-- id: q_8ab2403c8c80 | index: 39 | as_of_date: 2026-09-19
-- question: Th7/2026 quán đc bnhiu dthu?
-- TYPE: number
-- result: 837243500
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND 1=1;

-- id: q_8ef70e6d70f8 | index: 40 | as_of_date: 2026-09-19
-- question: Th5/2025 tóp 3 món chạy nhất là gì?
-- TYPE: list
-- result: ["Bia Tiger lon", "Bia Sài Gòn Special lon", "Bia Tiger Bạc lon"]
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1 AND product!='Phí phục vụ'
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 3;

-- id: q_91368b04415b | index: 41 | as_of_date: 2026-08-30
-- question: cko mik bít xíu, tuan trc dthu ca chieu cao hay thap hon ca sang bnhiu %
-- TYPE: percent
-- result: -1.58
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-17' AND '2026-08-23' AND is_valid=1 AND hour BETWEEN 14 AND 21), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-17' AND '2026-08-23' AND is_valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_980cef2c769c | index: 42 | as_of_date: 2026-09-19
-- question: Dthu th 6/26 tăng trưởng bnhiu % so th 6/25?
-- TYPE: percent
-- result: -12.16
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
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
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_99e67ed05dd8 | index: 43 | as_of_date: 2026-09-19
-- question: Ngay dthu cao nhat T7/2026, ngay nao nhi?
-- TYPE: date
-- result: "2026-07-05"
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT day
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day ASC
LIMIT 1;

-- id: q_99fba89f30fa | index: 44 | as_of_date: 2026-09-19
-- question: Nhân viên mã NV005 tháng 6/2026, tiền bán được nhiêu z?
-- TYPE: number
-- result: 172224000
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND employee='NV005';

-- id: q_a2ed59a92ab8 | index: 45 | as_of_date: 2025-05-17
-- question: Tong tien ban hom nay?
-- TYPE: number
-- result: 38584000
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-17' AND '2025-05-17' AND is_valid=1 AND 1=1;

-- id: q_a6a66b57f28c | index: 46 | as_of_date: 2026-07-12
-- question: Hqua bán được tổng cộng mấy lon?
-- TYPE: number
-- result: 79
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-07-11' AND '2026-07-11' AND is_valid=1 AND unit='lon';

-- id: q_a7dd46bc4b38 | index: 47 | as_of_date: 2026-09-19
-- question: Xem giúp mình tháng 7/2025, hàng nào được khách ưa chuộng nhất?
-- TYPE: string
-- result: "Rau muống xào tỏi"
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1 AND product!='Phí phục vụ'
GROUP BY pid
ORDER BY COUNT(DISTINCT oid) DESC,pid ASC
LIMIT 1;

-- id: q_a9f96bee3fa4 | index: 48 | as_of_date: 2026-09-19
-- question: Tháng 6/26 khách nhóm thân thiết mua tổng cộng bnhiu tiền hàng?
-- TYPE: number
-- result: 129843000
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND customer_group='thân thiết';

-- id: q_af0446a26a67 | index: 49 | as_of_date: 2026-09-19
-- question: Th 11/25 bình quân mỗi đơn dthu bnhiu?
-- TYPE: number
-- result: 529401
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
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
SELECT ROUND(AVG(amount),0)
FROM orders
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1;

-- id: q_b3a65abd54c2 | index: 50 | as_of_date: 2026-09-19
-- question: Quý 1/2026 dthu bnhiu?
-- TYPE: number
-- result: 2306809000
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-03-31' AND is_valid=1 AND 1=1;

-- id: q_b70a59e2e970 | index: 51 | as_of_date: 2026-09-19
-- question: Tháng 10/25 bao nhiêu % đơn bị huỷ z?
-- TYPE: percent
-- result: 2.25
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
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
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND 1=1 AND cancel=1), b(v) AS (SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND 1=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_be3f968523bf | index: 52 | as_of_date: 2026-09-19
-- question: T6/2026 số đơn ca chiều chênh ca sáng bnhiu %?
-- TYPE: percent
-- result: 48.92
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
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
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND hour BETWEEN 14 AND 21), b(v) AS (SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_d0c41c37777e | index: 53 | as_of_date: 2026-09-19
-- question: Tổng số đĩa nhóm chiên xào bán được trong tháng 1/2026 là bao nhiêu?
-- TYPE: number
-- result: 1849
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND category='chiên xào' AND unit='đĩa';

-- id: q_d547526c4d5d | index: 54 | as_of_date: 2026-09-19
-- question: Thang 1 nam 2026 nhan vien nao ban dc nhieu tien nhat z?
-- TYPE: string
-- result: "NV002"
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT employee
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1
GROUP BY employee
ORDER BY SUM(amount) DESC,employee ASC
LIMIT 1;

-- id: q_d75952be2f51 | index: 55 | as_of_date: 2026-09-19
-- question: 5-2026 dthu được bnhiu vậy?
-- TYPE: number
-- result: 912757000
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1;

-- id: q_e2e4e0639619 | index: 56 | as_of_date: 2026-09-19
-- question: Trong tháng 11/2025, sản phẩm nào ngon nhất?
-- TYPE: unanswerable
-- unanswerable: Dữ liệu phát hành không ghi thông tin hoặc tiêu chí khách quan cần để trả lời câu hỏi này.

-- id: q_e2f1ef732951 | index: 57 | as_of_date: 2026-09-19
-- question: Th8/2026 trung bình một đơn được bnhiu tiền?
-- TYPE: number
-- result: 523525
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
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
SELECT ROUND(AVG(amount),0)
FROM orders
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND is_valid=1 AND 1=1;

-- id: q_e322d691b4be | index: 58 | as_of_date: 2026-09-19
-- question: So voi th2/2025, doanh thu th2/2026 tang truong may %?
-- TYPE: percent
-- result: -22.58
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-02-01' AND '2025-02-28' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_e6ccb4744594 | index: 59 | as_of_date: 2026-09-19
-- question: Ngày nào th 1/26 quán bánnhiều tiền nhất z?
-- TYPE: date
-- result: "2026-01-10"
WITH "products" AS (
SELECT r."Mã SKU" AS "pid", r."Hàng bán" AS "product", r."ĐVT" AS "unit", r."Nhóm" AS "category", r."Tồn cuối" AS "stock", r."Giá vốn" AS "cost"
FROM "danh_muc_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT r."Nhóm khách hàng" AS "customer_group", r."Nguồn" AS "channel", NULL AS "payment", r."Nhân viên bán" AS "employee", NULL AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ bán") AS "hour", NULL AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Mã bill" AS VARCHAR) AS "oid", CAST(r."Ngày giao dịch" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."Số lượng lẻ" AS "qty", r."Thành tiền" AS "amount", r."Họ tên khách" AS "customer", r."Mã khách mua" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Tiến độ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Còn nợ" AS "remaining"
FROM "chi_tiet_hoa_don" r
JOIN products p ON r."Mã vạch"=p.pid
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT day
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day ASC
LIMIT 1;
