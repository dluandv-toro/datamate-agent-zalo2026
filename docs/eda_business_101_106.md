# EDA biz_101–biz_106: schema, lưu ý và hướng phát triển agent

**Phạm vi:** 23 file, 70 sheet/CSV, 21 loại sheet theo shop và 635 cặp QA. Nguồn: [notebook dữ liệu](../notebooks/01_eda_business_101_106.ipynb), [notebook QA](../notebooks/02_eda_questions_answers.ipynb), [questions](../train/questions.jsonl), [answers](../train/answers.jsonl), README trong từng thư mục shop.

**Cách đọc.** Schema bên dưới mô tả dữ liệu raw sau khi xác định header. Các số liệu sau chuẩn hóa và các case kiểm chứng trong báo cáo là kết quả lịch sử. Notebook dữ liệu hiện tập trung vào EDA raw. Nhãn từ khóa là gợi ý và các hướng fine-tune là đề xuất thử nghiệm.

## 1. Schema nguồn

Các sheet tháng/file phần cùng vai trò và tên cột được nhóm một hàng. Khóa nhóm đơn không đồng nghĩa khóa duy nhất của dòng hàng. Header mặc định hàng 1; ngoại lệ ghi ngay tại nguồn.

| Loại sheet | Shop/file cung cấp | Mỗi dòng đại diện | Trường quan trọng (tên gốc) | Khóa và quan hệ nối |
| --- | --- | --- | --- | --- |
| ban_hang | biz_101: `ban_hang.csv` | Mặt hàng trong đơn | Mã hóa đơn, Ngày tháng, Kết quả, Nội dung, so_luong, Thanh tien, Quy ra ĐV lẻ | Nhóm theo Mã hóa đơn; quy đổi có sẵn. |
| DanhSachQuyDoi | biz_102: `DanhSachQuyDoi.xlsx`<br>biz_103: `DanhSachQuyDoi.xlsx`<br>biz_104: `DanhSachQuyDoi.xlsx` | Mapping đơn vị lớn | Tên sản phẩm, Đơn vị quy đổi, Tỉ lệ quy đổi, Đơn vị cơ bản | Khóa (Tên sản phẩm, Đơn vị quy đổi). |
| DonHang_ChiTiet | biz_102: `DonHang_ChiTiet.xlsx`<br>biz_103: `DonHang_ChiTiet.xlsx` — header hàng 3<br>biz_104: `DonHang_ChiTiet.xlsx` | Mặt hàng trong đơn | Mã đơn hàng, Ngày đặt hàng, Trạng thái đơn hàng, Tên sản phẩm, Số lượng sản phẩm, Tổng tiền, Đơn vị tính | Nhóm theo Mã đơn hàng; nối quy đổi bằng tên sản phẩm + đơn vị. |
| BangGia | biz_105: `BangGia.xlsx` | Giá có hiệu lực từ một ngày | ten_hang, Ngày áp dụng, Giá mới, Giá cũ | Khóa (ten_hang, Ngày áp dụng); tra hiệu lực theo thời gian. |
| DanhMuc | biz_105: `DanhMuc.xlsx` | Mapping đơn vị lớn | Tên món, Đơn vị gốc, ĐV nhập, Hệ số | Khóa (Tên món, ĐV nhập); không phải danh mục đầy đủ. |
| SoBanHang | biz_105: `SoBanHang_1.xlsx`, `SoBanHang_2026.xlsx` — header hàng 2 | Mặt hàng bán/trả | Mã hóa đơn, Ngày giao dịch, Giờ, Status, Hàng, so_luong, Unit, Trị giá | Nhóm theo mã đơn; nối nguồn phụ bằng tên hàng, đơn vị. |
| SoNhapHang | biz_105: `SoNhapHang.xlsx` | Mặt hàng nhập | Số phiếu, Ngày nhập, Nhà cung cấp, Tên mặt hàng, SL nhập, Giá nhập, Thành tiền | Số phiếu lặp giữa các mặt hàng; tiền ở cấp dòng. |
| TonKho | biz_105: `TonKho.xlsx` | Tồn một sản phẩm cuối kỳ | Hàng hóa, Đơn vị tính, Tồn cuối | Nối bằng tên hàng; snapshot cuối ngày cuối dữ liệu. |
| BaoCaoTonKho | biz_106: `BaoCaoTonKho.xlsx` | Tồn một sản phẩm cuối kỳ | Mã hàng, Tên hàng, ĐVT, Tồn cuối kỳ | Nối sản phẩm/đơn vị bằng Mã hàng; không có lịch sử tồn theo ngày. |
| DanhSachChiTietNhapHang | biz_106: `DanhSachChiTietNhapHang.xlsx` | Mặt hàng nhập | Mã nhập hàng, STT, Mã hàng, ĐVT, Số lượng, Đơn giá | Khóa (Mã nhập hàng, STT); nối phiếu để lấy ngày. |
| DanhSachDonViTinh | biz_106: `DanhSachDonViTinh.xlsx` | Mapping đơn vị lớn | Mã hàng, ĐVT, Quy đổi, Giá bán | Khóa (Mã hàng, ĐVT). |
| DanhSachHoaDon | biz_106: `DanhSachHoaDon.xlsx` — header hàng 3 | Hóa đơn | Mã hóa đơn, Thời gian, Thời gian tạo, Mã KH, Tổng tiền hàng, Tổng sau giảm giá, Trạng thái | Mã hóa đơn duy nhất; nối chi tiết/sổ quỹ qua mã này. |
| DanhSachHoaDonChiTiet | biz_106: `DanhSachHoaDonChiTiet_1.xlsx`, `DanhSachHoaDonChiTiet_2.xlsx` — header hàng 3 | Mặt hàng trong hóa đơn | Mã hóa đơn, STT, Mã hàng, Số lượng, Số lượng quy đổi, Thành tiền, Giá vốn | Khóa (Mã hóa đơn, STT); nối sản phẩm bằng Mã hàng. |
| DanhSachKhachHang | biz_106: `DanhSachKhachHang.xlsx` | Khách hàng | Mã khách hàng, Tên khách hàng, Điện thoại, Loại hình khách | Mã khách hàng ↔ Mã KH trong hóa đơn; bảo toàn đơn khách lẻ. |
| DanhSachNhapHang | biz_106: `DanhSachNhapHang.xlsx` | Phiếu nhập | Mã nhập hàng, Thời gian, Mã NCC, Cần trả NCC | Mã nhập hàng duy nhất; Cần trả NCC là tổng phiếu. |
| DanhSachSanPham | biz_106: `DanhSachSanPham.xlsx` | Sản phẩm | Mã hàng, Tên hàng, Nhóm hàng(3 Cấp), ĐVT, Giá bán, Giá vốn | Mã hàng duy nhất; giá danh mục không tự đại diện mọi thời điểm lịch sử. |
| SoQuy | biz_106: `SoQuy.xlsx` | Một lần thu tiền | Mã phiếu, Thời gian, Mã hóa đơn, Giá trị | Mã phiếu duy nhất; một đơn có nhiều lần thu. |

<details>
<summary>Schema RAW đầy đủ: tất cả cột và kiểu ô quan sát</summary>

Kiểu `str`/`int`/`datetime` mô tả ô nguồn trước chuẩn hóa, không phải kiểu đích. “Chỉ ô trống” vẫn là cột được cung cấp. Metadata `_file`, `_sheet`, `_row` và các cột chuẩn hóa do notebook tạo không nằm trong schema này.

**ban_hang — biz_101**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Giá bán | str |
| Kết quả | str |
| Nội dung | str |
| Ngày tháng | str |
| Đơn vị (tính) | str |
| so_luong | str |
| Thanh tien | str |
| Quy ra ĐV lẻ | str |
| Mã hóa đơn | str |
| Đối tác | str |

**DanhSachQuyDoi — biz_102, biz_103, biz_104**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Tên sản phẩm | str |
| Đơn vị quy đổi | str |
| Tỉ lệ quy đổi | int |
| Đơn vị cơ bản | str |

**DonHang_ChiTiet — biz_102, biz_103**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Mã đơn hàng | str |
| Ngày đặt hàng | str |
| Trạng thái đơn hàng | str |
| Tên khách hàng | str |
| Tên sản phẩm | str |
| Số lượng sản phẩm | int, str |
| Giá sản phẩm | str |
| Tổng tiền | str |
| Đơn vị tính | str |

**DonHang_ChiTiet — biz_104**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Mã đơn hàng | str |
| Ngày đặt hàng | str |
| Trạng thái đơn hàng | str |
| Tên khách hàng | str |
| Tên sản phẩm | str |
| Số lượng sản phẩm | int |
| Giá sản phẩm | str |
| Tổng tiền | str |
| Đơn vị tính | str |

**BangGia — biz_105**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Ngày áp dụng | datetime |
| ten_hang | str |
| Giá mới | str |
| Giá cũ | str |

**DanhMuc — biz_105**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Tên món | str |
| Đơn vị gốc | str |
| ĐV nhập | str |
| Hệ số | int |

**SoBanHang — biz_105**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Hàng | str |
| so_luong | int |
| Unit | str |
| Trị giá | str |
| Status | str |
| Giá lẻ | str |
| Giờ | datetime |
| Mã hóa đơn | str |
| Ngày giao dịch | int, str |
| Khách | str |

**SoNhapHang — biz_105**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Số phiếu | str |
| Ngày nhập | datetime |
| Ghi chu | str |
| Thành tiền | int |
| Nhà cung cấp | str |
| Tên mặt hàng | str |
| Giá nhập | int |
| ĐVT | str |
| SL nhập | int |

**TonKho — biz_105**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Hàng hóa | str |
| Đơn vị tính | str |
| Tồn cuối | int |

**BaoCaoTonKho — biz_106**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Mã hàng | str |
| Tên hàng | str |
| ĐVT | str |
| Tồn cuối kỳ | int |

**DanhSachChiTietNhapHang — biz_106**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Mã nhập hàng | str |
| STT | int |
| Mã hàng | str |
| ĐVT | str |
| Số lượng | int |
| Đơn giá | str |

**DanhSachDonViTinh — biz_106**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Mã hàng | str |
| ĐVT | str |
| Quy đổi | int |
| Giá bán | int |

**DanhSachHoaDon — biz_106**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Mã hóa đơn | str |
| Thời gian | int, str |
| Mã KH | str |
| Khách hàng | str |
| Tổng tiền hàng | str |
| Giảm giá | str |
| Tổng sau giảm giá | str |
| Khách đã trả | str |
| Phương thức thanh toán | str |
| Trạng thái | str |
| Thời gian tạo | datetime |
| Ghi chú | chỉ ô trống |

**DanhSachHoaDonChiTiet — biz_106**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Mã hóa đơn | str |
| STT | int |
| Mã hàng | str |
| Tên hàng | str |
| Đơn vị tính | str |
| Số lượng | int |
| Đơn giá | str |
| Giảm giá | str |
| Thành tiền | str |
| Số lượng quy đổi | int |
| Giá vốn | str |

**DanhSachKhachHang — biz_106**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Email | chỉ ô trống |
| Mã khách hàng | str |
| Trạng thái | str |
| Tên công ty | chỉ ô trống |
| Ngày sinh | str |
| Tổng điểm | int |
| Điểm tích lũy | int |
| Ghi chú | chỉ ô trống |
| Số CMND/CCCD | chỉ ô trống |
| Tên khách hàng | str |
| Mã số thuế | str |
| Người tạo | str |
| Điện thoại | str |
| Loại hình khách | str |

**DanhSachNhapHang — biz_106**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Mã nhập hàng | str |
| Thời gian | str |
| Mã NCC | str |
| Cần trả NCC | str |
| Trạng thái | str |
| Ghi chú | str |

**DanhSachSanPham — biz_106**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Hình ảnh (url1,url2...) | chỉ ô trống |
| Vị trí kệ | chỉ ô trống |
| Ghi chú | chỉ ô trống |
| Được bán trực tiếp | int |
| Nhóm hàng(3 Cấp) | str |
| Mã barcode | str |
| Mã hàng | str |
| Thương hiệu | chỉ ô trống |
| Tồn lớn nhất | int |
| Tên hàng | str |
| Mã HH Liên quan | chỉ ô trống |
| Thuộc tính | chỉ ô trống |
| Giá bán | int |
| Mô tả sản phẩm | chỉ ô trống |
| Loại hàng hóa | str |
| Giá vốn | int |
| ĐVT | str |
| Bảo hành | chỉ ô trống |
| Đang kinh doanh | bool |
| Trọng lượng | chỉ ô trống |
| Mẫu ghi chú | chỉ ô trống |
| Định mức tồn tối thiểu | int |
| Thời gian tạo | datetime |

**SoQuy — biz_106**

| Cột RAW | Kiểu ô quan sát |
| --- | --- |
| Mã phiếu | str |
| Thời gian | datetime |
| Mã hóa đơn | str |
| Phương thức thanh toán | str |
| Giá trị | str |

</details>

## 2. Các điểm cần lưu ý từ EDA

| Shop/nguồn | Quan sát và bằng chứng | Rủi ro tính sai | Cách xử lý đề xuất |
| --- | --- | --- | --- |
| biz_101 / bán hàng | Ngày `1 thg 6 2025`, tiền `560,000`; một dòng là mặt hàng. | Đọc sai kiểu; đếm dòng thành số đơn. | Parse có kiểm tra; đếm mã đơn duy nhất; tiền dòng không nhân lại số lượng. |
| biz_102 / quy đổi | Coca Cola 330ml: lốc = 6 lon, thùng = 24 lon. `T01_2025`, hàng 370 bán 1 lốc/60.000. | Join riêng tên tạo hai dòng, có thể cộng 60.000 thành 120.000. | Join sản phẩm + đơn vị, kiểm tra nhiều–một; chỉ quy đổi khi phép tính cần. |
| biz_103 / bán hàng | Header hàng 3; `04.2025`, hàng 4–6 thuộc ORD000001, nhưng hàng 5–6 trống bốn trường cấp đơn. | Xóa dòng thiếu mã làm mất bánh/sữa; tổng đơn 371.000 chỉ còn 156.000. | Fill mã/ngày/khách/trạng thái trong cùng block và sheet; giữ riêng số lượng/giá từng dòng. |
| biz_104 / subtotal | 428 tổng ngày và 15 tổng tháng, mỗi cấp đều bằng 2.780.581.000 của 62.451 dòng hàng; từng kỳ đều khớp. | Cộng cả 443 subtotal = 5.561.162.000, tính cùng khoản hai lần. | Tách subtotal khỏi dòng hàng; dùng để đối chiếu cùng kỳ. Các tổng này chưa lọc trạng thái. |
| biz_105 / sổ bán | Header hàng 2, 40 dòng cuối sheet và 2.222 dòng trùng nguyên bản dư trong các dòng có mã đơn. Ngày trộn serial/chuỗi, tiền có k/tr/đ. | Cộng cả dòng tổng hoặc ghi chú, đếm lặp giao dịch hoặc đọc sai tiền/ngày. | Phân loại dòng cuối sheet. Rà các dòng trùng theo ngữ cảnh đơn trước khi loại bản sao đã xác nhận. |
| biz_105 / đơn vị biểu diễn tiền | `25.000đ` và `25k` cùng là 25.000 đồng. Ở dòng cộng/footer có `398,8604tr` = 398.860.400 đồng, `409tr663` = 409.663.000 đồng. | Xóa ký tự chữ trước khi xác định đơn vị có thể làm sai hệ số nghìn/triệu; dấu phẩy trong `398,8604tr` là dấu thập phân. | Nhận diện dạng tiền rồi quy về **đồng**: `k × 1.000`, `tr × 1.000.000`; xử lý riêng dạng `409tr663`. Giữ giá trị RAW; tách footer khỏi giao dịch trước khi tổng hợp. |
| biz_105 / trả hàng và giá | Trả hàng có dòng âm, cùng mã đơn khác ngày; BangGia lưu các ngày hiệu lực. | Mất sự kiện trả khi dedup theo mã đơn; dùng giá hiện tại cho quá khứ. | Giữ sự kiện và dấu; tra giá hiệu lực không sau ngày hỏi. Case doanh thu khớp khi chỉ cộng completed sau dedup. |
| biz_106 / chi tiết và sổ quỹ | 3.230 bản sao dư theo (mã đơn, STT), không xung đột; 744 đơn thu nhiều lần. | Nhân tiền khi nối mặt hàng × lần thu. | Kiểm tra khóa/xung đột; dedup có căn cứ; tổng hợp lần thu về cấp đơn theo cutoff trước join. |
| biz_106 / các cột tiền | 05/2025: tiền hàng 271.866.000 khớp case train; số phải trả 277.641.000. | Dùng tiền hàng, số phải trả và đã thu thay thế lẫn nhau. | Chọn chỉ tiêu theo câu hỏi; giá vốn chi tiết theo một đơn vị bán. Nguyên nhân chênh tiền chưa chốt. |
| biz_105–106 / tồn kho | Chỉ có tồn cuối kỳ; biz_106 không có nguồn lô/hạn dùng. | Dùng snapshot cho ngày bất kỳ hoặc suy ra hàng hết hạn. | Kiểm tra thời điểm và đủ biến động trước khi tính lại tồn; thiếu nguồn thì không suy đoán. |

### Kiểm tra dòng trùng

Kiểm tra toàn bộ cột gốc trong từng nhóm schema, gồm các sheet và phần file cùng nhóm. **Dòng thuộc nhóm trùng** đếm tất cả dòng có bản giống hệt. **Dòng trùng dư** đếm số dòng vượt quá một dòng đại diện cho mỗi nhóm. Chỉ 3 trong 21 nhóm schema có dòng trùng nguyên bản là chi tiết bán hàng biz_103, sổ bán biz_105 và chi tiết hóa đơn biz_106. Bảng kiểm tra đầy đủ nằm trong [notebook EDA](../notebooks/01_eda_business_101_106.ipynb#chat-luong-raw).

- **biz_101 và biz_102:** Báo cáo bán hàng không có dòng trùng nguyên bản. Mã đơn lặp vì một đơn có thể có nhiều dòng hàng. Giữ các dòng hàng và đếm mã duy nhất khi câu hỏi hỏi số đơn.
- **biz_103:** Có 23.111 dòng trùng dư khi so nguyên ô raw. Vì các dòng sau dòng đầu thiếu ngữ cảnh cấp đơn, mặt hàng giống nhau từ các đơn khác nhau có thể trông y hệt. Giữ các dòng hàng, khôi phục ngữ cảnh trong từng nhóm và sheet rồi mới rà trùng trong phạm vi từng đơn.
- **biz_104:** 443 dòng tổng ngày/tháng thuộc cấp tổng hợp. Giữ riêng để đối chiếu và loại khỏi phép cộng ở cấp dòng hàng.
- **biz_105:** Có 2.243 dòng trùng nguyên bản dư trong sổ bán, trong đó 2.222 dòng có mã hóa đơn. Sổ bán thiếu mã dòng, nên chỉ từ nội dung trùng chưa thể xác định chắc các dòng phát sinh do ghi lặp hay do các giao dịch giống nhau. Kiểm tra thời điểm, mã đơn, vị trí nguồn và đối chiếu tổng trước khi loại bản sao đã xác nhận. Giữ các sự kiện bán/trả hợp lệ.
- **biz_106:** Có 3.230 dòng dư theo khóa chi tiết `(Mã hóa đơn, STT)` ngay trong từng sheet, 0 dòng dư giữa các sheet và 0 khóa lặp có nội dung xung đột. Có thể giữ một bản cho mỗi khóa khi toàn bộ nội dung giống nhau. Trường hợp khóa lặp mà nội dung khác nhau cần rà nguồn. Sổ quỹ dùng `Mã phiếu` và 744 hóa đơn có nhiều lần thu, nên giữ các phiếu riêng và tổng hợp về cấp đơn trước khi nối.

### Ý nghĩa của ô trống

- **biz_103:** Cùng 27.401 trên 45.534 dòng (60,2%) trống bốn trường cấp đơn là mã đơn, ngày đặt, trạng thái và khách hàng. Tên sản phẩm, số lượng, giá, thành tiền và đơn vị đều có dữ liệu. Ở sheet `04.2025`, hàng 4–6 thuộc cùng đơn, còn hàng 5–6 lấy ngữ cảnh từ hàng 4. Nếu bỏ các dòng trống mã, tổng đơn giảm từ 371.000 ₫ xuống 156.000 ₫.
- **biz_104:** 443 dòng thiếu tên sản phẩm và các trường cấp mặt hàng là các dòng tổng ngày/tháng. Dùng nhãn dòng để phân loại và giữ chúng làm số đối chiếu.
- **biz_105:** Sổ bán có 40 dòng cuối sheet trống mã đơn, gồm dòng tổng và ghi chú. Trong `BangGia`, 50 ô `Giá cũ` trống vì mỗi mặt hàng có một giá đầu kỳ theo README. Sổ nhập có 1.323 ô trống ở `Ghi chu`, một trường bổ sung.
- **biz_106:** Cả 31.660 hóa đơn (40,2%) trống `Mã KH` đều ghi `Khách lẻ`. Giữ các hóa đơn này khi tính số đơn và doanh thu. Khi phân tích theo khách, để khách lẻ thành nhóm riêng vì nguồn thiếu mã để phân biệt từng người. Các trường như email, tên công ty, mô tả sản phẩm hoặc ghi chú trống toàn bộ trong những bảng tương ứng, nên độ phủ thuộc tính phụ thuộc vào trường câu hỏi cần dùng.
- **QA và lịch:** Cả 24 giá trị `answer` trống đều có nhãn `unanswerable`. Ô `holiday` trống nghĩa là nguồn lịch không ghi nhãn ngày lễ cho ngày đó.

Notebook giữ nguyên các dòng trùng và ô trống trong dữ liệu raw. Các bước điền ngữ cảnh hoặc chọn bản đại diện ở trên áp dụng khi cần tính trên bản xử lý.

### QA: độ phủ và yêu cầu đối với agent

635 QA ghép đủ theo ID: 395 number, 117 percent, 49 list, 23 date, 16 string, 6 boolean, 5 table, 24 unanswerable. Nhãn nghiệp vụ/thời gian dưới đây là gợi ý có thể chồng lấn; 24 lý do thiếu thông tin đã được rà với nguồn.

| Nhóm câu hỏi | Độ phổ biến quan sát/gợi ý | Năng lực cần có | Ví dụ ID |
| --- | --- | --- | --- |
| Tiền, tổng hợp, tỷ lệ | 512 number/percent = 80,63%; 293 nhãn bán hàng/doanh thu | Đúng cấp bản ghi, trạng thái, mẫu số và kỳ đối chiếu. | `q_112c84a433a5` |
| Số lượng, đơn hàng | 131 nhãn sản phẩm/số lượng; 145 nhãn đơn/trạng thái | Đếm duy nhất, quy đổi; phân biệt ly/phần/mặt hàng với bill. | `q_986ecd801ef5` |
| Theo thời gian | 185 tín hiệu tương đối, 36 khoảng ngày trượt, 22 ca | Kết hợp as_of_date, đủ kỳ và đúng độ hạt. | `q_0cb7c9b93048` |
| Khách hàng/công nợ | 61 nhãn gợi ý; cả 5 table ở biz_106 | Chọn nguồn, join và lịch sử thu tiền; công nợ còn cần xác minh. | `q_153f4e995558` |
| Thiếu thông tin | 24 UA: 9 thiếu kỳ, 8 thiếu nguồn, 5 thiếu thuộc tính, 2 ngoài phạm vi bảng | Nhận biết giới hạn bằng schema và độ phủ ngày; không thay missing bằng 0. | `q_46e6ca519588`, `q_6c1ca5ce7bd4` |
| Ngôn ngữ/định dạng | 242 tín hiệu viết tắt; 40 alias; date có YYYY-MM và YYYY-MM-DD | Hiểu biến thể câu chữ; đúng cấu trúc kết quả. | `q_0a0038f69d4e` |

Có hai cặp trùng câu chữ sau chuẩn hóa nhưng khác as_of_date. Ví dụ `q_1af02cd5fe06` và `q_b9aac187f651` hỏi số đơn hôm qua, đáp án 44 và 53; không cache hoặc loại trùng chỉ bằng câu chữ. Chi tiết rà 24 UA xem notebook QA mục 6.

## 3. Hướng phát triển và fine-tune agent

### A. Phần xử lý bằng code/công cụ

| Thành phần | Trách nhiệm | Căn cứ EDA |
| --- | --- | --- |
| Đọc và nhận diện bảng | Đọc đủ file/sheet, tìm header và tách subtotal/footer; giữ provenance. | biz_102 chia tháng; biz_103/105/106 lệch header; biz_104 có subtotal. |
| Chuẩn hóa có kiểm tra | Parse ngày/số, đơn vị, trạng thái; giữ raw riêng và báo trường không đọc được. | Ngày serial/chuỗi, tiền k/tr/đ, số lượng kèm chữ số trong đơn vị. |
| Khôi phục và kiểm tra khóa | Fill giới hạn block/sheet; kiểm tra bản sao và xung đột; kiểm soát bội số join. | Ngữ cảnh biz_103; bản sao biz_105/106; mapping nhiều đơn vị. |
| Truy vấn và tính toán | Thực thi SQL/Python; tổng hợp đúng cấp, cutoff và đơn vị; kiểm tra lỗi/kết quả. | Tỷ lệ hủy, doanh thu, giá hiệu lực, nhiều lần thu, tồn snapshot. |

### B. Hành vi có thể đưa vào dữ liệu fine-tune

Đây là đề xuất thử nghiệm dựa trên EDA. Chưa chốt model, phương pháp fine-tune hoặc hyperparameter.

| Năng lực | Ví dụ đầu vào | Hành vi/đầu ra cần học | Cách kiểm chứng |
| --- | --- | --- | --- |
| Hiểu biến thể tiếng Việt | “số bill hqua”, “bans … tieenf” | Nhận diện cùng ý định và thực thể dù viết tắt/lỗi gõ. | So sánh với câu diễn đạt chuẩn, cùng business và as_of_date. |
| Chọn nguồn/trường/phép toán | Giá nhập bình quân một hộp; số đơn đã hủy | Chọn bảng, đơn vị, điều kiện và cách tổng hợp phù hợp. | Đối chiếu schema và chạy truy vấn trên case đã kiểm chứng. |
| Giải thời gian | “hôm qua”, “tháng này”, tăng trưởng so với kỳ trước | Tạo khoảng thời gian từ câu hỏi + as_of_date; kiểm tra đủ kỳ. | Case ranh giới ngày/tháng và ngoài phạm vi dữ liệu. |
| Sinh code/gọi công cụ | Câu hỏi + schema + quy ước nguồn | Tạo truy vấn/code hoặc chuỗi gọi công cụ, thực thi và sử dụng kết quả. | Chạy trong môi trường kiểm soát; so kết quả, lỗi thực thi và độ đúng phép tính. |
| Nhận biết thiếu thông tin | Doanh thu theo COD ở biz_105; tháng 3/2025 ở biz_103 | Chỉ ra thông tin cần nhưng không có, trả trạng thái theo contract đã xác nhận. | 24 UA và các case có dữ liệu nhưng kết quả đúng bằng 0. |
| Định dạng đáp án | Ngày/tháng, top khách, dãy doanh thu tháng | Trả đúng loại, độ hạt, cấu trúc và thứ tự được yêu cầu. | Kiểm tra cấu trúc; dùng evaluator chính thức khi có. |

**Chuẩn bị dữ liệu huấn luyện:** QA tham chiếu hiện tại chưa cung cấp trace công cụ đáng tin cậy. Cần tạo ví dụ gồm câu hỏi + business/schema/quy ước + as_of_date → thao tác/code/gọi công cụ → kết quả thực thi → đáp án; chạy kiểm tra trước khi đưa vào train. Đáp án/alias tham chiếu chỉ dùng làm target hoặc kiểm tra, không đưa vào input inference. Chưa dùng case công nợ còn lệch làm ví dụ thực thi đã xác nhận đúng.

**Thứ tự thử nghiệm:** đo baseline → chia lỗi theo nhóm EDA → chọn hành vi cần cải thiện → thử fine-tune → so lại trên tập giữ riêng. Trước đó ưu tiên sửa lỗi đọc dữ liệu/công cụ đã biết; EDA chưa chứng minh fine-tune sẽ cải thiện điểm.

## 4. Kiểm chứng và việc còn mở

| Hạng mục | Trạng thái / bước tiếp theo |
| --- | --- |
| 16 case đã có | Notebook dữ liệu mục 9: 12 câu có đáp án (11 khớp, 1 chưa giải thích) và 4 case thiếu thông tin có bằng chứng. Chỉ là smoke test đã đọc nhãn. |
| Công nợ biz_106 — `q_073aee886aef` | Tính thử **2.591.506**, tham chiếu **1.877.506**, lệch **714.000 đồng**. Chưa xác định nguyên nhân; cần truy vết theo thời điểm, trạng thái và các lần thu. |
| Quy ước nghiệp vụ | Chốt ca/tuần/Tết, phạm vi sản phẩm để đếm hàng không bán, tie và giá tại ngày không có giao dịch. |
| Luật chấm | Xác minh tolerance, rounding, alias, thứ tự và contract unanswerable/abstain; repo chưa có evaluator chính thức. |
| Đánh giá agent/fine-tune | Tách theo business; kiểm tra trùng mẫu câu hỏi giữa train/validation. Không dùng 16 case đã đọc nhãn làm thước đo tổng quát hóa. |
| Độ phủ | Notebook QA chạy được bộ lọc 3.000 câu; output và bằng chứng report vẫn giới hạn sáu shop. Chưa tính lại toàn bộ 611 đáp án. |
