"""Render per-source EDA schema, differences, and handling notes."""

from __future__ import annotations

import csv
import json
import sqlite3
from pathlib import Path
from zipfile import is_zipfile

from openpyxl import load_workbook

from eda_biz_119_124 import empty, header_row
from eda_schema_notes import NOTES


ROOT = Path(__file__).resolve().parents[1]
METRICS = ROOT / "reports" / "eda_biz_119_124_metrics.json"
REPORT = ROOT / "reports" / "eda_biz_119_124.md"
REVIEW = ROOT / "reports" / "EDA_biz119-124.md"
REVENUE_CASES = [
    ("q_0fdc6b9fe092", "biz_119", ("2025-06",)),
    ("q_304a5212cf94", "biz_119", ("2025-04",)),
    ("q_287ada14fabf", "biz_120", ("2025-10",)),
    ("q_50bfb5e8bd36", "biz_120", ("2025-09",)),
    ("q_17b17408d4cc", "biz_121", ("2026-06",)),
    ("q_dc3fd604782e", "biz_121", ("2025-04",)),
    ("q_36c25eae8535", "biz_122", ("2026-03",)),
    ("q_582c1f6ce4c7", "biz_122", ("2025-08",)),
    ("q_1f722c6a3bec", "biz_123", ("2025-10",)),
    ("q_982aa369c047", "biz_123", ("2025-09",)),
    ("q_33a2f625cc8c", "biz_124", ("2025-05",)),
    ("q_0183529f9d61", "biz_124", ("2025-04", "2025-05", "2025-06")),
]
def esc(value):
    return str(value).replace("|", "\\|").replace("\n", " ")


def table(headers, rows):
    out = ["| " + " | ".join(headers) + " |", "| " + " | ".join("---" for _ in headers) + " |"]
    out.extend("| " + " | ".join(esc(x) for x in row) + " |" for row in rows)
    return out


def extract_schema():
    """Read only the actual headers; group sheets with identical columns."""
    result = {}
    for number in range(119, 125):
        biz = f"biz_{number}"
        result[biz] = []
        for path in sorted((ROOT / "train" / "data" / biz).iterdir()):
            if path.name.startswith("~$"):
                continue
            if path.suffix == ".xlsx":
                if not is_zipfile(path):
                    raise ValueError(f"Workbook Excel không hợp lệ: {path}")
                workbook = load_workbook(path, read_only=True, data_only=True)
                groups = {}
                for sheet in workbook:
                    preview = list(sheet.iter_rows(min_row=1, max_row=5, values_only=True))
                    header = header_row(preview)
                    columns = tuple(str(value).strip() if not empty(value) else f"__blank_{i + 1}"
                                    for i, value in enumerate(preview[header]))
                    groups.setdefault((header + 1, columns), []).append(sheet.title)
                for (header, columns), sheets in groups.items():
                    result[biz].append({"file": path.name, "sheets": sheets,
                                        "header": header, "columns": list(columns)})
                workbook.close()
            elif path.suffix == ".csv":
                with path.open(encoding="utf-8-sig", newline="") as handle:
                    columns = next(csv.reader(handle))
                result[biz].append({"file": path.name, "sheets": ["CSV"],
                                    "header": 1, "columns": columns})
            elif path.suffix == ".sqlite":
                connection = sqlite3.connect(path)
                for (name,) in connection.execute(
                    "SELECT name FROM sqlite_master WHERE type='table' "
                    "AND name NOT LIKE 'sqlite_%' ORDER BY name"
                ):
                    columns = [row[1] for row in connection.execute(f'PRAGMA table_info("{name}")')]
                    result[biz].append({"file": path.name, "sheets": [name],
                                        "header": None, "columns": columns})
                connection.close()
    schema_path = ROOT / "reports" / "eda_biz_119_124_schema.json"
    schema_path.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    return result


def render_review():
    REVIEW.write_text(
        "# Tổng hợp EDA — `biz_119` đến `biz_124`\n\n"
        "[Báo cáo schema và xử lý theo từng file](eda_biz_119_124.md) ghi tên cột gốc, "
        "điểm dị biệt và đề xuất xử lý cho mỗi nguồn.\n\n"
        "- `biz_119`–`biz_120`: Excel theo tháng; lưu ý trạng thái, dòng bán lặp và đơn huỷ không xuất lô.\n"
        "- `biz_121`–`biz_122`: đầu đơn để trống ở dòng tiếp nối, tên hàng có thể thiếu dấu; không có giá nhập.\n"
        "- `biz_123`: SQLite có phiếu thu, thẻ kho và lịch sử giá theo thời điểm; một số phiếu trả thiếu lý do.\n"
        "- `biz_124`: cần nối phần mềm, sổ tay và CSV; ngày và tiền trong sổ tay có nhiều định dạng.\n\n"
        "[Schema máy đọc](eda_biz_119_124_schema.json) · "
        "[Kiểm kê và ví dụ nguồn](eda_biz_119_124_metrics.json)\n",
        encoding="utf-8",
    )
    print(REVIEW)


def render():
    data = json.loads(METRICS.read_text(encoding="utf-8"))["businesses"]
    schema = extract_schema()
    for biz, entries in schema.items():
        if sum(len(entry["sheets"]) for entry in entries) != len(data[biz]["sources"]):
            raise ValueError(f"Schema thiếu sheet/bảng của {biz}")

    lines = [
        "# EDA và schema từng file — `biz_119` đến `biz_124`", "",
        "Schema lấy từ header thực của Excel/CSV và cấu trúc bảng SQLite; tên cột là tên RAW, "
        "chưa chuẩn hóa kiểu dữ liệu. Mỗi dòng nêu dị biệt quan sát được và hướng xử lý. "
        "README là tài liệu quy ước, không phải bảng dữ liệu. Dữ liệu gốc được giữ nguyên.", "",
        "## 1. Độ hạt và quan hệ nối", "",
    ]
    lines.extend(table(["Shop", "Độ hạt của nguồn bán / kho", "Khóa nối cần giữ"], [
        ("`biz_119`", "Đầu đơn → dòng bán → phân bổ dòng theo lô; nhập hàng có đầu phiếu và dòng nhập.", "`Mã hóa đơn` + `STT` cho dòng/lô; `Mã hàng`; `Mã nhập hàng` + `Lô`. Bỏ dòng bán lặp nguyên vẹn trước khi kiểm tra khóa."),
        ("`biz_120`", "Đầu đơn → dòng bán; lô bán chỉ đối chiếu được ở cấp đơn vì dòng bán thiếu `STT`.", "`Mã hóa đơn` cho đơn/lô; `Mã hàng`; `Mã nhập hàng` + `Lô`. Không tự gán lô cho một dòng bán cụ thể."),
        ("`biz_121`–`biz_122`", "Mỗi dòng đơn là một sản phẩm; đầu đơn chỉ hiện ở dòng đầu nhóm. Lô bán ở cấp đơn–lô.", "`Mã đơn hàng` sau điền trong sheet; tên sản phẩm nối duy nhất với `Mã SKU`; `Mã đơn nhập` + `Mã lô` cho nhập."),
        ("`biz_123`", "SQLite: đầu đơn, dòng bán, lần thu, trả, nhập, lô và thẻ kho là các sự kiện riêng.", "`MaHoaDon` + `SoThuTu` cho dòng/lô; `MaPhieuNhap` + `MaLo`; `MaHangHoa`; đọc `the_kho` theo thời điểm."),
        ("`biz_124`", "Phần mềm ghi đơn/dòng/thu/lô; sổ tay ghi nhập và chi phí; CSV là tồn cuối kỳ.", "`Order ID` ↔ `Mã giao dịch`/`Mã bill`; `TT dòng` ↔ `No.`; `ma_sp` ↔ `ID SP`; sổ nhập nối tên `Product` khi duy nhất."),
    ]))
    lines.extend(["", "## 2. Schema, dị biệt và đề xuất theo từng nguồn", ""])
    for biz, entries in schema.items():
        lines.extend([f"### `{biz}`", ""])
        rows = []
        for entry in entries:
            filename, sheets = entry["file"], entry["sheets"]
            key = f"{filename}/{sheets[0]}" if filename in ("DuLieuXuat.xlsx", "pos.sqlite") else filename
            if key not in NOTES[biz]:
                raise ValueError(f"Thiếu nhận xét cho {biz}/{key}")
            difference, handling = NOTES[biz][key]
            sheet_label = sheets[0] if len(sheets) == 1 else f"{len(sheets)} sheet: {sheets[0]} → {sheets[-1]}"
            columns = entry["columns"]
            column_text = "<br>".join(", ".join(f"`{c}`" for c in columns[i:i + 5])
                                     for i in range(0, len(columns), 5))
            rows.append((f"`{filename}`<br>`{sheet_label}`", column_text, difference, handling))
        lines.extend(table(["File / sheet hoặc bảng", "Schema: tên cột gốc", "Điểm dị biệt", "Đề xuất xử lý"], rows))
        lines.append("")
    lines.extend([
        "## 3. Vấn đề ưu tiên và trạng thái", "",
    ])
    lines.extend(table(["Nguồn", "Bằng chứng / trạng thái", "Rủi ro", "Hướng xử lý"], [
        ("`biz_119`, `biz_123`, `biz_124` · dòng bán", "Đã xác minh bản lặp nguyên vẹn trong cùng đơn; ví dụ `biz_119/DanhSachHoaDonChiTiet.xlsx/Sheet1`, dòng 52–53.", "Cộng dư tiền và số lượng.", "Chỉ bỏ bản lặp trong **cùng đơn** theo rulebook; giữ cả hai dòng nếu thuộc hai đơn khác nhau."),
        ("`biz_119`, `biz_120`, `biz_123`, `biz_124` · bán theo lô", "Đã đối chiếu: dòng thiếu lô chỉ thuộc đơn huỷ/không giao; đơn phát sinh bán khớp lượng quy đổi.", "Gắn nhầm nhãn lỗi tồn kho.", "Lọc trạng thái trước khi kiểm tra phân bổ lô; vẫn giữ đơn huỷ để phân tích trạng thái."),
        ("`biz_120` · hóa đơn", "Chênh 15.000 đồng giữa tiền hàng sau giảm và đã trả + còn nợ ở đơn phone/Zalo OA; nguồn không có cột phí giải thích.", "Gán sai khoản chênh thành doanh thu hàng.", "Giữ riêng khoản chênh quan sát được; cần nguồn bổ sung nếu câu hỏi đòi bản chất khoản tiền."),
        ("`biz_121`–`biz_122` · dòng đơn", "Header dòng 3; đầu đơn để trống ở các dòng tiếp nối và một số tên sản phẩm thiếu dấu.", "Mất dòng hàng hoặc nối sai SKU.", "Điền trong cùng sheet; chỉ nối tên chuẩn hóa khi ra đúng một SKU; lưu tên gốc."),
        ("`biz_123` · `tra_hang`", "Một số phiếu không ghi `NguyenNhan`.", "Tự suy diễn nguyên nhân trả hàng.", "Giữ giá trị trống; câu hỏi cần nguyên nhân cụ thể có thể `unanswerable`."),
        ("`biz_124` · sổ tay", "Ngày và tiền có nhiều dạng, gồm số ngày Excel và hậu tố `k`/`tr`/`đ`.", "Sai ngày hoặc sai hệ số tiền.", "Parse theo dạng trước khi tính; đối chiếu tiền nhập với lượng × giá, giữ giá trị RAW để truy vết."),
    ]))
    lines.extend([
        "", "## 4. Giới hạn sử dụng", "",
        "`biz_121` bắt đầu ghi đơn từ 01/03/2025. `biz_121`–`biz_122` không phát hành giá nhập/giá vốn và phiếu thu; "
        "`biz_119`–`biz_120` không có lịch sử thu tiền hoặc giá bán. Khi thiếu trường cần cho câu hỏi, "
        "đánh dấu `unanswerable` theo rulebook; không suy diễn từ tên cột hoặc dữ liệu ngoài nguồn.", "",
        "[Schema và tên sheet đầy đủ](eda_biz_119_124_schema.json) · "
        "[Kiểm kê, kiểm tra chất lượng và vị trí ví dụ](eda_biz_119_124_metrics.json) · "
        "[Đối chiếu lô/tồn](pharmacy_verify.json) · "
        "[Notebook EDA](../analysis/eda_biz_119_to_124.ipynb)", "",
    ])
    REPORT.write_text("\n".join(lines), encoding="utf-8")
    print(REPORT)
    render_review()


if __name__ == "__main__":
    render()
