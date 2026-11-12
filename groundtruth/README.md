# DataMate — Groundtruth tham chiếu dev_001–dev_006

Bộ đáp án **nội bộ**, tính từ `public_test.zip` được cung cấp trong cuộc trò chuyện, theo rulebook và README phát hành. **Không phải đáp án chính thức của ban tổ chức** và chưa được đối chiếu với đáp án ẩn. Kết quả thực thi SQL và các phép đối chiếu dữ liệu không bảo đảm tuyệt đối mọi cách hiểu câu hỏi.

## Có gì trong gói?

- `groundtruth_dev_001_006.jsonl`: đủ **551 câu**, gồm câu hỏi, đáp án, SQL, trạng thái, kế hoạch tính.
- `by_business/dev_00N.jsonl`: các câu tách theo doanh nghiệp.
- `reference_answers.jsonl`: cùng đáp án ở định dạng `id/type/answer` theo rulebook; `unanswerable` dùng `reason` thay `answer`. Không tự động nộp file này lên cuộc thi.
- `dev_001.sqlite` … `dev_006.sqlite`: database chuẩn hóa để chạy các SQL đi kèm.
- `sql/dev_00N.sql`: tập truy vấn có chú thích ID và câu hỏi.
- `unanswerable.md`: các câu không đủ thông tin và lý do.
- `validation_report.json`: kết quả đối chiếu và kiểm tra.
- `source_metadata/`: câu hỏi thuộc 6 shop, lịch, rulebook và README từng shop.
- `source_manifest.json`: SHA-256 của dữ liệu gốc dùng để tính.

**531 câu có kết quả tính toán; 20 câu `unanswerable`. Không còn câu bị bỏ trống vì lỗi chạy SQL.**

| Doanh nghiệp | Tổng câu | Có đáp án tính toán | Không đủ dữ liệu |
|---|---:|---:|---:|
| dev_001 | 87 | 83 | 4 |
| dev_002 | 41 | 38 | 3 |
| dev_003 | 129 | 126 | 3 |
| dev_004 | 96 | 91 | 5 |
| dev_005 | 87 | 85 | 2 |
| dev_006 | 111 | 108 | 3 |

## Cách dùng ngay trên Windows / Colab

Giải nén toàn bộ gói vào một thư mục. Không tách file JSONL khỏi các database nếu muốn chạy lại SQL.

Mở terminal tại thư mục đó và chạy:

```bash
python replay.py
```

Lệnh này chỉ cần Python, **không cần GPU, API key, pandas hay cài thêm thư viện**. Nó chạy lại 531 SQL và so sánh với đáp án đã lưu. Các câu `unanswerable` không có phép tính để chạy lại.

Xem một câu cụ thể, dùng ID thật lấy từ JSONL:

```bash
python replay.py --id q_...
```

Hoặc đọc bằng Python:

```python
import json, sqlite3
from pathlib import Path

root = Path('.')  # thư mục vừa giải nén
records = [json.loads(s) for s in (root / 'groundtruth_dev_001_006.jsonl').read_text(encoding='utf-8').splitlines()]
q = next(r for r in records if r['business_id'] == 'dev_001' and r['status'] == 'computed')
print(q['question'])
print(q['type'], q['answer'])
print(q['sql'])
with sqlite3.connect(root / (q['business_id'] + '.sqlite')) as db:
    print(db.execute(q['sql']).fetchall())
```

**SQL dùng với database chuẩn hóa trong gói**, không chạy trực tiếp trên các Excel hoặc trên schema `pos.sqlite` gốc. `replay.py` chuyển hàng kết quả SQL sang đúng kiểu JSON; ví dụ SQL trả 0/1 được chuyển thành `false/true`, nhiều hàng một cột thành list.

## Các trường của groundtruth

- `id`, `business_id`, `question`, `as_of_date`: giữ nội dung câu hỏi gốc.
- `type`, `answer`: kết quả theo định dạng rulebook. `answer` là `null` với câu `unanswerable` trong file phục vụ review.
- `sql`: truy vấn SQLite chạy được trên database cùng doanh nghiệp. Là `null` với câu thiếu dữ liệu: không có truy vấn tính được một đáp án hợp lệ.
- `status`: `computed` hoặc `unanswerable`; **không có nghĩa là đã được ban tổ chức xác nhận**.
- `reason`: giải thích câu thiếu dữ liệu.
- `question_index`: số thứ tự **từ 0** trong các câu của shop theo file gốc; dùng khi tra `queries.py`.
- `plan`: cách diễn giải câu hỏi và các điều kiện để team review.

## Những quy tắc đã áp dụng

- Doanh thu từ thành tiền dòng hàng; loại toàn bộ đơn hủy hoặc có trả hàng, kể cả trả một phần. Giữ đơn đang giao.
- Xử lý các nhãn trả hàng khác nhau: “Khách trả”, “Đã hoàn hàng”, “hàng trả về”, v.v.; dev_004 còn xác định trả hàng từ dòng số lượng âm; hai nhà thuốc dùng thêm lịch sử trả theo lô.
- Bỏ tiêu đề lặp, dòng tổng ngày; kế thừa thông tin của dòng đầu cho các dòng còn lại cùng đơn; bỏ dòng xuất trùng của cùng đơn.
- Chuẩn hóa tiền, ngày Excel/ngày văn bản, tên khác hoa thường/khoảng trắng/có hoặc không dấu. Tên sản phẩm được nối về danh mục; không tự suy nhóm từ tên khi shop không cung cấp nhóm.
- Topping ghi chung ô ở dev_002 được tách khỏi món về cả tiền và số lượng.
- Quy đổi đơn vị theo từng mặt hàng; dev_005 quy đổi nhiều tầng; ống PVC dev_004 thêm quy tắc 1 bó = 10 cây từ README.
- Hai cách gọi trong câu hỏi được nối thủ công: “Lạc rang muối 200g” → “Đậu phộng rang muối 200g”; “Cát xây trát” → “Cát xây tô”.
- Thời gian tương đối theo `as_of_date`; tuần bắt đầu thứ Hai; Tết 2026 theo lịch phát hành là 10/02–26/02/2026.
- Nợ dùng tổng thanh toán trừ từng khoản thu tính đến ngày hỏi, không dùng trực tiếp số dư cuối dữ liệu để trả lời quá khứ. Bỏ đơn hủy và COD; đơn trả hàng còn nợ vẫn được tính.
- Tồn theo lô thuốc là nhập trừ xuất thực tế cộng hàng trả về. Không loại cả đơn trả khỏi phép tính vật lý tồn kho như khi tính doanh thu.
- Các câu thiếu giới tính/địa chỉ/nhóm hàng/lý do hủy/đánh giá chủ quan được đánh dấu `unanswerable`, không suy đoán.

## Kiểm tra đã thực hiện

- 551 ID duy nhất, đúng số câu của từng shop; chạy lại tất cả 531 truy vấn có kết quả.
- Đối chiếu **554 tổng ngày** dev_001 với dòng tổng độc lập trong Excel.
- Đối chiếu quy đổi đơn vị của **39.576 đơn hợp lệ** dev_005 với sổ phân bổ lô.
- Đối chiếu số dư cuối kỳ của **61.515 đơn không hủy** dev_003 với cột công nợ nguồn.
- Dev_006: tồn từng sản phẩm theo thẻ kho khớp tổng lô còn lại; doanh thu từng tháng khớp truy vấn độc lập trên bảng POS gốc đã bỏ dòng trùng.

Team vẫn nên review các phép nối tên và các câu công nợ/giao hàng/giá, thay vì coi bản này là đáp án chính thức. File này phục vụ kiểm tra và thảo luận nội bộ; **không đưa nhãn public test vào fine-tune hoặc ngân hàng few-shot**.

## Tạo lại từ dữ liệu gốc

Cần Python với `pandas`, `numpy`, `openpyxl`. Đường dẫn dưới đây trỏ tới thư mục đã giải nén, bên trong có `data/`, `questions.jsonl`, `calendar.csv`.

```bash
python -m pip install -r requirements.txt
python build_reference.py /path/to/public_test
python augment.py /path/to/public_test
python generate.py /path/to/public_test
python validate.py /path/to/public_test
python replay.py
```

Trên Windows có thể dùng đường dẫn như `C:/Users/ASUS/Downloads/public_test`. Khi chỉ muốn tạo lại JSONL từ database đã có, chạy `python generate.py` (dùng câu hỏi và lịch trong `source_metadata/`). Các file tách theo shop/SQL trong gói là bản xuất tại thời điểm bàn giao; khi sửa `queries.py`, hãy dùng JSONL tổng được `generate.py` tạo lại làm bản mới.
