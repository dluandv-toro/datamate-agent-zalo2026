# Groundtruth tham chiếu public test — dev_001 đến dev_014

Bản tính lại từ dữ liệu phát hành trong `public_test/`, đủ **1.000 câu**. Đây là đáp án tham chiếu nội bộ, **chưa phải đáp án chính thức**. Không có đáp án ẩn hoặc kết quả chấm từng câu để xác nhận điểm leaderboard bằng 1.

Bản hiện tại áp dụng **`public_test/rulebook.md`** vừa được bổ sung. So với bản đã nộp được 0,93 (`1c5aed4`), có **35 câu thay đổi kết quả hoặc type**: 27 câu ở dev_011/dev_014 do trước đây bỏ sót ghi chú trả hàng “khách mang trả”, 4 câu có định nghĩa xếp hạng trong rulebook public, và 4 câu sửa xe phải loại bảo hành khỏi số lượt làm việc/khách quen. Ngoài ra, 4 câu chỉ đổi cách viết tên khách sang cách viết khác có trong dữ liệu. Theo công thức +1/−1, sửa đúng 35 câu trên 1.000 câu tương ứng tăng 0,07; đây là đối chiếu mức chênh, chưa phải kết quả chấm mới.

## Chỉ cần dùng những gì?

Hằng ngày chỉ cần bản nộp `submission_dev001_dev014_full.jsonl` và thư mục `query/`. Bản nộp 449 câu là tùy chọn.

`tools/` giữ mã tái tạo, `audit/` giữ kết quả đối chiếu, `legacy/` giữ bản cũ; `.cache/` chỉ là dữ liệu trung gian có thể tạo lại.

## File dùng để nộp và đối chứng

- `submission_dev001_dev014_full.jsonl`: bản nộp mới, đủ 1.000 ID.
- `submission_dev007_dev014_full.jsonl`: bản nộp mới cho 449 câu dev_007–dev_014.
- `query/dev_001.sql` đến `query/dev_014.sql`: **đúng 14 file SQL**, mỗi business một file. Mỗi khối có ID, câu hỏi, `as_of_date`, type và kết quả tính lại. Câu `unanswerable` có chú thích lý do, không có truy vấn giả trả về đáp án cố định.
- `audit/reference_pipeline.jsonl`: câu hỏi, đáp án và SQL **DuckDB** tương ứng các file trên.
- `audit/reference_recalculated.jsonl`: phép tính độc lập trên database SQLite chuẩn hóa, dùng để đối chiếu với SQL pipeline.
- `audit/answer_changes.jsonl`: các mục thay đổi so với baseline ban đầu (bản trước lần nộp 0,93), có giá trị cũ/mới và ID. Có cả thay đổi cách viết tên và nhiễu số thực; số mục thay đổi không phải số câu được xác nhận sai trên leaderboard.
- `audit/pipeline_validation.json`: số truy vấn thực thi và khớp phép tính độc lập theo business; `official_score` để `null`.
- `audit/baseline_answers.jsonl`: đáp án cũ để so sánh và tái tạo lịch sử thay đổi.

`legacy/groundtruth_dev_001_006.jsonl`, `legacy/validation_report.json` và bản `safe` là tài liệu của bản trước. Dùng bản `full` mới và `audit/reference_pipeline.jsonl` khi đối chứng hiện tại. File cũ dev_001–dev_006 còn được bộ dựng dùng làm đầu vào kế hoạch SQL, sau đó **chạy lại truy vấn trên dữ liệu gốc**, không sao chép đáp án cũ làm đáp án mới.

## SQL chạy trên bảng nào?

SQL dùng **DuckDB và đúng bảng do `src.ingest.load_business()` tạo**, với `canon=False`, tương ứng cấu hình mặc định khi chưa bật `--canon-names`. Ví dụ: `so_chi_tiet_ban_hang`, `banhang_tonghop_banhang_all`, `chi_tiet_hoa_don`, `chitiethoadon_1_all`, `don_hang`, `sobanhang_all`.

Các tên `sales`, `orders`, `payments`, `products` là **CTE cục bộ**, định nghĩa ngay trong từng câu SQL từ bảng/cột thật của pipeline. Không cần tạo các bảng tham chiếu này trong DuckDB. SQL không phụ thuộc vào SQLite hay giá trị đáp án đã lưu. Các view động `v_sales`/`v_orders` do LLM tạo trong một lần inference cũng không phải điều kiện để chạy truy vấn đối chứng.

Mỗi câu là một `SELECT`/`WITH` độc lập. Chọn toàn bộ khối của một ID trong file SQL để chạy bằng SQL editor. Các CTE chuẩn hóa tên hàng, đơn vị và trạng thái nằm trong khối để kiểm tra được cách tính.

## Tính lại toàn bộ từ đầu

Chạy từ thư mục gốc repository, trong môi trường đã cài `pandas`, `openpyxl` và `duckdb`:

```bash
python groundtruth/tools/build_reference.py --data public_test
```

Quy trình yêu cầu `public_test/rulebook.md`, ghi SHA-256 của rulebook vào báo cáo, dựng lại database độc lập, tính đủ 1.000 đáp án, gọi chính `load_business()` để đọc dữ liệu như pipeline, thực thi SQL DuckDB và đối chiếu kết quả. Chỉ khi mọi truy vấn của các business đã chọn khớp mới xuất file SQL cuối cùng. Bước kiểm tra pipeline từ chối đáp án tham chiếu đã dựng với rulebook có SHA-256 khác.

Sau khi đã dựng dữ liệu, có thể tái sinh và kiểm tra SQL bằng cache:

```bash
python groundtruth/tools/build_reference.py --data public_test --reuse-db --reuse-pipeline
```

Chỉ kiểm tra lại lớp SQL pipeline:

```bash
python groundtruth/tools/build_pipeline_reference.py --data public_test --reuse-pipeline
```

Cache nằm trong `.cache/databases/*.sqlite` và `.cache/pipeline/*.duckdb`; chúng được tạo từ dữ liệu gốc và không đưa vào git. Khi dữ liệu hoặc mã ingest thay đổi, chạy lại lệnh đầy đủ, không dùng hai tùy chọn reuse.

## Đối chứng một câu bằng pipeline

```python
import json
from pathlib import Path
from src.ingest import load_business
from src.sqlexec import run_sql, to_answer

records = [json.loads(line) for line in Path(
    "groundtruth/audit/reference_pipeline.jsonl"
).read_text(encoding="utf-8").splitlines()]
r = next(x for x in records if x["id"] == "q_014cdcc1da6e")
db, meta = load_business(Path("public_test"), r["business_id"], canon=False)
try:
    columns, rows = run_sql(db, r["sql"])
    actual = to_answer(r["type"], columns, rows)
    print(r["question"])
    print("Đáp án lưu:", r["answer"])
    print("Chạy lại:", actual)
finally:
    db.close()
```

## Những phần đã kiểm tra

- Đủ 551 câu dev_001–dev_006 và 449 câu dev_007–dev_014, không trùng hoặc thiếu ID.
- 969 SQL DuckDB thực thi được và khớp kết quả tính độc lập; 31 câu không đủ thông tin để trả lời. Khớp số theo giá trị, không dùng sai số 1%.
- Xếp hạng theo rulebook public: trung thành theo số ngày mua, ưa chuộng theo số đơn, hay đổi ý theo số đơn huỷ, thợ chăm chỉ theo số ngày làm việc (kể cả bảo hành).
- Dev_003: giá vốn dòng bán bằng giá vốn **một đơn vị bán** nhân số lượng theo đơn vị bán; đối chiếu công nợ cuối kỳ với cột nguồn.
- Dev_005: quy đổi nhiều cấp, bao gồm đơn vị ingest tách sang cột `Tỉ lệ quy đổi (đơn vị ghi kèm)`.
- Dev_006: tồn theo lô khớp thẻ kho; nợ theo ngày hỏi tính các lần thu đến ngày đó.
- Dev_007–dev_008: tổng thành tiền dòng hàng khớp tổng tiền hàng nguồn của từng đơn; loại cả đơn nếu có trả hàng.
- Dev_011 và dev_014: nhận diện cả ghi chú “khách mang trả”, loại toàn bộ đơn trả khỏi doanh thu/số đơn hợp lệ; tổng dòng hàng trừ bớt và giá thu máy cũ khớp tiền khách phải trả.
- Dev_012: gộp cách viết dòng xe, nhận diện biển số và các cách ghi việc sửa xe; mỗi dòng là một lượt, giữ cả lượt có nội dung giống nhau. Số lượt làm từng việc không tính bảo hành; khách quen chỉ tính các phiếu có thu tiền. Trung bình theo thứ chia cho mọi ngày thứ đó trong kỳ, kể cả ngày không có phiếu.

Đối chiếu hai cách tính giúp phát hiện lỗi xử lý dữ liệu và SQL. Các cách hiểu ngôn ngữ hoặc tiêu chí không được ghi rõ vẫn cần đánh giá bằng đáp án chính thức. Không dùng nhãn public test này để fine-tune hoặc đưa vào ngân hàng few-shot.
