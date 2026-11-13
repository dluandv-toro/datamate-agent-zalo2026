-- dev_003: DuckDB SQL over the tables exposed to the pipeline LLM.
-- Load with src.ingest.load_business(public_test, business_id, canon=False).
-- Every question is one standalone read-only SELECT/WITH.
-- CTEs normalize the original columns inside each query; no reference tables are required.
-- Schema sources: banhang_phieuthu, banhang_tonghop_2025_banhang_hanghoa, banhang_tonghop_2025_banhang_khachhang, banhang_tonghop_2025_banhang_donviquydoi, banhang_tonghop_2025_banhang_lichsugia, baocaoca, sotay_chiphi, sotay_nhaphang, ton_kho, calendar, banhang_tonghop_banhang_all

-- id: q_01ac0fc9f2a2 | index: 0 | as_of_date: 2026-08-18
-- question: Tuần rồi trung bình mổi đơn quán bán được nhiêu tiền vậy?
-- TYPE: number
-- result: 71724
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2026-08-10' AND '2026-08-16' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_06dfe652d857 | index: 1 | as_of_date: 2026-08-21
-- question: Lãi ròng của quán trong 10/2025 là bao nhiêu?
-- TYPE: number
-- result: -38326476
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"expenses" AS (
SELECT CAST(r."Ngày mua" AS DATE) AS "day", r."Tiền chi" AS "amount"
FROM "sotay_chiphi" r
WHERE TRUE
)
SELECT (SELECT COALESCE(SUM(amount-cost),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1)-COALESCE((SELECT SUM(amount)
FROM expenses
WHERE day BETWEEN '2025-10-01' AND '2025-10-31'),0);

-- id: q_07ceefc30333 | index: 2 | as_of_date: 2026-08-21
-- question: T4/2026 tính cả tháng thì sp nào lãi gộp nhiều nhất?
-- TYPE: string
-- result: "Cà phê sữa (M)"
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(amount-cost) DESC,pid ASC
LIMIT 1;

-- id: q_08b923f3c5c5 | index: 3 | as_of_date: 2026-08-21
-- question: Xem giúp mình tháng 12/2025, nhà cung cấp chính của cửa hàng là ai?
-- TYPE: string
-- result: "Cty Mai Hải"
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"imports" AS (
SELECT r."Số phiếu" AS "iid", p.pid AS "pid", CAST(r."Ngày nhập" AS DATE) AS "day", r."Thành tiền" AS "amount", r."SL nhập"*COALESCE(c."Bằng",1) AS "qty", r."Nhà cung cấp" AS "supplier", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Lưu ý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "sotay_nhaphang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Product" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "banhang_tonghop_2025_banhang_donviquydoi" c ON p.pid=c."Mã vạch" AND trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT nhập" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(c."Quy cách" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
)
SELECT supplier
FROM imports
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND cancel=0
GROUP BY supplier
ORDER BY COUNT(DISTINCT iid) DESC,supplier
LIMIT 1;

-- id: q_09542f67d04a | index: 4 | as_of_date: 2026-03-31
-- question: Dthu bình quân mỗi đơn tuần trước là bnhiu z?
-- TYPE: number
-- result: 71465
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2026-03-23' AND '2026-03-29' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_0cb6a1a6f1ef | index: 5 | as_of_date: 2026-08-21
-- question: Th6/2025 ai là khách mua nhiềuđơn nhất quán z?
-- TYPE: string
-- result: "Hứa Bảo Trung"
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY COUNT(*) DESC,customer_id
LIMIT 1;

-- id: q_101e84f9b702 | index: 6 | as_of_date: 2026-08-21
-- question: trog tháng 6 wán mik lãi gộp đc bnhiu dzạ 🤔
-- TYPE: number
-- result: 186355417
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount-cost),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1;

-- id: q_10a0c4fec3d2 | index: 7 | as_of_date: 2026-08-21
-- question: Từ th5/2025 đến th7/2025 dthu tháng sau có luôn hơn tháng trước hông?
-- TYPE: boolean
-- result: false
SELECT CAST(result AS BOOLEAN)
FROM (WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
m AS (SELECT '2025-05' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-06' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-07' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev
FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END
FROM x) q(result);

-- id: q_12d78074f059 | index: 8 | as_of_date: 2026-08-21
-- question: Khách nhóm thân thiết tháng 12/2025 mua trung bình bao nhiêu tiền hàng mỗi đơn?
-- TYPE: number
-- result: 73226
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND customer_group IN ('thân thiết')
GROUP BY oid);

-- id: q_1341cdede99a | index: 9 | as_of_date: 2026-08-21
-- question: T5/2025 co may mat hang nam trong it nhat 122 don khac nhau?
-- TYPE: number
-- result: 12
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT pid
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1 AND product!='Phí phục vụ'
GROUP BY pid
HAVING COUNT(DISTINCT oid)>=122);

-- id: q_1602cfcc7d42 | index: 10 | as_of_date: 2026-08-21
-- question: 3/2026 quán bán được mấy ly size M nè?
-- TYPE: number
-- result: 4233
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND LOWER(product) LIKE '%(m)';

-- id: q_16fc554b8db0 | index: 11 | as_of_date: 2026-08-21
-- question: Th7/2026 ca sáng có tổng cộng mấy đơn?
-- TYPE: number
-- result: 2130
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND hour BETWEEN 6 AND 13;

-- id: q_188436bf8db3 | index: 12 | as_of_date: 2026-08-21
-- question: Quý 2/2025 quán có tổng cộng bao nhiêu đơn hàng?
-- TYPE: number
-- result: 9586
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-06-30' AND is_valid=1 AND 1=1;

-- id: q_1a5c000274ee | index: 13 | as_of_date: 2025-11-09
-- question: Tuan nay quan ban duoc may don roi?
-- TYPE: number
-- result: 806
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-11-03' AND '2025-11-09' AND is_valid=1 AND 1=1;

-- id: q_1c0ec38b3d82 | index: 14 | as_of_date: 2026-08-21
-- question: Dịp Tết 2026 quán có doanh thu bao nhiêu thế?
-- TYPE: number
-- result: 84059600
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-10' AND '2026-02-26' AND is_valid=1 AND 1=1;

-- id: q_27b5996a5f4c | index: 15 | as_of_date: 2025-10-09
-- question: 7 ngay qua tinh ca hom nay ban duoc may don?
-- TYPE: number
-- result: 804
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-10-03' AND '2025-10-09' AND is_valid=1 AND 1=1;

-- id: q_28f2fdb96198 | index: 16 | as_of_date: 2026-08-21
-- question: Doanh thu của nhân viên mã NV005 tháng 3/2026 là bao nhiêu?
-- TYPE: number
-- result: 52972800
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND staff_id IN ('NV005');

-- id: q_29f0281751c0 | index: 17 | as_of_date: 2026-08-21
-- question: 7/25 nhóm nước ép chiếm mấy % dthu cả quán?
-- TYPE: percent
-- result: 6.08
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND category IN ('nước ép'))/NULLIF((SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1),0),2);

-- id: q_2c8d4481ca57 | index: 18 | as_of_date: 2026-08-21
-- question: Dịp Tết âm lịch 2026 so với 17 ngày trước Tết, dthu cao hay thấp hơn mấy %?
-- TYPE: percent
-- result: -43.65
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-10' AND '2026-02-26' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-24' AND '2026-02-09' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_2fba3cf485d7 | index: 19 | as_of_date: 2026-08-21
-- question: So với cùng tháng năm rồi, doanh thu tháng 5/2026 của quán thay đổi mấy %?
-- TYPE: percent
-- result: 20.38
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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

-- id: q_30934dcc3831 | index: 20 | as_of_date: 2026-02-18
-- question: Tu dau nam den hom nay quan ban duco bao nhieu tien roi z?
-- TYPE: number
-- result: 382563500
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-02-18' AND is_valid=1 AND 1=1;

-- id: q_30f08ce67f3e | index: 21 | as_of_date: 2026-08-21
-- question: check jum th6/2025 wan mik nhap hang cuar ncc nao nhiu tien nhut do ha
-- TYPE: string
-- result: "Cty Hà Sơn"
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"imports" AS (
SELECT r."Số phiếu" AS "iid", p.pid AS "pid", CAST(r."Ngày nhập" AS DATE) AS "day", r."Thành tiền" AS "amount", r."SL nhập"*COALESCE(c."Bằng",1) AS "qty", r."Nhà cung cấp" AS "supplier", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Lưu ý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "sotay_nhaphang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Product" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "banhang_tonghop_2025_banhang_donviquydoi" c ON p.pid=c."Mã vạch" AND trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT nhập" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(c."Quy cách" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
)
SELECT supplier
FROM imports
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND cancel=0
GROUP BY supplier
ORDER BY SUM(amount) DESC,supplier
LIMIT 1;

-- id: q_31ee2863c718 | index: 22 | as_of_date: 2026-03-24
-- question: Cho em hỏi từ đầu năm đến hết hôm nay quán đã có tổng cộng bao nhiêu đơn hàng ạ?
-- TYPE: number
-- result: 9245
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-03-24' AND is_valid=1 AND 1=1;

-- id: q_32201ceda2ad | index: 23 | as_of_date: 2026-08-21
-- question: Tổng dthu th3/2025 của quán là nhiêu z?
-- TYPE: number
-- result: 235759000
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND 1=1;

-- id: q_36f612a6b301 | index: 24 | as_of_date: 2026-08-21
-- question: Th4/2025 rieng ca chieu ban duoc tong bao nhieu tien vay?
-- TYPE: number
-- result: 97280000
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND is_valid=1 AND hour BETWEEN 14 AND 21;

-- id: q_373a4857ee55 | index: 25 | as_of_date: 2026-08-21
-- question: Thang 3 nam 2025 co may ngay quan ban duoc tu 7.600.000 dong tro len?
-- TYPE: number
-- result: 15
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
HAVING SUM(amount)>=7600000);

-- id: q_383e2d2f282a | index: 26 | as_of_date: 2026-08-21
-- question: T6/2025 mặt hàng mô cho lời nhiều nhất?
-- TYPE: string
-- result: "Trà đào cam sả (M)"
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
ORDER BY SUM(amount-cost) DESC,pid ASC
LIMIT 1;

-- id: q_38c42c83e2ff | index: 27 | as_of_date: 2026-08-21
-- question: Nhóm đá xay th5/2025 chiếm bao nhiêu phần trăm doanh thu của quán ạ?
-- TYPE: percent
-- result: 4.2
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND category IN ('đá xay'))/NULLIF((SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1),0),2);

-- id: q_39b7dafd15a3 | index: 28 | as_of_date: 2026-08-21
-- question: 5-2025 quan ban ra bao nhieu ly size L, cong het cac mon?
-- TYPE: number
-- result: 1801
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND LOWER(product) LIKE '%(l)';

-- id: q_3d231754f550 | index: 29 | as_of_date: 2026-08-21
-- question: So với tháng ngay trước đó, dthu th4/2026 lên xuống mấy % vậy?
-- TYPE: percent
-- result: -6.29
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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

-- id: q_3e30ac2f9cc9 | index: 30 | as_of_date: 2026-05-15
-- question: Đến hết ngày 15/05/2026, cửa hàng còn bao nhiêu khách hàng chưa trả hết nợ?
-- TYPE: number
-- result: 38
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2026-05-15'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2026-05-15') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-05-15') SELECT COUNT(DISTINCT customer_id)
FROM debt
WHERE remaining>0;

-- id: q_3f0d7d1b1eb1 | index: 31 | as_of_date: 2026-08-21
-- question: 9/2025 khach Ha Duy Trung no them bao nhieu tien, tra bot duoc bao nhieu?
-- TYPE: list
-- result: [36000, 12000]
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
)
SELECT COALESCE(SUM(GREATEST(o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day=o.day),0),0)),0)
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND o.day BETWEEN '2025-09-01' AND '2025-09-30' AND customer IN ('Hà Duy Trung - 0938 711 545')
UNION ALL SELECT COALESCE(SUM(p.amount),0)
FROM payments p
JOIN orders o USING(oid)
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2025-09-01' AND '2025-09-30' AND customer IN ('Hà Duy Trung - 0938 711 545');

-- id: q_403bdc83bc9c | index: 32 | as_of_date: 2026-05-12
-- question: Top 5 khách hàng có công nợ lớn nhất đến hết ngày 12/05/2026 và số nợ của từng người?
-- TYPE: table
-- result: {"columns": ["khach_hang", "so_tien_no"], "rows": [["Mai Loan Đạt", 157000], ["Chung Loan Hiếu (0907228085)", 138000], ["Tống Giang Ngọc - 0930 873 461", 135000], ["Trương Hoa Hùng", 123000], ["Lâm Hiếu Nam", 119000]]}
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2026-05-12'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2026-05-12') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-05-12') SELECT ANY_VALUE(customer) AS khach_hang,SUM(remaining) so_tien_no
FROM debt
WHERE remaining>0 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY so_tien_no DESC,customer_id
LIMIT 5;

-- id: q_4217e6c4305e | index: 33 | as_of_date: 2026-08-21
-- question: Th11/2025 Bánh tiramisu bán đc mấy cái?
-- TYPE: number
-- result: 84
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND product IN ('Bánh tiramisu');

-- id: q_42f82d1abde5 | index: 34 | as_of_date: 2026-08-21
-- question: Th1/2026 so don ca chieu cao hay thap hon ca sang bao nhieu %?
-- TYPE: percent
-- result: -19.87
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND hour BETWEEN 14 AND 21),b(v) AS (SELECT COUNT(*)
FROM orders
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_44f5bc574708 | index: 35 | as_of_date: 2026-04-22
-- question: Tinh den het ngay 22/04/2026, khach con no o cac don dat qua 7 ngay tong bao nhieu tien?
-- TYPE: number
-- result: 1134302
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2026-04-22'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2026-04-22') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-04-22') SELECT COALESCE(SUM(remaining),0)
FROM debt
WHERE remaining>0 AND age>7;

-- id: q_45d6cbc135b3 | index: 36 | as_of_date: 2026-08-21
-- question: Từ hồi Trà vải (L) lên giá 47.000đ, so 30 ngày kể từ ngày đổi giá với 30 ngày trước đó, trung bình mỗi ngày số ly bán ra tăng hay giảm bao nhiêu %?
-- TYPE: percent
-- result: -3.6
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"price_history" AS (
SELECT r."Mã H.hóa" AS "pid", CAST(r."Ngày áp dụng" AS DATE) AS "day", r."Giá mới" AS "price", r."Giá cũ" AS "old"
FROM "banhang_tonghop_2025_banhang_lichsugia" r
WHERE TRUE
),
change(d) AS (SELECT MIN(day)
FROM price_history
JOIN products USING(pid)
WHERE price=47000 AND price>old AND product IN ('Trà vải (L)')),q AS (SELECT SUM(CASE WHEN day>=d AND day<(CAST(d AS DATE) + INTERVAL '30 days') THEN qty ELSE 0 END) AS after_qty,SUM(CASE WHEN day>=(CAST(d AS DATE) - INTERVAL '30 days') AND day<d THEN qty ELSE 0 END) AS before_qty
FROM sales,change
WHERE is_valid=1 AND product IN ('Trà vải (L)')) SELECT ROUND(100.0*(after_qty-before_qty)/NULLIF(before_qty,0),2)
FROM q;

-- id: q_4809f845893d | index: 37 | as_of_date: 2026-08-21
-- question: Tháng 10/2025 có mấy bữa quán bán được từ 9.100.000 đồng trở lên?
-- TYPE: number
-- result: 5
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT day
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1
GROUP BY day
HAVING SUM(amount)>=9100000);

-- id: q_481f40acc2f3 | index: 38 | as_of_date: 2026-08-21
-- question: Lai gop th6/2025 duoc bao nhieu z?
-- TYPE: number
-- result: 164406262
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount-cost),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1;

-- id: q_49286a4905a7 | index: 39 | as_of_date: 2026-08-21
-- question: Dthu th 7/26 được nhiêu z?
-- TYPE: number
-- result: 269637400
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND 1=1;

-- id: q_49f27251c376 | index: 40 | as_of_date: 2026-04-03
-- question: 30 ngày gần nhất doanh thu được bao nhiêu?
-- TYPE: number
-- result: 266992100
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-05' AND '2026-04-03' AND is_valid=1 AND 1=1;

-- id: q_4b260819febf | index: 41 | as_of_date: 2026-08-21
-- question: Trong T5/2025, trung bình một đơn có doanh thu bao nhiêu?
-- TYPE: number
-- result: 70872
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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

-- id: q_4c849b6df27d | index: 42 | as_of_date: 2026-08-21
-- question: Có bao nhiêu khách mua từ 9 đơn trở lên trong th12/2025 z?
-- TYPE: number
-- result: 133
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
WHERE n>=9;

-- id: q_50152c2cebd6 | index: 43 | as_of_date: 2026-05-03
-- question: Đầu năm tới chừ quán được tổng cộng mấy đơn rồi?
-- TYPE: number
-- result: 14097
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-05-03' AND is_valid=1 AND 1=1;

-- id: q_51ba2dc4fd49 | index: 44 | as_of_date: 2025-12-09
-- question: Tuần trước doanh thu bình quân mỗi đơn hàng là bao nhiêu?
-- TYPE: number
-- result: 71510
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-07' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_54e2a0754e8b | index: 45 | as_of_date: 2026-08-21
-- question: Tháng 1/2026 nhóm cà phê bán được bao nhiêu ly?
-- TYPE: number
-- result: 2507
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND category IN ('cà phê');

-- id: q_596f5cfa121c | index: 46 | as_of_date: 2026-08-21
-- question: Tháng 5/2026 bán Cà phê muối (M) được bao nhiêu tiền?
-- TYPE: number
-- result: 6288000
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND product IN ('Cà phê muối (M)');

-- id: q_59b28582f30e | index: 47 | as_of_date: 2025-07-06
-- question: Đến ngày 06/07/2025 tiền khách còn nợ chia theo tuổi nợ 0–7, 8–15 và trên 15 ngày thì mỗi nhóm nhiêu z?
-- TYPE: list
-- result: [382834, 387167, 357338]
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2025-07-06'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2025-07-06') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-07-06') SELECT COALESCE(SUM(CASE WHEN age BETWEEN 0 AND 7 THEN remaining ELSE 0 END),0)
FROM debt
WHERE remaining>0
UNION ALL SELECT COALESCE(SUM(CASE WHEN age BETWEEN 8 AND 15 THEN remaining ELSE 0 END),0)
FROM debt
WHERE remaining>0
UNION ALL SELECT COALESCE(SUM(CASE WHEN age>15 THEN remaining ELSE 0 END),0)
FROM debt
WHERE remaining>0;

-- id: q_5d05956fc827 | index: 48 | as_of_date: 2026-08-21
-- question: Dthu ca chiều 3-2026 cao hay thấp hơn ca sáng bnhiu %?
-- TYPE: percent
-- result: -22.31
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND hour BETWEEN 14 AND 21),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_5f2d481dc5d4 | index: 49 | as_of_date: 2025-12-09
-- question: Từ đầu tháng này đến hết hôm nay, doanh thu thay đổi bao nhiêu % so với cùng kỳ tháng trước?
-- TYPE: percent
-- result: -7.46
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-09' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-09' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_6022f2c64913 | index: 50 | as_of_date: 2026-08-21
-- question: Tháng 7/26 trừ hết chi phí quán còn lãi ròng bnhiu?
-- TYPE: number
-- result: 35550243
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"expenses" AS (
SELECT CAST(r."Ngày mua" AS DATE) AS "day", r."Tiền chi" AS "amount"
FROM "sotay_chiphi" r
WHERE TRUE
)
SELECT (SELECT COALESCE(SUM(amount-cost),0)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND 1=1)-COALESCE((SELECT SUM(amount)
FROM expenses
WHERE day BETWEEN '2026-07-01' AND '2026-07-31'),0);

-- id: q_62010007db00 | index: 51 | as_of_date: 2026-08-21
-- question: Dthu th4, th5, th6 mỗi tháng được nhiêu z?
-- TYPE: list
-- result: [256904000, 276590900, 263459400]
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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

-- id: q_6396e1b202a6 | index: 52 | as_of_date: 2026-08-21
-- question: Dthu th7, th8, th9/2025 lan luot moi thang bao nhieu?
-- TYPE: list
-- result: [231948500, 239084500, 243796000]
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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

-- id: q_63cf15f33b1c | index: 53 | as_of_date: 2026-08-21
-- question: Tháng 11 năm 2025, nhóm sinh tố có mặt hàng nào bán được nhiều ly nhất?
-- TYPE: string
-- result: "Sinh tố xoài (M)"
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND category IN ('sinh tố') AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 1;

-- id: q_64045044c253 | index: 54 | as_of_date: 2026-08-21
-- question: Th 3/25 quan ban ra bao nhieu cai Banh croissant?
-- TYPE: number
-- result: 112
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND product IN ('Bánh croissant');

-- id: q_656e9a89ca5d | index: 55 | as_of_date: 2026-08-21
-- question: Khach mua tu 12 don tro len trong thang 12 nam 2025, dem duoc bao nhieu nguoi?
-- TYPE: number
-- result: 52
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
WHERE n>=12;

-- id: q_65b2eba9c91c | index: 56 | as_of_date: 2026-08-21
-- question: Laix gộp 5/2025 bnhiu?
-- TYPE: number
-- result: 161231084
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount-cost),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1;

-- id: q_665fbfdbfb70 | index: 57 | as_of_date: 2026-08-21
-- question: Đơn bán tại quầy tháng ni, doanh thu mấy đồng?
-- TYPE: number
-- result: 176417900
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-21' AND is_valid=1 AND channel IN ('store');

-- id: q_6779a7bd2b29 | index: 58 | as_of_date: 2026-08-21
-- question: Trong nhửng khách có mua tháng 9/2025, khách mua ít nhất 12 đơn chiếm bao nhiêu phần trăm?
-- TYPE: percent
-- result: 24.09
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT ROUND(100.0*SUM(CASE WHEN n>=12 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2)
FROM (SELECT customer_id,COUNT(*) n
FROM orders
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id);

-- id: q_6a752a1d37b5 | index: 59 | as_of_date: 2026-08-21
-- question: Tháng 2/2026 trong nhóm bánh, mặt hàng nào bán được nhiều tiền nhất?
-- TYPE: string
-- result: "Bánh tiramisu"
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND category IN ('bánh') AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(amount) DESC,pid ASC
LIMIT 1;

-- id: q_6e929cf36203 | index: 60 | as_of_date: 2026-08-21
-- question: Khách trung thực nhất tháng 10/2025 là ai?
-- TYPE: unanswerable
-- unanswerable: Không có đánh giá tính trung thực của khách.

-- id: q_6eb11974483f | index: 61 | as_of_date: 2026-04-12
-- question: Dthu năm nay tính từ ngày 1/1 đến hết hnay là bao nhiêu?
-- TYPE: number
-- result: 817879400
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-04-12' AND is_valid=1 AND 1=1;

-- id: q_715e82ce7602 | index: 62 | as_of_date: 2026-07-11
-- question: Tính đến hết 11/07/2026, đơn đặt hơn 7 ngày khách chưa trả xong còn nợ quán bnhiu?
-- TYPE: number
-- result: 1196905
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2026-07-11'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2026-07-11') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-07-11') SELECT COALESCE(SUM(remaining),0)
FROM debt
WHERE remaining>0 AND age>7;

-- id: q_7470c487f115 | index: 63 | as_of_date: 2026-08-21
-- question: Khách Lưu Sơn Hằng tháng 10 năm 2025 nợ thêm bnhiu, trả đc bnhiu? Cho số nợ thêm trước rồi số trả được.
-- TYPE: list
-- result: [14000, 31000]
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
)
SELECT COALESCE(SUM(GREATEST(o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day=o.day),0),0)),0)
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND o.day BETWEEN '2025-10-01' AND '2025-10-31' AND customer IN ('Lưu Sơn Hằng')
UNION ALL SELECT COALESCE(SUM(p.amount),0)
FROM payments p
JOIN orders o USING(oid)
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2025-10-01' AND '2025-10-31' AND customer IN ('Lưu Sơn Hằng');

-- id: q_7584b6b0ebbb | index: 64 | as_of_date: 2026-08-21
-- question: Dthu th8, th9, th10/2025 có tăng liên tục hông?
-- TYPE: boolean
-- result: true
SELECT CAST(result AS BOOLEAN)
FROM (WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
m AS (SELECT '2025-08' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-09' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-10' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev
FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END
FROM x) q(result);

-- id: q_77264ae59960 | index: 65 | as_of_date: 2026-08-21
-- question: Trong tháng 7/2025 quán thu được bao nhiêu tiền khách trả bớt nợ cho các đơn mua thiếu?
-- TYPE: number
-- result: 1944503
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
)
SELECT COALESCE(SUM(p.amount),0)
FROM payments p
JOIN orders o USING(oid)
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2025-07-01' AND '2025-07-31';

-- id: q_77ce65543f25 | index: 66 | as_of_date: 2026-08-21
-- question: T12/2025 dthu trung bình mỗi đơn bnhiu?
-- TYPE: number
-- result: 71760
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_780126890512 | index: 67 | as_of_date: 2026-08-21
-- question: 7-2025 quán có mấy khách mua từ 11 đơn trở lên nhỉ?
-- TYPE: number
-- result: 65
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id)
WHERE n>=11;

-- id: q_78360acadac0 | index: 68 | as_of_date: 2026-08-21
-- question: 7/2026 có bnhiu ngày dthu đạt từ 8.900.000 đồng trở lên?
-- TYPE: number
-- result: 13
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT day
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND 1=1
GROUP BY day
HAVING SUM(amount)>=8900000);

-- id: q_78a7454fde5d | index: 69 | as_of_date: 2025-12-19
-- question: Từ đầu tháng này tới hết hôm nay, tiền bán so cùng kỳ tháng trước lên hay xuống mấy % z?
-- TYPE: percent
-- result: -0.9
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-19' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-19' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_7ab1e13137e3 | index: 70 | as_of_date: 2026-06-17
-- question: Nợ còn lại đến ngày 17/06/2026, tách theo tuổi nợ 0–7, 8–15 và trên 15 ngày, mỗi nhóm bnhiu tiền?
-- TYPE: list
-- result: [325500, 295834, 277502]
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2026-06-17'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2026-06-17') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-06-17') SELECT COALESCE(SUM(CASE WHEN age BETWEEN 0 AND 7 THEN remaining ELSE 0 END),0)
FROM debt
WHERE remaining>0
UNION ALL SELECT COALESCE(SUM(CASE WHEN age BETWEEN 8 AND 15 THEN remaining ELSE 0 END),0)
FROM debt
WHERE remaining>0
UNION ALL SELECT COALESCE(SUM(CASE WHEN age>15 THEN remaining ELSE 0 END),0)
FROM debt
WHERE remaining>0;

-- id: q_7d4d7cb3aa73 | index: 71 | as_of_date: 2026-02-14
-- question: Tính luôn hnay thì 7 ngày gần nhất quán có bnhiu đơn z?
-- TYPE: number
-- result: 617
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2026-02-08' AND '2026-02-14' AND is_valid=1 AND 1=1;

-- id: q_7d7ea7cccf26 | index: 72 | as_of_date: 2026-06-12
-- question: Top 3 khách hàng có công nợ lớn nhất đến hết ngày 12/06/2026 và số nợ của từng người?
-- TYPE: table
-- result: {"columns": ["khach_hang", "so_tien_no"], "rows": [["Đoàn Hùng Minh", 181834], ["Từ Giang Khoa 0904364605", 147834], ["Lý Khánh Thảo - 0794 120 182", 129000]]}
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2026-06-12'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2026-06-12') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-06-12') SELECT ANY_VALUE(customer) AS khach_hang,SUM(remaining) so_tien_no
FROM debt
WHERE remaining>0 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY so_tien_no DESC,customer_id
LIMIT 3;

-- id: q_82bbd52c42dc | index: 73 | as_of_date: 2026-08-21
-- question: Nhân viên mã NV001 tháng này bán được tổng cộng bao nhiêu tiền?
-- TYPE: number
-- result: 43875000
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-21' AND is_valid=1 AND staff_id IN ('NV001');

-- id: q_84201f553dff | index: 74 | as_of_date: 2026-08-21
-- question: Tháng 2 năm 2026 có bnhiu đơn bị huỷ z?
-- TYPE: number
-- result: 51
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND 1=1;

-- id: q_848a1bcdb5f9 | index: 75 | as_of_date: 2026-08-21
-- question: Tháng 9/2025 số đơn có mua hàng nhóm trà là bao nhiêu?
-- TYPE: number
-- result: 938
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND category IN ('trà');

-- id: q_84edb29b003b | index: 76 | as_of_date: 2026-08-21
-- question: T3/2025 trong so khach da mua, khach mua tu 11 don tro len chiem bao nhieu %?
-- TYPE: percent
-- result: 30.45
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT ROUND(100.0*SUM(CASE WHEN n>=11 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2)
FROM (SELECT customer_id,COUNT(*) n
FROM orders
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id);

-- id: q_8df7e247960b | index: 77 | as_of_date: 2026-08-21
-- question: Doanh thu tháng 4/2026 so với cùng kỳ năm ngoái thay đổi bao nhiêu phần trăm?
-- TYPE: percent
-- result: 20.46
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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

-- id: q_8ee6eb9187d0 | index: 78 | as_of_date: 2026-08-21
-- question: Trong th8/2025, đơn có doanh thu từ 52.000đ trở lên đếm được mấy đơn vậy?
-- TYPE: number
-- result: 1718
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
HAVING SUM(amount)>=52000);

-- id: q_900c545f4ed7 | index: 79 | as_of_date: 2026-08-21
-- question: 07/2026 doanh thu binh quan 1 don dc bao nhieu
-- TYPE: number
-- result: 71731
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_9142ba5ec94a | index: 80 | as_of_date: 2025-08-08
-- question: xem jup mik, dthu shop mk tu mung 1 toi het hom nay so vs cung ky thang trc cao hay thap hon bnhiu %
-- TYPE: percent
-- result: -4.82
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-08' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-08' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_92353891a456 | index: 81 | as_of_date: 2026-08-21
-- question: Dthu ca sáng tháng 3 năm 2025 đc bnhiu z?
-- TYPE: number
-- result: 129276000
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-03-01' AND '2025-03-31' AND is_valid=1 AND hour BETWEEN 6 AND 13;

-- id: q_929a9dcb0a38 | index: 82 | as_of_date: 2026-08-21
-- question: Trong tháng 9 năm 2025, các mặt hàng nhóm trà sữa bán ra tổng cộng bao nhiêu ly?
-- TYPE: number
-- result: 1101
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND category IN ('trà sữa');

-- id: q_935d887c9cd9 | index: 83 | as_of_date: 2025-07-16
-- question: Tính đến hết ngày 16/07/2025, có bao nhiêu khách còn nợ cửa hàng?
-- TYPE: number
-- result: 19
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2025-07-16'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2025-07-16') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-07-16') SELECT COUNT(DISTINCT customer_id)
FROM debt
WHERE remaining>0;

-- id: q_93ff6d28c50b | index: 84 | as_of_date: 2025-06-09
-- question: ad ơi tíh tới hết ngày 9/6/2025 á, tien khach kòn nợ o nhug don dat hon 7 ngay chua tra het la bnhiu
-- TYPE: number
-- result: 704836
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2025-06-09'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2025-06-09') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-06-09') SELECT COALESCE(SUM(remaining),0)
FROM debt
WHERE remaining>0 AND age>7;

-- id: q_94cca7f32768 | index: 85 | as_of_date: 2026-08-21
-- question: Th5/2026 có bnhiu món góp mặt trong ít nhất 152 đơn?
-- TYPE: number
-- result: 10
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT pid
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1 AND product!='Phí phục vụ'
GROUP BY pid
HAVING COUNT(DISTINCT oid)>=152);

-- id: q_99045ceea1f1 | index: 86 | as_of_date: 2026-08-21
-- question: Dthu 3 thang 11/2025, 12/2025, 1/2026 co tang lien tuc ko?
-- TYPE: boolean
-- result: true
SELECT CAST(result AS BOOLEAN)
FROM (WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
m AS (SELECT '2025-11' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-12' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-01' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1) v),x AS (SELECT v,LAG(v) OVER(ORDER BY month) prev
FROM m) SELECT CASE WHEN SUM(CASE WHEN prev IS NOT NULL AND v<=prev THEN 1 ELSE 0 END)=0 THEN 1 ELSE 0 END
FROM x) q(result);

-- id: q_9956cc60cbb1 | index: 87 | as_of_date: 2026-08-21
-- question: Th 11/25 doanh thu tang hay giam bao nhieu % so voi thang truoc?
-- TYPE: percent
-- result: -3.67
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_9ff971a2b435 | index: 88 | as_of_date: 2026-08-21
-- question: Th5/2025 có bnhiu đơn tiền hàng từ 130.000đ trở lên?
-- TYPE: number
-- result: 325
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT oid
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1
GROUP BY oid
HAVING SUM(amount)>=130000);

-- id: q_a420c0b8ca8a | index: 89 | as_of_date: 2026-02-10
-- question: Doanh thu từ đầu năm tới hết hôm nay là bao nhiêu?
-- TYPE: number
-- result: 342232500
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-02-10' AND is_valid=1 AND 1=1;

-- id: q_a57177cbc6da | index: 90 | as_of_date: 2026-03-20
-- question: 30 ngày qua kể cả hôm nay dthu đc bnhiu?
-- TYPE: number
-- result: 237244800
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-19' AND '2026-03-20' AND is_valid=1 AND 1=1;

-- id: q_a897b21c864d | index: 91 | as_of_date: 2026-08-21
-- question: T9/2025 có mấy đơn khách trả lại vì gọi nhầm món?
-- TYPE: unanswerable
-- unanswerable: Không có lý do trả hàng trong dữ liệu phát hành.

-- id: q_aa47ce3a127a | index: 92 | as_of_date: 2026-04-05
-- question: Tinh den het ngay 05/04/2026, no con lai xep theo 3 nhom tuoi no 0–7 ngay, 8–15 ngay, tren 15 ngay thi tung nhom bao nhieu tien?
-- TYPE: list
-- result: [449900, 448500, 437072]
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2026-04-05'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2026-04-05') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-04-05') SELECT COALESCE(SUM(CASE WHEN age BETWEEN 0 AND 7 THEN remaining ELSE 0 END),0)
FROM debt
WHERE remaining>0
UNION ALL SELECT COALESCE(SUM(CASE WHEN age BETWEEN 8 AND 15 THEN remaining ELSE 0 END),0)
FROM debt
WHERE remaining>0
UNION ALL SELECT COALESCE(SUM(CASE WHEN age>15 THEN remaining ELSE 0 END),0)
FROM debt
WHERE remaining>0;

-- id: q_b0ce2336c79b | index: 93 | as_of_date: 2026-08-21
-- question: 2-2026 tong doanh thu duoc bao nheiu?
-- TYPE: number
-- result: 178099600
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1;

-- id: q_b40a1380b99c | index: 94 | as_of_date: 2026-08-21
-- question: Khách mua từ 12 đơn trở lên T4/2026, chiếm bnhiu % số khách có mua tháng đó?
-- TYPE: percent
-- result: 27.73
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT ROUND(100.0*SUM(CASE WHEN n>=12 THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2)
FROM (SELECT customer_id,COUNT(*) n
FROM orders
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id);

-- id: q_b4171cc74531 | index: 95 | as_of_date: 2026-08-21
-- question: nhờ xíu nha, trog th3/2026 shop mik banh croissant nhập zìa tru so ban ra thi dc bnhiu cai luôn đi e
-- TYPE: number
-- result: 23
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"imports" AS (
SELECT r."Số phiếu" AS "iid", p.pid AS "pid", CAST(r."Ngày nhập" AS DATE) AS "day", r."Thành tiền" AS "amount", r."SL nhập"*COALESCE(c."Bằng",1) AS "qty", r."Nhà cung cấp" AS "supplier", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Lưu ý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "sotay_nhaphang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Product" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "banhang_tonghop_2025_banhang_donviquydoi" c ON p.pid=c."Mã vạch" AND trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT nhập" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(c."Quy cách" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
)
SELECT (SELECT COALESCE(SUM(qty),0)
FROM imports
JOIN products USING(pid)
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND cancel=0 AND product IN ('Bánh croissant'))-(SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND product IN ('Bánh croissant'));

-- id: q_b4ad3b8d023f | index: 96 | as_of_date: 2026-08-21
-- question: Tháng 9/2025 mặt hàng Topping Thạch cà phê bán được tổng cộng bao nhiêu phần?
-- TYPE: number
-- result: 114
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND product IN ('Topping Thạch cà phê');

-- id: q_b53e7cf12ac2 | index: 97 | as_of_date: 2026-08-21
-- question: Tháng 7/2025 top 5 hàng bán chạy nhất là gì?
-- TYPE: list
-- result: ["Cà phê sữa (M)", "Trà đào cam sả (M)", "Cà phê đen (M)", "Trà sữa trân châu (M)", "Bạc xỉu (M)"]
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 5;

-- id: q_b5e65648c9dc | index: 98 | as_of_date: 2026-08-21
-- question: Th5/2026 khách huỷ đơn chủ yếu vì sao z?
-- TYPE: unanswerable
-- unanswerable: Không có lý do huỷ đơn trong dữ liệu phát hành.

-- id: q_b621b30b4b22 | index: 99 | as_of_date: 2026-08-21
-- question: Th nay khach tra no cho quan duoc bnhiu tien roi?
-- TYPE: number
-- result: 1368009
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
)
SELECT COALESCE(SUM(p.amount),0)
FROM payments p
JOIN orders o USING(oid)
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2026-08-01' AND '2026-08-21';

-- id: q_b7bc96270d9f | index: 100 | as_of_date: 2025-07-02
-- question: Đến hết ngày 02/07/2025, số khách còn công nợ với cửa hàng là bao nhiêu?
-- TYPE: number
-- result: 31
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2025-07-02'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2025-07-02') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-07-02') SELECT COUNT(DISTINCT customer_id)
FROM debt
WHERE remaining>0;

-- id: q_b88ec465ade3 | index: 101 | as_of_date: 2026-08-21
-- question: Th7/2025 có mấy món có mặt trong ít nhất 128 đơn vậy?
-- TYPE: number
-- result: 12
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
HAVING COUNT(DISTINCT oid)>=128);

-- id: q_ba2fc11fac40 | index: 102 | as_of_date: 2026-08-21
-- question: Dthu khách nhóm thân thiết 08/2025, nhiêu z?
-- TYPE: number
-- result: 39571500
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND customer_group IN ('thân thiết');

-- id: q_bfbe25641230 | index: 103 | as_of_date: 2026-08-21
-- question: 06/2026 khach tra bot no mua chiu duoc bnhiu tien?
-- TYPE: number
-- result: 3100314
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
)
SELECT COALESCE(SUM(p.amount),0)
FROM payments p
JOIN orders o USING(oid)
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2026-06-01' AND '2026-06-30';

-- id: q_c28a03d7a959 | index: 104 | as_of_date: 2025-06-23
-- question: Tính luôn hôm nay thì 7 ngày gần nhất quán bán ra được bao nhiêu ly z?
-- TYPE: number
-- result: 1285
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-06-17' AND '2025-06-23' AND is_valid=1 AND unit IN ('ly');

-- id: q_c4eef10ab4ae | index: 105 | as_of_date: 2026-08-21
-- question: 1-2026 món nào đem về lãi gộp cao nhất?
-- TYPE: string
-- result: "Cà phê sữa (M)"
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(amount-cost) DESC,pid ASC
LIMIT 1;

-- id: q_c810dcd56aa3 | index: 106 | as_of_date: 2026-08-21
-- question: Sau lần tăng giá Topping Thạch cà phê lên 7.400 đồng, số phần bán ra trong 30 ngày kể từ ngày tăng thay đổi bao nhiêu % so với 30 ngày liền trước?
-- TYPE: percent
-- result: 8.6
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"price_history" AS (
SELECT r."Mã H.hóa" AS "pid", CAST(r."Ngày áp dụng" AS DATE) AS "day", r."Giá mới" AS "price", r."Giá cũ" AS "old"
FROM "banhang_tonghop_2025_banhang_lichsugia" r
WHERE TRUE
),
change(d) AS (SELECT MIN(day)
FROM price_history
JOIN products USING(pid)
WHERE price=7400 AND price>old AND product IN ('Topping Thạch cà phê')),q AS (SELECT SUM(CASE WHEN day>=d AND day<(CAST(d AS DATE) + INTERVAL '30 days') THEN qty ELSE 0 END) AS after_qty,SUM(CASE WHEN day>=(CAST(d AS DATE) - INTERVAL '30 days') AND day<d THEN qty ELSE 0 END) AS before_qty
FROM sales,change
WHERE is_valid=1 AND product IN ('Topping Thạch cà phê')) SELECT ROUND(100.0*(after_qty-before_qty)/NULLIF(before_qty,0),2)
FROM q;

-- id: q_ca1e5f9e682b | index: 107 | as_of_date: 2026-08-21
-- question: Giửa tháng 3/2025, tháng 4/2025 và tháng 5/2025, tháng nào quán có doanh thu cao nhất ạ?
-- TYPE: date
-- result: "2025-03"
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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

-- id: q_cbf274008dc9 | index: 108 | as_of_date: 2026-08-21
-- question: T1/2026 tới T3/2026, tháng nào quán bán đc nhiều tiền nhất?
-- TYPE: date
-- result: "2026-03"
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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

-- id: q_cda272637d58 | index: 109 | as_of_date: 2026-08-21
-- question: Tháng này doanh thu các đơn trả bằng chuyển khoản được bao nhiêu?
-- TYPE: number
-- result: 67001700
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-21' AND is_valid=1 AND payment IN ('Chuyển khoản');

-- id: q_ce16270f4c20 | index: 110 | as_of_date: 2025-12-27
-- question: 30 ngay gan nhat quan ban duoc tat ca bao nheiu ly?
-- TYPE: number
-- result: 5868
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-11-28' AND '2025-12-27' AND is_valid=1 AND unit IN ('ly');

-- id: q_ce8675d1ef06 | index: 111 | as_of_date: 2026-08-21
-- question: Chênh lệch nhập trừ bán Bánh tiramisu T10/2025 là bao nhiêu cái?
-- TYPE: number
-- result: -34
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"imports" AS (
SELECT r."Số phiếu" AS "iid", p.pid AS "pid", CAST(r."Ngày nhập" AS DATE) AS "day", r."Thành tiền" AS "amount", r."SL nhập"*COALESCE(c."Bằng",1) AS "qty", r."Nhà cung cấp" AS "supplier", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Lưu ý" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "sotay_nhaphang" r
JOIN products p ON trim(regexp_replace(replace(strip_accents(lower(CAST(r."Product" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.product AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "banhang_tonghop_2025_banhang_donviquydoi" c ON p.pid=c."Mã vạch" AND trim(regexp_replace(replace(strip_accents(lower(CAST(r."ĐVT nhập" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(c."Quy cách" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
WHERE TRUE
)
SELECT (SELECT COALESCE(SUM(qty),0)
FROM imports
JOIN products USING(pid)
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND cancel=0 AND product IN ('Bánh tiramisu'))-(SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND product IN ('Bánh tiramisu'));

-- id: q_cf5c5dac1b20 | index: 112 | as_of_date: 2026-08-21
-- question: Tháng 7/2026 bán Topping Trân châu đen được bao nhiêu tiền?
-- TYPE: number
-- result: 1295000
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND product IN ('Topping Trân châu đen');

-- id: q_d5d84e9e6570 | index: 113 | as_of_date: 2026-08-21
-- question: 11-2025 nhóm trà bán đc bnhiu tiền?
-- TYPE: number
-- result: 48971000
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND category IN ('trà');

-- id: q_dd2362109dd4 | index: 114 | as_of_date: 2026-08-21
-- question: Từ khi Bạc xỉu (M) lên 35.000 đồng/ly, 14 ngày đầu bán nhiều hay ít ly hơn 14 ngày liền trước mấy % z?
-- TYPE: percent
-- result: -9.24
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"price_history" AS (
SELECT r."Mã H.hóa" AS "pid", CAST(r."Ngày áp dụng" AS DATE) AS "day", r."Giá mới" AS "price", r."Giá cũ" AS "old"
FROM "banhang_tonghop_2025_banhang_lichsugia" r
WHERE TRUE
),
change(d) AS (SELECT MIN(day)
FROM price_history
JOIN products USING(pid)
WHERE price=35000 AND price>old AND product IN ('Bạc xỉu (M)')),q AS (SELECT SUM(CASE WHEN day>=d AND day<(CAST(d AS DATE) + INTERVAL '14 days') THEN qty ELSE 0 END) AS after_qty,SUM(CASE WHEN day>=(CAST(d AS DATE) - INTERVAL '14 days') AND day<d THEN qty ELSE 0 END) AS before_qty
FROM sales,change
WHERE is_valid=1 AND product IN ('Bạc xỉu (M)')) SELECT ROUND(100.0*(after_qty-before_qty)/NULLIF(before_qty,0),2)
FROM q;

-- id: q_de25e5a7e1c6 | index: 115 | as_of_date: 2025-06-28
-- question: Tuần này doanh thu được bao nhiêu?
-- TYPE: number
-- result: 44290000
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-23' AND '2025-06-28' AND is_valid=1 AND 1=1;

-- id: q_e0e7974d6923 | index: 116 | as_of_date: 2026-08-21
-- question: Th4/2025 dthu hơn hay kém tháng trước mấy %?
-- TYPE: percent
-- result: -9.54
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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

-- id: q_e47610290a38 | index: 117 | as_of_date: 2026-05-16
-- question: Top năm món bán chayj nhất tuần này là những món nào?
-- TYPE: list
-- result: ["Trà đào cam sả (M)", "Cà phê sữa (M)", "Trà sữa trân châu (M)", "Cà phê đen (M)", "Nước ép cam (M)"]
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-05-11' AND '2026-05-16' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 5;

-- id: q_e4f0a9bdf74b | index: 118 | as_of_date: 2026-08-21
-- question: Dip Tet 2026 hang ban nhieu nhat la hang chi?
-- TYPE: string
-- result: "Cà phê sữa (M)"
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-02-10' AND '2026-02-26' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 1;

-- id: q_e768afaaf811 | index: 119 | as_of_date: 2026-08-21
-- question: Doanh thu cao nhất rơi vào tháng nào trong 3 tháng từ th12/2025 đến th2/2026?
-- TYPE: date
-- result: "2026-01"
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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

-- id: q_ef01edd61255 | index: 120 | as_of_date: 2026-08-21
-- question: Tháng ba quán có tất cả bao nhiêu đơn bị huỷ thế?
-- TYPE: number
-- result: 88
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND 1=1;

-- id: q_effb17cba303 | index: 121 | as_of_date: 2026-08-21
-- question: Dem giup minh so don T9/2025 co tien hang tu 55.000d tro len nhe
-- TYPE: number
-- result: 1740
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT oid
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND 1=1
GROUP BY oid
HAVING SUM(amount)>=55000);

-- id: q_f04b126554e3 | index: 122 | as_of_date: 2026-08-21
-- question: Thang 5 nam 2025 quan co bao nhieu don bi huy?
-- TYPE: number
-- result: 62
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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

-- id: q_f539cf51f360 | index: 123 | as_of_date: 2026-08-21
-- question: Doanh thu của nhân viên mã NV004 tháng này là bao nhiêu?
-- TYPE: number
-- result: 37387100
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-21' AND is_valid=1 AND staff_id IN ('NV004');

-- id: q_f86ac4d1df98 | index: 124 | as_of_date: 2026-08-21
-- question: Trong tháng 7, quán đạt doanh thu cao nhất vào ngày nào ạ?
-- TYPE: date
-- result: "2026-07-26"
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day
LIMIT 1;

-- id: q_f98cecea1595 | index: 125 | as_of_date: 2026-08-21
-- question: Khach nhom than thiet th 1/26 dong gop bao nhieu % tong doanh thu nhi?
-- TYPE: percent
-- result: 17.23
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND customer_group IN ('thân thiết'))/NULLIF((SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1),0),2);

-- id: q_f9fee7c180b4 | index: 126 | as_of_date: 2026-08-21
-- question: 1-2026 tru chi phi xong quan loi that duoc bao nhieu?
-- TYPE: number
-- result: 39940335
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"expenses" AS (
SELECT CAST(r."Ngày mua" AS DATE) AS "day", r."Tiền chi" AS "amount"
FROM "sotay_chiphi" r
WHERE TRUE
)
SELECT (SELECT COALESCE(SUM(amount-cost),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1)-COALESCE((SELECT SUM(amount)
FROM expenses
WHERE day BETWEEN '2026-01-01' AND '2026-01-31'),0);

-- id: q_fbb0ba502475 | index: 127 | as_of_date: 2025-06-30
-- question: Liệt kê 5 khách nợ nhiều nhất tính đến hết ngày 30/06/2025, kèm số tiền còn nợ.
-- TYPE: table
-- result: {"columns": ["khach_hang", "so_tien_no"], "rows": [["Đào Châu Tâm", 234000], ["Chung Khoa Thảo", 86000], ["Đoàn Hiếu Khánh (0915233430)", 86000], ["Lưu Sơn Hằng", 82000], ["Đàm Hà Phúc (0913097509)", 76667]]}
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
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
SELECT r."Ma don" AS "oid", CAST(r."Ngày TT" AS DATE) AS "day", r."Tiền thu" AS "amount"
FROM "banhang_phieuthu" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2025-06-30'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2025-06-30') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-06-30') SELECT ANY_VALUE(customer) AS khach_hang,SUM(remaining) so_tien_no
FROM debt
WHERE remaining>0 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY so_tien_no DESC,customer_id
LIMIT 5;

-- id: q_fe36c469e9f8 | index: 128 | as_of_date: 2026-08-21
-- question: Th7/2025 dthu đơn trả bằng ví điện tử với đơn trả bằng tiền mặt lần nượt bnhiu?
-- TYPE: list
-- result: [45854500, 95689000]
WITH "products" AS (
SELECT r."Mã H.hóa" AS "pid", r."Tên hàng hóa" AS "product", r."Nhóm hàng" AS "category", r."DVT" AS "unit", r."Giá vốn hiện tại" AS "cost"
FROM "banhang_tonghop_2025_banhang_hanghoa" r
WHERE TRUE
),
"_lines" AS (
SELECT c."Kiểu khách" AS "customer_group", r."Nguồn" AS "channel", r."Hình thức thanh toán" AS "payment", r."Mã NV bán" AS "employee", r."Mã NV bán" AS "staff_id", NULL AS "staff", EXTRACT(hour
FROM r."Giờ tạo đơn") AS "hour", r."Tổng thanh toán" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."Giá 1 đv" AS "price", r."Giá vốn lúc bán"*r."S.L" AS "cost", p.category AS "category", p.unit AS "unit", NULL AS "ingredient", NULL AS "prescription", NULL AS "model", NULL AS "note", CAST(r."Đơn số" AS VARCHAR) AS "oid", CAST(r."Ngày HĐ" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SL (ĐV cơ bản)" AS "qty", r."Thành tiền (đ)" AS "amount", c."Khách hàng mua" AS "customer", r."Mã khách" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Trạng thái giao" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER) AS "returned"
FROM "banhang_tonghop_banhang_all" r
JOIN products p ON r."Barcode"=p.pid
LEFT JOIN "banhang_tonghop_2025_banhang_khachhang" c ON r."Mã khách"=c."Mã KH mua"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND payment IN ('Ví điện tử')
UNION ALL SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND payment IN ('Tiền mặt');
