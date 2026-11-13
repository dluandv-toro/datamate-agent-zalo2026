-- dev_006: DuckDB SQL over the tables exposed to the pipeline LLM.
-- Load with src.ingest.load_business(public_test, business_id, canon=False).
-- Every question is one standalone read-only SELECT/WITH.
-- CTEs normalize the original columns inside each query; no reference tables are required.
-- Schema sources: chi_nhanh, nhan_vien, khach_hang, nha_cung_cap, san_pham, don_vi_sp, phieu_nhap, chi_tiet_nhap, don_hang, chi_tiet_don, thanh_toan, tra_hang, the_kho, lich_su_gia, lo_hang, chi_tiet_don_lo, thong_tin_thuoc, calendar

-- id: q_033e37dde4d5 | index: 0 | as_of_date: 2026-06-25
-- question: Tuần này bán được tổng cộng bao nhiêu gói rồi ha?
-- TYPE: number
-- result: 959
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-06-22' AND '2026-06-25' AND is_valid=1 AND unit IN ('gói');

-- id: q_0389b0c41da6 | index: 1 | as_of_date: 2026-08-08
-- question: Dịp Tết âm lịch 2026 có doanh thu hơn hay kém 17 ngày trước Tết bao nhiêu %?
-- TYPE: percent
-- result: -16.02
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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

-- id: q_049f0a34efdc | index: 2 | as_of_date: 2026-08-08
-- question: 02/2026 có mấy khách mua từ 4 đơn trở lên z?
-- TYPE: number
-- result: 197
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id)
WHERE n>=4;

-- id: q_052834325528 | index: 3 | as_of_date: 2026-08-08
-- question: 10/25 doanh thu ca chieu hon hay kem ca sang may %?
-- TYPE: percent
-- result: 54.36
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND hour BETWEEN 14 AND 21),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_0641a621b596 | index: 4 | as_of_date: 2026-08-08
-- question: Kể giúp dthu 3 tháng liền từ T4/2025 tới T6/2025, theo thứ tự thời gian.
-- TYPE: list
-- result: [233818700, 248568700, 237185200]
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT v
FROM (SELECT '2025-04' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-05' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-06' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1) v)
ORDER BY month;

-- id: q_0878814b6a76 | index: 5 | as_of_date: 2026-08-08
-- question: Thang nay nhap cua ncc nao nhieu tien nhat z?
-- TYPE: string
-- result: "Cty Trương Hoa"
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"imports" AS (
SELECT r."MaPhieuNhap" AS "iid", r."MaHangHoa" AS "pid", CAST(h."NgayNhapKho" AS DATE) AS "day", r."SL"*r."DonGiaNhap" AS "amount", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE u."HeSoQuyDoi" END AS "qty", n."TenGoi" AS "supplier", h."MaNhaCungCap" AS "supplier_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(h."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "chi_tiet_nhap" r
JOIN "phieu_nhap" h ON r."MaPhieuNhap"=h."MaPhieuNhap"
JOIN products p ON p.pid=r."MaHangHoa"
LEFT JOIN "don_vi_sp" u ON p.pid=u."MaHangHoa" AND trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(u."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "nha_cung_cap" n ON h."MaNhaCungCap"=n."MaNhaCungCap"
WHERE TRUE
)
SELECT supplier
FROM imports
WHERE day BETWEEN '2026-08-01' AND '2026-08-08' AND cancel=0
GROUP BY supplier
ORDER BY SUM(amount) DESC,MIN(supplier_id)
LIMIT 1;

-- id: q_0a9819711554 | index: 6 | as_of_date: 2026-08-08
-- question: Le Son Trung T7/2026: no them bnhiu tien, tra no bnhiu?
-- TYPE: list
-- result: [8000, 4000]
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
SELECT r."MaHoaDon" AS "oid", CAST(r."NgayGioThu" AS DATE) AS "day", r."SoTienThu" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
)
SELECT COALESCE(SUM(GREATEST(o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day=o.day),0),0)),0)
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND o.day BETWEEN '2026-07-01' AND '2026-07-31' AND customer IN ('Lê Sơn Trung')
UNION ALL SELECT COALESCE(SUM(p.amount),0)
FROM payments p
JOIN orders o USING(oid)
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2026-07-01' AND '2026-07-31' AND customer IN ('Lê Sơn Trung');

-- id: q_0b78b53675c1 | index: 7 | as_of_date: 2026-08-08
-- question: Tết âm lịch 2026 sp nào bán chạy nhất?
-- TYPE: string
-- result: "Berberin 100mg Mekophar chai 100 viên"
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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

-- id: q_0ca19cd317cb | index: 8 | as_of_date: 2026-08-08
-- question: Kể giúp các sp còn lô tồn hết hạn trong 90 ngày tới.
-- TYPE: list
-- result: ["Nhiệt kế điện tử Microlife MT500", "Tiffy Dey hộp 25 vỉ x 4 viên", "Cao Sao Vàng TW3 hộp 3g", "Nước muối sinh lý Natri clorid 0,9% Vĩnh Phúc chai 500ml", "Siro ăn ngon Ích Nhi Plus chai 100ml", "Prednisolon 5mg Boston chai 500 viên", "Panadol Extra hộp 15 vỉ x 12 viên", "Fugacar 500mg hộp 1 viên", "Băng cá nhân Urgo Transparent hộp 100 miếng", "Kudos Vitamin C 1000mg viên sủi tuýp 20 viên"]
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"lots" AS (
SELECT "MaHangHoa" AS pid,CAST("HanSuDung" AS DATE) AS expiry,"DonGiaNhap" AS cost,"SLNhapQuyDoi"-COALESCE((SELECT SUM("SLQuyDoi"-"SLTraQuyDoi")
FROM "chi_tiet_don_lo" a
WHERE a."MaLo"=r."MaLo"),0) AS remaining
FROM "lo_hang" r
)
SELECT ANY_VALUE(product) AS product
FROM lots
JOIN products USING(pid)
WHERE remaining>0 AND expiry BETWEEN '2026-08-08' AND '2026-11-06'
GROUP BY pid
ORDER BY MIN(expiry),pid;

-- id: q_113d86c3eb6a | index: 9 | as_of_date: 2026-08-08
-- question: Dthu th8/2025 hơn hay kém tháng trước mấy %?
-- TYPE: percent
-- result: -2.27
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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

-- id: q_169bfdcce0ae | index: 10 | as_of_date: 2026-08-08
-- question: Trong tat ca khach co mua 12/2025, khach mua it nhat 6 don chiem may phan tram?
-- TYPE: percent
-- result: 28.25
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id);

-- id: q_1c2ff6b4820f | index: 11 | as_of_date: 2026-08-08
-- question: 2/2026 hàng mô lãi gộp nhiều nhất rứa?
-- TYPE: string
-- result: "Costar Omega 3 1000mg lọ 100 viên"
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(amount-cost) DESC,pid ASC
LIMIT 1;

-- id: q_210d0cfc81e5 | index: 12 | as_of_date: 2026-08-08
-- question: Tinh tai ngay 08/08/2026, Berocca Performance vien sui tuyp 10 vien con lo gan het han nhat la het han ngay may?
-- TYPE: date
-- result: "2028-01-16"
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"lots" AS (
SELECT "MaHangHoa" AS pid,CAST("HanSuDung" AS DATE) AS expiry,"DonGiaNhap" AS cost,"SLNhapQuyDoi"-COALESCE((SELECT SUM("SLQuyDoi"-"SLTraQuyDoi")
FROM "chi_tiet_don_lo" a
WHERE a."MaLo"=r."MaLo"),0) AS remaining
FROM "lo_hang" r
)
SELECT MIN(expiry)
FROM lots
JOIN products USING(pid)
WHERE remaining>0 AND expiry>='2026-08-08' AND product IN ('Berocca Performance viên sủi tuýp 10 viên');

-- id: q_29efb04a938b | index: 13 | as_of_date: 2026-08-08
-- question: Khach nu 5-2025 dong gop may phan tram tong doanh thu?
-- TYPE: unanswerable
-- unanswerable: Dữ liệu không ghi giá trị cho trường gender.

-- id: q_2d5eb3a196b7 | index: 14 | as_of_date: 2026-08-08
-- question: Tháng 11 năm 2025 tiệm đòi được bnhiu tiền nợ từ khách mua chịu?
-- TYPE: number
-- result: 2294053
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
SELECT r."MaHoaDon" AS "oid", CAST(r."NgayGioThu" AS DATE) AS "day", r."SoTienThu" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
)
SELECT COALESCE(SUM(p.amount),0)
FROM payments p
JOIN orders o USING(oid)
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2025-11-01' AND '2025-11-30';

-- id: q_35c586d5d831 | index: 15 | as_of_date: 2026-08-08
-- question: Th9/2025 khách nhóm sỉ trung bình mỗi đơn bao nhiêu tiền hàng?
-- TYPE: number
-- result: 237009
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND customer_group IN ('sỉ')
GROUP BY oid);

-- id: q_393267cfdee1 | index: 16 | as_of_date: 2026-08-08
-- question: Mấy lô còn tồn có hạn dùng từ 08/08/2026 tới hết 06/12/2026 đang đọng bnhiu tiền vốn ha?
-- TYPE: number
-- result: 7891700
WITH "lots" AS (
SELECT "MaHangHoa" AS pid,CAST("HanSuDung" AS DATE) AS expiry,"DonGiaNhap" AS cost,"SLNhapQuyDoi"-COALESCE((SELECT SUM("SLQuyDoi"-"SLTraQuyDoi")
FROM "chi_tiet_don_lo" a
WHERE a."MaLo"=r."MaLo"),0) AS remaining
FROM "lo_hang" r
)
SELECT ROUND(COALESCE(SUM(remaining*cost),0),0)
FROM lots
WHERE remaining>0 AND expiry BETWEEN '2026-08-08' AND '2026-12-06';

-- id: q_39abf982c56e | index: 17 | as_of_date: 2026-08-08
-- question: th7/2025 sp nao lãi gộp cao nhut z ta
-- TYPE: string
-- result: "Costar Omega 3 1000mg lọ 100 viên"
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
ORDER BY SUM(amount-cost) DESC,pid ASC
LIMIT 1;

-- id: q_3b70619cf8cc | index: 18 | as_of_date: 2026-08-08
-- question: cko e coi tổng tiền hàng kác đơn nv Từ Hùng Hằng bán trog th4/2025 jùm mik nha 🙏
-- TYPE: number
-- result: 77101300
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-04-30' AND is_valid=1 AND staff IN ('Từ Hùng Hằng');

-- id: q_3c935a94dc79 | index: 19 | as_of_date: 2025-12-17
-- question: Đến hết 17/12/2025 chia tiền nợ còn lại theo tuổi nợ 0–7 ngày, 8–15 ngày và trên 15 ngày, từng nhóm có bao nhiêu tiền?
-- TYPE: list
-- result: [2506050, 250200, 1954218]
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
SELECT r."MaHoaDon" AS "oid", CAST(r."NgayGioThu" AS DATE) AS "day", r."SoTienThu" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2025-12-17'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2025-12-17') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-12-17') SELECT COALESCE(SUM(CASE WHEN age BETWEEN 0 AND 7 THEN remaining ELSE 0 END),0)
FROM debt
WHERE remaining>0
UNION ALL SELECT COALESCE(SUM(CASE WHEN age BETWEEN 8 AND 15 THEN remaining ELSE 0 END),0)
FROM debt
WHERE remaining>0
UNION ALL SELECT COALESCE(SUM(CASE WHEN age>15 THEN remaining ELSE 0 END),0)
FROM debt
WHERE remaining>0;

-- id: q_411cb8ae0f94 | index: 20 | as_of_date: 2026-08-08
-- question: Lô Oresol 245 DHG hộp 20 gói gần hết hạn nhất, hsd là ngày mấy z?
-- TYPE: date
-- result: "2026-12-02"
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"lots" AS (
SELECT "MaHangHoa" AS pid,CAST("HanSuDung" AS DATE) AS expiry,"DonGiaNhap" AS cost,"SLNhapQuyDoi"-COALESCE((SELECT SUM("SLQuyDoi"-"SLTraQuyDoi")
FROM "chi_tiet_don_lo" a
WHERE a."MaLo"=r."MaLo"),0) AS remaining
FROM "lo_hang" r
)
SELECT MIN(expiry)
FROM lots
JOIN products USING(pid)
WHERE remaining>0 AND expiry>='2026-08-08' AND product IN ('Oresol 245 DHG hộp 20 gói');

-- id: q_41a1d3818421 | index: 21 | as_of_date: 2026-08-08
-- question: Khách mua từ 6 đh trở lên chiếm bnhiu % số khách đã mua 08/2025 z?
-- TYPE: percent
-- result: 25.08
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id);

-- id: q_41e962bb640f | index: 22 | as_of_date: 2025-06-11
-- question: Tuần trước cửa hàng bán được bao nhiêu tiền nhỉ?
-- TYPE: number
-- result: 51408400
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-02' AND '2025-06-08' AND is_valid=1 AND 1=1;

-- id: q_468d8ef6f198 | index: 23 | as_of_date: 2026-08-08
-- question: Th nay nhom khach si mua tong bnhiu dthu?
-- TYPE: number
-- result: 9794300
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-08' AND is_valid=1 AND customer_group IN ('sỉ');

-- id: q_4807f35b3b8c | index: 24 | as_of_date: 2026-08-08
-- question: 07/2025 bán được bao nhiêu miếng Băng cá nhân Urgo Transparent hộp 100 miếng?
-- TYPE: number
-- result: 777
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND product IN ('Băng cá nhân Urgo Transparent hộp 100 miếng');

-- id: q_481401f5b908 | index: 25 | as_of_date: 2026-08-08
-- question: Tính tại ngày 08/08/2026, lô Augmentin 625mg hộp 2 vỉ x 7 viên cận date nhứt hết hạn ngày nào?
-- TYPE: date
-- result: "2027-01-17"
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"lots" AS (
SELECT "MaHangHoa" AS pid,CAST("HanSuDung" AS DATE) AS expiry,"DonGiaNhap" AS cost,"SLNhapQuyDoi"-COALESCE((SELECT SUM("SLQuyDoi"-"SLTraQuyDoi")
FROM "chi_tiet_don_lo" a
WHERE a."MaLo"=r."MaLo"),0) AS remaining
FROM "lo_hang" r
)
SELECT MIN(expiry)
FROM lots
JOIN products USING(pid)
WHERE remaining>0 AND expiry>='2026-08-08' AND product IN ('Augmentin 625mg hộp 2 vỉ x 7 viên');

-- id: q_4838293f61b5 | index: 26 | as_of_date: 2025-04-22
-- question: Tuần rồi bình quân mỗi đơn đem dề bao nhiêu doanh thu vậy?
-- TYPE: number
-- result: 109232
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2025-04-14' AND '2025-04-20' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_48b77f4a1b30 | index: 27 | as_of_date: 2026-08-08
-- question: 11/2025 khách Vương Chi Hà nợ thêm bnhiu tiền, trả bớt nợ được bnhiu?
-- TYPE: list
-- result: [700, 233]
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
SELECT r."MaHoaDon" AS "oid", CAST(r."NgayGioThu" AS DATE) AS "day", r."SoTienThu" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
)
SELECT COALESCE(SUM(GREATEST(o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day=o.day),0),0)),0)
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND o.day BETWEEN '2025-11-01' AND '2025-11-30' AND customer IN ('Vương Chi Hà')
UNION ALL SELECT COALESCE(SUM(p.amount),0)
FROM payments p
JOIN orders o USING(oid)
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2025-11-01' AND '2025-11-30' AND customer IN ('Vương Chi Hà');

-- id: q_4b2f4e1688fa | index: 28 | as_of_date: 2026-08-08
-- question: T4/2026 có mấy đơn bị huỷ ha?
-- TYPE: number
-- result: 29
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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

-- id: q_4b3bc2d8b207 | index: 29 | as_of_date: 2025-12-13
-- question: Den het ngay 13/12/2025 tiem con bao nhieu khach no chua tra xong?
-- TYPE: number
-- result: 20
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
SELECT r."MaHoaDon" AS "oid", CAST(r."NgayGioThu" AS DATE) AS "day", r."SoTienThu" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2025-12-13'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2025-12-13') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-12-13') SELECT COUNT(DISTINCT customer_id)
FROM debt
WHERE remaining>0;

-- id: q_4c8fda6cf0df | index: 30 | as_of_date: 2026-05-11
-- question: Tại ngày 11/05/2026 ai đang nợ tiệm nhiều nhất, cho top 3 kèm số nợ từng người nha.
-- TYPE: table
-- result: {"columns": ["khach_hang", "so_tien_no"], "rows": [["Tô Bình Đức", 728400], ["Tống Thu Hương", 510334], ["Tăng Hà Hà", 200800]]}
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
SELECT r."MaHoaDon" AS "oid", CAST(r."NgayGioThu" AS DATE) AS "day", r."SoTienThu" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2026-05-11'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2026-05-11') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-05-11') SELECT ANY_VALUE(customer) AS khach_hang,SUM(remaining) so_tien_no
FROM debt
WHERE remaining>0 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY so_tien_no DESC,customer_id
LIMIT 3;

-- id: q_4d20e306e0bc | index: 31 | as_of_date: 2026-06-07
-- question: Cuoi ngay hom nay co may mat hang dang chay hang?
-- TYPE: number
-- result: 1
WITH "raw_the_kho" AS (
SELECT *,CAST("NgayGioPhatSinh" AS VARCHAR) AS date_text
FROM "the_kho"
),
ranked AS (SELECT MaHangHoa pid,TonCuoi stock,ROW_NUMBER() OVER(PARTITION BY MaHangHoa
ORDER BY NgayGioPhatSinh DESC,MaGiaoDichKho DESC) AS rn
FROM raw_the_kho
WHERE SUBSTR(CAST(NgayGioPhatSinh AS VARCHAR),1,10)<='2026-06-07') SELECT COUNT(*)
FROM ranked
WHERE rn=1 AND stock=0;

-- id: q_4e3c77d294d3 | index: 32 | as_of_date: 2026-08-08
-- question: hoi nhanh, th5/2026 dthu don ban tai quay chiem bn % tong dthu kua shop mik luon
-- TYPE: percent
-- result: 89.26
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND channel IN ('store'))/NULLIF((SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1),0),2);

-- id: q_501cc0b20b1b | index: 33 | as_of_date: 2026-08-08
-- question: Kể từ ngày Acyclovir Stella kem 5% tuýp 5g tăng giá lên 18.000đ/tuýp, số tuýp bán trong 30 ngày đầu so với 30 ngày ngay trước đó nhiều hơn hay ít hơn bao nhiêu phần trăm?
-- TYPE: percent
-- result: -50
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"price_history" AS (
SELECT "MaHangHoa" AS pid,CAST("NgayApDung" AS DATE) AS day,"GiaBanLe" AS price,LAG("GiaBanLe") OVER(PARTITION BY "MaHangHoa"
ORDER BY "NgayApDung") AS old
FROM "lich_su_gia"
),
change(d) AS (SELECT MIN(day)
FROM price_history
JOIN products USING(pid)
WHERE price=18000 AND price>old AND product IN ('Acyclovir Stella kem 5% tuýp 5g')),q AS (SELECT SUM(CASE WHEN day>=d AND day<(CAST(d AS DATE) + INTERVAL '30 days') THEN qty ELSE 0 END) AS after_qty,SUM(CASE WHEN day>=(CAST(d AS DATE) - INTERVAL '30 days') AND day<d THEN qty ELSE 0 END) AS before_qty
FROM sales,change
WHERE is_valid=1 AND product IN ('Acyclovir Stella kem 5% tuýp 5g')) SELECT ROUND(100.0*(after_qty-before_qty)/NULLIF(before_qty,0),2)
FROM q;

-- id: q_51f4751e4eb3 | index: 34 | as_of_date: 2026-08-08
-- question: Th3/2026, dthu các đơn trả xi ô đi và các đơn trả ví điện tử lần lượt là bnhiu?
-- TYPE: list
-- result: [12361000, 30121300]
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND payment IN ('cod')
UNION ALL SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND payment IN ('ewallet');

-- id: q_5598af728eea | index: 35 | as_of_date: 2026-08-08
-- question: Th11/2025 top 3 sp bán chạy nhất là gì z?
-- TYPE: list
-- result: ["Băng cá nhân Urgo Transparent hộp 100 miếng", "Tiffy Dey hộp 25 vỉ x 4 viên", "Panadol 500mg hộp 10 vỉ x 12 viên"]
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 3;

-- id: q_57028085023b | index: 36 | as_of_date: 2026-08-08
-- question: Lợi nhuận gộp 2/2026 được bnhiu?
-- TYPE: number
-- result: 64003275
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount-cost),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1;

-- id: q_57632dfbe478 | index: 37 | as_of_date: 2026-08-08
-- question: 11-2025 tiệm bán đc bnhiu tiền?
-- TYPE: number
-- result: 275770400
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1;

-- id: q_583a942f4d85 | index: 38 | as_of_date: 2026-08-08
-- question: Khách nhóm thân thiết tháng ni bìn quân mỗi đơn mua bao nhiêu tiền rứa?
-- TYPE: number
-- result: 102408
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-08' AND is_valid=1 AND customer_group IN ('thân thiết')
GROUP BY oid);

-- id: q_5e7b3b2822b9 | index: 39 | as_of_date: 2026-08-08
-- question: Tu khi Hapacol 250 hop 24 goi tang gia len 2.100d/goi, so goi ban trong 7 ngay ke tu ngay tang so voi 7 ngay lien truoc nhieu hay it hon bao nhieu %?
-- TYPE: percent
-- result: -41.08
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"price_history" AS (
SELECT "MaHangHoa" AS pid,CAST("NgayApDung" AS DATE) AS day,"GiaBanLe" AS price,LAG("GiaBanLe") OVER(PARTITION BY "MaHangHoa"
ORDER BY "NgayApDung") AS old
FROM "lich_su_gia"
),
change(d) AS (SELECT MIN(day)
FROM price_history
JOIN products USING(pid)
WHERE price=2100 AND price>old AND product IN ('Hapacol 250 hộp 24 gói')),q AS (SELECT SUM(CASE WHEN day>=d AND day<(CAST(d AS DATE) + INTERVAL '7 days') THEN qty ELSE 0 END) AS after_qty,SUM(CASE WHEN day>=(CAST(d AS DATE) - INTERVAL '7 days') AND day<d THEN qty ELSE 0 END) AS before_qty
FROM sales,change
WHERE is_valid=1 AND product IN ('Hapacol 250 hộp 24 gói')) SELECT ROUND(100.0*(after_qty-before_qty)/NULLIF(before_qty,0),2)
FROM q;

-- id: q_60022421ae73 | index: 40 | as_of_date: 2026-08-08
-- question: Vitamin C 500mg Quapharco hop 10 vi x 10 vien thang 9 nam 2025: lay so vien nhap vo tru so vien ban ra thi duoc bao nhieu?
-- TYPE: number
-- result: 20
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"imports" AS (
SELECT r."MaPhieuNhap" AS "iid", r."MaHangHoa" AS "pid", CAST(h."NgayNhapKho" AS DATE) AS "day", r."SL"*r."DonGiaNhap" AS "amount", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE u."HeSoQuyDoi" END AS "qty", n."TenGoi" AS "supplier", h."MaNhaCungCap" AS "supplier_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(h."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "chi_tiet_nhap" r
JOIN "phieu_nhap" h ON r."MaPhieuNhap"=h."MaPhieuNhap"
JOIN products p ON p.pid=r."MaHangHoa"
LEFT JOIN "don_vi_sp" u ON p.pid=u."MaHangHoa" AND trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(u."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "nha_cung_cap" n ON h."MaNhaCungCap"=n."MaNhaCungCap"
WHERE TRUE
)
SELECT (SELECT COALESCE(SUM(qty),0)
FROM imports
JOIN products USING(pid)
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND cancel=0 AND product IN ('Vitamin C 500mg Quapharco hộp 10 vỉ x 10 viên'))-(SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND product IN ('Vitamin C 500mg Quapharco hộp 10 vỉ x 10 viên'));

-- id: q_611bf24dd2f9 | index: 41 | as_of_date: 2026-08-08
-- question: Xem giúp mình tháng 11/2025, nhà cung cấp uy tín của cửa hàng là ai?
-- TYPE: unanswerable
-- unanswerable: Không có đánh giá uy tín nhà cung cấp.

-- id: q_624351bf768f | index: 42 | as_of_date: 2026-08-08
-- question: 6/2025 các đơn trả bằng chuyển khoản đem về bao nhiêu doanh thu?
-- TYPE: number
-- result: 80104100
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND payment IN ('transfer');

-- id: q_647711394825 | index: 43 | as_of_date: 2026-08-08
-- question: 10-2025 nhân viên Đinh Đạt Đức bán được bnhiu tiền vậy?
-- TYPE: number
-- result: 92899900
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND staff IN ('Đinh Đạt Đức');

-- id: q_64e62d4bea7d | index: 44 | as_of_date: 2026-03-03
-- question: Dthu bq mỗi đơn tuần trc là bnhiu?
-- TYPE: number
-- result: 102978
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2026-02-23' AND '2026-03-01' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_682e548226be | index: 45 | as_of_date: 2026-08-08
-- question: Doanh thu 3 thang lien nhau tinh toi 3-2026, tung thang bao nhieu, xep tu thang cu toi thang gan nhat?
-- TYPE: list
-- result: [242091500, 234440500, 258096500]
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT v
FROM (SELECT '2026-01' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-02' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-03' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1) v)
ORDER BY month;

-- id: q_68d46c34c960 | index: 46 | as_of_date: 2026-08-08
-- question: Dthu th5/2026, th6/2026, th7/2026 lần lượt bnhiu?
-- TYPE: list
-- result: [278868200, 264574100, 279109500]
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT v
FROM (SELECT '2026-05' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-06' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2026-07' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND 1=1) v)
ORDER BY month;

-- id: q_690a98214478 | index: 47 | as_of_date: 2025-11-24
-- question: Doanh thu thang nay so voi cung so ngay cua thang truoc tang hay giam may %?
-- TYPE: percent
-- result: 7.29
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-24' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-24' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_69b7d08012e5 | index: 48 | as_of_date: 2026-03-27
-- question: Tới ngày 27/03/2026 tiền khách nợ chưa thu còn bnhiu?
-- TYPE: number
-- result: 966068
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
SELECT r."MaHoaDon" AS "oid", CAST(r."NgayGioThu" AS DATE) AS "day", r."SoTienThu" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2026-03-27'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2026-03-27') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-03-27') SELECT COALESCE(SUM(remaining),0)
FROM debt
WHERE remaining>0;

-- id: q_6c18fd06a115 | index: 49 | as_of_date: 2025-06-06
-- question: Hom nay ban duoc may don?
-- TYPE: number
-- result: 63
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-06-06' AND '2025-06-06' AND is_valid=1 AND 1=1;

-- id: q_6c4f54f5fb85 | index: 50 | as_of_date: 2026-08-08
-- question: Nhung sp nao con hang trong kho co hsd tu 08/08/2026 toi het 05/01/2027 vay?
-- TYPE: list
-- result: ["Nhiệt kế điện tử Microlife MT500", "Tiffy Dey hộp 25 vỉ x 4 viên", "Cao Sao Vàng TW3 hộp 3g", "Nước muối sinh lý Natri clorid 0,9% Vĩnh Phúc chai 500ml", "Siro ăn ngon Ích Nhi Plus chai 100ml", "Prednisolon 5mg Boston chai 500 viên", "Panadol Extra hộp 15 vỉ x 12 viên", "Fugacar 500mg hộp 1 viên", "Băng cá nhân Urgo Transparent hộp 100 miếng", "Kudos Vitamin C 1000mg viên sủi tuýp 20 viên", "Hagifen 400mg DHG hộp 10 vỉ x 10 viên", "Zyrtec 10mg hộp 1 vỉ x 10 viên", "Calcium Corbière Extra 10ml hộp 30 ống", "Oresol 245 DHG hộp 20 gói", "V.Rohto Vitamin nhỏ mắt lọ 13ml", "Metformin Stella 500mg hộp 6 vỉ x 10 viên", "Enervon hộp 10 vỉ x 10 viên"]
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"lots" AS (
SELECT "MaHangHoa" AS pid,CAST("HanSuDung" AS DATE) AS expiry,"DonGiaNhap" AS cost,"SLNhapQuyDoi"-COALESCE((SELECT SUM("SLQuyDoi"-"SLTraQuyDoi")
FROM "chi_tiet_don_lo" a
WHERE a."MaLo"=r."MaLo"),0) AS remaining
FROM "lo_hang" r
)
SELECT ANY_VALUE(product) AS product
FROM lots
JOIN products USING(pid)
WHERE remaining>0 AND expiry BETWEEN '2026-08-08' AND '2027-01-05'
GROUP BY pid
ORDER BY MIN(expiry),pid;

-- id: q_6cb40ee1f329 | index: 51 | as_of_date: 2026-08-08
-- question: Cho mình xem Costar Omega 3 1000mg lọ 100 viên trong T12/2025 bán được bao nhiêu lọ?
-- TYPE: number
-- result: 33
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND product IN ('Costar Omega 3 1000mg lọ 100 viên');

-- id: q_6dc8a5070da6 | index: 52 | as_of_date: 2026-08-08
-- question: Zyrtec 10mg hộp 1 vỉ x 10 viên th7/2026 bán được tổng bn viên?
-- TYPE: number
-- result: 167
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND product IN ('Zyrtec 10mg hộp 1 vỉ x 10 viên');

-- id: q_6f0c8057ccdb | index: 53 | as_of_date: 2026-08-08
-- question: Nhập hàng T8/2025 tốn nhiêu tiền z?
-- TYPE: number
-- result: 195058700
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"imports" AS (
SELECT r."MaPhieuNhap" AS "iid", r."MaHangHoa" AS "pid", CAST(h."NgayNhapKho" AS DATE) AS "day", r."SL"*r."DonGiaNhap" AS "amount", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE u."HeSoQuyDoi" END AS "qty", n."TenGoi" AS "supplier", h."MaNhaCungCap" AS "supplier_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(h."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "chi_tiet_nhap" r
JOIN "phieu_nhap" h ON r."MaPhieuNhap"=h."MaPhieuNhap"
JOIN products p ON p.pid=r."MaHangHoa"
LEFT JOIN "don_vi_sp" u ON p.pid=u."MaHangHoa" AND trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(u."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "nha_cung_cap" n ON h."MaNhaCungCap"=n."MaNhaCungCap"
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM imports
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND cancel=0;

-- id: q_715e9ea420ef | index: 54 | as_of_date: 2026-08-08
-- question: Th2/2026 bnhiu ngày dthu từ 8.400.000đ trở lên?
-- TYPE: number
-- result: 13
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
HAVING SUM(amount)>=8400000);

-- id: q_78569aa4cbd0 | index: 55 | as_of_date: 2026-08-08
-- question: Thuốc kê đơn tháng ni, mấy % tổng doanh thu?
-- TYPE: percent
-- result: 3.02
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-08' AND is_valid=1 AND COALESCE(prescription,0)=1)/NULLIF((SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-08-01' AND '2026-08-08' AND is_valid=1 AND 1=1),0),2);

-- id: q_78737a198776 | index: 56 | as_of_date: 2026-08-08
-- question: Khách có mua th5/2025, mấy % mua từ 4 đơn trở lên?
-- TYPE: percent
-- result: 56.01
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id);

-- id: q_7b45716b3dda | index: 57 | as_of_date: 2026-08-08
-- question: Tháng 6/2025 tiệm cất hàng hết tổng cộng bao nhiêu tiền?
-- TYPE: number
-- result: 182107800
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"imports" AS (
SELECT r."MaPhieuNhap" AS "iid", r."MaHangHoa" AS "pid", CAST(h."NgayNhapKho" AS DATE) AS "day", r."SL"*r."DonGiaNhap" AS "amount", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE u."HeSoQuyDoi" END AS "qty", n."TenGoi" AS "supplier", h."MaNhaCungCap" AS "supplier_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(h."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "chi_tiet_nhap" r
JOIN "phieu_nhap" h ON r."MaPhieuNhap"=h."MaPhieuNhap"
JOIN products p ON p.pid=r."MaHangHoa"
LEFT JOIN "don_vi_sp" u ON p.pid=u."MaHangHoa" AND trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(u."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "nha_cung_cap" n ON h."MaNhaCungCap"=n."MaNhaCungCap"
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM imports
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND cancel=0;

-- id: q_7bc2b2afb992 | index: 58 | as_of_date: 2026-08-08
-- question: So voi thang truoc, doanh thu th5/2026 tang hay giam bao nhieu %?
-- TYPE: percent
-- result: 5.46
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_86198c3c128b | index: 59 | as_of_date: 2025-07-20
-- question: Tuần này 5 mặt hàng nào bán chạy nhất?
-- TYPE: list
-- result: ["Prednisolon 5mg Boston chai 500 viên", "Băng cá nhân Urgo Transparent hộp 100 miếng", "Panadol 500mg hộp 10 vỉ x 12 viên", "Panadol Extra hộp 15 vỉ x 12 viên", "Smecta hộp 30 gói"]
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2025-07-14' AND '2025-07-20' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(qty) DESC,pid ASC
LIMIT 5;

-- id: q_8865baf2a84d | index: 60 | as_of_date: 2026-08-08
-- question: Th6/2026 dthu ca chiều so ca sáng chênh bnhiu %?
-- TYPE: percent
-- result: 36.68
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND hour BETWEEN 14 AND 21),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND hour BETWEEN 6 AND 13) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_8c88fcb609eb | index: 61 | as_of_date: 2026-08-08
-- question: Phosphalugel hộp 26 gói từ hồi lên giá 5.400 đồng/gói, 30 ngày đầu bán nhiều hay ít hơn 30 ngày liền trước bao nhiêu %, tính theo số gói?
-- TYPE: percent
-- result: -41.61
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"price_history" AS (
SELECT "MaHangHoa" AS pid,CAST("NgayApDung" AS DATE) AS day,"GiaBanLe" AS price,LAG("GiaBanLe") OVER(PARTITION BY "MaHangHoa"
ORDER BY "NgayApDung") AS old
FROM "lich_su_gia"
),
change(d) AS (SELECT MIN(day)
FROM price_history
JOIN products USING(pid)
WHERE price=5400 AND price>old AND product IN ('Phosphalugel hộp 26 gói')),q AS (SELECT SUM(CASE WHEN day>=d AND day<(CAST(d AS DATE) + INTERVAL '30 days') THEN qty ELSE 0 END) AS after_qty,SUM(CASE WHEN day>=(CAST(d AS DATE) - INTERVAL '30 days') AND day<d THEN qty ELSE 0 END) AS before_qty
FROM sales,change
WHERE is_valid=1 AND product IN ('Phosphalugel hộp 26 gói')) SELECT ROUND(100.0*(after_qty-before_qty)/NULLIF(before_qty,0),2)
FROM q;

-- id: q_908d0d681cd8 | index: 62 | as_of_date: 2026-08-08
-- question: 6-2026 co may ngay ban duoc tu 9.700.000 dong tro len?
-- TYPE: number
-- result: 8
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT day
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1
GROUP BY day
HAVING SUM(amount)>=9700000);

-- id: q_928423a8bbc6 | index: 63 | as_of_date: 2026-08-08
-- question: Dthu tháng 7/26 so với tháng 7/25 tăng hay giảm bnhiu %?
-- TYPE: percent
-- result: 8.54
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_94acd8f437f4 | index: 64 | as_of_date: 2026-08-08
-- question: T5/2026 sp nao lai gop nhieu nhat?
-- TYPE: string
-- result: "Blackmores Bio C 1000mg hộp 31 viên"
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ANY_VALUE(product) AS product
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND 1=1 AND product NOT IN ('Phí phục vụ','phí phục vụ')
GROUP BY pid
ORDER BY SUM(amount-cost) DESC,pid ASC
LIMIT 1;

-- id: q_95a45f58351b | index: 65 | as_of_date: 2025-05-10
-- question: Hnay tổng bnhiu đh z?
-- TYPE: number
-- result: 55
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2025-05-10' AND '2025-05-10' AND is_valid=1 AND 1=1;

-- id: q_976e38598dde | index: 66 | as_of_date: 2026-08-08
-- question: Th7/2026 nhóm khách thân thiết mang về dthu bnhiu?
-- TYPE: number
-- result: 52113400
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND is_valid=1 AND customer_group IN ('thân thiết');

-- id: q_9ab76e4d9f5e | index: 67 | as_of_date: 2025-09-23
-- question: Tuần rồi 3 khách nào mua nhiều tiền nhất vậy?
-- TYPE: list
-- result: ["Lưu Bảo Long", "Triệu Thảo Hùng", "Lý Hà Trung"]
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
WHERE day BETWEEN '2025-09-15' AND '2025-09-21' AND is_valid=1 AND 1=1 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY SUM(amount) DESC,customer_id
LIMIT 3;

-- id: q_9d8949165b5e | index: 68 | as_of_date: 2026-08-08
-- question: Khách sộp nhất tháng 5/2026 là ai?
-- TYPE: string
-- result: "Hồ Cường Hùng"
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
HAVING COUNT(*)>=3
ORDER BY AVG(amount) DESC,customer_id
LIMIT 1;

-- id: q_9ed7874d83b8 | index: 69 | as_of_date: 2026-08-08
-- question: quy 2/2025 doanh thu tiem minh duoc bao nhieu
-- TYPE: number
-- result: 719572600
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-04-01' AND '2025-06-30' AND is_valid=1 AND 1=1;

-- id: q_a0046e6fede0 | index: 70 | as_of_date: 2026-08-08
-- question: 2/2026 nhóm giảm đau hạ sốt dthu bnhiu?
-- TYPE: number
-- result: 15418400
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND category IN ('giảm đau hạ sốt');

-- id: q_a91c8a25a22f | index: 71 | as_of_date: 2026-08-08
-- question: Dthu thuốc kê đơn tháng 12 năm 2025 là bnhui?
-- TYPE: number
-- result: 6952700
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND is_valid=1 AND COALESCE(prescription,0)=1;

-- id: q_ae44d3539448 | index: 72 | as_of_date: 2026-08-08
-- question: T3/2026 Diệp Hồng Hồng ghi nợ thêm nhiêu, trả nợ lại nhiêu vậy?
-- TYPE: list
-- result: [16000, 16000]
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
SELECT r."MaHoaDon" AS "oid", CAST(r."NgayGioThu" AS DATE) AS "day", r."SoTienThu" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
)
SELECT COALESCE(SUM(GREATEST(o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day=o.day),0),0)),0)
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND o.day BETWEEN '2026-03-01' AND '2026-03-31' AND customer IN ('Diệp Hồng Hồng')
UNION ALL SELECT COALESCE(SUM(p.amount),0)
FROM payments p
JOIN orders o USING(oid)
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2026-03-01' AND '2026-03-31' AND customer IN ('Diệp Hồng Hồng');

-- id: q_b01bee67cde2 | index: 73 | as_of_date: 2025-10-25
-- question: Hết ngày hôm nay tiệm đang đứt hàng mấy mặt hàng?
-- TYPE: number
-- result: 1
WITH "raw_the_kho" AS (
SELECT *,CAST("NgayGioPhatSinh" AS VARCHAR) AS date_text
FROM "the_kho"
),
ranked AS (SELECT MaHangHoa pid,TonCuoi stock,ROW_NUMBER() OVER(PARTITION BY MaHangHoa
ORDER BY NgayGioPhatSinh DESC,MaGiaoDichKho DESC) AS rn
FROM raw_the_kho
WHERE SUBSTR(CAST(NgayGioPhatSinh AS VARCHAR),1,10)<='2025-10-25') SELECT COUNT(*)
FROM ranked
WHERE rn=1 AND stock=0;

-- id: q_b189b9465fe7 | index: 74 | as_of_date: 2026-08-08
-- question: 2/26 ngày nào dthu cao nhất z?
-- TYPE: date
-- result: "2026-02-02"
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND is_valid=1 AND 1=1
GROUP BY day
ORDER BY SUM(amount) DESC,day
LIMIT 1;

-- id: q_b24515210e17 | index: 75 | as_of_date: 2026-08-08
-- question: Th 6/25 lãi gộp được nhiêu vậy?
-- TYPE: number
-- result: 62377706
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount-cost),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1;

-- id: q_b6f52d2a9ace | index: 76 | as_of_date: 2026-08-08
-- question: Chị cho em hỏi th 8/25 nhóm dụng cụ y tế bán được bao nhiêu tiền ạ?
-- TYPE: number
-- result: 8152000
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND category IN ('dụng cụ y tế');

-- id: q_bb4017bc0666 | index: 77 | as_of_date: 2026-08-08
-- question: 09/2025 tỉ lệ huỷ đơn là bnhiu %?
-- TYPE: percent
-- result: 1.04
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND 1=1;

-- id: q_bbfddbd1d363 | index: 78 | as_of_date: 2025-10-10
-- question: Tính đến hết 10/10/2025, các khoản nợ có tuổi nợ quá 7 ngày còn bnhiu tiền?
-- TYPE: number
-- result: 587068
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
SELECT r."MaHoaDon" AS "oid", CAST(r."NgayGioThu" AS DATE) AS "day", r."SoTienThu" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2025-10-10'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2025-10-10') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-10-10') SELECT COALESCE(SUM(remaining),0)
FROM debt
WHERE remaining>0 AND age>7;

-- id: q_bd0fbda87c14 | index: 79 | as_of_date: 2026-08-08
-- question: Tháng 11/25 thuốc có hoạt chất Loratadin bán được bnhiu tiền?
-- TYPE: number
-- result: 2036700
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND ingredient IN ('Loratadin');

-- id: q_beeab8ab97fc | index: 80 | as_of_date: 2026-02-17
-- question: Tuần trước trung bìh 1 đơn giá trị bao nhiêu?
-- TYPE: number
-- result: 101589
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(AVG(v),0)
FROM (SELECT SUM(amount) v
FROM sales
WHERE day BETWEEN '2026-02-09' AND '2026-02-15' AND is_valid=1 AND 1=1
GROUP BY oid);

-- id: q_c0f375f0d480 | index: 81 | as_of_date: 2026-08-08
-- question: Th 5/26 co bao nhieu phan tram don bi huy vay?
-- TYPE: percent
-- result: 0.98
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND 1=1;

-- id: q_c1a3be0d7376 | index: 82 | as_of_date: 2025-06-01
-- question: Cuoi ngay 01/06/2025 tiem co may mat hang het hang?
-- TYPE: number
-- result: 2
WITH "raw_the_kho" AS (
SELECT *,CAST("NgayGioPhatSinh" AS VARCHAR) AS date_text
FROM "the_kho"
),
ranked AS (SELECT MaHangHoa pid,TonCuoi stock,ROW_NUMBER() OVER(PARTITION BY MaHangHoa
ORDER BY NgayGioPhatSinh DESC,MaGiaoDichKho DESC) AS rn
FROM raw_the_kho
WHERE SUBSTR(CAST(NgayGioPhatSinh AS VARCHAR),1,10)<='2025-06-01') SELECT COUNT(*)
FROM ranked
WHERE rn=1 AND stock=0;

-- id: q_c3439f11c9b0 | index: 83 | as_of_date: 2026-08-08
-- question: Hàng sẽ hết hạn trong 180 ngày tới còn tồn bao nhiêu tiền vốn?
-- TYPE: number
-- result: 12913800
WITH "lots" AS (
SELECT "MaHangHoa" AS pid,CAST("HanSuDung" AS DATE) AS expiry,"DonGiaNhap" AS cost,"SLNhapQuyDoi"-COALESCE((SELECT SUM("SLQuyDoi"-"SLTraQuyDoi")
FROM "chi_tiet_don_lo" a
WHERE a."MaLo"=r."MaLo"),0) AS remaining
FROM "lo_hang" r
)
SELECT ROUND(COALESCE(SUM(remaining*cost),0),0)
FROM lots
WHERE remaining>0 AND expiry BETWEEN '2026-08-08' AND '2027-02-04';

-- id: q_c788ebe0ce0b | index: 84 | as_of_date: 2026-08-08
-- question: Th9/2025 Hagifen 400mg DHG hộp 10 vỉ x 10 viên, số viên nhập trừ số viên bán ra chênh bnhiu?
-- TYPE: number
-- result: 26
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"imports" AS (
SELECT r."MaPhieuNhap" AS "iid", r."MaHangHoa" AS "pid", CAST(h."NgayNhapKho" AS DATE) AS "day", r."SL"*r."DonGiaNhap" AS "amount", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE u."HeSoQuyDoi" END AS "qty", n."TenGoi" AS "supplier", h."MaNhaCungCap" AS "supplier_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(h."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "chi_tiet_nhap" r
JOIN "phieu_nhap" h ON r."MaPhieuNhap"=h."MaPhieuNhap"
JOIN products p ON p.pid=r."MaHangHoa"
LEFT JOIN "don_vi_sp" u ON p.pid=u."MaHangHoa" AND trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(u."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "nha_cung_cap" n ON h."MaNhaCungCap"=n."MaNhaCungCap"
WHERE TRUE
)
SELECT (SELECT COALESCE(SUM(qty),0)
FROM imports
JOIN products USING(pid)
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND cancel=0 AND product IN ('Hagifen 400mg DHG hộp 10 vỉ x 10 viên'))-(SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND product IN ('Hagifen 400mg DHG hộp 10 vỉ x 10 viên'));

-- id: q_ca9e9c233325 | index: 85 | as_of_date: 2026-08-08
-- question: Tháng 9/2025 tiệm thu được bao nhiêu tiền khách trả nợ cho các đơn bán thiếu?
-- TYPE: number
-- result: 3140750
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
SELECT r."MaHoaDon" AS "oid", CAST(r."NgayGioThu" AS DATE) AS "day", r."SoTienThu" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
)
SELECT COALESCE(SUM(p.amount),0)
FROM payments p
JOIN orders o USING(oid)
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND payment IN ('debt','Ghi nợ','Nợ') AND p.day>o.day AND p.day BETWEEN '2025-09-01' AND '2025-09-30';

-- id: q_cfa36137a14a | index: 86 | as_of_date: 2026-08-08
-- question: Th4 dthu khách nhóm thân thiết chiếm mấy phần trăm dthu cả tiệm z?
-- TYPE: percent
-- result: 16.57
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND customer_group IN ('thân thiết'))/NULLIF((SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND is_valid=1 AND 1=1),0),2);

-- id: q_d1e7b2bde646 | index: 87 | as_of_date: 2026-08-08
-- question: 6/2025 thuốc kê đơn đem về bao nhiêu doanh thu?
-- TYPE: number
-- result: 7409700
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND COALESCE(prescription,0)=1;

-- id: q_d3ed369d528c | index: 88 | as_of_date: 2025-11-16
-- question: Đếm dúp các khách còn thiếu tiền đến hết 16/11/2025 được bao nhiêu người nhé?
-- TYPE: number
-- result: 16
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
SELECT r."MaHoaDon" AS "oid", CAST(r."NgayGioThu" AS DATE) AS "day", r."SoTienThu" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2025-11-16'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2025-11-16') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-11-16') SELECT COUNT(DISTINCT customer_id)
FROM debt
WHERE remaining>0;

-- id: q_d41b61e31b85 | index: 89 | as_of_date: 2026-08-08
-- question: Tháng 6/25, tháng 7/25 hay tháng 8/25, tháng nào dthu cao nhất?
-- TYPE: date
-- result: "2025-07"
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT month
FROM (SELECT '2025-06' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-07' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND is_valid=1 AND 1=1) v
UNION ALL SELECT '2025-08' AS month,(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1) v)
ORDER BY v DESC,month
LIMIT 1;

-- id: q_d721d81da2d5 | index: 90 | as_of_date: 2025-12-28
-- question: Tới hết ngày 28/12/2025, anh xem giúp em tổng tiền khách còn nợ ở các đơn đã đặt quá 7 ngày là bao nhiêu ạ?
-- TYPE: number
-- result: 2078600
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
SELECT r."MaHoaDon" AS "oid", CAST(r."NgayGioThu" AS DATE) AS "day", r."SoTienThu" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2025-12-28'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2025-12-28') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-12-28') SELECT COALESCE(SUM(remaining),0)
FROM debt
WHERE remaining>0 AND age>7;

-- id: q_d76d6563e547 | index: 91 | as_of_date: 2026-08-08
-- question: 11/25 tiem lai gop bao nhieu z?
-- TYPE: number
-- result: 75697557
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount-cost),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND 1=1;

-- id: q_d770b2c75598 | index: 92 | as_of_date: 2026-08-08
-- question: Biosubtyl-II hộp 25 gói T11/2025: tổng gói nhập trừ tổng gói bán?
-- TYPE: number
-- result: 41
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
"imports" AS (
SELECT r."MaPhieuNhap" AS "iid", r."MaHangHoa" AS "pid", CAST(h."NgayNhapKho" AS DATE) AS "day", r."SL"*r."DonGiaNhap" AS "amount", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE u."HeSoQuyDoi" END AS "qty", n."TenGoi" AS "supplier", h."MaNhaCungCap" AS "supplier_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(h."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "chi_tiet_nhap" r
JOIN "phieu_nhap" h ON r."MaPhieuNhap"=h."MaPhieuNhap"
JOIN products p ON p.pid=r."MaHangHoa"
LEFT JOIN "don_vi_sp" u ON p.pid=u."MaHangHoa" AND trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(u."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "nha_cung_cap" n ON h."MaNhaCungCap"=n."MaNhaCungCap"
WHERE TRUE
)
SELECT (SELECT COALESCE(SUM(qty),0)
FROM imports
JOIN products USING(pid)
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND cancel=0 AND product IN ('Biosubtyl-II hộp 25 gói'))-(SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND is_valid=1 AND product IN ('Biosubtyl-II hộp 25 gói'));

-- id: q_d8706faef72f | index: 93 | as_of_date: 2026-06-18
-- question: Hqua bán được nhiêu tiền z?
-- TYPE: number
-- result: 11584500
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-17' AND '2026-06-17' AND is_valid=1 AND 1=1;

-- id: q_e5fc1ce4c0a1 | index: 94 | as_of_date: 2025-07-06
-- question: hom nay doanh thu cua hang bao nhieu?
-- TYPE: number
-- result: 6494800
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-07-06' AND '2025-07-06' AND is_valid=1 AND 1=1;

-- id: q_e97f2c304dc0 | index: 95 | as_of_date: 2026-08-08
-- question: 3-2026 nhom ho cam cum chiem may phan tram tong doanh thu?
-- TYPE: percent
-- result: 9.44
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND category IN ('ho cảm cúm'))/NULLIF((SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND is_valid=1 AND 1=1),0),2);

-- id: q_ee2df6a3e957 | index: 96 | as_of_date: 2026-05-08
-- question: tíh tới ngày 8/5/2026, 3 khách nợ nhìu nhứt là ai, từg ngừi kòn nợ bnhiu giùm nhoa
-- TYPE: table
-- result: {"columns": ["khach_hang", "so_tien_no"], "rows": [["Tống Thu Hương", 759000], ["Tô Bình Đức", 728400], ["La Hiếu Long", 375000]]}
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
SELECT r."MaHoaDon" AS "oid", CAST(r."NgayGioThu" AS DATE) AS "day", r."SoTienThu" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2026-05-08'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2026-05-08') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2026-05-08') SELECT ANY_VALUE(customer) AS khach_hang,SUM(remaining) so_tien_no
FROM debt
WHERE remaining>0 AND customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY so_tien_no DESC,customer_id
LIMIT 3;

-- id: q_f1c0ff1d2330 | index: 97 | as_of_date: 2026-08-08
-- question: Hết ngày 08/08/2026, hàng tồn trong kho tính giá vốn là bao nhiêu tiền?
-- TYPE: number
-- result: 102100783
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"raw_the_kho" AS (
SELECT *,CAST("NgayGioPhatSinh" AS VARCHAR) AS date_text
FROM "the_kho"
),
ranked AS (SELECT MaHangHoa pid,TonCuoi stock,ROW_NUMBER() OVER(PARTITION BY MaHangHoa
ORDER BY NgayGioPhatSinh DESC,MaGiaoDichKho DESC) AS rn
FROM raw_the_kho
WHERE SUBSTR(CAST(NgayGioPhatSinh AS VARCHAR),1,10)<='2026-08-08') SELECT ROUND(COALESCE(SUM(stock*cost),0),0)
FROM ranked
JOIN products USING(pid)
WHERE rn=1 AND stock>0;

-- id: q_f20f4f3ec923 | index: 98 | as_of_date: 2026-08-08
-- question: 5-2025 tiệm bán ra bnhiu viên Panadol 500mg hộp 10 vỉ x 12 viên?
-- TYPE: number
-- result: 949
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2025-05-01' AND '2025-05-31' AND is_valid=1 AND product IN ('Panadol 500mg hộp 10 vỉ x 12 viên');

-- id: q_f264ab49a2c8 | index: 99 | as_of_date: 2026-08-08
-- question: Nature's Bounty Vitamin E 400 IU chai 30 viên T5/2026 bán được mấy chai?
-- TYPE: number
-- result: 64
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(qty),0)
FROM sales
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND is_valid=1 AND product IN ('Nature''s Bounty Vitamin E 400 IU chai 30 viên');

-- id: q_f823bf8a8442 | index: 100 | as_of_date: 2026-08-08
-- question: Doanh thu T10/2025 được bao nhiêu?
-- TYPE: number
-- result: 270167800
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1;

-- id: q_f9182884552a | index: 101 | as_of_date: 2026-08-08
-- question: Tien hang nhap vo thang nay tong la bao nhieu z?
-- TYPE: number
-- result: 42484200
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"imports" AS (
SELECT r."MaPhieuNhap" AS "iid", r."MaHangHoa" AS "pid", CAST(h."NgayNhapKho" AS DATE) AS "day", r."SL"*r."DonGiaNhap" AS "amount", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE u."HeSoQuyDoi" END AS "qty", n."TenGoi" AS "supplier", h."MaNhaCungCap" AS "supplier_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(h."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "chi_tiet_nhap" r
JOIN "phieu_nhap" h ON r."MaPhieuNhap"=h."MaPhieuNhap"
JOIN products p ON p.pid=r."MaHangHoa"
LEFT JOIN "don_vi_sp" u ON p.pid=u."MaHangHoa" AND trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(u."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "nha_cung_cap" n ON h."MaNhaCungCap"=n."MaNhaCungCap"
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM imports
WHERE day BETWEEN '2026-08-01' AND '2026-08-08' AND cancel=0;

-- id: q_f9912ee059c9 | index: 102 | as_of_date: 2026-08-08
-- question: Th6/2026 các đơn nhân viên Võ Trung Hoa bán cộng lại được bnhiu tiền hàng?
-- TYPE: number
-- result: 90158700
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND staff IN ('Võ Trung Hoa');

-- id: q_f9f2c930f630 | index: 103 | as_of_date: 2026-03-23
-- question: 7 ngày gần nhất cửa hàng bán được mấy đơn?
-- TYPE: number
-- result: 497
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(DISTINCT oid)
FROM sales
WHERE day BETWEEN '2026-03-17' AND '2026-03-23' AND is_valid=1 AND 1=1;

-- id: q_fa1084dc1d3f | index: 104 | as_of_date: 2026-08-08
-- question: Bà bầu dùng Acemuc Kids 200mg hộp 30 gói được không?
-- TYPE: unanswerable
-- unanswerable: Dữ liệu bán hàng không ghi chỉ định hoặc an toàn dùng thuốc trong thai kỳ.

-- id: q_fb409424a396 | index: 105 | as_of_date: 2026-08-08
-- question: nè mik hỏi xíu, hiện kòn bn lô chua ban het mà hạn dùng rơi zô 120 ngay toi
-- TYPE: number
-- result: 14
WITH "lots" AS (
SELECT "MaHangHoa" AS pid,CAST("HanSuDung" AS DATE) AS expiry,"DonGiaNhap" AS cost,"SLNhapQuyDoi"-COALESCE((SELECT SUM("SLQuyDoi"-"SLTraQuyDoi")
FROM "chi_tiet_don_lo" a
WHERE a."MaLo"=r."MaLo"),0) AS remaining
FROM "lo_hang" r
)
SELECT COUNT(*)
FROM lots
WHERE remaining>0 AND expiry BETWEEN '2026-08-08' AND '2026-12-06';

-- id: q_fbaf2023cfb6 | index: 106 | as_of_date: 2026-08-08
-- question: Thang 6 nam 2025 nhap ve bnhiu vien Tiffy Dey hop 25 vi x 4 vien?
-- TYPE: number
-- result: 1500
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"imports" AS (
SELECT r."MaPhieuNhap" AS "iid", r."MaHangHoa" AS "pid", CAST(h."NgayNhapKho" AS DATE) AS "day", r."SL"*r."DonGiaNhap" AS "amount", r."SL"*CASE WHEN trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(p.unit AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') THEN 1 ELSE u."HeSoQuyDoi" END AS "qty", n."TenGoi" AS "supplier", h."MaNhaCungCap" AS "supplier_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(h."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel"
FROM "chi_tiet_nhap" r
JOIN "phieu_nhap" h ON r."MaPhieuNhap"=h."MaPhieuNhap"
JOIN products p ON p.pid=r."MaHangHoa"
LEFT JOIN "don_vi_sp" u ON p.pid=u."MaHangHoa" AND trim(regexp_replace(replace(strip_accents(lower(CAST(r."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')=trim(regexp_replace(replace(strip_accents(lower(CAST(u."DonViTinh" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_')
LEFT JOIN "nha_cung_cap" n ON h."MaNhaCungCap"=n."MaNhaCungCap"
WHERE TRUE
)
SELECT COALESCE(SUM(qty),0)
FROM imports
JOIN products USING(pid)
WHERE day BETWEEN '2025-06-01' AND '2025-06-30' AND cancel=0 AND product IN ('Tiffy Dey hộp 25 vỉ x 4 viên');

-- id: q_fbe115817066 | index: 107 | as_of_date: 2025-06-16
-- question: Tính tới ngày 16/06/2025, còn bnhiu khách thiếu tiền tiệm z?
-- TYPE: number
-- result: 19
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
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
SELECT r."MaHoaDon" AS "oid", CAST(r."NgayGioThu" AS DATE) AS "day", r."SoTienThu" AS "amount"
FROM "thanh_toan" r
WHERE TRUE
),
debt AS (SELECT o.*,o.total-COALESCE((SELECT SUM(p.amount)
FROM payments p
WHERE p.oid=o.oid AND p.day<='2025-06-16'),0) AS remaining,CAST(date_diff('day',CAST(o.day AS DATE),DATE '2025-06-16') AS INTEGER) AS age
FROM orders o
WHERE cancel=0 AND COALESCE(payment,'') NOT IN ('cod','COD','Thu hộ (COD)') AND COALESCE(channel,'') NOT IN ('shopee','lazada','tiktok','tiki','ecommerce','marketplace') AND o.day<='2025-06-16') SELECT COUNT(DISTINCT customer_id)
FROM debt
WHERE remaining>0;

-- id: q_fc8cdf9ab156 | index: 108 | as_of_date: 2026-08-08
-- question: Tháng 10 năm 2025 có mấy đơn tiền hàng từ 280.000đ trở lên vậy?
-- TYPE: number
-- result: 239
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT COUNT(*)
FROM (SELECT oid
FROM sales
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND is_valid=1 AND 1=1
GROUP BY oid
HAVING SUM(amount)>=280000);

-- id: q_ff354156a3c4 | index: 109 | as_of_date: 2026-08-08
-- question: Dthu nhóm khách sỉ chiếm mấy % tổng dthu tháng 6/26?
-- TYPE: percent
-- result: 13.72
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
)
SELECT ROUND(100.0*(SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND customer_group IN ('sỉ'))/NULLIF((SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND is_valid=1 AND 1=1),0),2);

-- id: q_ffd749264313 | index: 110 | as_of_date: 2026-08-08
-- question: Doanh thu tháng 9/2025 so dới tháng trước lên hay xuống bao nhiêu % dậy?
-- TYPE: percent
-- result: 1.25
WITH "products" AS (
SELECT r."MaHangHoa" AS "pid", r."TenGoi" AS "product", r."DanhMuc" AS "category", r."DonViCoSo" AS "unit", r."GiaVonHang" AS "cost"
FROM "san_pham" r
WHERE TRUE
),
"_lines" AS (
SELECT c."LoaiKhachHang" AS "customer_group", o."KenhBanHang" AS "channel", o."PhuongThucTT" AS "payment", o."MaNhanVien" AS "employee", o."MaNhanVien" AS "staff_id", s."TenGoi" AS "staff", EXTRACT(hour
FROM o."ThoiGianLap") AS "hour", o."TongThanhToan" AS "total", NULL AS "payable", NULL AS "discount", NULL AS "trade_in", r."GiaDonVi" AS "price", r."SL"*r."GiaVonLucBan" AS "cost", p.category AS "category", p.unit AS "unit", m."ThanhPhanChinh" AS "ingredient", m."BanTheoDon" AS "prescription", NULL AS "model", NULL AS "note", CAST(r."MaHoaDon" AS VARCHAR) AS "oid", CAST(o."NgayLap" AS DATE) AS "day", p.product AS "product", p.pid AS "pid", r."SLQuyDoi" AS "qty", r."TriGia" AS "amount", c."TenGoi" AS "customer", o."MaKhachHang" AS "customer_id", CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '(^|_)(huy|cancel[a-z]*|khong_giao_duoc)(_|$)'),FALSE) AS INTEGER) AS "cancel", GREATEST(CAST(COALESCE(regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(o."TinhTrang" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), 'tra_hang|tra_lai|tra_ve|doi_tra|hoan_hang|hoan_tra|return|(^|_)khach_(mang_)?tra(_|$)|hang_tra'),FALSE) AS INTEGER),CAST(r."MaHoaDon" IN (SELECT "MaHoaDon"
FROM "tra_hang" UNION SELECT "MaHoaDon"
FROM "chi_tiet_don_lo"
WHERE "SLTraQuyDoi">0) AS INTEGER)) AS "returned"
FROM "chi_tiet_don" r
JOIN "don_hang" o ON r."MaHoaDon"=o."MaHoaDon"
JOIN products p ON r."MaHangHoa"=p.pid
LEFT JOIN "khach_hang" c ON o."MaKhachHang"=c."MaKhachHang"
LEFT JOIN "thong_tin_thuoc" m ON p.pid=m."MaHangHoa"
LEFT JOIN "nhan_vien" s ON o."MaNhanVien"=s."MaNhanVien"
WHERE TRUE
),
"sales" AS (
SELECT * EXCLUDE(cancel,returned),MAX(cancel) OVER w AS cancel,MAX(returned) OVER w AS returned,CAST(MAX(cancel) OVER w=0 AND MAX(returned) OVER w=0 AS INTEGER) AS is_valid
FROM _lines WINDOW w AS (PARTITION BY oid)
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND is_valid=1 AND 1=1),b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM sales
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND is_valid=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;
