Trong tập dữ liệu huấn luyện (`train/data`), các doanh nghiệp từ `biz_113` đến `biz_118` đại diện cho **vật liệu xây dựng**:

* Khối lượng bán hàng đa dạng từ đơn vị nhỏ lẻ (kg, cây, viên, cuộn, bình) đến đơn vị lớn (tấn, thiên, xe 4m3, cuộn 50m).
* Nghiệp vụ vận chuyển phức tạp: giao hàng nhiều đợt trên một đơn hàng, đội xe tải giao hàng ngày.
* Quản lý công nợ khách hàng, thời hạn nợ và tuổi nợ.
* Nhiều biến thể lưu trữ: từ file Excel ghi tay của chủ tiệm, file CSV, đến các báo cáo phần mềm ERP nhiều sheet hàng tháng với tiêu đề ẩn.
* Trả lời câu hỏi tương đối phụ thuộc vào ngày neo thời gian `as_of_date` (point-in-time) và lịch âm dương (`calendar.csv`).

| Business ID | Loại hình dữ liệu | File dữ liệu chính | Cột mốc dữ liệu (Cutoff) | Đặc điểm & dị thường cần lưu ý |
| --- | --- | --- | --- | --- |
| biz_113 | Excel 1 sheet (Ghi tay) | `SoBanHang.xlsx` | 09/08/2026 | Không có mã đơn, không ghi tên khách (mỗi dòng là 1 lượt bán). Quy đổi đơn vị ghi trong README. |
| biz_114 | CSV | `ban_hang.csv` | 21/06/2026 | File CSV có ký tự BOM (`\ufeff`). Có `Mã GD` gom nhiều dòng, phân biệt `Khách lẻ` vs khách quen. |
| biz_115 | multi-file | `So_chi_tiet_ban_hang.xlsx`, `Danh sách hàng hóa.xlsx`, `Bảng kê phiếu giao hàng.xlsx`, `Chi tiết công nợ theo hạn.xlsx` | 16/05/2026 | Sổ bán hàng chia 16 sheets tháng. Có bảng danh mục chứa **Giá vốn**. Tên file lưu trên hệ thống có dấu tiếng Việt/mojibake. |
| biz_116 | Báo cáo hợp nhất (1 file, 4 sheets) | `Bao_cao_ban_hang.xlsx` | 03/09/2026 | Gom 4 bảng vào 1 file Excel. Trạng thái phong phú (`ok`, `Thành công`, `khách hủy`, `Không giao được`...). |
| biz_117 | digital handnote (quằn nhất) | `SoBanHang.xlsx` (17 sheets), `DanhMuc.xlsx`, `TonKho.xlsx`, `SoGiaoHang.xlsx`, `SoHanNo.xlsx`, `SoNhapHang.xlsx`, `BangGia.xlsx` | 20/05/2026 | Header nằm ở Row 1 (Row 0 là metadata gộp). Tiền dính chữ (`1tr440`, `300.000đ`), số lượng dính đơn vị, ngày dạng serial Excel (`45658`). Đơn trả hàng ghi số lượng âm |
| biz_118 | Báo cáo ERP (20 sheets tháng) | `So_chi_tiet_ban_hang.xlsx`, `Danh sách hàng hóa.xlsx`, `Bảng kê phiếu giao hàng.xlsx`, `Chi tiết công nợ theo hạn.xlsx` | 10/09/2026 | Dòng 0 và 1 hoặc 2 là tiêu đề báo cáo (`skiprows=2/3`). Danh mục **không có giá vốn** → Tất cả câu hỏi về giá vốn, lãi gộp đều là `unanswerable` |

---

### Doanh nghiệp `biz_113`

* Cửa hàng VLXD nhỏ lẻ. Chủ tiệm tự ghi một file Excel phẳng `SoBanHang.xlsx` (1 sheet duy nhất).
* không có cột mã đơn hàng và không có tên khách hàng.
* Theo Rulebook: *"Bảng không ghi theo đơn: mỗi dòng là một lần ghi; hai dòng giống nhau trong cùng file vẫn tính cả hai"*.
* Cột `Ghi chú TT` chứa các trạng thái: `xong`, `khách hủy`, `trả hàng`, `Đang vận chuyển`.
* **Hệ số quy đổi đơn vị:**
  * Xi măng (Hà Tiên, INSEE): 1 tấn = 20 bao (bao 50kg)
  * Cát (xây tô, bê tông, san lấp), Đá (1x2, 4x6, mi bụi): 1 xe 4m3 = 4 m3
  * Gạch (ống, thẻ đặc), Ngói Đồng Nai: 1 thiên = 1000 viên
  * Băng keo điện Nano 20 yard: 1 cây = 10 cuộn; Lưới B40: 1 cuộn 10m = 10 m; Bạt xanh cam: 1 cuộn 4x50m = 200 m2

### Doanh nghiệp `biz_114`

* File `ban_hang.csv` lưu trữ dữ liệu xuất từ phần mềm kế toán.
* File có ký tự **BOM UTF-8** (`\ufeffGiá bán lẻ`) ở tiêu đề cột đầu tiên. Cần đọc với `encoding='utf-8-sig'`.
* Có cột **`Mã GD`**: Một đơn hàng gồm nhiều dòng.
* **Quy tắc huỷ/trả hàng cấp đơn hàng:**
  > *"Đơn tính vào doanh thu: đơn không huỷ và không trả hàng. Đơn có trả hàng, kể cả chỉ trả một phần, là đơn trả hàng: bỏ CẢ ĐƠN."*
  → Nếu một `Mã GD` có bất kỳ dòng nào mang trạng thái `Trả hàng`, thì toàn bộ các dòng khác của `Mã GD` đó cũng bị loại khỏi doanh thu
* inconsistency: `lẻ`, `khách lẻ`, `kl`→ tất cả đều là khách vãng lai. Các giá trị khác là khách quen.

### Doanh nghiệp `biz_115`

* Gồm 4 file riêng biệt
* File `So_chi_tiet_ban_hang.xlsx` chia thành 16 sheets tháng (từ `02.2025` đến `05.2026`). Cần dùng vòng lặp để gộp tất cả các sheets lại.
* Tên file có dấu tiếng Việt trên hệ thống file Linux(kh biết máy mng như nào nhỉ) thường gặp vấn đề mã hóa (mojibake như `'Bß║úng k├¬ phiß║┐u giao h├áng.xlsx'`). Cần viết hàm tìm file an toàn bằng từ khóa (ví dụ: file nào chứa `"giao"`, `"danh sach"`, `"cong no"`).
* **Bảng Danh mục & Giá vốn:**
  * `Danh sách hàng hóa.xlsx` chứa cột **`Giá vốn`** và `Nhóm hàng hóa`.
  * Có thể tính được Lợi nhuận gộp (Gross Profit) = Doanh thu − Giá vốn
* **Nghiệp vụ Giao hàng theo đợt:**
  * `Bảng kê phiếu giao hàng.xlsx` ghi nhận các đợt giao (cột `Lần giao` 1, 2, 3).
  * Quy tắc: *"Số đợt giao trong tháng X = số đợt có ngày giao trong tháng X; mỗi đợt của mỗi đơn tính một đợt, kể cả đợt của đơn sau đó trả hàng"*.

### Doanh nghiệp `biz_116` (1 File 4 Sheets)

* Toàn bộ hệ thống kế toán được xuất vào 1 file Excel duy nhất `Bao_cao_ban_hang.xlsx` với 4 sheets:
  1. `So_chi_tiet_ban_hang` (39,889 dòng)
  2. `Danh sách hàng hóa` (chứa giá vốn và nhóm hàng)
  3. `Bảng kê phiếu giao hàng`
  4. `Chi tiết công nợ theo hạn`
* **Trạng thái:**
  * Hoàn thành: `ok`, `Thành công`
  * Hủy: `khách hủy`, `Không giao được`
  * Trả hàng: `trả hàng`, `Đã trả hàng`
  * Đang giao: `Đang vận chuyển`
* **Tính toán mặt hàng ế:** mặt hàng cửa hàng đã từng bán trước kỳ (trong đơn hợp lệ) nhưng trong kỳ không có đơn nào mua mặt hàng đó.

### Doanh nghiệp `biz_117`

1. `SoBanHang.xlsx` gồm 17 sheets (`Tháng 01-2025` → `Tháng 05-2026`).
2. Dòng Header ẩn: Dòng 0 là tiêu đề phân nhóm (`Đơn`, `Tiền`, `Hàng`), Dòng 1 mới là header thực sự (`Giờ`, `Mã phiếu`, `TenKH`, `Ngày lập`, `Tiền`, `Ghi chú TT`, `Giá`, `DonVi`, `Số lượng hàng`, `Tên SP`).
3. Tiền dính định dạng chuỗi: `'1tr440'` (= 1,440,000), `'300.000đ'`, `'55.000đ'`.
4. Số lượng dính đơn vị: `'2 thùng'`, `'1 bình'`.
5. Ngày tháng hỗn hợp: Chuỗi `'1/1'`, `'01/01/2025'`, hoặc số serial Excel `45658`.
6. *"Hàng trả ghi số lượng âm, cùng mã đơn với đơn đã bán: đơn có dòng số lượng âm là đơn có trả hàng"* → BỎ CẢ ĐƠN KHỎI DOANH THU
7. Có file `BangGia.xlsx` ghi nhận ngày thay đổi giá bán.

### Doanh nghiệp `biz_118`

* File `So_chi_tiet_ban_hang.xlsx` gồm 20 sheets tháng (`T02-2025` đến `T09-2026`).
* Dòng 0 (`SỔ CHI TIẾT BÁN HÀNG`) và Dòng 1 (`Kỳ báo cáo...`) là tiêu đề. Header cột nằm ở dòng 3 (`skiprows=3`).
* File giao hàng và công nợ cũng có dòng tiêu đề báo cáo ở dòng 0. Tiêu đề cột nằm ở dòng 2 (`skiprows=2`).
* `Danh sách hàng hóa.xlsx`: Chỉ có các cột `Mã hàng hóa`, `Tên hàng hóa`, `Nhóm hàng hóa`, `Đơn vị tính`. không có cột `Giá vốn`
* Đồng thời shop này không có sổ nhập hàng (`SoNhapHang`) hay sổ kho
* Tất cả các câu hỏi liên quan đến:
  * *Giá vốn bình quân*
  * *Lãi gộp / Lợi nhuận*
  * *Số lượng tồn kho cuối ngày*
    → **đều là `unanswerable`** Nếu Agent cố tình tính toán hay đoán mò số liệu sẽ bị phạt trừ 1 điểm

### Phân bố types của 552 câu hỏi thuộc `biz_113` → `biz_118`

* `number`: Chiếm phần lớn, gồm tiền VNĐ (làm tròn số nguyên), số lượng đếm, số đợt giao, v.v.
* `percent`: Tỷ lệ phần trăm (làm tròn 2 chữ số thập phân, giữ đúng dấu âm nếu giảm).
* `string`: Tên sản phẩm, tên khách hàng (chuẩn hóa Unicode NFC, chấp nhận mã alias).
* `date`: Định dạng `YYYY-MM-DD` hoặc `YYYY-MM`.
* `list`: Danh sách có thứ tự (Top k bán chạy, tie-breaking theo mã).

### 9 câu hỏi `unanswerable` trong nhóm BIZ_113 → BIZ_118

| Business | Question ID | Question | Unanswerable Reason |
| --- | --- | --- | --- |
| biz_118 | `q_04128078842a` | *"cửa hàng có mấy khách nhà ở đường Hai Bà Trưng"* | File chỉ lưu tên khách hàng, không có cột địa chỉ khách hàng |
| biz_117 | `q_f895c5de92bd` | *"Có bao nhiêu khách hàng ở đường Trần Não?"* | Tương tự, không có thông tin địa chỉ trong file của shop. |
| biz_118 | `q_ec5c0d7eed96` | *"thang 3/2026 co bnhiu don bi huy vi giao tre"* | Cột trạng thái chỉ ghi `hủy`, không lưu lý do hủy. |
| biz_118 | `q_72d9f77acc3d` | *"Cho mình hỏi giá nhập bình quân một cây Thép Pomina D12 cây 11.7m trong tháng 6 năm 2025 là bao nhiêu?"* | `biz_118` không có thông tin/sổ nhập hàng |
| biz_118 | `q_88f914de4454` | *"hết hôm nay, gạch thẻ đặc 4x8x18 còn laij mấy viên trong kho"* | `biz_118` không có bảng theo dõi tồn kho |
| biz_118 | `q_aad0778d5fd7` | *"Cuối ngày hôm nay CB Panasonic MCB 2P 20A còn bao nhiêu cái?"* | Tương tự, thiếu dữ liệu tồn kho. |
| biz_118 | `q_c42078e25d28` | *"heets hoom nay trong kho còn bnhiu cây băng keo điện nano..."* | Tương tự, thiếu dữ liệu tồn kho. |
| biz_117 | `q_910640a29988` | *"những sp nào đang còn hàng có hạn dùng từ 20/05/2026 đến heets 18/08/2026"* | `biz_117` là VLXD, không có hạn dùng |
| biz_117 | `q_4333ad0589a1` | *"cho bảng 3 khách còn nợ nhìu nhất tính đến hết ngày 20/05/2026, kèm số tiền còn nợ"* | File `SoHanNo.xlsx` của `biz_117` chỉ lưu `Mã đơn`, `Số ngày được nợ` và `Hạn trả`, hoàn toàn không có số tiền còn nợ hay tên khách |

| Trap | Doanh nghiệp gặp phải | Risk if unsolved | Solution |
| --- | --- | --- | --- |
| Report Title ở Rows 0-1/3 | `biz_116`, `biz_117`, `biz_118` | Tên cột bị đọc sai thành tên báo cáo, làm lệch toàn bộ schema | Luôn kiểm tra hoặc dùng regex quét dòng chứa các từ khóa (`Ngày`, `Mã đơn`, `Thành tiền`) để tự động `skiprows`. |
| Tiền tệ & Số lượng bẩn | `biz_117`, `biz_114` | Lỗi parse số (`1tr440`, `300.000đ`, `2 thùng`), tính sai doanh thu | Viết regex parser bóc tách triệt để tiền tệ (`tr`, `đ`) và số lượng dính đơn vị trước khi tính toán. |
| có encode lạ trong CSV | `biz_114` | Cột đầu tiên bị dính `\ufeff` khiến truy vấn cột bị lỗi KeyError | Luôn dùng `encoding='utf-8-sig'` khi đọc CSV. |
| File không có mã đơn | `biz_113` | Cố gắng gom đơn sẽ gây lỗi | Tuân thủ : coi mỗi dòng là một lần ghi riêng biệt. |
| Trả hàng huỷ cả đơn | `biz_114`, `biz_115`, `biz_116`, `biz_118` | Tính thừa doanh thu của các đơn có hàng trả | Lọc ở cấp `Mã đơn hàng`: Nếu đơn có bất kỳ dòng nào bị trả hoặc huỷ → Bỏ toàn bộ đơn. |
| Trả hàng ghi số lượng âm | `biz_117` | Bỏ sót các đơn trả hàng nếu chỉ lọc cột trạng thái | Kiểm tra thêm điều kiện `Số lượng < 0` để nhận diện đơn trả hàng. |
| Thiếu dữ liệu gốc | `biz_117`, `biz_118` | Bị phạt -1 điểm nếu cố đoán mò đáp án | Kiểm tra schema: Nếu hỏi giá vốn/lợi nhuận/tồn kho/địa chỉ mà file không có → lập tức xuất `unanswerable`. |
