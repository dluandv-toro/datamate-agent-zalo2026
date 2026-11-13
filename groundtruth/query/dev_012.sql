-- dev_012: DuckDB SQL over the tables exposed to the pipeline LLM.
-- Load with src.ingest.load_business(public_test, business_id, canon=False).
-- Every question is one standalone read-only SELECT/WITH.
-- CTEs normalize the original columns inside each query; no reference tables are required.
-- Schema sources: danhsachtho, calendar, sosuaxe_all

-- id: q_027f5441831d | index: 0 | as_of_date: 2026-08-31
-- question: Tháng 8/2025 thợ Đoàn Bảo Phúc lãnh bao nhiêu tiền huê hồng?
-- TYPE: number
-- result: 8421700
WITH "staff" AS (
SELECT r."Họ tên" AS "name", r."Hoa hồng (%)" AS "rate", regexp_extract(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Họ tên" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '([^_]+)$', 1) AS "mechanic"
FROM "danhsachtho" r
WHERE TRUE
),
"repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT ROUND(SUM(amount)*ANY_VALUE(rate)/100.0,0)
FROM repairs
JOIN staff USING(mechanic)
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND mechanic='phuc';

-- id: q_05cde771f4c3 | index: 1 | as_of_date: 2026-08-31
-- question: Th2/2026 không tính xe quay lại bảo hành, bình quân 1 phiếu sửa hết bnhiu tiền?
-- TYPE: number
-- result: 226846
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT ROUND(AVG(amount),0)
FROM repairs
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND amount>0;

-- id: q_06b7f437fcc4 | index: 2 | as_of_date: 2026-08-31
-- question: Tho Dam Lan An thang nay lam duoc tong bao nhieu tien roi?
-- TYPE: number
-- result: 25180500
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND 1=1 AND mechanic='an';

-- id: q_07e2508ad671 | index: 3 | as_of_date: 2026-08-31
-- question: check jum, shop mik thang nay bn chiec SH Mode khac nhau zo sua hen
-- TYPE: number
-- result: 27
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COUNT(DISTINCT plate)
FROM repairs
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND model='SH Mode';

-- id: q_1205eaa6091a | index: 4 | as_of_date: 2026-08-31
-- question: Doanh thu T8/2025 so thang lien truoc, cao hay thap hon bao nhieu % nhi?
-- TYPE: percent
-- result: 16.03
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND 1=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2025-07-01' AND '2025-07-31' AND 1=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_1c0046277ff9 | index: 5 | as_of_date: 2026-08-31
-- question: Bảng hoa hồng thợ th7/2026, ai nhiều tiền thì xếp lên trên nghe.
-- TYPE: table
-- result: {"columns": ["tho", "hoa_hong"], "rows": [["Đàm Lan An", 9296595], ["Hà Loan Đạt", 7548960], ["Đoàn Bảo Phúc", 5910100], ["Lương Chi Đức", 5737000]]}
WITH "staff" AS (
SELECT r."Họ tên" AS "name", r."Hoa hồng (%)" AS "rate", regexp_extract(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Họ tên" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '([^_]+)$', 1) AS "mechanic"
FROM "danhsachtho" r
WHERE TRUE
),
"repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT ANY_VALUE(name) AS tho,ROUND(SUM(amount)*ANY_VALUE(rate)/100.0,0) AS hoa_hong
FROM repairs
JOIN staff USING(mechanic)
WHERE day BETWEEN '2026-07-01' AND '2026-07-31'
GROUP BY mechanic
ORDER BY hoa_hong DESC,ANY_VALUE(name);

-- id: q_20b7bbf203c7 | index: 6 | as_of_date: 2026-08-31
-- question: Hoa hồng từng thợ th 3/26, cho bảng xếp tiền giảm dần nghe?
-- TYPE: table
-- result: {"columns": ["tho", "hoa_hong"], "rows": [["Đàm Lan An", 8001675], ["Hà Loan Đạt", 7363040], ["Đoàn Bảo Phúc", 6251840], ["Lương Chi Đức", 5608625]]}
WITH "staff" AS (
SELECT r."Họ tên" AS "name", r."Hoa hồng (%)" AS "rate", regexp_extract(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Họ tên" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '([^_]+)$', 1) AS "mechanic"
FROM "danhsachtho" r
WHERE TRUE
),
"repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT ANY_VALUE(name) AS tho,ROUND(SUM(amount)*ANY_VALUE(rate)/100.0,0) AS hoa_hong
FROM repairs
JOIN staff USING(mechanic)
WHERE day BETWEEN '2026-03-01' AND '2026-03-31'
GROUP BY mechanic
ORDER BY hoa_hong DESC,ANY_VALUE(name);

-- id: q_2536e243a16c | index: 7 | as_of_date: 2026-08-31
-- question: Quý 2/2026 tổng dthu bnhiu rứa?
-- TYPE: number
-- result: 284964500
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2026-04-01' AND '2026-06-30' AND 1=1 AND 1=1;

-- id: q_2e00e336cad2 | index: 8 | as_of_date: 2026-08-31
-- question: Tháng ni đếm phiếu sửa xe được mấy phiếu?
-- TYPE: number
-- result: 457
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COUNT(*)
FROM repairs
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND 1=1 AND 1=1;

-- id: q_31cad30c7e96 | index: 9 | as_of_date: 2026-08-31
-- question: Tổng dthu tháng 2/26 là bnhiu hè?
-- TYPE: number
-- result: 103895500
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND 1=1 AND 1=1;

-- id: q_32733a8ce625 | index: 10 | as_of_date: 2026-08-31
-- question: 10/2025 dòng xe mô đem lại nhiều tiền sửa nhất?
-- TYPE: string
-- result: "Wave Alpha"
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT model
FROM repairs
WHERE day BETWEEN '2025-10-01' AND '2025-10-31'
GROUP BY model
ORDER BY SUM(amount) DESC,model
LIMIT 1;

-- id: q_33cb3a334a80 | index: 11 | as_of_date: 2026-08-31
-- question: Tháng 8/2025 thợ Hà Loan Đạt mần được bao nhiêu lượt xe?
-- TYPE: number
-- result: 88
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COUNT(*)
FROM repairs
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND 1=1 AND mechanic='dat';

-- id: q_34a5b4766a27 | index: 12 | as_of_date: 2026-08-31
-- question: Phiếu có thu tiền tháng 8 năm 2025 trung bình 1 phiếu bao nhiêu tiền hè?
-- TYPE: number
-- result: 218604
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT ROUND(AVG(amount),0)
FROM repairs
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND amount>0;

-- id: q_35b891c4eebe | index: 13 | as_of_date: 2026-08-31
-- question: Trong tháng 3/2026, ai là thợ nhiệt tình nhất?
-- TYPE: unanswerable
-- unanswerable: Dữ liệu phát hành không ghi thông tin hoặc tiêu chí khách quan cần để trả lời câu hỏi này.

-- id: q_36edc7d2e347 | index: 14 | as_of_date: 2026-08-31
-- question: Th3/2026 thợ mô làm nhiều lựơt xe nhất?
-- TYPE: string
-- result: "Đàm Lan An"
WITH "staff" AS (
SELECT r."Họ tên" AS "name", r."Hoa hồng (%)" AS "rate", regexp_extract(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Họ tên" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '([^_]+)$', 1) AS "mechanic"
FROM "danhsachtho" r
WHERE TRUE
),
"repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT ANY_VALUE(name) AS name
FROM repairs
JOIN staff USING(mechanic)
WHERE day BETWEEN '2026-03-01' AND '2026-03-31'
GROUP BY mechanic
ORDER BY COUNT(*) DESC,ANY_VALUE(name)
LIMIT 1;

-- id: q_3da612131082 | index: 15 | as_of_date: 2026-08-31
-- question: Th2/2026 thợ mô hoa hồng cao nhất?
-- TYPE: string
-- result: "Hà Loan Đạt"
WITH "staff" AS (
SELECT r."Họ tên" AS "name", r."Hoa hồng (%)" AS "rate", regexp_extract(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Họ tên" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '([^_]+)$', 1) AS "mechanic"
FROM "danhsachtho" r
WHERE TRUE
),
"repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT ANY_VALUE(name) AS name
FROM repairs
JOIN staff USING(mechanic)
WHERE day BETWEEN '2026-02-01' AND '2026-02-28'
GROUP BY mechanic
ORDER BY SUM(amount)*ANY_VALUE(rate) DESC,ANY_VALUE(name)
LIMIT 1;

-- id: q_3e6a7564332d | index: 16 | as_of_date: 2026-08-31
-- question: Ngày nào trong tháng 10 năm 2025 tiệm bán được nhiều tiền nhất?
-- TYPE: date
-- result: "2025-10-04"
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT day
FROM repairs
WHERE day BETWEEN '2025-10-01' AND '2025-10-31'
GROUP BY day
ORDER BY SUM(amount) DESC,day
LIMIT 1;

-- id: q_4067c5f50ef7 | index: 17 | as_of_date: 2026-08-31
-- question: Th2/2026 tiệm lên bnhiu phiếu sửa xe?
-- TYPE: number
-- result: 470
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COUNT(*)
FROM repairs
WHERE day BETWEEN '2026-02-01' AND '2026-02-28' AND 1=1 AND 1=1;

-- id: q_40a6843b2c37 | index: 18 | as_of_date: 2025-11-06
-- question: Tong tien ban hang hom qua?
-- TYPE: number
-- result: 4038000
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2025-11-05' AND '2025-11-05' AND 1=1 AND 1=1;

-- id: q_4375c623b7c7 | index: 19 | as_of_date: 2026-08-31
-- question: Trong tháng 1, ngày mà tiệm bán ra nhiều tiền nhất là ngày nào nhỉ?
-- TYPE: date
-- result: "2026-01-31"
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT day
FROM repairs
WHERE day BETWEEN '2026-01-01' AND '2026-01-31'
GROUP BY day
ORDER BY SUM(amount) DESC,day
LIMIT 1;

-- id: q_4d15340145ad | index: 20 | as_of_date: 2026-08-31
-- question: T8/2026 ngay nao ban duoc nhieu tien nhat?
-- TYPE: date
-- result: "2026-08-30"
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT day
FROM repairs
WHERE day BETWEEN '2026-08-01' AND '2026-08-31'
GROUP BY day
ORDER BY SUM(amount) DESC,day
LIMIT 1;

-- id: q_4e280a1755de | index: 21 | as_of_date: 2026-08-31
-- question: Lượt xe sửa điện tháng 8/25 bnhiu?
-- TYPE: number
-- result: 25
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COUNT(*)
FROM repairs
WHERE day BETWEEN '2025-08-01' AND '2025-08-31' AND 1=1 AND warranty=0 AND work LIKE '%dien%';

-- id: q_508b7320c153 | index: 22 | as_of_date: 2026-08-31
-- question: Trong quý 3 năm 2025, doanh thu của cửa hàng được bao nhiêu tiền?
-- TYPE: number
-- result: 261978500
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2025-07-01' AND '2025-09-30' AND 1=1 AND 1=1;

-- id: q_569dcd86abb4 | index: 23 | as_of_date: 2026-08-31
-- question: Th3/2026 trung bình mỗi thứ Tư tiệm xửa mấy nượt xe?
-- TYPE: number
-- result: 13.5
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT ROUND(1.0*(SELECT COUNT(*)
FROM repairs
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND strftime(CAST(day AS DATE),'%w')='3')/NULLIF((SELECT COUNT(*)
FROM calendar
WHERE date BETWEEN '2026-03-01' AND '2026-03-31' AND strftime(CAST(date AS DATE),'%w')='3'),0),2);

-- id: q_5ec7806c7f29 | index: 24 | as_of_date: 2026-08-31
-- question: Trong tháng 1/2026, bao nhiêu xe Air Blade khác nhau vào tiệm?
-- TYPE: number
-- result: 61
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COUNT(DISTINCT plate)
FROM repairs
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND model='Air Blade';

-- id: q_6b5bd6d88cc7 | index: 25 | as_of_date: 2026-08-31
-- question: Quý 4/2025 phiếu bảo hành chiếm bnhiu % số phiếu thu tiền rứa?
-- TYPE: percent
-- result: 2.91
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
),
a(v) AS (SELECT COUNT(*)
FROM repairs
WHERE day BETWEEN '2025-10-01' AND '2025-12-31' AND 1=1 AND warranty=1), b(v) AS (SELECT COUNT(*)
FROM repairs
WHERE day BETWEEN '2025-10-01' AND '2025-12-31' AND 1=1 AND amount>0) SELECT ROUND(100.0*a.v/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_78126a171991 | index: 26 | as_of_date: 2025-10-17
-- question: Doanh thu bữa ni của tiệm được bao nhiêu?
-- TYPE: number
-- result: 3294000
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2025-10-17' AND '2025-10-17' AND 1=1 AND 1=1;

-- id: q_79b2abb21862 | index: 27 | as_of_date: 2025-10-05
-- question: Hôm qua tiệm thu về bao nhiêu doanh thu?
-- TYPE: number
-- result: 5602000
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2025-10-04' AND '2025-10-04' AND 1=1 AND 1=1;

-- id: q_7de8d58e315c | index: 28 | as_of_date: 2026-08-31
-- question: Tháng 9/2025 tiệm thay dầu láp cho bao nhiêu lượt xe?
-- TYPE: number
-- result: 26
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COUNT(*)
FROM repairs
WHERE day BETWEEN '2025-09-01' AND '2025-09-30' AND 1=1 AND warranty=0 AND (work LIKE '%lap%' OR work LIKE '%hop_so%');

-- id: q_7f91e434b0fc | index: 29 | as_of_date: 2026-08-31
-- question: Tháng 10 năm 2025 có mấy chiếc xe vô sửa từ 2 lần trở lênn?
-- TYPE: number
-- result: 33
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COUNT(*)
FROM (SELECT plate
FROM repairs
WHERE day BETWEEN '2025-10-01' AND '2025-10-31' AND amount>0
GROUP BY plate
HAVING COUNT(*)>=2);

-- id: q_82711851c76a | index: 30 | as_of_date: 2026-08-31
-- question: Tháng 5 năm 2026 thợ Đoàn Bảo Phúc sửa được nhiêu lượt xe hè?
-- TYPE: number
-- result: 115
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COUNT(*)
FROM repairs
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND 1=1 AND mechanic='phuc';

-- id: q_8ce765944937 | index: 31 | as_of_date: 2026-08-31
-- question: ê, kac ngay thứ 3 thang nay trung binh 1 ngay kó bnhiu luot xe zô shop mik z nè 📊
-- TYPE: number
-- result: 14
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT ROUND(1.0*(SELECT COUNT(*)
FROM repairs
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND strftime(CAST(day AS DATE),'%w')='2')/NULLIF((SELECT COUNT(*)
FROM calendar
WHERE date BETWEEN '2026-08-01' AND '2026-08-31' AND strftime(CAST(date AS DATE),'%w')='2'),0),2);

-- id: q_99f979b5d0b4 | index: 32 | as_of_date: 2026-08-31
-- question: So với tháng trước đó, 7/2026 dthu lên hay xuống mấy %?
-- TYPE: percent
-- result: 3.07
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND 1=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2026-06-01' AND '2026-06-30' AND 1=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_9f2824253517 | index: 33 | as_of_date: 2026-08-31
-- question: xem júp mik nha, tháng này thợ Đàm Lan An làm đc mí phiếu sửa xe hen
-- TYPE: number
-- result: 116
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COUNT(*)
FROM repairs
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND 1=1 AND mechanic='an';

-- id: q_a225dc12182c | index: 34 | as_of_date: 2026-08-31
-- question: Trong tháng 9/2025, ai là thợ chăm chỉ nhất?
-- TYPE: string
-- result: "Hà Loan Đạt"
WITH "staff" AS (
SELECT r."Họ tên" AS "name", r."Hoa hồng (%)" AS "rate", regexp_extract(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Họ tên" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '([^_]+)$', 1) AS "mechanic"
FROM "danhsachtho" r
WHERE TRUE
),
"repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT ANY_VALUE(name) AS name
FROM repairs
JOIN staff USING(mechanic)
WHERE day BETWEEN '2025-09-01' AND '2025-09-30'
GROUP BY mechanic
ORDER BY COUNT(DISTINCT day) DESC,ANY_VALUE(name)
LIMIT 1;

-- id: q_ad512cd0cb75 | index: 35 | as_of_date: 2026-08-31
-- question: 3/26 thợ mô làm ra nhiều tiền nhất rứa?
-- TYPE: string
-- result: "Đàm Lan An"
WITH "staff" AS (
SELECT r."Họ tên" AS "name", r."Hoa hồng (%)" AS "rate", regexp_extract(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Họ tên" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '([^_]+)$', 1) AS "mechanic"
FROM "danhsachtho" r
WHERE TRUE
),
"repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT ANY_VALUE(name) AS name
FROM repairs
JOIN staff USING(mechanic)
WHERE day BETWEEN '2026-03-01' AND '2026-03-31'
GROUP BY mechanic
ORDER BY SUM(amount) DESC,ANY_VALUE(name)
LIMIT 1;

-- id: q_b127103da0d2 | index: 36 | as_of_date: 2026-08-31
-- question: Luong Chi Duc thang 4/26 ban tong cong bnhiu tien?
-- TYPE: number
-- result: 20339500
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND 1=1 AND mechanic='duc';

-- id: q_b3059f66db30 | index: 37 | as_of_date: 2026-08-31
-- question: Thợ nhận nhiều phiếu sửa nhất tháng ni là ai rứa?
-- TYPE: string
-- result: "Đoàn Bảo Phúc"
WITH "staff" AS (
SELECT r."Họ tên" AS "name", r."Hoa hồng (%)" AS "rate", regexp_extract(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Họ tên" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '([^_]+)$', 1) AS "mechanic"
FROM "danhsachtho" r
WHERE TRUE
),
"repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT ANY_VALUE(name) AS name
FROM repairs
JOIN staff USING(mechanic)
WHERE day BETWEEN '2026-08-01' AND '2026-08-31'
GROUP BY mechanic
ORDER BY COUNT(*) DESC,ANY_VALUE(name)
LIMIT 1;

-- id: q_b342fe1e1211 | index: 38 | as_of_date: 2026-08-31
-- question: Th4/2026 thợ nào làm ra dthu cao nhất?
-- TYPE: string
-- result: "Hà Loan Đạt"
WITH "staff" AS (
SELECT r."Họ tên" AS "name", r."Hoa hồng (%)" AS "rate", regexp_extract(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Họ tên" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '([^_]+)$', 1) AS "mechanic"
FROM "danhsachtho" r
WHERE TRUE
),
"repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT ANY_VALUE(name) AS name
FROM repairs
JOIN staff USING(mechanic)
WHERE day BETWEEN '2026-04-01' AND '2026-04-30'
GROUP BY mechanic
ORDER BY SUM(amount) DESC,ANY_VALUE(name)
LIMIT 1;

-- id: q_b6d750b9ba50 | index: 39 | as_of_date: 2026-08-31
-- question: Có bao nhiêu chiếc xe Wave Alpha được mang tới sửa tháng 12/2025, mỗi xe tính một lần?
-- TYPE: number
-- result: 50
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COUNT(DISTINCT plate)
FROM repairs
WHERE day BETWEEN '2025-12-01' AND '2025-12-31' AND model='Wave Alpha';

-- id: q_c3158f13ca1c | index: 40 | as_of_date: 2026-08-31
-- question: Th9/2025 đến hết th11/2025 tiệm có bnhiu xe khách quen, tức xe vô sửa từ 2 lần trở lên z?
-- TYPE: number
-- result: 200
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COUNT(*)
FROM (SELECT plate
FROM repairs
WHERE day BETWEEN '2025-09-01' AND '2025-11-30' AND amount>0
GROUP BY plate
HAVING COUNT(*)>=2);

-- id: q_c38425d8aec8 | index: 41 | as_of_date: 2026-08-31
-- question: Tháng ni bnhiu phiếu sửa có vá ruột xe rứa?
-- TYPE: number
-- result: 98
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COUNT(*)
FROM repairs
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND 1=1 AND warranty=0 AND instr('_'||work||'_', '_va_')>0;

-- id: q_c69505022fd3 | index: 42 | as_of_date: 2026-08-31
-- question: e ơi cko a xin cái bảng tien hoa hồng kua mọi thợ th11/2025 nha, xep tu cao xuong thap
-- TYPE: table
-- result: {"columns": ["tho", "hoa_hong"], "rows": [["Hà Loan Đạt", 7194720], ["Đoàn Bảo Phúc", 7183120], ["Lương Chi Đức", 6234625], ["Đàm Lan An", 6181560]]}
WITH "staff" AS (
SELECT r."Họ tên" AS "name", r."Hoa hồng (%)" AS "rate", regexp_extract(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Họ tên" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '([^_]+)$', 1) AS "mechanic"
FROM "danhsachtho" r
WHERE TRUE
),
"repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT ANY_VALUE(name) AS tho,ROUND(SUM(amount)*ANY_VALUE(rate)/100.0,0) AS hoa_hong
FROM repairs
JOIN staff USING(mechanic)
WHERE day BETWEEN '2025-11-01' AND '2025-11-30'
GROUP BY mechanic
ORDER BY hoa_hong DESC,ANY_VALUE(name);

-- id: q_c803650fe803 | index: 43 | as_of_date: 2026-08-31
-- question: Quý 2/2026 bnhiu nượt xe quay lại bảo hành?
-- TYPE: number
-- result: 39
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COUNT(*)
FROM repairs
WHERE day BETWEEN '2026-04-01' AND '2026-06-30' AND 1=1 AND warranty=1;

-- id: q_d3b768308def | index: 44 | as_of_date: 2026-08-31
-- question: Doanh thu tháng 4/2026 tăng dảm bao nhiêu % xo với tháng liền trước?
-- TYPE: percent
-- result: -6.69
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
),
a(v) AS (SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2026-04-01' AND '2026-04-30' AND 1=1 AND 1=1), b(v) AS (SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2026-03-01' AND '2026-03-31' AND 1=1 AND 1=1) SELECT ROUND(100.0*(a.v-b.v)/NULLIF(b.v,0),2)
FROM a,b;

-- id: q_e4fd11ebbadf | index: 45 | as_of_date: 2026-08-31
-- question: Th5/2026 dthu cũa tiệm ra bao nhiêu rứa?
-- TYPE: number
-- result: 106139500
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2026-05-01' AND '2026-05-31' AND 1=1 AND 1=1;

-- id: q_eb606434a18e | index: 46 | as_of_date: 2026-08-31
-- question: 08/2026 tiệm nhận mấy phiếu bảo hành rứa?
-- TYPE: number
-- result: 15
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COUNT(*)
FROM repairs
WHERE day BETWEEN '2026-08-01' AND '2026-08-31' AND 1=1 AND warranty=1;

-- id: q_ec8d9cfa0f6b | index: 47 | as_of_date: 2026-08-31
-- question: Tính bình quân 1 phiếu thu tiền th1/2026 được nhiêu rứa?
-- TYPE: number
-- result: 234644
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT ROUND(AVG(amount),0)
FROM repairs
WHERE day BETWEEN '2026-01-01' AND '2026-01-31' AND amount>0;

-- id: q_f3a93a869037 | index: 48 | as_of_date: 2026-08-31
-- question: 7-2026 tien hang cac phieu tho Ha Loan Dat lam cong lai bnhiu?
-- TYPE: number
-- result: 23590500
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2026-07-01' AND '2026-07-31' AND 1=1 AND mechanic='dat';

-- id: q_f9c80cc2d330 | index: 49 | as_of_date: 2026-08-31
-- question: Tháng 11/25 tiệm bán tổng cộng đươcj bnhiu tiền?
-- TYPE: number
-- result: 91808000
WITH "repairs" AS (
SELECT CAST(r."Ngày" AS DATE) AS "day", r."Tiền" AS "amount", regexp_replace(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Thợ" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'), '^(a_|anh_)', '') AS "mechanic", upper(regexp_replace(regexp_extract(r."Xe", '[0-9]{2}\s*[A-Za-z][0-9]?\s*[-.]?\s*[0-9]{3}[.]?[0-9]{2}', 0), '[^A-Za-z0-9]', '', 'g')) AS "plate", CASE trim(regexp_replace(replace(strip_accents(lower(CAST(regexp_replace(r."Xe", '[0-9].*$', '') AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') WHEN 'airblade' THEN 'Air Blade' WHEN 'air_blade' THEN 'Air Blade' WHEN 'ab' THEN 'Air Blade' WHEN 'wave_alpha' THEN 'Wave Alpha' WHEN 'wave' THEN 'Wave Alpha' WHEN 'alpha' THEN 'Wave Alpha' WHEN 'wave_rsx' THEN 'Wave RSX' WHEN 'rsx' THEN 'Wave RSX' WHEN 'sh_mode' THEN 'SH Mode' WHEN 'shmode' THEN 'SH Mode' WHEN 'ex' THEN 'Exciter' WHEN 'exciter' THEN 'Exciter' WHEN 'vision' THEN 'Vision' WHEN 'lead' THEN 'Lead' WHEN 'grande' THEN 'Grande' WHEN 'future' THEN 'Future' WHEN 'vario' THEN 'Vario' WHEN 'sirius' THEN 'Sirius' WHEN 'sirius_fi' THEN 'Sirius' WHEN 'winner' THEN 'Winner X' WHEN 'winner_x' THEN 'Winner X' WHEN 'janus' THEN 'Janus' WHEN 'sh' THEN 'SH' END AS "model", trim(regexp_replace(replace(strip_accents(lower(CAST(r."Làm gì" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_') AS "work", CAST(r."Tiền"=0 AND regexp_matches(trim(regexp_replace(replace(strip_accents(lower(CAST(r."Ghi chú" AS VARCHAR))), 'đ', 'd'), '[^a-z0-9]+', '_', 'g'), '_'),'bao_hanh|bh') AS INTEGER) AS "warranty"
FROM "sosuaxe_all" r
WHERE TRUE
)
SELECT COALESCE(SUM(amount),0)
FROM repairs
WHERE day BETWEEN '2025-11-01' AND '2025-11-30' AND 1=1 AND 1=1;
