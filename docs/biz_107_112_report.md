# BÁO CÁO PHÂN TÍCH DỮ LIỆU & LỘ TRÌNH PHÁT TRIỂN (BIZ 107 -> BIZ 112)


---

## MỤC LỤC
1. [Tổng hợp toàn bộ lỗi dữ liệu của biz_107 đến biz_112](#1-tổng-hợp-toàn-bộ-lỗi-dữ-liệu-của-biz_107-đến-biz_112)
2. [Những gì cần làm và đã làm để xử lý các lỗi ấy (Tầng 1)](#2-những-gì-cần-làm-và-đã-làm-để-xử-lý-các-lỗi-ấy-tầng-1)
3. [Những gì cần chú ý thêm và chưa xử lý được (Các bài toán mở)](#3-những-gì-cần-chú-ý-thêm-và-chưa-xử-lý-được-các-bài-toán-mở)
4. [Kế hoạch & Định hướng huấn luyện mô hình (Model Training Roadmap)](#4-kế-hoạch--định-hướng-huấn-luyện-mô-hình-model-training-roadmap)

---

## 1. TỔNG HỢP TOÀN BỘ LỖI DỮ LIỆU CỦA BIZ_107 ĐẾN BIZ_112

Qua quá trình kiểm tra sâu trên dữ liệu thô của 6 doanh nghiệp (`biz_107` đến `biz_112`), chúng tôi phát hiện nhiều bẫy dữ liệu tinh vi có thể dẫn đến việc tính sai hoàn toàn hoặc mất điểm nghiêm trọng trong cơ chế chấm điểm Penalized Accuracy ($+1$ đúng, $-1$ sai, $0$ abstain):

```
       DỮ LIỆU THÔ BIZ 107 -> 112
                   │
  ┌────────────────┼────────────────┬────────────────┬────────────────┐
  ▼                ▼                ▼                ▼                ▼
Bẫy Subtotal   Dị Thường Ngày   Kiểu Số/Tiền     Cấu Trúc Bảng    Lỗi Mã Hóa File
(107, 110)       (107, 111)      (108, 112)       (109, 112)          (112)
Double Count    Serial / Text   Comma / Decimals  Header dòng 4     Mojibake CP437
```

### 1.1. `biz_107` — Tiệm tạp hóa ghi sổ Excel
* **Tệp dữ liệu:** Duy nhất 1 file `SoBanHang.xlsx` (1 sheet `Sheet1`, 43,605 dòng).
* **Bẫy dòng Subtotal kép (Ngày & Tháng) gây nhân 3 lần doanh thu (526 dòng):**
  * Gồm **509 dòng** `Nội dung = "Tổng ngày dd/mm"` và **17 dòng** `Nội dung = "TỔNG THÁNG X"`.
  * Các cột `ngay_ban`, `Trạng thái xử lý`, `Số lượng`, `don_gia`, `Đơn vị (tính)` ở cả 526 dòng này đều là `NaN`.
  * **Hậu quả:** Doanh thu thực của từng món bán lẻ là ~2.51 tỷ VNĐ. Tổng 509 dòng Ngày là ~2.51 tỷ, tổng 17 dòng Tháng là ~2.51 tỷ. Nếu gọi `sum(Tổng tiền)` trực tiếp trên bảng, kết quả doanh thu ra 7.53 tỷ (**bị nhân ba lần, sai số 200%**). Nếu chỉ lọc dòng "Tổng ngày" mà quên 17 dòng "TỔNG THÁNG" thì doanh thu vẫn bị nhân đôi (5.02 tỷ)!
* **Bẫy trạng thái đơn hàng (`Không giao được` vs `Đã hoàn thành`):**
  * Cột `Trạng thái xử lý` có 1,163 dòng mang trạng thái `'Không giao được'` (trị giá 73,005,300 VNĐ). Theo **Rulebook §1**, trạng thái này tương đương đơn huỷ/thất bại và bắt buộc phải loại bỏ khỏi doanh thu (chỉ tính `'Đã hoàn thành'` và `'đang gửi'`). Các dòng Subtotal gốc trong Excel đã cộng gộp cả `'Không giao được'` và `'trả hàng'`.
* **Ngày tháng dạng số thực Excel Serial (`45717.0`):**
  * Cột `ngay_ban` lưu giá trị float số ngày tính từ mốc `1899-12-30`. Nếu dùng parser chuẩn sẽ biến thành mili-giây (năm 1970) hoặc gây lỗi crash.
* **Cột `Số lượng` lai tạp giữa số và chuỗi có đơn vị:**
  * Dòng 2 ghi `'1 hộp'`, dòng 3 ghi số nguyên `1`, dòng 4 ghi `'5 chai'`. Cột `don_gia` và `Tổng tiền` là chuỗi text có dấu phẩy `'22,000'`.
* **Không có mã đơn (`order_id`) và mã khách (`customer_id`):**
  * Mỗi dòng là một lượt mua hàng lẻ, không có định danh khách hàng hay nhóm đơn.

### 1.2. `biz_108` — Phần mềm bán hàng chuẩn (8 file Excel quan hệ)
* **Tệp dữ liệu:** 7 file `.xlsx` (`DanhSachHoaDon`, `DanhSachHoaDonChiTiet`, `DanhSachSanPham`, `DanhSachKhachHang`, `BaoCaoTonKho`, `DanhSachNhapHang`, `DanhSachChiTietNhapHang`) + `README.md`.
* **Tiền tệ lưu dạng chuỗi có dấu phẩy phân cách ngàn:**
  * `Tổng tiền hàng`, `Tổng sau giảm giá`, `Khách đã trả`, `Còn nợ` đều lưu dạng `'213,000'`.
* **Xung đột 2 cột thời gian (`Thời gian` vs `Thời gian tạo`):**
  * `Thời gian` chỉ có ngày dạng chuỗi `01/01/2025` (không có giờ).
  * `Thời gian tạo` lưu đối tượng `datetime` đầy đủ ngày giờ phút giây (`2025-01-01 06:20:48`). Nếu dùng nhầm cột `Thời gian`, hệ thống sẽ không thể trả lời các câu hỏi chia ca sáng (06:00–13:59) / ca chiều (14:00–21:59).
* **Cột hoàn toàn rỗng 100% NaN:**
  * Cột `Trạng thái HĐĐT` trong hóa đơn và `Giới tính` trong khách hàng là 100% `NaN` (31,501 dòng và 300 dòng). Các câu hỏi về giới tính khách hàng tại shop này là **unanswerable**.
* **Tên khách hàng chứa kèm số điện thoại trong ngoặc đơn:**
  * Ví dụ: `'Hồ Minh Dương (0933201672)'`. Cần tách riêng tên và SĐT để entity linker không bị lệch.

### 1.3. `biz_109` — Máy POS xuất ra (1 File Đa Sheet + 1 File Chi Tiết Riêng)
* **Tệp dữ liệu:** `DuLieuBanHang.xlsx` (8 sheet) và `DanhSachHoaDonChiTiet.xlsx`.
* **Cấu trúc 8 sheet độc lập trong cùng một file Excel:**
  * Chứa các bảng thực thể riêng biệt (`DanhSachHoaDon`, `DanhSachSanPham`, `DanhSachKhachHang`, `BaoCaoTonKho`, `DanhSachNhapHang`, `DanhSachChiTietNhapHang`, `SoQuy`, `DanhSachDonViTinh`). Nếu đọc sheet mặc định sẽ mất 7 bảng còn lại.
* **Bảng quy đổi đơn vị tính nằm ẩn trong sheet riêng:**
  * Hệ số quy đổi nằm ở sheet `DanhSachDonViTinh` thay vì ghi trong README.
* **Khuyết thiếu thông tin giới tính và địa chỉ khách hàng:**
  * Không có trường giới tính và địa chỉ. Mọi câu hỏi phân tích doanh thu khách nữ hay so sánh theo tuyến đường đều là **unanswerable**.

### 1.4. `biz_110` — 1 File CSV Hóa Đơn Duy Nhất (Không có chi tiết món)
* **Tệp dữ liệu:** Chỉ có duy nhất 1 file `danh_sach_hoa_don.csv` (29,317 dòng).
* **Bẫy dòng "Cộng ngày" (429 dòng subtotal):**
  * Đan xen giữa các ngày là các dòng có `Bên mua = "Cộng ngày dd/mm/yyyy"`, `Mã bill = NaN`, `Ngày giao dịch = NaN`, `Status = NaN`, nhưng `TongTien` và `Da tra` ghi tổng tiền ngày.
  * **Hậu quả:** Làm tổng số đơn bị đếm dư 429 đơn và tổng doanh thu bị nhân đôi.
* **Hoàn toàn không có bảng chi tiết mặt hàng (`order_lines`):**
  * Không có danh mục món, không có số lượng bán từng món, không có tồn kho. Mọi câu hỏi về món bán chạy, số ly/chai bán ra đều là **unanswerable**.

### 1.5. `biz_111` — Toàn bộ file CSV (Đa định dạng ngày & Trạng thái tiếng Anh)
* **Tệp dữ liệu:** 5 file CSV (`don_hang.csv`, `chi_tiet_don.csv`, `san_pham.csv`, `khach_hang.csv`, `thanh_toan.csv`).
* **Hỗn hợp 3 định dạng ngày tháng trong cùng 1 cột `NgayBan`:**
  * Dạng text tiếng Việt: `'1 thg 1 2025'`, `'15 thg 12 2025'`.
  * Dạng số serial Excel dạng chuỗi: `'45658'`.
  * Dạng chuẩn: `'01/01/2025'`.
  * Các hàm `pd.to_datetime` mặc định sẽ chuyển các dòng tiếng Việt thành `NaT` (Not a Time), làm mất mốc thời gian của hàng chục nghìn đơn.
* **Trạng thái đơn hàng dùng tiếng Anh (nằm ở cột `Xử lý`):**
  * `completed` (64,835 đơn), `cancelled` (1,328 đơn), `returned` (275 đơn), `shipping` (31 đơn). Cần ánh xạ về enum tiếng Việt chuẩn. Theo Rulebook §1, đơn `shipping` vẫn tính vào doanh thu.
* **Tên cột lệch chuẩn dễ gây hiểu nhầm:**
  * Trong `khach_hang.csv`: Tên khách hàng lại nằm ở cột có tiêu đề là `Khách lẻ/sỉ` và có dạng `'Tên - SĐT'` (ví dụ: `'Dương Hùng Trung - 0328 548 455'`).
  * Trong `san_pham.csv`: Tên món nằm ở cột `Sản phẩm`, mã là `SKU`.
  * Trong `chi_tiet_don.csv`: Mã đơn là `Ma don`, thành tiền sau giảm là `T.Tiền`.

### 1.6. `biz_112` — Quán Cà Phê: Lỗi Mã Hóa File (Mojibake), Header Dòng 4, 16 Monthly Sheets
* **Tệp dữ liệu:** `Danh sách hàng hóa.xlsx` (trên Windows có thể bị Mojibake thành `Danh s├ích h├áng h├│a.xlsx`), `So_chi_tiet_ban_hang_1.xlsx`, `So_chi_tiet_ban_hang_2026.xlsx`.
* **Lỗi mã hóa tên file khi giải nén ZIP (Mojibake CP437):**
  * Trên môi trường Windows / OneDrive, file danh mục có thể bị decode sai thành `'Danh s├ích h├áng h├│a.xlsx'` (trên Linux/Docker của BTC là UTF-8 chuẩn). Pipeline hỗ trợ fallback decode ngược CP437 $\rightarrow$ UTF-8 để chạy mượt mà trên mọi môi trường.
* **Header thụt lùi xuống dòng 4 (Row index 3):**
  * Cả 2 file sổ chi tiết bán hàng có 3 dòng đầu là tên sổ và metadata báo cáo. Dòng thứ 4 mới là tên cột. Nếu đọc với `header=0` mặc định thì toàn bộ schema bị phá vỡ.
* **Phân mảnh dữ liệu thành 16 sheet theo từng tháng:**
  * File 1 gồm 14 sheet (`T04_2025` $\rightarrow$ `T05_2026`), File 2 gồm 2 sheet (`T06_2026`, `T07_2026`). Đọc sheet đầu tiên sẽ làm mất 15 tháng dữ liệu.
* **Tiền tệ dạng chuỗi có 4 số 0 thập phân:**
  * Ví dụ: `'45,000.0000'`, `'25,000.0000'`.
* **Trạng thái dùng tiếng địa phương:**
  * Sử dụng chữ `'xong'` thay cho `'Hoàn thành'`.
* **Không có khách hàng và tồn kho:**
  * Không có mã hay tên khách, không có báo cáo tồn kho $\rightarrow$ Các câu hỏi về khách hàng hoặc tồn kho bánh croissant đều là **unanswerable**.

---

## 2. NHỮNG GÌ CẦN LÀM VÀ ĐÃ LÀM ĐỂ XỬ LÝ CÁC LỖI ẤY 

Để xử lý triệt để các bất thường trên mà vẫn tuân thủ nguyên tắc **Read-Only đối với file gốc**, chúng tôi đã xây dựng hệ thống chuyển đổi tự động sang **Canonical Schema** với các cơ chế kỹ thuật cụ thể:

### 2.1. Đã Làm: Bộ Làm Sạch Dữ Liệu Tất Định 
1. **Bộ lọc bẫy Subtotal tự động:**
   * Lọc bỏ mọi dòng có `Nội dung`, `Tên hàng`, `Bên mua` chứa cụm từ: `"Tổng ngày"`, `"TỔNG THÁNG"`, `"Cộng ngày"`, `"Tổng cộng"`.
   * Lọc bỏ các dòng có mã đơn (`Mã bill`, `Mã hóa đơn`) hoặc ngày (`ngay_ban`) là `NaN` nhưng cột tiền lại có giá trị.
   * **Kết quả:** Đã loại bỏ chính xác **526 dòng bẫy ở biz_107** (gồm 509 dòng Ngày + 17 dòng Tháng) và **429 dòng bẫy ở biz_110**, bảo vệ doanh thu không bị nhân ba lần (biz_107) và nhân đôi (biz_110).
2. **Parser ngày tháng đa tầng (`parse_datetime`):**
   * Nhận diện và chuyển đổi số thực Serial Excel: $\text{Date} = \text{Datetime}(1899, 12, 30) + \text{Timedelta}(\text{serial\_val})$.
   * Nhận diện định dạng text tiếng Việt bằng Regex: `r'^(\d{1,2})\s*(?:thg|tháng)\s*(\d{1,2})\s*(?:năm\s*)?(\d{4})'`.
   * Hỗ trợ các chuẩn format `dd/mm/yyyy`, `yyyy-mm-dd hh:mm:ss`.
   * **Kết quả:** Đạt tỷ lệ parse ngày thành công **100% trên toàn bộ 6 shop**, không còn trường hợp bị `NaT`.
3. **Parser tiền tệ & kiểu số (`parse_number`):**
   * Loại bỏ ký tự tiền tệ (`đ`, `VND`), dấu phẩy hàng nghìn, tự động xử lý số âm trong ngoặc `(1,000)` $\rightarrow$ `-1000`.
   * Xử lý trường hợp có 4 số 0 thập phân `'45,000.0000'` $\rightarrow$ `45000.0`.
   * Tách trường số lượng hỗn hợp: `'1 hộp'` $\rightarrow$ `(1.0, 'hộp')`.
4. **Chuẩn hóa Enum trạng thái (`normalize_status`):**
   * Ánh xạ toàn bộ từ đồng nghĩa, tiếng Anh, tiếng địa phương về 4 trạng thái chuẩn:
     * `'hoàn thành'`, `'xong'`, `'completed'`, `'thành công'`, `'đã giao'` $\rightarrow$ `'hoàn thành'`
     * `'huỷ'`, `'hủy'`, `'cancelled'`, `'khách hủy'`, `'không giao được'` $\rightarrow$ `'huỷ'`
     * `'trả hàng'`, `'returned'`, `'hoàn trả'`, `'đã trả hàng'` $\rightarrow$ `'trả hàng'`
     * `'đang giao'`, `'shipping'`, `'chờ giao'`, `'đang gửi'` $\rightarrow$ `'đang giao'` (Rulebook §1 quy định đơn đang giao vẫn tính vào doanh thu)
5. **Chuẩn hóa tên khách hàng:**
   * Bóc tách số điện thoại kèm theo tên: hỗ trợ cả dạng ngoặc đơn `'Hồ Minh Dương (0933201672)'` (biz_108) và dạng gạch ngang `'Dương Hùng Trung - 0328 548 455'` (biz_111) $\rightarrow$ Tách riêng Tên sạch và SĐT.

### 2.2. Đã Làm: Trình Nạp File Thông Minh (`file_loader.py`)
1. **Dò Header tự động (`detect_header_row_in_sheet`):**
   * Quét 15 dòng đầu tiên, tính điểm khớp các từ khóa nghiệp vụ (`mã`, `ngày`, `tên`, `số lượng`, `thành tiền`...). Dòng đạt $\ge 2$ từ khóa được xác định là Header.
   * **Kết quả:** Đọc chính xác dòng 4 của `biz_112` mà không cần hard-code.
2. **Tự động nhận diện & Gộp đa sheet:**
   * Dò tìm sheet hàng tháng qua regex `r'^(t\d{1,2}[_-]\d{4})$'`. Tự động `pd.concat()` toàn bộ 16 sheet của `biz_112`.
   * Phân biệt sheet bảng độc lập (như 8 sheet ở `biz_109`) để nạp vào dict bảng riêng.
3. **Khắc phục lỗi font Mojibake CP437:**
   * Tự động decode ngược chuỗi byte CP437 sang UTF-8 (`Danh s├ích...` $\rightarrow$ `Danh sách hàng hóa`).

### 2.3. Đã Làm: Ánh Xạ Canonical Schema & Cross-Table Linking (`schema_mapper.py`)
* Toàn bộ dữ liệu được chuẩn hóa thành 7 bảng chuẩn:
  1. `orders`: Bảng hóa đơn chuẩn hóa.
  2. `order_lines`: Bảng chi tiết từng món hàng.
  3. `products`: Danh mục sản phẩm, nhóm hàng, giá niêm yết.
  4. `customers`: Danh bạ khách hàng.
  5. `payments`: Lịch sử các lần thu tiền.
  6. `inventory_snapshot`: Tồn kho cuối kỳ.
  7. `unit_conversions`: Bảng tra cứu hệ số quy đổi đơn vị (chiết xuất từ `README.md` hoặc sheet đơn vị).
* **Đồng bộ thực thể chéo (Cross-table entity sync):**
  * Tự động join tên khách từ `customers` vào `orders` thông qua `customer_id` (giải quyết trường hợp `biz_111` bảng đơn chỉ có mã khách).
  * Tự động đồng bộ `product_id` và `product_name` giữa `products` và `order_lines`.

### 2.4. Đã Làm: Hồ Sơ Năng Lực (`profile.json`) & Từ Điển Thực Thể (`entities.json`)
* Tính toán khoảng ngày min/max và ngày cutoff từ README.
* Tự động thiết lập các cờ năng lực dữ liệu (`capabilities`):
  * `has_line_items`, `has_customers`, `has_customer_gender`, `has_customer_address`, `has_inventory`, `has_cost_price`, `has_staff`, `has_channel`.
* Xuất từ điển thực thể kèm phiên bản **tiếng Việt không dấu** (`unaccent`) phục vụ tìm kiếm mờ (fuzzy search).

---

## 3. NHỮNG GÌ CẦN CHÚ Ý THÊM VÀ CHƯA XỬ LÝ ĐƯỢC (CÁC BÀI TOÁN MỞ)

Mặc dù dữ liệu thô đã được lọc sạch và đưa về Canonical Schema, vẫn còn những bài toán nghiệp vụ phức tạp ở các tầng cao hơn cần giải quyết:

### 3.1. Định Nghĩa Doanh Thu Động Theo Rulebook (Tầng 0 $\leftrightarrow$ Tầng 1)
* **Vấn đề:** Giữa các split thi (train, public test, private test), file `rulebook.md` CÓ THỂ THAY ĐỔI LUẬT:
  * *Voucher/Giảm giá:* Doanh thu có trừ voucher cấp đơn hàng không? Hay chỉ trừ chiết khấu cấp dòng hàng?
  * *Phí giao hàng:* Doanh thu có bao gồm `shipping_fee` không?
  * *Đơn trả hàng:* Đơn bị trả hàng một phần thì loại bỏ toàn bộ đơn hay chỉ trừ phần giá trị trả hàng?
  * *Đơn đang giao:* Trạng thái `đang giao` có được tính vào doanh thu hay chỉ tính `hoàn thành`?
* **Hiện trạng & Điểm cần làm:** Hiện tại bảng `orders` lưu cả `total_payable`, `order_discount`, `shipping_fee`, và `debt_amount`. Tầng 3 (Intent Library) và Tầng 4 (Code-gen) phải nhận tham số `rules.json` từ Tầng 0 để áp dụng đúng công thức tính doanh thu theo từng split.

### 3.2. Tính Giá Vốn và Lãi Gộp (Cost Price & Profit)
* **Vấn đề:** 
  * Tại `biz_107`, `biz_108`, `biz_110`, `biz_111`: Hoàn toàn **không có giá vốn** trên từng dòng bán (`line_cost = 0`). Mọi câu hỏi về lợi nhuận/lãi gộp của các shop này phải bị chặn là `unanswerable`.
  * Tại `biz_109`: Có giá vốn ghi trên sản phẩm nhưng chưa mô phỏng sổ kho xuất-nhập-tồn theo phương pháp bình quân gia quyền hay FIFO theo từng lô nhập hàng (`purchases`).
* **Điểm cần làm:** Cần xây dựng engine tính giá vốn FIFO/Bình quân gia quyền nếu Rulebook yêu cầu tính lãi dựa trên các phiếu nhập hàng.

### 3.3. Biến Động Giá Bán Theo Thời Gian (Price On Date)
* **Vấn đề:** Bảng `products` chỉ lưu giá bán niêm yết tại thời điểm hiện tại. Nếu câu hỏi hỏi:
  * *"Giá bán một ly Cà phê muối vào ngày 15/05/2025 là bao nhiêu?"*
* **Hiện trạng & Điểm cần làm:** Không được lấy `selling_price` trong bảng `products`. Phải truy vấn ngược trong bảng `order_lines` kết hợp với `order_datetime` tại ngày hoặc gần ngày được hỏi nhất để lấy giá bán thực tế của ngày đó.

### 3.4. Nhập Nhằng Kích Cỡ Sản Phẩm (Size M vs Size L)
* **Vấn đề:** Tại quán cà phê (`biz_112`):
  * Danh mục có `Cà phê đen (M)` và `Cà phê đen (L)`.
  * Nếu khách hàng hỏi chung chung: *"Ngày hôm qua quán bán được bao nhiêu ly cà phê đen?"*
  * Quy tắc nghiệp vụ trong Rulebook: Cần quy định rõ đây là tính tổng số lượng của cả 2 size, hay coi câu hỏi là mơ hồ / unanswerable?
* **Điểm cần làm:** Cần đồng bộ với bộ luật ngành cà phê trích xuất từ Tầng 0 (Rulebook Compiler).

### 3.5. Xử Lý Đơn Hàng Sau `as_of_date`
* **Vấn đề:** Luật thi nêu rõ: *"Bỏ bản ghi sau as_of_date (trừ trạng thái huỷ/trả ghi trên đơn)"*.
* **Điểm cần làm:** Mỗi câu hỏi có một trường `as_of_date` riêng biệt. Dữ liệu nạp vào phải được lọc động theo từng câu hỏi: không lấy các đơn phát sinh sau `as_of_date`, nhưng nếu đơn phát sinh trước `as_of_date` mà bị hủy/trả ghi nhận thì vẫn phải xét trạng thái đó.

### 3.6. Công Nợ Lũy Kế Theo Lịch Sử Thanh Toán
* **Vấn đề:** Bảng `payments` ghi nhận nhiều lần thanh toán rải rác theo thời gian cho một đơn hàng.
  * Nếu câu hỏi hỏi: *"Tính đến hết ngày 31/12/2025, khách hàng X còn nợ bao nhiêu tiền?"*
  * Nếu lấy cột `Còn nợ` cuối kỳ trong bảng khách hàng/hóa đơn sẽ bị sai (vì cột đó là số nợ tính đến ngày hết hạn dữ liệu năm 2026).
* **Điểm cần làm:** Cần tính toán công nợ tích lũy động: $\text{Nợ}(t) = \sum \text{Phải trả}(t) - \sum \text{Đã trả}(t)$.

---

## 4. KẾ HOẠCH & ĐỊNH HƯỚNG HUẤN LUYỆN MÔ HÌNH (MODEL TRAINING ROADMAP)

Để tối đa hóa chỉ số Penalized Accuracy (PA) trên tập private test mà vẫn tuân thủ 100% các ràng buộc kỹ thuật của BTC:
* Tổng tham số $\le 15\text{B}$ (tính cả MoE, embedding, reranker).
* Offline hoàn toàn trong Docker trên 2×RTX 5090 (32GB VRAM mỗi card).
* Thời gian suy luận ~500 câu $< 6$ giờ.
* Tính tất định hoàn toàn ($|PA(\text{upload}) - PA(\text{rerun})| \le 0.03$).

```
                 LỘ TRÌNH MÔ HÌNH HÓA (ROADMAP)
                               │
 ┌─────────────────────────────┼─────────────────────────────┐
 ▼                             ▼                             ▼
Giai đoạn 1                   Giai đoạn 2                   Giai đoạn 3
Tối Ưu Pipeline Tất Định      Dữ Liệu Tổng Hợp & LoRA       Inference Engine & Gating
(Tầng 2 & Tầng 3)             (Qwen2.5-Coder-7B/14B)        (vLLM Blackwell & PA Gating)
```

### 4.1. Lựa Chọn Kiến Trúc Mô Hình Suy Luận
Chúng tôi đề xuất 2 phương án mô hình nằm gọn trong giới hạn 15B tham số:

* **Phương án A (Khuyên dùng - Cân bằng Hoàn hảo):**
  * **LLM Chính (Text-to-Python & Intent Parser):** `Qwen2.5-Coder-7B-Instruct` (~7.6B tham số).
    * Hỗ trợ xuất sắc cú pháp Python/Pandas, hiểu tiếng Việt rất tốt, tốc độ suy luận cực nhanh.
    * Khi chạy trên vLLM với cấu hình 2×RTX 5090, thời gian sinh mã $< 0.8$ giây/câu, đảm bảo tổng thời gian chạy 500 câu chỉ mất khoảng **15 – 25 phút** (vượt xa yêu cầu $< 6$ giờ).
  * **Embedding Model (Entity Linking & Semantic Search):** `bge-m3` (~0.56B) hoặc `phobert-base` (~0.13B).
  * **Tổng tham số toàn hệ thống:** $\approx 8.2\text{B} \le 15\text{B}$ (Đạt chuẩn 100%).

* **Phương án B (Tối đa hóa Trí tuệ Suy luận):**
  * **LLM Chính:** `Qwen2.5-Coder-14B-Instruct` (~14.7B tham số).
  * **Embedding Model:** `paraphrase-multilingual-MiniLM-L12-v2` (~0.11B).
  * **Tổng tham số:** $\approx 14.85\text{B} \le 15\text{B}$.
  * Cho khả năng suy luận logic nghiệp vụ phức tạp và viết code pandas chính xác hơn ở các câu hỏi đa bảng.

### 4.2. Chiến Lược Tạo Dữ Liệu Tổng Hợp (Synthetic Data Generation)
Vì tập Train chỉ có ~1,000 – 2,000 câu hỏi, để mô hình bền vững trước các câu hỏi teencode và sai chính tả ở private test, chúng tôi sẽ sinh thêm **10,000 – 15,000 câu hỏi tổng hợp**:
1. **Bộ biến đổi hình thái từ (Morphological Augmentation):**
   * *Teencode & Viết tắt:* "doanh thu" $\rightarrow$ "dthu", "bnhiu", "bnh"; "sản phẩm" $\rightarrow$ "sp"; "khách hàng" $\rightarrow$ "kh"; "nhân viên" $\rightarrow$ "nv"; "hôm nay" $\rightarrow$ "hnay"; "được" $\rightarrow$ "dc", "đc".
   * *Lỗi gõ Unikey tiếng Việt:* "ddieenj thoại", "nhìu", "khoong", "ddowrn".
   * *Bỏ dấu tiếng Việt hoàn toàn:* "doanh thu thang 5 nam 2025 cua khach le la bao nhieu".
2. **Shop giả lập với Schema dị thường (Synthetic Shops):**
   * Tự động sinh thêm 20 shop giả lập với các tên cột biến thể mới (như tiếng Anh, tiếng Pháp, viết tắt kiểu kế toán) để tôi luyện khả năng thích ứng của Schema Mapper.

### 4.3. Kế Hoạch Huấn Luyện Fine-tuning (LoRA / QLoRA)
* **Nhiệm vụ 1: Question Understanding & Time Normalization (Tầng 2)**
  * Input: Câu hỏi tiếng Việt thô + `as_of_date`.
  * Output: JSON cấu trúc chuẩn `{intent, metric, entities, filters, time_range, answer_type}`.
* **Nhiệm vụ 2: Code Generation trên Canonical Tables (Tầng 4)**
  * Input: Cấu trúc Canonical Schema + `rules.json` + Profile shop + JSON câu hỏi.
  * Output: Khối mã Python/Pandas độc lập, chạy trên dữ liệu Parquet đã chuẩn hóa để cho ra đúng đáp án.
* **Cấu hình huấn luyện:**
  * Phương pháp: LoRA (Rank = 32, Alpha = 64, Target modules: `q_proj, k_proj, v_proj, o_proj, gate_proj, up_proj, down_proj`).
  * Tối ưu hóa: FlashAttention-2, DeepSpeed ZeRO-2, bfloat16.

### 4.4. Quy Trình Kiểm Thử Chặt Chẽ (Cross-Validation Strategy)
1. **Leave-Business-Out Cross Validation (5-Fold CV):**
   * Chia 30 shop của tập train thành 5 cụm (mỗi cụm 6 shop). Huấn luyện trên 24 shop và kiểm thử trên 6 shop còn lại.
   * Đây là thước đo sống còn: đo lường chính xác khả năng hệ thống giải được câu hỏi trên **shop hoàn toàn mới** (mô phỏng 100% kịch bản private test).
2. **Leave-Industry-Out Validation:**
   * Tách riêng toàn bộ 1 ngành (ví dụ: tách toàn bộ shop Dược phẩm hoặc shop Cà phê) ra làm tập test để đánh giá độ tổng quát hóa của Rulebook Compiler.
3. **Kiểm tra tính tất định (Determinism Check):**
   * Chạy kiểm thử 2 lần độc lập trên cùng 1 split: sai số $|PA(\text{run 1}) - PA(\text{run 2})|$ bắt buộc phải $= 0$. Cố định random seed = 42, `temperature = 0`, sort ổn định toàn bộ kết quả.

### 4.5. Cơ Chế Gating Tối Ưu Hóa Penalized Accuracy (Tầng 5)
Công thức tính điểm của cuộc thi:
$$\text{Score} = N_{\text{đúng}} - N_{\text{sai}} + 0 \times N_{\text{abstain}}$$
* Nếu độ tự tin của câu trả lời $P(\text{đúng}) \le 0.5$, kỳ vọng điểm khi đoán bừa là:
  $$\mathbb{E}[\text{Score}] = 1 \times P(\text{đúng}) - 1 \times (1 - P(\text{đúng})) = 2P(\text{đúng}) - 1 \le 0$$
* Do đó, **khi $P(\text{đúng}) \le 0.5$, hành động tối ưu toán học là chọn `abstain` (nhận 0 điểm thay vì bị trừ 1 điểm)**.
* Hệ thống sẽ học một ngưỡng tự tin (Confidence Threshold $\theta$) trên tập validation để quyết định:
  $$\text{Output} = \begin{cases} \text{Answer} & \text{nếu } P(\text{đúng}) > \theta \\ \text{abstain} & \text{nếu } P(\text{đúng}) \le \theta \end{cases}$$
  Chiến thuật này sẽ tối đa hóa điểm số PA ngay cả khi gặp những câu hỏi hóc búa ở private test.

---

## 5. TỔNG KẾT
Tài liệu này đóng vai trò là kim chỉ nam toàn diện cho toàn bộ các giai đoạn tiếp theo của dự án. Giai đoạn tiền xử lý Tầng 1 đã hoàn thành xuất sắc nhiệm vụ giải quyết sạch sẽ các dị thường dữ liệu thô. Các tầng tiếp theo (Time Resolver, Intent Library, Code-gen Fallback và PA Gating) sẽ được triển khai tuần tự theo đúng lộ trình đã đề ra.
