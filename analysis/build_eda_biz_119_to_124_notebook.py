"""Build the runnable EDA notebook for the six assigned pharmacies."""

from pathlib import Path

import nbformat as nbf


OUT = Path(__file__).with_name("eda_biz_119_to_124.ipynb")
cells = []


def md(source):
    cells.append(nbf.v4.new_markdown_cell(source.strip()))


def code(source):
    cells.append(nbf.v4.new_code_cell(source.strip()))


md("""
# EDA dữ liệu nhà thuốc `biz_119`–`biz_124`

Notebook này quét trực tiếp sáu bộ dữ liệu nhà thuốc: xem nguồn theo từng shop, chuẩn hóa cách đọc, đối chiếu đơn–lô–tồn–giá–công nợ, so sánh doanh thu tháng với đáp án train và khảo sát loại câu hỏi. Dữ liệu gốc trong `train/` không bị chỉnh sửa. [Bản tổng hợp](../reports/EDA_biz119-124.md) trình bày các quyết định chính; [báo cáo đầy đủ](../reports/eda_biz_119_124.md) có số liệu theo từng nguồn.

| Shop | Nguồn chính | Điểm cần chú ý |
|---|---|---|
| `biz_119` | 10 file Excel | Sheet hóa đơn theo tháng; dòng chi tiết xuất trùng; tồn cuối kỳ là snapshot. |
| `biz_120` | 10 file Excel | Bảy nhãn trạng thái; chi tiết bán không có STT. |
| `biz_121` | 2 file Excel | Tiêu đề đơn ở dòng 3; dòng tiếp nối để trống đầu đơn; không có snapshot tồn. |
| `biz_122` | 9 file Excel | Đơn tách file và sheet tháng; tiền có `k`/`đ`; tên hàng thiếu dấu. |
| `biz_123` | SQLite | Đơn, thanh toán, trả hàng, giá và thẻ kho nối bằng mã. |
| `biz_124` | Excel + CSV | Dữ liệu phần mềm, sổ tay và CSV; tiền có `k`/`tr`/`đ`. |

Theo rulebook, doanh thu dùng **thành tiền dòng** của đơn không huỷ và không trả hàng; đơn đang giao vẫn tính. Dòng giống nhau mọi ô trong cùng đơn chỉ tính một lần. Với `biz_121`–`biz_122`, ô đầu đơn trống trên các dòng tiếp nối được điền theo dòng đầu nhóm, trong phạm vi từng sheet.
""")

md("""
## 0. Thiết lập

Chạy notebook từ thư mục repo hoặc thư mục `analysis/`. Cài `openpyxl` nếu môi trường chưa có (`pip install openpyxl`). Đặt `DATAMATE_REPO` nếu chạy ở nơi khác. Notebook tái tạo số liệu bằng `analysis/eda_biz_119_124.py`, sau đó đọc `train/questions.jsonl` và `train/answers.jsonl` để kiểm chứng mẫu.
""")

code("""
import json
import os
import sqlite3
import sys
from pathlib import Path

import pandas as pd
from IPython.display import display

start = Path(os.environ.get("DATAMATE_REPO", Path.cwd())).expanduser().resolve()
ROOT = next((p for p in (start, *start.parents) if (p / "train" / "questions.jsonl").exists() and (p / "analysis" / "eda_biz_119_124.py").exists()), None)
assert ROOT is not None, "Không tìm thấy repo; đặt DATAMATE_REPO tới thư mục chứa train/ và analysis/."
sys.path.insert(0, str(ROOT / "analysis"))
import eda_biz_119_124 as audit
import render_eda_report as report

BIZ = [f"biz_{i}" for i in range(119, 125)]
print("Repo:", ROOT)
print("Dữ liệu:", ROOT / "train" / "data")
""")

md("""
### Quy tắc đọc chung

Các hàm trong script audit đọc ngày dạng `dd/mm/yyyy`, ISO, chữ `1 thg 1 2025` và số ngày Excel; đọc tiền dạng `1.600đ`, `69k`, `1,6256tr`. Giá trị không đọc được trả `None`. Bảng trạng thái bên dưới khóa chặt các nhãn đã quan sát; nhãn mới cần được xem lại trước khi tính doanh thu.
""")

code("""
for raw in ["1.600đ", "69k", "1,6256tr", "18,914tr", "38,400", 17000]:
    print(f"{raw!s:>12} → {audit.money(raw):,} VND")
for raw in ["01/01/2025", "1 thg 1 2025", 45658, "2025-01-01 13:59:16"]:
    print(f"{raw!s:>20} → {audit.day(raw)}")

STATUS = {
    "biz_119": {"Hoàn thành": "done", "Đã hủy": "cancel", "Đã trả hàng": "return", "Đang giao hàng": "shipping"},
    "biz_120": {"ok": "done", "Thành công": "done", "hủy đơn": "cancel", "Huỷ đơn": "cancel", "trả hàng": "return", "Đã trả hàng": "return", "Đang xử lý": "shipping"},
    "biz_121": {"Đã hoàn thành": "done", "Đã hủy": "cancel", "Đã hoàn hàng": "return", "Đang giao dịch": "shipping"},
    "biz_122": {"Đã hoàn thành": "done", "Đã hủy": "cancel", "Đã hoàn hàng": "return", "Đang giao dịch": "shipping"},
    "biz_123": {"completed": "done", "cancelled": "cancel", "returned": "return", "shipping": "shipping"},
    "biz_124": {"Đã giao": "done", "Không giao được": "cancel", "Đổi trả": "return", "Đang vận chuyển": "shipping"},
}
""")

md("""
## 1. Quét toàn bộ nguồn

Lần chạy này mất khoảng một phút. Script đếm mọi sheet/bảng, ghi vị trí dòng nguồn, đối chiếu mã đơn–dòng–lô–phiếu nhập, bỏ dòng xuất trùng theo rulebook và tính tổng doanh thu EDA. Kết quả trung gian lưu tại `reports/eda_biz_119_124_metrics.json`.
""")

code("""
import importlib
audit = importlib.reload(audit)  # Nhận thay đổi trong script khi chạy lại cell này.
audit.main()
metrics = json.loads((ROOT / "reports" / "eda_biz_119_124_metrics.json").read_text(encoding="utf-8"))["businesses"]
assert set(metrics) == set(BIZ)
assert sum(x["questions"] for x in metrics.values()) == 708
assert sum(len(x["sources"]) for x in metrics.values()) == 118
for biz in BIZ:
    unknown = set(metrics[biz]["statuses"]) - set(STATUS[biz])
    assert not unknown, f"Nhãn trạng thái chưa xử lý ở {biz}: {unknown}"
print("Đã kiểm tra 6 shop, 708 câu hỏi, 118 sheet/bảng; không có nhãn trạng thái lạ.")
""")

md("""
### Kiểm chứng riêng cho nhà thuốc

Dựng số dư từng lô từ nhập − bán + trả, đối chiếu với snapshot hoặc thẻ kho, kiểm tra trạng thái trả hàng và giá bán theo ngày áp dụng. Hai script dưới đây tạo `pharmacy_verify.json` và `price_history_verify.json` để báo cáo có phép kiểm độc lập với bảng kiểm kê chung.
""")

code("""
import verify_pharmacy_data as pharmacy_verify
import verify_price_history as price_verify
pharmacy_verify = importlib.reload(pharmacy_verify)
price_verify = importlib.reload(price_verify)
pharmacy_verify.main()
price_verify.main()
pharmacy_checks = json.loads((ROOT / "reports" / "pharmacy_verify.json").read_text(encoding="utf-8"))
price_checks = json.loads((ROOT / "reports" / "price_history_verify.json").read_text(encoding="utf-8"))
display(pd.DataFrame([
    {"shop": biz, "lô âm": x["lot"]["negative_lots"], "lệch snapshot": x["snapshot"]["mismatch_count"] if x["snapshot"] else "không snapshot", "lô quá hạn còn tồn": x["lot"]["expired_lots_with_positive_balance"]}
    for biz, x in pharmacy_checks.items()
]))
display(pd.DataFrame(price_checks).T[["history_rows", "increases", "sale_price_mismatch"]])
""")

code("""
overview = pd.DataFrame([
    {
        "shop": biz,
        "nguồn sheet/bảng": len(info["sources"]),
        "đơn": info["orders"],
        "dòng bán thô": info["order_lines"],
        "doanh thu EDA (VND)": sum(info["monthly"]["revenue_vnd"].values()),
        "tồn 0 cuối dữ liệu": info.get("stock", {}).get("zero", "không có snapshot"),
    }
    for biz, info in metrics.items()
])
display(overview)
""")

code("""
def show_shop(biz):
    info = metrics[biz]
    print(f"{biz}: {info['orders']:,} đơn, {info['order_lines']:,} dòng bán thô")
    display(pd.DataFrame([{"trạng thái": k, "số đơn": v, "nhóm": STATUS[biz][k]} for k, v in info["statuses"].items()]))
    checks = pd.DataFrame(info["checks"])
    display(checks.loc[checks["count"] > 0, ["priority", "check", "count", "example", "detail"]])
    display(pd.DataFrame(info["sources"])[["source", "header_row", "rows", "columns", "keys", "date_min", "date_max", "date_unparsed", "missing_top"]])

def sample_excel(biz, filename, sheet=None, n=7):
    from openpyxl import load_workbook
    wb = load_workbook(ROOT / "train" / "data" / biz / filename, read_only=True, data_only=True)
    ws = wb[sheet] if sheet else wb.worksheets[0]
    rows = list(ws.iter_rows(min_row=1, max_row=n, values_only=True))
    wb.close()
    display(pd.DataFrame(rows))
""")

md("""
## 2. `biz_119` và `biz_120`: xuất Excel nhiều sheet

`biz_119` có dòng bán lặp nguyên vẹn trong cùng đơn; sau khi bỏ trùng, tổng chi tiết khớp `Tổng tiền hàng`. `biz_120` dùng nhiều cách viết cho cùng bốn trạng thái. Tồn kho của cả hai chỉ là ảnh chụp cuối dữ liệu. Dòng lô của đơn huỷ không có xuất kho; kiểm tra lượng lô chỉ áp cho đơn có bán hợp lệ.
""")

code("""
show_shop("biz_119")
sample_excel("biz_119", "DanhSachHoaDonChiTiet.xlsx", n=5)
""")

code("""
show_shop("biz_120")
sample_excel("biz_120", "DanhSachHoaDon.xlsx", n=4)
""")

md("""
## 3. `biz_121` và `biz_122`: dòng tiếp nối và tên thiếu dấu

Dòng đầu tiên của đơn ghi mã/ngày/trạng thái/khách; các dòng hàng sau để trống bốn trường này. Chỉ điền trong cùng sheet. Tên sản phẩm thiếu dấu được nối với danh mục khi dạng bỏ dấu khớp duy nhất. `Tổng tiền` có thể thấp hơn số lượng × đơn giá vì là thành tiền sau giảm; dùng giá trị đã ghi để tính doanh thu. Hai shop không phát hành giá vốn dòng bán, phiếu thu hay snapshot tồn cuối ngày.
""")

code("""
show_shop("biz_121")
sample_excel("biz_121", "DonHang_ChiTiet.xlsx", n=8)
""")

code("""
show_shop("biz_122")
sample_excel("biz_122", "DonHang_ChiTiet_1.xlsx", sheet="T01-2025", n=8)
""")

md("""
## 4. `biz_123`: SQLite

Đơn nối với dòng bán, phiếu thu và phiếu trả bằng `MaHoaDon`; lô bán nối dòng bằng `MaHoaDon` + `SoThuTu`. Giá lịch sử và thẻ kho cho phép truy thời điểm. Bỏ các dòng `chi_tiet_don` bị xuất trùng trước khi tính doanh thu hoặc lãi gộp.
""")

code("""
show_shop("biz_123")
con = sqlite3.connect(f"file:{ROOT / 'train' / 'data' / 'biz_123' / 'pos.sqlite'}?mode=ro", uri=True)
display(pd.read_sql_query("SELECT MaHoaDon, NgayLap, TinhTrang, TongTienHang, TongThanhToan FROM don_hang LIMIT 5", con))
display(pd.read_sql_query("SELECT MaHoaDon, SoThuTu, MaHangHoa, SLQuyDoi, TriGia FROM chi_tiet_don LIMIT 5", con))
con.close()
""")

md("""
## 5. `biz_124`: phần mềm, sổ tay và CSV

Hai sổ tay có tiêu đề ở dòng 3; tiền nhập/chi phí có nhiều ký hiệu. Nối đầu đơn với dòng bán, phiếu thu và lô bằng mã hóa đơn; nối sổ nhập với danh mục qua tên sản phẩm. `ton_kho.csv` là ảnh chụp tại ngày cuối dữ liệu. Dòng bán xuất trùng cần bỏ trước khi cộng.
""")

code("""
show_shop("biz_124")
sample_excel("biz_124", "SoTay_NhapHang.xlsx", n=9)
sample_excel("biz_124", "SoTay_ChiPhi.xlsx", n=8)
""")

md("""
## 6. So sánh theo tháng và kiểm chứng bằng đáp án train

Bảng tháng đếm **mọi đơn đặt**, còn doanh thu loại đơn huỷ và trả hàng, giữ đơn đang giao, dùng thành tiền dòng sau bỏ trùng. Tháng cuối của mỗi shop có thể chưa đủ tháng. Mười hai trường hợp dưới đây chỉ kiểm chứng các câu doanh thu tháng ghi kỳ rõ ràng; trường hợp cuối là danh sách ba tháng của `biz_124`.
""")

code("""
monthly = pd.DataFrame([
    {"shop": biz, "tháng": month, "mọi đơn": n, "doanh thu VND": info["monthly"]["revenue_vnd"].get(month, 0)}
    for biz, info in metrics.items()
    for month, n in info["monthly"]["orders"].items()
])
display(monthly.pivot(index="tháng", columns="shop", values="doanh thu VND"))
assert all(sum(info["monthly"]["revenue_vnd"].values()) == sum(info["category_revenue_vnd"].values()) for info in metrics.values())
print("Tổng doanh thu theo tháng khớp tổng doanh thu theo nhóm hàng ở cả sáu shop.")
""")

code("""
answers = {a["id"]: a for a in map(json.loads, (ROOT / "train" / "answers.jsonl").open(encoding="utf-8"))}
questions = {q["id"]: q for q in map(json.loads, (ROOT / "train" / "questions.jsonl").open(encoding="utf-8"))}
validated = []
for qid, biz, months in report.REVENUE_CASES:
    values = [metrics[biz]["monthly"]["revenue_vnd"][month] for month in months]
    calculated = values[0] if len(values) == 1 else values
    expected = answers[qid]["answer"]
    validated.append({"shop": biz, "id": qid, "tháng": ", ".join(months), "tính được": calculated, "đáp án": expected, "khớp": calculated == expected})
validation = pd.DataFrame(validated)
display(validation)
assert validation["khớp"].all(), "Có trường hợp doanh thu tháng không khớp đáp án train."
print(f"Khớp {validation['khớp'].sum()}/{len(validation)} trường hợp.")
""")

md("""
## 7. Khảo sát câu hỏi

Tỉ trọng type lấy từ `answers.jsonl`. Bộ đếm chủ đề dùng từ khóa nên một câu có thể thuộc nhiều cột và câu viết tắt có thể bị bỏ sót. `unanswerable` thường do kỳ nằm ngoài dữ liệu hoặc thiếu trường cần thiết; không tự suy ra thông tin không được phát hành.
""")

code("""
qa = pd.DataFrame([
    {"id": qid, "shop": q["business_id"], "question": q["question"], "type": answers[qid]["type"]}
    for qid, q in questions.items() if q["business_id"] in BIZ
])
display(pd.crosstab(qa["shop"], qa["type"], normalize="index").mul(100).round(1))
TOPICS = {
    "doanh thu": r"doanh thu|dthu|doanh số|tiền hàng|tiền bán",
    "đơn huỷ": r"huỷ|hủy|huy\\b",
    "khách": r"khách|khach",
    "công nợ": r"nợ|công nợ|\\bno\\b",
    "nhập hàng": r"nhập|nhap|nhà cung cấp",
    "tồn/lô": r"tồn|ton kho|hết hạn|hạn dùng|lô",
    "giá/lãi": r"giá bán|tăng giá|giá vốn|lãi",
    "so sánh": r"so với|so voi|tăng|giảm|chênh|%",
}
topic_counts = pd.DataFrame({name: qa.groupby("shop")["question"].apply(lambda s: s.str.lower().str.contains(pattern, regex=True).sum()) for name, pattern in TOPICS.items()})
display(topic_counts)
display(qa.loc[qa["type"] == "unanswerable", ["shop", "id", "question"]])
""")

md("""
## 8. Kết quả và bước tiếp theo

- Bỏ dòng bán trùng **trong cùng đơn** ở `biz_119`, `biz_123`, `biz_124`; giữ bản gốc để truy vết.
- Ánh xạ trạng thái bằng danh sách đã kiểm tra; gặp nhãn mới thì dừng và xem lại.
- Với `biz_121`–`biz_122`, điền thông tin đơn theo nhóm và chỉ nối tên bỏ dấu nếu ánh xạ duy nhất; dùng `Tổng tiền` sau giảm.
- Đối chiếu nhập − bán + trả theo từng lô; bốn shop có snapshot/thẻ kho khớp từng mã hàng, còn `biz_121`–`biz_122` dựng được tồn từ lô. Ở ngày chốt không có lô quá hạn còn tồn dương.
- `biz_120` có 4.857 đơn phone/Zalo OA mà tiền khách trả + còn nợ cao hơn tiền hàng sau giảm đúng 15.000 đồng; không cộng khoản chênh này vào doanh thu hàng.
- Khi tính công nợ khách ở `biz_123`–`biz_124`, loại COD dù trên đơn còn số dư dương. Giá lịch sử của hai shop này khớp đơn giá ghi trên tất cả dòng bán sau bỏ trùng.
- Các câu hỏi về trường không phát hành phải theo luật `unanswerable`. Báo cáo chi tiết có đầy đủ 118 sheet/bảng, khoảng ngày, tỷ lệ trống và phép đối chiếu.
""")

code("""
report.render()
print("Bản tổng hợp:", ROOT / "reports" / "EDA_biz119-124.md")
print("Báo cáo chi tiết:", ROOT / "reports" / "eda_biz_119_124.md")
""")

notebook = nbf.v4.new_notebook(cells=cells, metadata={
    "kernelspec": {"display_name": "Python 3", "language": "python", "name": "python3"},
    "language_info": {"name": "python"},
})
nbf.validate(notebook)
nbf.write(notebook, OUT)
print(OUT)
