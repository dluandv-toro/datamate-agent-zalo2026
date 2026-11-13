-- dev_010: DuckDB SQL over the tables exposed to the pipeline LLM.
-- Load with src.ingest.load_business(public_test, business_id, canon=False).
-- Every question is one standalone read-only SELECT/WITH.
-- CTEs normalize the original columns inside each query; no reference tables are required.
-- Schema sources: chi_tiet_don, don_hang, khach_hang, san_pham, thanh_toan, calendar

-- id: q_08c521dda3d9 | index: 0 | as_of_date: 2026-09-06
-- question: Cả quý 4/2025 cửa hàng bán được bao nhiêu tiền?
-- TYPE: number
-- result: 1974947000
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-12-31' AND is_valid=1 AND 1=1;

-- id: q_0ae9b7cf7003 | index: 1 | as_of_date: 2026-09-06
-- question: Cho tôi biết doanh thu các đơn của khách nhóm sỉ tháng 4/2026.
-- TYPE: number
-- result: 41959500
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND customer_group='sỉ';

-- id: q_0e1eff36bbc5 | index: 2 | as_of_date: 2026-09-06
-- question: Dthu tháng 2/26 so tháng liền trước, tăng giảm bnhiu %?
-- TYPE: percent
-- result: 61.54
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_16e72d67a5f4 | index: 3 | as_of_date: 2026-09-06
-- question: Tổng tiền khách trả nợ 12-2025?
-- TYPE: number
-- result: 32859087
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
"payments" AS (
SELECT r."Mã đơn" AS "oid", CAST(r."Ngay thu" AS DATE) AS "day", r."So tien" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
)
SELECT COALESCE(SUM(p.amount),0)
FROM payments p
JOIN orders o USING(oid)
WHERE o.cancel=0 AND o.payment='debt' AND p.day>o.day AND p.day BETWEEN '2025-12-01' AND '2025-12-31';

-- id: q_17743de8e260 | index: 4 | as_of_date: 2026-09-06
-- question: 6-2026 bị huỷ mấy đơn nhỉ?
-- TYPE: number
-- result: 36
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND 1=1 AND cancel=1;

-- id: q_1f7113a48e4b | index: 5 | as_of_date: 2026-04-24
-- question: Hom qua ban duoc bao nhieu goi, tinh tat ca mat hang ban theo goi?
-- TYPE: number
-- result: 20
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-04-23' AND '2026-04-23' AND is_valid=1 AND unit='gói';

-- id: q_219f01962c05 | index: 6 | as_of_date: 2026-09-06
-- question: Thang 1/26 doanh thu don ban tai quay bao nhieu, don ban qua dien thoai bao nhieu?
-- TYPE: list
-- result: [648052000, 31254500]
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND channel='store'
UNION ALL SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND channel='phone';

-- id: q_2edd77d63f85 | index: 7 | as_of_date: 2026-09-06
-- question: Tỉ nệ huỷ đơn th7/2026 bnhiu %?
-- TYPE: percent
-- result: 2.86
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND 1=1 AND cancel=1), b(v) AS (SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND 1=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_2f1be262f623 | index: 8 | as_of_date: 2026-09-06
-- question: Tháng 1/2026 bán Găng tay tất chân sơ sinh set 3 đôi được bao nhiêu tiền?
-- TYPE: number
-- result: 3101000
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND product='Bao tay bao chân sơ sinh set 3 đôi';

-- id: q_32e315da86e6 | index: 9 | as_of_date: 2026-09-06
-- question: Th9/2025 ngay nao thu ve nhieu doanh thu nhat?
-- TYPE: date
-- result: "2025-09-03"
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT day
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day ASC
LIMIT 1;

-- id: q_37ee6372a9be | index: 10 | as_of_date: 2026-09-06
-- question: Dthu bình quân một đh T2/2026 được bnhiu?
-- TYPE: number
-- result: 476528
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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

-- id: q_3d543c5b23c8 | index: 11 | as_of_date: 2026-09-06
-- question: Th6/2025 dthu nhóm bỉm tã chiếm bnhiu % dthu cả tháng?
-- TYPE: percent
-- result: 22.74
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND category='bỉm tã'), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_3f61cde37841 | index: 12 | as_of_date: 2026-09-06
-- question: Tháng 8/2025 ngày nào cửa hàng đắt khách nhất?
-- TYPE: date
-- result: "2025-08-02"
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY COUNT(*) DESC,day ASC
LIMIT 1;

-- id: q_427b79554ed7 | index: 13 | as_of_date: 2026-09-06
-- question: Nước giặt xả D-nee 3000ml tháng 9/2025, tiềng báng nhiêu z?
-- TYPE: number
-- result: 12692000
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND product='Nước giặt xả D-nee 3000ml';

-- id: q_4647d2db74e4 | index: 14 | as_of_date: 2026-09-06
-- question: Quý 3/2025 tiệm có bao nhiêu đơn hàng nhỉ?
-- TYPE: number
-- result: 4206
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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

-- id: q_4b0def80878e | index: 15 | as_of_date: 2026-06-25
-- question: Hôm qua bán được nhiêu tiền vậy?
-- TYPE: number
-- result: 19910500
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-24' AND '2026-06-24' AND is_valid=1 AND 1=1;

-- id: q_4d7022ecbc52 | index: 16 | as_of_date: 2026-09-06
-- question: Dthu thang 5/26 so voi thang 5/25 tang truong bnhiu %?
-- TYPE: percent
-- result: 7.82
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_547fb41358ed | index: 17 | as_of_date: 2026-09-06
-- question: Th 6/26 dthu so với th 6/25 tăng hay giảm mấy %?
-- TYPE: percent
-- result: 15.9
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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

-- id: q_56f2859cb47d | index: 18 | as_of_date: 2026-09-06
-- question: Doanh thu bình quân 1 đơn T12/2025 là bao nhiêu nhỉ?
-- TYPE: number
-- result: 470469
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1;

-- id: q_57942b4c8feb | index: 19 | as_of_date: 2026-09-06
-- question: Th11/2025 đếm đh huỷ được bnhiu?
-- TYPE: number
-- result: 43
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND 1=1 AND cancel=1;

-- id: q_5ac3fc3e264c | index: 20 | as_of_date: 2026-09-06
-- question: Đơn chuyển khoản 7/25: dthu chiếm bnhiu % tổng dthu 7/25?
-- TYPE: percent
-- result: 39.36
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND payment='transfer'), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_5c5d114695ca | index: 21 | as_of_date: 2026-09-06
-- question: Ti le don huy th6/2026 la bao nhieu %?
-- TYPE: percent
-- result: 2.46
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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

-- id: q_605c59254c52 | index: 22 | as_of_date: 2026-09-06
-- question: cho mik hoi xiu, thang nay don tra tien mat voi don tra vi dien tu, tung ben dthu bnhiu
-- TYPE: list
-- result: [62390000, 7123000]
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-09-01' AND '2026-09-06' AND is_valid=1 AND payment='cash'
UNION ALL SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-09-01' AND '2026-09-06' AND is_valid=1 AND payment='ewallet';

-- id: q_6b3e51830db0 | index: 23 | as_of_date: 2026-09-06
-- question: Đến hết ngày 06/09/2026 đếm khách còn thiếu tiền tiệm được nhiêu người z?
-- TYPE: number
-- result: 52
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
"payments" AS (
SELECT r."Mã đơn" AS "oid", CAST(r."Ngay thu" AS DATE) AS "day", r."So tien" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
),
debt AS (SELECT o.oid,o.day,o.customer_id,o.customer,o.total,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2026-09-06'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2026-09-06') AS INTEGER) AS age
FROM orders o
WHERE o.day<='2026-09-06' AND cancel=0 AND payment!='cod' AND channel NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace')) SELECT COUNT(DISTINCT customer_id)
FROM debt
WHERE remaining>0;

-- id: q_6cb10c20f215 | index: 24 | as_of_date: 2026-09-06
-- question: Thang 7/25 khach tra no mua chiu tong bnhiu tien?
-- TYPE: number
-- result: 36557993
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
"payments" AS (
SELECT r."Mã đơn" AS "oid", CAST(r."Ngay thu" AS DATE) AS "day", r."So tien" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
)
SELECT COALESCE(SUM(p.amount),0)
FROM payments p
JOIN orders o USING(oid)
WHERE o.cancel=0 AND o.payment='debt' AND p.day>o.day AND p.day BETWEEN '2025-07-01' AND '2025-07-31';

-- id: q_76bdadbeb802 | index: 25 | as_of_date: 2026-09-06
-- question: Khách thân thiện nhất tháng 12/2025 là ai?
-- TYPE: unanswerable
-- unanswerable: Dữ liệu phát hành không ghi thông tin hoặc tiêu chí khách quan cần để trả lời câu hỏi này.

-- id: q_7e293cd1013a | index: 26 | as_of_date: 2026-04-28
-- question: Doanh thu hôm qua của cửa hàng là bao nhiêu?
-- TYPE: number
-- result: 14923000
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-27' AND '2026-04-27' AND is_valid=1 AND 1=1;

-- id: q_7f7b0eab2ab3 | index: 27 | as_of_date: 2025-05-19
-- question: Hnay tiệm bán đc tổng nhiêu tiền z?
-- TYPE: number
-- result: 20023000
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-19' AND '2025-05-19' AND is_valid=1 AND 1=1;

-- id: q_807c3cdae34f | index: 28 | as_of_date: 2026-09-06
-- question: Doanh thu thang 12 nam 2025 so thang lien truoc len hay xuong may %?
-- TYPE: percent
-- result: 8.04
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_81bd98f792f6 | index: 29 | as_of_date: 2026-09-06
-- question: Th4/2026 khach nhom than thiet mang ve bao nhieu doanh thu?
-- TYPE: number
-- result: 138500500
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND customer_group='thân thiết';

-- id: q_84ccc0e4f51d | index: 30 | as_of_date: 2026-09-06
-- question: Khach nhom than thiet 08/2026 mang ve may % tong doanh thu cua hang?
-- TYPE: percent
-- result: 21.15
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND is_valid=1 AND customer_group='thân thiết'), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_85b3a96e689b | index: 31 | as_of_date: 2026-09-06
-- question: 5/2025 nhom binh sua ban duoc tong cong bao nhieu tien?
-- TYPE: number
-- result: 63664000
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND category='bình sữa';

-- id: q_908ce2873a57 | index: 32 | as_of_date: 2026-09-06
-- question: Khách nào chi nhiều tiền nhất cho cửa hàng trong T5/2026?
-- TYPE: string
-- result: "Trịnh Quang Nhung"
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
ORDER BY SUM(amount) DESC,customer_id ASC
LIMIT 1;

-- id: q_914529f4d2e2 | index: 33 | as_of_date: 2026-07-28
-- question: Hqua có bnhiu đh?
-- TYPE: number
-- result: 33
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
WHERE day BETWEEN '2026-07-27' AND '2026-07-27' AND is_valid=1 AND 1=1;

-- id: q_9e6f314a5bd8 | index: 34 | as_of_date: 2026-07-31
-- question: 5 khach no nhieu nhat tinh den het ngay 31/07/2026 la ai, tung nguoi con no bao nhieu?
-- TYPE: table
-- result: {"columns": ["khach_hang", "so_tien_no"], "rows": [["Lý Cường Hạnh", 1723000], ["Từ Phong Ngân", 1658000], ["Lưu Anh Trung", 1328000], ["Dương Giang Hà - 0701 466 949", 1242000], ["Triệu Bảo Đức", 964668]]}
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
"payments" AS (
SELECT r."Mã đơn" AS "oid", CAST(r."Ngay thu" AS DATE) AS "day", r."So tien" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
),
debt AS (SELECT o.oid,o.day,o.customer_id,o.customer,o.total,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2026-07-31'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2026-07-31') AS INTEGER) AS age
FROM orders o
WHERE o.day<='2026-07-31' AND cancel=0 AND payment!='cod' AND channel NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace')) SELECT ANY_VALUE(customer) AS khach_hang,SUM(remaining) so_tien_no
FROM debt
WHERE remaining>0 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY so_tien_no DESC,customer_id
LIMIT 5;

-- id: q_a33f5513b520 | index: 35 | as_of_date: 2026-09-06
-- question: Doanh thu trung bình trên một đơn tháng 11/25 là bao nhiêu?
-- TYPE: number
-- result: 455768
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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

-- id: q_aacb2ba3f300 | index: 36 | as_of_date: 2026-09-06
-- question: nhờ xíu, th11/2025 wan mik thu hoi dc bnhiu tien công nợ tu khach mua chiu
-- TYPE: number
-- result: 41060916
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
"payments" AS (
SELECT r."Mã đơn" AS "oid", CAST(r."Ngay thu" AS DATE) AS "day", r."So tien" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
)
SELECT COALESCE(SUM(p.amount),0)
FROM payments p
JOIN orders o USING(oid)
WHERE o.cancel=0 AND o.payment='debt' AND p.day>o.day AND p.day BETWEEN '2025-11-01' AND '2025-11-30';

-- id: q_acb6a360a60d | index: 37 | as_of_date: 2026-01-15
-- question: Doanh thu của cửa hàng ngày hôm qua là bao nhiêu?
-- TYPE: number
-- result: 18425500
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-14' AND '2026-01-14' AND is_valid=1 AND 1=1;

-- id: q_ad5492b5897c | index: 38 | as_of_date: 2026-09-06
-- question: Tháng 6 năm 2025 tỉ lệ đơn huỷ là mấy % vậy?
-- TYPE: percent
-- result: 2.95
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND 1=1 AND cancel=1), b(v) AS (SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND 1=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_b36cb72072f1 | index: 39 | as_of_date: 2026-09-06
-- question: Thang 4 nam 2026 co bao nhieu don bi huy?
-- TYPE: number
-- result: 50
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND 1=1 AND cancel=1;

-- id: q_b61b5951799d | index: 40 | as_of_date: 2026-09-06
-- question: Trong th5/2026, nhóm ăn dặm đóng góp bao nhiêu phần trăm doanh thu cả cửa hàng?
-- TYPE: percent
-- result: 5.37
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND category='ăn dặm'), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_ba875ec0872f | index: 41 | as_of_date: 2026-09-06
-- question: Dthu th 8/26 tính tất cả bnhiu?
-- TYPE: number
-- result: 702007000
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND is_valid=1 AND 1=1;

-- id: q_bc879c2a6de5 | index: 42 | as_of_date: 2026-09-06
-- question: tíh tới ngày 6/9/2026, 3 khách nào đag nợ nhìu nhứt, mỗi ngừi kòn nợ bnhiu đó nghen
-- TYPE: table
-- result: {"columns": ["khach_hang", "so_tien_no"], "rows": [["Bùi Quang Quang - 0797 822 520", 1605000], ["Chung Châu Ngọc - 0357 004 211", 1601000], ["Trần Hoa Hoàng (0707632283)", 1284500]]}
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
"payments" AS (
SELECT r."Mã đơn" AS "oid", CAST(r."Ngay thu" AS DATE) AS "day", r."So tien" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
),
debt AS (SELECT o.oid,o.day,o.customer_id,o.customer,o.total,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2026-09-06'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2026-09-06') AS INTEGER) AS age
FROM orders o
WHERE o.day<='2026-09-06' AND cancel=0 AND payment!='cod' AND channel NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace')) SELECT ANY_VALUE(customer) AS khach_hang,SUM(remaining) so_tien_no
FROM debt
WHERE remaining>0 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY so_tien_no DESC,customer_id
LIMIT 3;

-- id: q_cb0b3be99b62 | index: 43 | as_of_date: 2026-09-06
-- question: Doanh thu tháng 7/2026 so với tháng 7 năm rồi tăng hay giảm mấy %?
-- TYPE: percent
-- result: 9.1
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_d1c95d7db2ae | index: 44 | as_of_date: 2025-10-05
-- question: Hqua bán đc mấy gói?
-- TYPE: number
-- result: 38
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-10-04' AND '2025-10-04' AND is_valid=1 AND unit='gói';

-- id: q_d27e2e7a44a6 | index: 45 | as_of_date: 2026-09-06
-- question: Tháng 1/2026 bán Hoa quả nghiền HiPPiS Organic 100g được bao nhiêu tiền?
-- TYPE: number
-- result: 1380000
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND product='Trái cây nghiền HiPPiS Organic 100g';

-- id: q_d2c646bb39ec | index: 46 | as_of_date: 2026-09-06
-- question: Tiền khách còn nợ đến hết 06/09/2026, nhiêu z?
-- TYPE: number
-- result: 20715673
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
"payments" AS (
SELECT r."Mã đơn" AS "oid", CAST(r."Ngay thu" AS DATE) AS "day", r."So tien" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
),
debt AS (SELECT o.oid,o.day,o.customer_id,o.customer,o.total,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2026-09-06'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2026-09-06') AS INTEGER) AS age
FROM orders o
WHERE o.day<='2026-09-06' AND cancel=0 AND payment!='cod' AND channel NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace')) SELECT COALESCE(SUM(remaining),0)
FROM debt
WHERE remaining>0;

-- id: q_d4ef0c5d0bb2 | index: 47 | as_of_date: 2026-09-06
-- question: Top 5 mat hang ban chay nhat th7/2025 la nhung mon nao?
-- TYPE: list
-- result: ["Khăn ướt Bobby không mùi 100 tờ", "Sữa pha sẵn GrowPLUS+ đỏ 110ml lốc 4", "Sữa tắm gội Johnson's Baby 500ml", "Tã dán Bobby size M 76 miếng", "Tã quần Huggies Dry size L 68 miếng"]
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 5;

-- id: q_d69464555c58 | index: 48 | as_of_date: 2025-11-17
-- question: Hom qua tiem len duoc may don vay?
-- TYPE: number
-- result: 35
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
WHERE day BETWEEN '2025-11-16' AND '2025-11-16' AND is_valid=1 AND 1=1;

-- id: q_d778fbbd804e | index: 49 | as_of_date: 2026-09-06
-- question: ua, dthu wan mik th7/2025 so vs thang trc do tang hay giam bn % the nhi
-- TYPE: percent
-- result: 6.39
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_d8da698d3e5d | index: 50 | as_of_date: 2026-09-06
-- question: Quy 2/2026 ban duoc bao nhieu don hang?
-- TYPE: number
-- result: 4267
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
WHERE day BETWEEN '2026-04-01' AND '2026-06-30' AND is_valid=1 AND 1=1;

-- id: q_e2bedb87cc3d | index: 51 | as_of_date: 2026-09-06
-- question: Tổng dthu quý 1/2026, bnhiu?
-- TYPE: number
-- result: 2509876000
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-03-31' AND is_valid=1 AND 1=1;

-- id: q_e848f74be11e | index: 52 | as_of_date: 2026-09-06
-- question: Trong tháng 4 năm 2026, sốp có doanh thu bao nhiêu tiền?
-- TYPE: number
-- result: 685147500
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1;

-- id: q_edf890b68dfd | index: 53 | as_of_date: 2026-05-18
-- question: Bữa qua tiệm có mấy đơn hen?
-- TYPE: number
-- result: 46
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
WHERE day BETWEEN '2026-05-17' AND '2026-05-17' AND is_valid=1 AND 1=1;

-- id: q_ef0073de2935 | index: 54 | as_of_date: 2026-09-06
-- question: 10/2025 tiệm mình thu được bao nhiêu doanh thu thế?
-- TYPE: number
-- result: 674966000
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1;

-- id: q_f7fcc8fad30b | index: 55 | as_of_date: 2025-11-26
-- question: Hnay được mấy đh rồi nhỉ?
-- TYPE: number
-- result: 37
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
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
WHERE day BETWEEN '2025-11-26' AND '2025-11-26' AND is_valid=1 AND 1=1;

-- id: q_fb290d8944ec | index: 56 | as_of_date: 2026-09-06
-- question: Trong thangs 7/2025, ngày bán đc nhiều tiền nhất là ngày naof?
-- TYPE: date
-- result: "2025-07-14"
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT day
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day ASC
LIMIT 1;

-- id: q_fbc812dde384 | index: 57 | as_of_date: 2026-09-06
-- question: Mặt hàng bán chạy nhất tháng 11 năm 2025 là gì thế?
-- TYPE: string
-- result: "Sữa pha sẵn GrowPLUS+ đỏ 110ml lốc 4"
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1 AND product!='Phí phục vụ'
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 1;

-- id: q_fc4223c66403 | index: 58 | as_of_date: 2026-09-06
-- question: Anh xem giúp em, tháng 12/2025 khách nhóm sỉ chiếm bao nhiêu phần trăm tổng doanh thu ạ?
-- TYPE: percent
-- result: 8.26
WITH "products" AS (
SELECT r."Mã vạch" AS "pid", r."ten_hang" AS "product", r."Nhóm hàng" AS "category", r."Đơn vị tính" AS "unit"
FROM "san_pham" r
WHERE TRUE
),
"_headers" AS (
SELECT r."Số CT" AS "oid", CAST(r."Date" AS DATE) AS "day", r."Mã thẻ" AS "customer_id", r."Thành tiền" AS "total", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Xử lý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned", r."Phương thức TT" AS "payment", r."Kênh đặt" AS "channel"
FROM "don_hang" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Loại khách" AS "customer_group", o.channel AS "channel", o.payment AS "payment", NULL AS "employee", NULL AS "staff_id", NULL AS "staff", NULL AS "hour", o.total AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", NULL AS "price", NULL AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", r."Mã bill" AS "oid", p.pid AS "pid", p.product AS "product", r."SL quy đổi" AS "qty", r."Cộng" AS "amount", o.day AS "day", o.customer_id AS "customer_id", c."Khách lẻ/sỉ" AS "customer", o.cancel AS "cancel", o.returned AS "returned"
FROM "chi_tiet_don" r
JOIN _headers o ON r."Mã bill"=o.oid
JOIN products p ON r."Mã H.hóa"=p.pid
LEFT JOIN "khach_hang" c ON o.customer_id=c."Mã khách"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND customer_group='sỉ'), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;
