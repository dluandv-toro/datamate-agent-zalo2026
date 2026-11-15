# EDA submission so với groundtruth và SQL chuẩn

Phạm vi: 1.000 câu trong `submission.jsonl`, `groundtruth/groundtruth.jsonl`, `public_test/questions.jsonl`, và 14 file `groundtruth/query/dev_*.sql`. Đây là đối chiếu tĩnh: đọc JSONL, phân tích AST SQL; **không thực thi SQL, không mở database, không chạy inference**. Groundtruth được dùng làm nhãn tham chiếu, không được tái tính từ dữ liệu gốc.

Notebook có output sẵn: [eda_submission_vs_groundtruth.ipynb](../notebooks/eda_submission_vs_groundtruth.ipynb). Script tái lập: [eda_submission.py](../scripts/eda_submission.py). Chi tiết từng câu, gồm câu hỏi, gold/pred, nhóm, SQL và vị trí nguồn: [CSV](eda_submission/details.csv), [JSONL](eda_submission/details.jsonl); thống kê: [summary.json](eda_submission/summary.json). CSV/JSONL có thể bị `.gitignore` bỏ qua; notebook/script sẽ tái tạo chúng.

## 1. Kết quả chính — chỉ khớp số chính xác

**749 khớp, 84 lệch, 167 abstain** trên 1.000 câu. Coverage **83,30%**; độ đúng trên các câu đã trả lời **89,92%**; score đối chiếu `(749−84)/1000 = 0,665`.

![Kết quả đối chiếu chính xác](eda_submission/figures/01_overview.png)

- Ba JSONL đều có 1.000 ID duy nhất, trùng toàn bộ tập ID; submission không thiếu/thừa/lặp ID và hợp lệ theo validator trong repo.
- 969 câu có SQL chuẩn parse được; 31 câu unanswerable có lý do thay SQL. Mỗi câu ghép đúng một block SQL/reason.
- Chỉ tính số scalar khớp chính xác theo §9 rulebook; `math.isclose(rel_tol=1e-12, abs_tol=1e-8)` chỉ bỏ sai số dấu phẩy động. Không dùng dung sai 1%.
- Chuỗi/list/table giữ quy tắc định dạng của comparator trong repo. Trong 84 lệch có **9 câu alias cần xác minh** (tên thợ viết tắt, tên khách có/không kèm điện thoại, khác cách ghi dấu). Chưa có scorer chính thức và bộ alias shop, nên đây chưa phải điểm leaderboard.

**Ưu tiên:** tập trung `dev_012` để giảm lệch, `dev_014` và tồn kho dược để tăng coverage; phân biệt số đơn/số tiền, chuẩn hóa đơn vị, ID và grain.

## 2. Lệch và abstain tập trung ở đâu?

Các biểu đồ sau dùng **đối chiếu số scalar khớp chính xác**, vẫn giữ lưu ý alias ở trên. Tỷ lệ lệch/abstain lấy mẫu số là toàn bộ câu của nhóm; accuracy lấy mẫu số là số câu đã trả lời.

![02 business](eda_submission/figures/02_business.png)


- `dev_012`: **21 lệch + 20 abstain / 50**, chỉ khớp 9 câu; accuracy trên câu trả lời 30%. Bốn câu lệch tên thợ nằm trong nhóm alias cần xác minh. Trong 17 lệch còn lại có 4 câu doanh thu có sai số dưới 1% nhưng vẫn được tính lệch.
- `dev_004`: **14 lệch + 14 abstain / 96**. Có 6 câu cùng join `due_dates` với `orders` và đều lệch; nhiều lỗi lượng bán ống PVC, top-k và giao nhiều đợt.
- `dev_014`: **33 abstain / 63 (52,38%)**, nhưng 29/30 câu đã trả lời khớp. Có cơ hội tăng coverage theo từng năng lực nghiệp vụ, chưa có bằng chứng để hạ ngưỡng abstain toàn cục.
- `dev_006`: **31 abstain / 111**; 12 câu về lô/hạn dùng/tồn kho đều abstain.
- `dev_012` + `dev_004` + `dev_013` chiếm **45/84 câu lệch (53,57%)**, trên 203/1000 câu. `dev_014` + `dev_006` + `dev_012` chiếm **84/167 abstain (50,30%)**, trên 224/1000 câu.
- `dev_009` có 4/21 lệch và không abstain; mẫu nhỏ, chưa nên kết luận tính tổng quát.

![Số câu cần xử lý theo business](eda_submission/figures/03_priority.png)

### Theo kiểu đáp án gold

![04 gold types](eda_submission/figures/04_gold_types.png)


![Heatmap chuyển kiểu](eda_submission/figures/05_type_heatmap.png)

## 3. Gom nhóm toàn bộ 84 câu lệch

Nhóm dưới đây **loại trừ nhau** để kiểm kê đủ 84 câu. Đây là nhãn EDA dựa trên câu hỏi, gold/pred và SQL gold; tên nhóm là đặc điểm chung hoặc giả thuyết cần kiểm tra, không chứng minh SQL dự đoán đã mắc lỗi đó. Mỗi nhóm có toàn bộ ID ở phụ lục.

![06 error groups](eda_submission/figures/06_error_groups.png)


### 3.1. Nhầm đại lượng số đơn thành đại lượng giống tiền: 8 câu

Tám câu chứa cách gọi `đh`, `dh`, `o đờ`, `đơn` nhưng trả con số lớn hơn gold khoảng 100 nghìn–1,28 triệu lần. Ví dụ `q_0f7d15097a8c`: hỏi số đơn quý 3/2025, gold **4.917**, pred **2.568.866.500**. SQL gold là `COUNT(*) FROM orders ... is_valid=1`, không phải tổng tiền. Đây là dấu hiệu mạnh của lỗi xác định metric hoặc chọn nhầm cột đáp án; **chưa xác nhận pred chính là doanh thu** vì không có SQL dự đoán hay kết quả trung gian.

Hướng cải thiện: chuẩn hóa từ chỉ số đếm, biểu diễn metric có đơn vị (`count/order` so với `sum/VND`), kiểm tra sự nhất quán giữa động từ hỏi và phép tổng hợp. Không dùng các ID hay đáp án của public test làm luật.

### 3.2. Sửa xe: chuẩn hóa và grain quan trọng hơn độ dài SQL

17 câu lệch ngoài 4 alias thợ tập trung vào:

- Lượt/phiếu: `COUNT(*) FROM repairs`; mỗi dòng là một phiếu, kể cả bảo hành khi đếm tổng lượt.
- Xe khác nhau: `COUNT(DISTINCT plate)`; SQL gold trích và chuẩn hóa biển số, chuẩn hóa `AB`/`Airblade` thành `Air Blade`, `Wave` thành `Wave Alpha`.
- Theo thợ: bỏ tiền tố `a_`/`anh_`, ghép tên đầy đủ trong `danhsachtho` qua mechanic key; đừng dùng equality trên tên thô.
- Theo công việc: match nội dung công việc, loại `warranty=1` khi đếm việc; phân biệt sửa điện, bóng đèn, ắc quy, thay ruột, vá ruột.
- Doanh thu: 5/8 câu cùng template `SUM(amount) FROM repairs` lệch dù không cần join phức tạp; 4 trong số đó nằm dưới 1%. Cần kiểm tra nạp đủ sheet/dòng, làm sạch có loại nhầm dòng hay không, parse tiền và phiếu bảo hành. **Không đủ dữ liệu để kết luận nguyên nhân là mất dòng**.

Ví dụ `q_33cb3a334a80`: **88 → 28 lượt** cho Hà Loan Đạt; `q_5ec7806c7f29`: **61 → 21 xe Air Blade khác nhau**; `q_c38425d8aec8`: **98 → 29 phiếu vá ruột**. Các lỗi đều thấp hơn gold nhưng không cùng hệ số, không ủng hộ một hệ số scale duy nhất.

### 3.3. Hạn trả đơn bán chịu: 6/6 cùng họ truy vấn lệch

Ba câu hỏi hạn trả sau hôm nay và ba câu hỏi hạn trả trong tháng đều có cấu trúc:

```sql
-- Phác thảo từ gold, không thực thi
SELECT COUNT(*)
FROM due_dates JOIN orders USING (oid)
WHERE cancel = 0
  AND day <= '<as_of_date>'
  AND due > '<as_of_date>'; -- hoặc due BETWEEN đầu_tháng AND cuối_tháng
```

Gold gom dòng hàng thành `orders` theo `oid` trước khi join. Ví dụ **152 → 1.015**, **145 → 2.444**, **19 → 148**. Tất cả pred cao hơn gold nhưng không cùng hệ số. Khả năng cần kiểm tra: nhân bản đơn khi join trên dòng hàng; bỏ chặn ngày phát sinh `day <= as_of_date`; dùng nhầm ngày bán thay ngày phải trả; quên bỏ đơn huỷ. Không đồng nhất điều kiện với `is_valid=1`: gold tại đây chỉ lọc `cancel=0`.

### 3.4. Số lượng, quy đổi và phạm vi top-k: 9 câu

Ba câu ống PVC ở `dev_004` đều thấp hơn gold: **77 → 41**, **123 → 69**, **74 → 56**. SQL chuẩn có `_conversion`, join sản phẩm với đơn vị gốc, nhân hệ số vào lượng bán; riêng đơn vị `bộ` của ống PVC có quy tắc **10 cây/bộ**. Vì sai số không cùng tỷ lệ, gợi ý lỗi chỉ ở các dòng bán đơn vị lớn, chưa phải bằng chứng xác nhận.

Top-k gold dùng **SUM(qty) theo đơn vị cơ bản**, không theo số dòng hay tiền; có tie-break theo mã/tên. Câu `q_7826ef06d11c` hỏi dòng điện thoại nhưng pred trả ốp lưng/kính cường lực; gold lọc `category IN ('máy mới','máy cũ')`, group `model`. Đây là lệch phạm vi sản phẩm quan sát trực tiếp được.

Hai câu cà phê `dev_002` đều lệch **−3 ly**. Gold tách món và topping bằng `_base`, `_extras`, `_toppings`, đồng thời lan trạng thái huỷ/trả trên cả đơn. Có thể thiếu một nhóm dòng hoặc xử lý topping/trạng thái khác gold; không nên chỉ đổ cho phép cộng số lượng.

### 3.5. Thời gian / so sánh kỳ: 10 câu

Nhóm gồm 4 câu date và 6 câu percent; vẫn có các câu so sánh khác nằm trong nhóm sửa xe/bỉm theo quy tắc gán nhóm. Hai câu ngày đắt nhất trả ngày nằm ngoài tháng được hỏi (`2025-03` trả `2025-08-12`; `2025-01` trả `2025-02-02`). Những câu MTD cần so **cùng số ngày tháng trước**, không lấy cả tháng. Tăng trưởng năm trước cần cùng kỳ năm trước; hiệu ứng tăng giá dùng N ngày từ D, kể cả D, so N ngày ngay trước D. Ca chiều/ca sáng dùng giờ đặt đơn và mẫu số ca sáng.

Hướng cải thiện: biểu diễn rõ `[start,end]`, `as_of_date`, kỳ gốc và kỳ so; áp dụng bộ quy tắc ngày xác định từ rulebook trước khi dựng truy vấn. Không kết luận mọi câu percent sai là lỗi thời gian: trạng thái đơn, đơn vị và mẫu số cũng có thể gây lệch.

### 3.6. Lệch nhỏ nhưng có mẫu nghiệp vụ

- **Bỉm: 6 câu** cùng dựa trên `category='bỉm tã'`, `unit='bịch'`, `size`/`brand`, `is_valid=1`. Có cả sai số lượng lẫn tỉ trọng, nên cần xem khóa sản phẩm/size/hãng và tập đơn hợp lệ của tử/mẫu trước khi sửa phép chia. Một câu **36,47 → 36,63%** bị scorer repo chấp nhận nhầm.
- **Phí ship: 2 câu**, gold lấy dòng điều chỉnh `phi_ship`, gom theo `oid`, rồi join `orders` và lọc đơn hợp lệ; pred đều cao hơn gold **100.000 và 50.000**. Gợi ý khác biệt trạng thái hoặc grain, không đủ cơ sở kết luận lặp dòng.
- **Thu máy cũ: 2 câu**, **31,1 → 78,7 triệu**, **49,3 → 89,7 triệu**. Gold lấy `trade_in` ở `orders`, bỏ huỷ/trả; tổng tiền mua máy cũ trong sổ thu cũ chưa chắc là tổng đã trừ vào đơn bán kỳ đó.
- **6 câu đếm/lọc khác**: gồm đếm đơn thấp hơn gold, đếm ngày đạt ngưỡng cao hơn gold, và đếm đơn giao ≥2 đợt. Giữ riêng vì chưa thấy một nguyên nhân chung đủ mạnh.

### 3.7. Kiểu đầu ra, thứ tự và alias

- Có **5 câu lệch type ngoài abstain**: 2 trả `unanswerable` khi gold là `number`; 2 trả tên nhà cung cấp trong khi gold `unanswerable`; 1 trả list nhiều thợ trong khi gold yêu cầu một string.
- **2 list có đúng tập nhưng sai thứ tự**: `q_54bbf080f0cd` đảo top 2–3; `q_605c59254c52` đảo doanh thu tiền mặt và ví điện tử. Không sort list theo tên nếu thứ tự câu hỏi đã xác định.
- **9 câu alias cần xác minh**: 3 bảng công nợ có **toàn bộ số tiền khớp**, khác tên khách có/không kèm số điện thoại; 2 list tên khách; 4 tên thợ viết tắt. Việc khác tên cột `customer_name`/`khach_hang` riêng lẻ **không phải nguyên nhân làm 3 bảng lệch**, vì comparator repo fallback theo vị trí cột. Gold dùng `ANY_VALUE(customer)` hoặc join staff cho tên hiển thị; lưu riêng khóa định danh và tên xuất giúp giảm rủi ro, nhưng cần xác minh alias trước khi coi đây là lỗi mô hình.

## 4. Gom nhóm toàn bộ 167 abstain

31 câu gold `unanswerable`: submission nhận diện đúng 12, abstain 17, trả lời có nội dung 2. Trong **167 abstain có 150 câu gold có đáp án**, 17 câu gold thiếu dữ liệu. Nhóm dưới đây loại trừ nhau; các nhóm chuyên ngành được ưu tiên trước nhóm chung.

![07 abstain groups](eda_submission/figures/07_abstain_groups.png)


![Các cohort SQL đặc trưng](eda_submission/figures/09_sql_cohorts.png)

Những cụm có cấu trúc rõ nhất:

1. **Trả góp `dev_014`: 16/16 câu có CTE `contracts` đều abstain.** Gold cần lịch kỳ (`schedule`), tiền đã góp theo ngày (`installment_payments`), số dư (`balances`), đôi khi hợp nhất nợ thường với trả góp (`credit`/`debt`). Gợi ý thiếu hoặc yếu năng lực mô hình hóa lịch/nợ theo thời điểm; không chỉ thiếu vài phép tính.
2. **Lô/hạn dùng/tồn dược `dev_006`: 12/12 câu có `lots` hoặc `raw_the_kho` đều abstain.** Gold dùng lô còn tồn, hạn trong `[D,D+N]`, giá nhập lô; hoặc bản ghi tồn cuối gần nhất **không sau D**. Đây là một lỗ hổng năng lực khá đồng nhất.
3. **Sửa xe:** 19 abstain có đáp án, trong đó 5/10 câu dùng CTE `staff` abstain; 5 câu còn lại lệch nhưng 4 thuộc nhóm alias. Cần phân biệt không tính được hoa hồng/phiếu với tính được nhưng xuất tên khác.
4. **Giao nhiều đợt:** trong 9 câu có `deliveries`, 6 abstain, 1 lệch, 2 khớp. Gold có nhiều loại đếm khác nhau: đợt theo ngày giao, đơn có ≥2 đợt, lượng đã giao của cohort đặt hàng. Không dùng một bộ lọc tháng chung cho mọi bảng.
5. **Thời điểm tăng giá dược:** 3 abstain tại `dev_006`; toàn tập có 6 câu dùng `price_history`, 4 abstain và 2 khớp. Gold phải tìm ngày tăng giá trước khi so lượng N ngày.
6. **17 abstain với gold unanswerable:** gold ghi rõ thiếu cột nhóm hàng, giới tính, lý do trả hàng hoặc tiêu chí chủ quan. Đây là cơ hội cải thiện nhận diện đủ/thiếu dữ liệu có căn cứ, khác với đoán đáp án số cho 150 câu còn lại.

Không có gold số scalar bằng 0 trong tập này. Vì vậy EDA **không hỗ trợ** kết luận rằng zero-blocker là nguồn chủ yếu của abstain. Đọc tĩnh `src/voting.py` cho thấy abstain có thể xuất phát từ ngưỡng consensus, kết quả rỗng/0, hoặc `unanswerable` chưa bật xuất; **không có trace/confidence/sample gắn với submission này để gán nguyên nhân thật cho từng câu**. Không suy ra abstain là đồng thuận thấp hay lỗi SQL từ final JSONL.

## 5. SQL gold của các câu lệch có giống nhau không?

Có, nhưng **giống theo cấu trúc nghiệp vụ** có ý nghĩa hơn giống chuỗi SQL nguyên khối. Mỗi business lặp nhiều CTE chuẩn hóa, nên đo độ dài SQL, đếm JOIN/CASE toàn query sẽ dễ nhầm business với độ khó câu hỏi.

Phương pháp: parse 969 query bằng SQLGlot (DuckDB dialect); tách các CTE nền đã xem xét (`products`, `_lines`, `sales`, `orders`, `repairs`, alias/conversion và nguồn dùng chung) khỏi phần query tính đáp án. Phần còn lại giữ CTE câu hỏi như `a/b`, `due_dates`, `debt`, `lots`, `contracts`. Template che literal chuỗi (ngày/tên/nhãn), giữ hằng số số học để không nhập `is_valid=0` và `is_valid=1`. Template là công cụ nhóm, không phải kiểm tra tương đương SQL. SQL đầy đủ luôn giữ trong file nguồn và dữ liệu chi tiết.

Các mẫu nổi bật:

- `COUNT(*) FROM orders ... is_valid=1`: **8 lệch/26**, 0 abstain; cả 8 là nhóm hỏi số đơn trả số giống tiền. Có **18 câu khớp cùng template**, nên không thể nói phép COUNT luôn hỏng.
- Hai template join `due_dates` với `orders`: **3/3 + 3/3 lệch**, là cụm nhất quán hơn hẳn template COUNT chung.
- `SUM(amount) FROM repairs` không lọc thợ: **5 lệch/8**, 3 khớp. SQL rất đơn giản nhưng vẫn lệch; nên ưu tiên kiểm tra dữ liệu và semantics business.
- `SUM(qty) FROM sales ... product IN (...)`: **5 lệch/15**, 1 abstain, 9 khớp. Năm lệch gồm 3 PVC và 2 cà phê; mẫu phép tính giống nhau nhưng normalization mỗi shop khác nhau.
- Công thức tăng trưởng doanh thu chuẩn với `a/b` trên `sales`: **4 lệch/74**, 70 khớp. Phép chia/tăng trưởng nói chung không phải nơi yếu nhất; cần xem cửa sổ và business cụ thể.

![Kết quả theo template](eda_submission/figures/10_sql_templates.png)

### Đặc trưng SQL: có đối chứng trên toàn bộ 969 câu có query

Mỗi câu có thể có nhiều feature, nên không cộng các hàng. Mẫu số feature là các câu có/không có feature; không phải chỉ riêng 84 câu lệch.

![08 sql features](eda_submission/figures/08_sql_features.png)


`SUM(qty)` có tỷ lệ lệch cao hơn nhóm không có (14,41% so với 7,64%); CTE bổ sung gắn với abstain 25,67% so với 11,72%. Đây là **tương quan**, bị ảnh hưởng bởi business và loại câu. `Unit conversion in shared SQL` xuất hiện trên nhiều query của shop dù câu không hỏi số lượng, nên không đủ để quy mọi lỗi cho conversion. Tỷ lệ này đã loại 31 câu không có SQL.

Kiểm tra trong cùng business củng cố một số giả thuyết: `dev_004` có 5 lệch/12 câu `SUM(qty)` và 3 abstain; `dev_013` có 6 lệch/13 câu `SUM(qty)` và 3 abstain. Trong `dev_014`, 16 câu có contracts đều abstain, còn 47 câu khác có 17 abstain. Những cohort rất nhỏ (3–16 câu) là bằng chứng trên tập này, chưa thể tổng quát sang dữ liệu mới.

## 6. Hướng cải thiện theo thứ tự ưu tiên

1. **Chuẩn phép đo và tập hồi quy:** chỉ dùng số khớp chính xác; đánh dấu alias chưa xác minh; giữ list có thứ tự. Tạo bộ kiểm tra theo các năng lực/luật dưới đây từ tập huấn luyện hoặc ví dụ độc lập, không hardcode public-test ID/đáp án.
2. **Metric, đơn vị và grain:** xác định count/sum/ratio + đơn vị đầu ra trước khi sinh SQL; có orders một dòng/đơn và repairs một dòng/phiếu; kiểm tra phạm vi máy/phụ kiện và đơn vị cơ bản. Nhóm 8 count→tiền và 6 hạn trả là các mục tiêu rõ.
3. **Semantic layer sửa xe:** mechanic key, plate, model, work, warranty, paid-ticket; nối rate/tên thợ qua key; xác minh nạp đủ dữ liệu vì SUM đơn giản vẫn lệch. Đây là cụm business có nhiều lệch nhất.
4. **Mở rộng coverage theo capability:** ưu tiên lịch trả góp/nợ điện thoại, tồn/lô/hạn dùng dược, giao nhiều đợt và giá vốn. Xây công thức có grain và mốc thời gian rõ cho từng capability; không hạ ngưỡng abstain hàng loạt khi chưa có confidence và candidate trace.
5. **Time range và trạng thái tập trung:** resolver dựa trên `as_of_date`, MTD cùng số ngày, N ngày gồm hôm nay, cohort đặt/giao khác nhau; lan trạng thái huỷ/trả cả đơn. Phân biệt `cancel=0` của nợ với `is_valid=1` của doanh thu.
6. **Đầu ra và thiếu dữ liệu:** giữ tên xuất có nguồn, ID riêng, top-k có tie-break; loại suy đoán "uy tín/đáng tin" khi không có trường/tiêu chí, nhưng xuất `unanswerable` có căn cứ cho 17 câu đang bỏ trắng.

Với scoring +1/−1/0, một câu lệch được sửa thành khớp tăng **2 điểm thô = 0,002** trên 1.000 câu; một abstain được trả đúng tăng **1 điểm = 0,001**. Đây là số học của cơ chế chấm, **không phải ước lượng mức cải thiện thực tế**. Các nhóm chồng lấp về kỹ thuật, alias chưa xác minh, và không có SQL dự đoán, nên không cộng các cơ hội thành lời hứa tăng điểm.

## 7. Tái lập và cách đọc notebook

Từ root repo, dùng môi trường Python có `pandas` và `sqlglot`; để chạy các cell biểu đồ trong notebook cần thêm `matplotlib`:

```bash
pip install -r requirements-eda.txt
.venv/bin/python scripts/eda_submission.py
```

Các nhãn nhóm đã đọc và rà soát cho checkpoint này được lưu trong `docs/eda_submission/groups.json`, chỉ phục vụ EDA. Khi đổi submission hoặc groundtruth, cần rà soát lại các nhãn; script kiểm tra và báo khi kết quả không còn khớp nhãn checkpoint. Dữ liệu đầu vào `submission.jsonl` và `public_test/questions.jsonl` cần có sẵn tại các đường dẫn trên (đang bị `.gitignore` bỏ qua).

Notebook tự xác định root từ thư mục hiện tại, chạy đúng EDA tĩnh này và có output đã lưu. Có 10 biểu đồ business/type, nhóm lệch/abstain, feature/cohort có đối chứng và template; một bảng ví dụ ngắn và hàm `inspect_case(id, full_sql=True)` để đọc SQL nguyên bản. Các biểu đồ được lưu thành PNG để xem/chia sẻ; notebook chỉ cần pandas, matplotlib và SQLGlot. Số liệu mô tả snapshot hiện có, không mô tả chất lượng mô hình nói chung.

## Phụ lục A — toàn bộ ID lệch theo nhóm

<details>
<summary>Mở danh sách ID và câu hỏi để tra cứu</summary>


Mỗi ID dẫn tới vị trí block SQL/reason gốc. 84 câu bao gồm 9 câu alias cần xác minh; không gọi tất cả là lỗi chính thức.


### Sửa xe: chuẩn hóa, grain, doanh thu (17)


- `q_1205eaa6091a` · dev_012 · [SQL L65](../groundtruth/query/dev_012.sql#L65) — Doanh thu T8/2025 so thang lien truoc, cao hay thap hon bao nhieu % nhi?
- `q_2536e243a16c` · dev_012 · [SQL L123](../groundtruth/query/dev_012.sql#L123) — Quý 2/2026 tổng dthu bnhiu rứa?
- `q_31cad30c7e96` · dev_012 · [SQL L149](../groundtruth/query/dev_012.sql#L149) — Tổng dthu tháng 2/26 là bnhiu hè?
- `q_33cb3a334a80` · dev_012 · [SQL L178](../groundtruth/query/dev_012.sql#L178) — Tháng 8/2025 thợ Hà Loan Đạt mần được bao nhiêu lượt xe?
- `q_4e280a1755de` · dev_012 · [SQL L327](../groundtruth/query/dev_012.sql#L327) — Lượt xe sửa điện tháng 8/25 bnhiu?
- `q_508b7320c153` · dev_012 · [SQL L340](../groundtruth/query/dev_012.sql#L340) — Trong quý 3 năm 2025, doanh thu của cửa hàng được bao nhiêu tiền?
- `q_5ec7806c7f29` · dev_012 · [SQL L368](../groundtruth/query/dev_012.sql#L368) — Trong tháng 1/2026, bao nhiêu xe Air Blade khác nhau vào tiệm?
- `q_99f979b5d0b4` · dev_012 · [SQL L480](../groundtruth/query/dev_012.sql#L480) — So với tháng trước đó, 7/2026 dthu lên hay xuống mấy %?
- `q_ad512cd0cb75` · dev_012 · [SQL L531](../groundtruth/query/dev_012.sql#L531) — 3/26 thợ mô làm ra nhiều tiền nhất rứa?
- `q_b127103da0d2` · dev_012 · [SQL L553](../groundtruth/query/dev_012.sql#L553) — Luong Chi Duc thang 4/26 ban tong cong bnhiu tien?
- `q_b6d750b9ba50` · dev_012 · [SQL L610](../groundtruth/query/dev_012.sql#L610) — Có bao nhiêu chiếc xe Wave Alpha được mang tới sửa tháng 12/2025, mỗi xe tính một lần?
- `q_c38425d8aec8` · dev_012 · [SQL L639](../groundtruth/query/dev_012.sql#L639) — Tháng ni bnhiu phiếu sửa có vá ruột xe rứa?
- `q_c803650fe803` · dev_012 · [SQL L673](../groundtruth/query/dev_012.sql#L673) — Quý 2/2026 bnhiu nượt xe quay lại bảo hành?
- `q_d3b768308def` · dev_012 · [SQL L686](../groundtruth/query/dev_012.sql#L686) — Doanh thu tháng 4/2026 tăng dảm bao nhiêu % xo với tháng liền trước?
- `q_e4fd11ebbadf` · dev_012 · [SQL L702](../groundtruth/query/dev_012.sql#L702) — Th5/2026 dthu cũa tiệm ra bao nhiêu rứa?
- `q_f3a93a869037` · dev_012 · [SQL L741](../groundtruth/query/dev_012.sql#L741) — 7-2026 tien hang cac phieu tho Ha Loan Dat lam cong lai bnhiu?
- `q_f9c80cc2d330` · dev_012 · [SQL L754](../groundtruth/query/dev_012.sql#L754) — Tháng 11/25 tiệm bán tổng cộng đươcj bnhiu tiền?

### Khoảng thời gian / so sánh kỳ (10)


- `q_052834325528` · dev_006 · [SQL L111](../groundtruth/query/dev_006.sql#L111) — 10/25 doanh thu ca chieu hon hay kem ca sang may %?
- `q_07b7be37628b` · dev_013 · [SQL L30](../groundtruth/query/dev_013.sql#L30) — Tháng này tới hôm nay, doanh thu so với cùng kỳ tháng trước thay đổi bao nhiêu phần trăm?
- `q_2199b91fe707` · dev_005 · [SQL L584](../groundtruth/query/dev_005.sql#L584) — T3/2025 ngay nao doanh thu cao nhta?
- `q_22a7258b62bf` · dev_004 · [SQL L329](../groundtruth/query/dev_004.sql#L329) — Dthu thang nay tinh toi hom nay so cung ky thang truoc hon kem may % z?
- `q_378a68e7ff82` · dev_005 · [SQL L813](../groundtruth/query/dev_005.sql#L813) — Tiffy Dey hộp 25 vỉ x 4 viên đổi giá từ 1.200đ lên 1.300đ vào ngày 16/10/2025. 30 ngày kể từ ngày đó bán được nhiều hay ít hơn 30 ngày liền trước bao nhiêu %, tính theo viên?
- `q_4633acb03075` · dev_005 · [SQL L1140](../groundtruth/query/dev_005.sql#L1140) — Tháng này tới giờ dthu so với tháng trước tăng hay giảm mấy % z?
- `q_5dce492e5f1a` · dev_001 · [SQL L695](../groundtruth/query/dev_001.sql#L695) — Dthu T3/2026 tăng hay giảm mấy % so cùng kỳ năm trước?
- `q_8c680cbcf6b0` · dev_005 · [SQL L2239](../groundtruth/query/dev_005.sql#L2239) — Trong 3 tháng 4/2025, 5/2025, 6/2025 tháng nào bán được nhiều tiền nhất ha?
- `q_caf3b2f243d4` · dev_008 · [SQL L2002](../groundtruth/query/dev_008.sql#L2002) — Trong 3 tháng từ th4/2026 đến th6/2026, tháng nào bán được nhiều tiền nhất nhỉ?
- `q_dfe6c970b819` · dev_009 · [SQL L333](../groundtruth/query/dev_009.sql#L333) — T1/2025 ngày bán nhiều tiền nhất là ngày mô?

### Sản phẩm, quy đổi đơn vị, phạm vi top-k (9)


- `q_009187cd2960` · dev_004 · [SQL L7](../groundtruth/query/dev_004.sql#L7) — Tháng 5/2026 bán ra bao nhiêu cây Ống PVC Bình Minh D50 cây 4m?
- `q_02feb595d6b7` · dev_004 · [SQL L67](../groundtruth/query/dev_004.sql#L67) — Tháng 3/2026 bán ra bao nhiêu cây Ống PVC Bình Minh D32 cây 4m?
- `q_4dff582efe40` · dev_005 · [SQL L1280](../groundtruth/query/dev_005.sql#L1280) — Tuần trước, 5 sản phẩm nào bán chạy nhất?
- `q_62ec9b7dc79b` · dev_004 · [SQL L1017](../groundtruth/query/dev_004.sql#L1017) — Cho tôi 5 mặt hàng bán chạy nhất trong tháng 3/2025.
- `q_6f1b365ba206` · dev_004 · [SQL L1121](../groundtruth/query/dev_004.sql#L1121) — Sản phẩm bán được nhiều nhất tuần rồi là gì?
- `q_7826ef06d11c` · dev_014 · [SQL L1387](../groundtruth/query/dev_014.sql#L1387) — Top 3 dòng máy bán nhiều máy nhất th1/2026, xếp từ cao xuống thấp giúp mình?
- `q_b2bbe9c1e9fc` · dev_002 · [SQL L1088](../groundtruth/query/dev_002.sql#L1088) — Tháng 2/2025 bán ra bao nhiêu ly Cà phê sữa (M)?
- `q_c34ede239480` · dev_004 · [SQL L2305](../groundtruth/query/dev_004.sql#L2305) — Trong tháng 5 năm 2026 cửa hàng bán được mấy cây Ống PVC Bình Minh D90 cây 4m?
- `q_dec759a2f085` · dev_002 · [SQL L1390](../groundtruth/query/dev_002.sql#L1390) — Tháng 4/2026 bán ra bao nhiêu ly Latte (M)?

### Tên hiển thị / alias cần xác minh (9)


- `q_36edc7d2e347` · dev_012 · [SQL L209](../groundtruth/query/dev_012.sql#L209) — Th3/2026 thợ mô làm nhiều lựơt xe nhất?
- `q_403bdc83bc9c` · dev_003 · [SQL L888](../groundtruth/query/dev_003.sql#L888) — Top 5 khách hàng có công nợ lớn nhất đến hết ngày 12/05/2026 và số nợ của từng người?
- `q_575157e63e1c` · dev_007 · [SQL L609](../groundtruth/query/dev_007.sql#L609) — 5 khách mua nhiều tiền nhất th3/2025 là ai z?
- `q_693e2a329c10` · dev_008 · [SQL L1140](../groundtruth/query/dev_008.sql#L1140) — Top 5 khach chi nhieu tien nhat tuan roi la ai vay?
- `q_7d7ea7cccf26` · dev_003 · [SQL L2087](../groundtruth/query/dev_003.sql#L2087) — Top 3 khách hàng có công nợ lớn nhất đến hết ngày 12/06/2026 và số nợ của từng người?
- `q_a225dc12182c` · dev_012 · [SQL L509](../groundtruth/query/dev_012.sql#L509) — Trong tháng 9/2025, ai là thợ chăm chỉ nhất?
- `q_b3059f66db30` · dev_012 · [SQL L566](../groundtruth/query/dev_012.sql#L566) — Thợ nhận nhiều phiếu sửa nhất tháng ni là ai rứa?
- `q_b342fe1e1211` · dev_012 · [SQL L588](../groundtruth/query/dev_012.sql#L588) — Th4/2026 thợ nào làm ra dthu cao nhất?
- `q_fbb0ba502475` · dev_003 · [SQL L3684](../groundtruth/query/dev_003.sql#L3684) — Liệt kê 5 khách nợ nhiều nhất tính đến hết ngày 30/06/2025, kèm số tiền còn nợ.

### Hỏi số đơn, trả đại lượng giống số tiền (8)


- `q_0f7d15097a8c` · dev_007 · [SQL L58](../groundtruth/query/dev_007.sql#L58) — Quý 3/2025 quán bán được bnhiu đh?
- `q_2927db159ea7` · dev_004 · [SQL L362](../groundtruth/query/dev_004.sql#L362) — 30 ngày gần nhất được bnhiu đh nhỉ?
- `q_37a4aca072a6` · dev_009 · [SQL L92](../groundtruth/query/dev_009.sql#L92) — Quý 4 năm 2025 tiệm chốt được bao nhiêu o đờ hả?
- `q_66ee0467ce9e` · dev_009 · [SQL L180](../groundtruth/query/dev_009.sql#L180) — Hqua có bnhiu đh z?
- `q_856d8521b9ea` · dev_008 · [SQL L1367](../groundtruth/query/dev_008.sql#L1367) — Dau nam den hnay tong so dh bnhiu?
- `q_95a45f58351b` · dev_006 · [SQL L2127](../groundtruth/query/dev_006.sql#L2127) — Hnay tổng bnhiu đh z?
- `q_b3c75e9f2c97` · dev_005 · [SQL L2858](../groundtruth/query/dev_005.sql#L2858) — Tuần trước tổng bnhiu đh z?
- `q_c76ae61c6092` · dev_008 · [SQL L1939](../groundtruth/query/dev_008.sql#L1939) — Tong so dh trong 30 ngay gan nhat la bnhiu?

### Bán chịu: join hạn trả và đơn (6)


- `q_10831a6f3a2b` · dev_004 · [SQL L134](../groundtruth/query/dev_004.sql#L134) — Tới hnay, mấy đơn bán chịu ghi ngày phải trả còn sau hôm nay vậy?
- `q_1adddf599009` · dev_004 · [SQL L245](../groundtruth/query/dev_004.sql#L245) — Tới hôm nay, có mấy đơn bán chịu ghi ngày phải trả muộn hơn hôm nay (hạn đúng hôm nay không tính)?
- `q_7305db18bf51` · dev_004 · [SQL L1252](../groundtruth/query/dev_004.sql#L1252) — Tính đến hôm nay, trong mọi đơn bán chịu, có mấy đơn ghi ngày phải trả trong tháng 4/2026?
- `q_9eddae22a244` · dev_004 · [SQL L1659](../groundtruth/query/dev_004.sql#L1659) — Tính đến hôm nay, trong mọi đơn bán chịu, có bao nhiêu đơn có ngày phải trả ghi trên sổ muộn hơn hôm nay?
- `q_a18fefbb07ad` · dev_004 · [SQL L1765](../groundtruth/query/dev_004.sql#L1765) — Tính tới hôm nay, có bao nhiêu đơn bán chịu có ngày phải trả ghi trên sổ rơi vào tháng 11/2025?
- `q_af96aaf1f4e2` · dev_004 · [SQL L1925](../groundtruth/query/dev_004.sql#L1925) — Tính tới hnay, có mấy đơn bán chịu ghi ngày phải trả trong th2/2026?

### Bỉm: size, hãng, số lượng hợp lệ (6)


- `q_49a2ce6052b9` · dev_013 · [SQL L477](../groundtruth/query/dev_013.sql#L477) — Trong tháng 5/2026, bỉm size XL của mọi hãng bán được tổng cộng mấy bịch?
- `q_78f694893432` · dev_013 · [SQL L788](../groundtruth/query/dev_013.sql#L788) — Thang nay bim size L, tinh tat ca cac hang, ban duoc bao nhieu bich?
- `q_7d236c308111` · dev_013 · [SQL L811](../groundtruth/query/dev_013.sql#L811) — Bỉm Bobby tháng này chiếm bao nhiêu phần trăm tổng số bịch bỉm bán ra, gộp mọi size?
- `q_95f39e8f5fd0` · dev_013 · [SQL L863](../groundtruth/query/dev_013.sql#L863) — 01/2026 tính tất cả các hãng, bỉm size NB được mấy % tổng số bịch bỉm bán ra nhỉ?
- `q_ab0d1507c71c` · dev_013 · [SQL L918](../groundtruth/query/dev_013.sql#L918) — Th này bỉm Moony chiếm mấy % số bịch bỉm bán ra, tính hết các size?
- `q_ed68b2a7cb63` · dev_013 · [SQL L1335](../groundtruth/query/dev_013.sql#L1335) — Trong tổng số bịch bỉm bán tháng này, bỉm size M chiếm bao nhiêu %?

### Đếm đơn / lọc trạng thái hoặc ngày (6)


- `q_0329c9711c55` · dev_009 · [SQL L7](../groundtruth/query/dev_009.sql#L7) — Bữa nay tiệm có bao nhiêu đơn rồi nè?
- `q_3d519482d665` · dev_007 · [SQL L370](../groundtruth/query/dev_007.sql#L370) — Bữa nay quán bán được mấy đơn rồi?
- `q_416be8994e14` · dev_008 · [SQL L542](../groundtruth/query/dev_008.sql#L542) — T3/2025 co bao nhieu ngay doanh thu dat tu 34.000.000 dong tro len?
- `q_5c681795e6a0` · dev_004 · [SQL L777](../groundtruth/query/dev_004.sql#L777) — Trong các đơn đặt tháng 11/2025, tính tới hôm nay có bao nhiêu đơn đã được giao từ 2 đợt trở lên?
- `q_d69464555c58` · dev_010 · [SQL L1636](../groundtruth/query/dev_010.sql#L1636) — Hom qua tiem len duoc may don vay?
- `q_e76cb855b50c` · dev_002 · [SQL L1479](../groundtruth/query/dev_002.sql#L1479) — 2/25 bi huy bao nhieu don?

### Giá trị tổng hợp / tỷ lệ khác (3)


- `q_26212108a6e6` · dev_008 · [SQL L389](../groundtruth/query/dev_008.sql#L389) — Tháng này dá trị trung bình 1 đơn của khách nhóm thân thiết là bnhiu?
- `q_6022f2c64913` · dev_003 · [SQL L1427](../groundtruth/query/dev_003.sql#L1427) — Tháng 7/26 trừ hết chi phí quán còn lãi ròng bnhiu?
- `q_e97f2c304dc0` · dev_006 · [SQL L3149](../groundtruth/query/dev_006.sql#L3149) — 3-2026 nhom ho cam cum chiem may phan tram tong doanh thu?

### Báo thiếu dữ liệu khi gold có đáp án (2)


- `q_4b2f4e1688fa` · dev_006 · [SQL L899](../groundtruth/query/dev_006.sql#L899) — T4/2026 có mấy đơn bị huỷ ha?
- `q_edce3c50d4f7` · dev_011 · [SQL L1082](../groundtruth/query/dev_011.sql#L1082) — Khách phải trả hết bao nhiêu tiền trong 12-2025 vậy?

### Phí ship ở cấp đơn (2)


- `q_5355ac6722f8` · dev_013 · [SQL L526](../groundtruth/query/dev_013.sql#L526) — Tháng 6/2026 tổng tiền phí ship là bao nhiêu?
- `q_dae1955698d3` · dev_013 · [SQL L1159](../groundtruth/query/dev_013.sql#L1159) — Th này phí ship tổng cộng bnhiu?

### Thu máy cũ liên kết với đơn (2)


- `q_650a53225054` · dev_011 · [SQL L384](../groundtruth/query/dev_011.sql#L384) — Tổng tiền thu mua máy cũ của khách 6-2025 là bao nhiêu?
- `q_701bf339bd9e` · dev_011 · [SQL L445](../groundtruth/query/dev_011.sql#L445) — Tháng 11 năm 2025 tiền thu máy cũ đã trừ vào các đơn cộng lại được bnhiu?

### Trả lời khi gold thiếu dữ liệu (2)


- `q_611bf24dd2f9` · dev_006 · [SQL L1362](../groundtruth/query/dev_006.sql#L1362) — Xem giúp mình tháng 11/2025, nhà cung cấp uy tín của cửa hàng là ai?
- `q_6830bf77b8c5` · dev_013 · [SQL L686](../groundtruth/query/dev_013.sql#L686) — Trong tháng 11/2025, ai là nhà cung cấp đáng tin cậy của cửa hàng?

### Đúng tập phần tử, sai thứ tự list (2)


- `q_54bbf080f0cd` · dev_002 · [SQL L641](../groundtruth/query/dev_002.sql#L641) — Liệt kê 3 mặt hàng bán chạy nhất tháng 6/2025.
- `q_605c59254c52` · dev_010 · [SQL L748](../groundtruth/query/dev_010.sql#L748) — cho mik hoi xiu, thang nay don tra tien mat voi don tra vi dien tu, tung ben dthu bnhiu


</details>

## Phụ lục B — toàn bộ ID abstain theo nhóm

<details>
<summary>Mở danh sách ID và câu hỏi để tra cứu</summary>



### Các phép tổng hợp / lọc còn lại (52)


- `q_06de4545fe25` · dev_008 · gold `number` · [SQL L34](../groundtruth/query/dev_008.sql#L34) — T1/2026 có bao nhiêu mặt hàng có mặt trong ít nhất 187 đơn vậy?
- `q_1040545087b6` · dev_011 · gold `number` · [SQL L40](../groundtruth/query/dev_011.sql#L40) — Thang nay tien thu may cu tru vao don cong lai la bao nhieu?
- `q_12712b3cc328` · dev_011 · gold `number` · [SQL L73](../groundtruth/query/dev_011.sql#L73) — Xiaomi Redmi Note 14 th này bán được bnhiu chiếc?
- `q_18d3b12b578f` · dev_005 · gold `percent` · [SQL L489](../groundtruth/query/dev_005.sql#L489) — Tiffy Dey hộp 25 vỉ x 4 viên lên giá 1.200đ từ ngày 02/06/2025; so 14 ngày kể từ ngày tăng giá với 14 ngày ngay trước, lượng bán tính theo viên tăng hay giảm bao nhiêu phần trăm?
- `q_1c7bef344864` · dev_013 · gold `number` · [SQL L188](../groundtruth/query/dev_013.sql#L188) — th6/2026 shop mik giam voucher cko khach het bnhiu tieenf?
- `q_334da0ba920d` · dev_004 · gold `number` · [SQL L463](../groundtruth/query/dev_004.sql#L463) — 7 ngày gần nhất có mấy mặt hàng ế, không bán được cái nào?
- `q_4497ce0830d8` · dev_013 · gold `number` · [SQL L414](../groundtruth/query/dev_013.sql#L414) — 5/26 tiem thu phi ship duoc bao nhieu tien?
- `q_5160c511711f` · dev_008 · gold `number` · [SQL L716](../groundtruth/query/dev_008.sql#L716) — Tiền bán Đậu phụ rán giòn tháng 10/2025 là bao nhiêu?
- `q_55cfcde4c03f` · dev_007 · gold `number` · [SQL L580](../groundtruth/query/dev_007.sql#L580) — tuần trc ca chiều dduowcj mí đơn tổg cộg zị ha
- `q_5971d8343cc7` · dev_008 · gold `number` · [SQL L878](../groundtruth/query/dev_008.sql#L878) — Tháng 9/2025 Cháo ngao bán được mấy nồi?
- `q_5bfa542cd172` · dev_011 · gold `number` · [SQL L318](../groundtruth/query/dev_011.sql#L318) — 6-2025 tổng tiền khách phải trả là bnhiu nhỉ?
- `q_5cd8a3c09d08` · dev_013 · gold `number` · [SQL L623](../groundtruth/query/dev_013.sql#L623) — Tháng 12/2025 vâu chơ giảm cho khách tổng bao nhiêu?
- `q_5f750197dcc0` · dev_008 · gold `percent` · [SQL L1051](../groundtruth/query/dev_008.sql#L1051) — Cho mình hỏi tháng này khách nhóm thân thiết đóng góp bao nhiêu phần trăm trên tổng doanh thu của quán?
- `q_60022421ae73` · dev_006 · gold `number` · [SQL L1319](../groundtruth/query/dev_006.sql#L1319) — Vitamin C 500mg Quapharco hop 10 vi x 10 vien thang 9 nam 2025: lay so vien nhap vo tru so vien ban ra thi duoc bao nhieu?
- `q_617cccfd98d1` · dev_004 · gold `number` · [SQL L909](../groundtruth/query/dev_004.sql#L909) — Hồi T3/2025 bị huỷ mấy đơn vậy?
- `q_77c3255f0d26` · dev_013 · gold `number` · [SQL L751](../groundtruth/query/dev_013.sql#L751) — Thang nay voucher giam cho khach het bao nhieu tien vay?
- `q_7b45716b3dda` · dev_006 · gold `number` · [SQL L1861](../groundtruth/query/dev_006.sql#L1861) — Tháng 6/2025 tiệm cất hàng hết tổng cộng bao nhiêu tiền?
- `q_859861209455` · dev_007 · gold `number` · [SQL L962](../groundtruth/query/dev_007.sql#L962) — Tháng 8/2026 quán cất hàng hết bao nhiêu tiền?
- `q_86dd535ae674` · dev_008 · gold `percent` · [SQL L1397](../groundtruth/query/dev_008.sql#L1397) — T10/2025 số đơn ca chiều chênh so với ca sáng mấy phần trăm vậy?
- `q_8db0ee0aa5d1` · dev_011 · gold `number` · [SQL L595](../groundtruth/query/dev_011.sql#L595) — Tháng ni khách phãi trả tổng bao nhiêu?
- `q_929a9dcb0a38` · dev_003 · gold `number` · [SQL L2377](../groundtruth/query/dev_003.sql#L2377) — Trong tháng 9 năm 2025, các mặt hàng nhóm trà sữa bán ra tổng cộng bao nhiêu ly?
- `q_92c6660df209` · dev_001 · gold `number` · [SQL L978](../groundtruth/query/dev_001.sql#L978) — T2/2025 tiem co bao nhieu don bi huy?
- `q_94a2e7ebecc0` · dev_013 · gold `percent` · [SQL L837](../groundtruth/query/dev_013.sql#L837) — Thang nay bim size XL chiem bao nhieu % so bich bim ban ra?
- `q_95427850405e` · dev_001 · gold `number` · [SQL L1006](../groundtruth/query/dev_001.sql#L1006) — 30 ngày gần nhất tiệm bán tổng cộng mấy gói z?
- `q_9ee4a6de0ca1` · dev_011 · gold `number` · [SQL L656](../groundtruth/query/dev_011.sql#L656) — Tháng 1/2026 tiệm bán Kệ điện thoại để bàn được bao nhiêu tiền?
- `q_a9f96bee3fa4` · dev_007 · gold `number` · [SQL L1233](../groundtruth/query/dev_007.sql#L1233) — Tháng 6/26 khách nhóm thân thiết mua tổng cộng bnhiu tiền hàng?
- `q_ab952d97e345` · dev_004 · gold `number` · [SQL L1839](../groundtruth/query/dev_004.sql#L1839) — Trong 7 ngày gần nhất có bao nhiêu mặt hàng không bán được cái nào?
- `q_b362a46fa102` · dev_013 · gold `number` · [SQL L970](../groundtruth/query/dev_013.sql#L970) — Thang 5/2026 bim size M ban duoc may bich nhi, gop tat ca cac hang?
- `q_b38db1ef2bcc` · dev_008 · gold `string` · [SQL L1706](../groundtruth/query/dev_008.sql#L1706) — Trong quý 3/2025, ai là khách hay đổi ý nhất của cửa hàng?
- `q_b40a1380b99c` · dev_003 · gold `percent` · [SQL L2723](../groundtruth/query/dev_003.sql#L2723) — Khách mua từ 12 đơn trở lên T4/2026, chiếm bnhiu % số khách có mua tháng đó?
- `q_b4171cc74531` · dev_003 · gold `number` · [SQL L2755](../groundtruth/query/dev_003.sql#L2755) — nhờ xíu nha, trog th3/2026 shop mik banh croissant nhập zìa tru so ban ra thi dc bnhiu cai luôn đi e
- `q_be3f968523bf` · dev_007 · gold `percent` · [SQL L1342](../groundtruth/query/dev_007.sql#L1342) — T6/2026 số đơn ca chiều chênh ca sáng bnhiu %?
- `q_c28a03d7a959` · dev_003 · gold `number` · [SQL L3012](../groundtruth/query/dev_003.sql#L3012) — Tính luôn hôm nay thì 7 ngày gần nhất quán bán ra được bao nhiêu ly z?
- `q_c788ebe0ce0b` · dev_006 · gold `number` · [SQL L2734](../groundtruth/query/dev_006.sql#L2734) — Th9/2025 Hagifen 400mg DHG hộp 10 vỉ x 10 viên, số viên nhập trừ số viên bán ra chênh bnhiu?
- `q_c8c553b90c18` · dev_005 · gold `number` · [SQL L3167](../groundtruth/query/dev_005.sql#L3167) — T3/2026 có mấy đơn tiền hàng từ 42.000 đồng trở lên z?
- `q_cdd8eec83c7a` · dev_008 · gold `percent` · [SQL L2095](../groundtruth/query/dev_008.sql#L2095) — Tuan truoc dthu ca chieu hon ca sang bnhiu % nhi?
- `q_ce16270f4c20` · dev_003 · gold `number` · [SQL L3192](../groundtruth/query/dev_003.sql#L3192) — 30 ngay gan nhat quan ban duoc tat ca bao nheiu ly?
- `q_ce8675d1ef06` · dev_003 · gold `number` · [SQL L3217](../groundtruth/query/dev_003.sql#L3217) — Chênh lệch nhập trừ bán Bánh tiramisu T10/2025 là bao nhiêu cái?
- `q_d27e2e7a44a6` · dev_010 · gold `number` · [SQL L1529](../groundtruth/query/dev_010.sql#L1529) — Tháng 1/2026 bán Hoa quả nghiền HiPPiS Organic 100g được bao nhiêu tiền?
- `q_d622b78573c8` · dev_011 · gold `number` · [SQL L886](../groundtruth/query/dev_011.sql#L886) — Tháng này bán được bao nhiêu chiếc iPhone 16 Pro Max?
- `q_d770b2c75598` · dev_006 · gold `number` · [SQL L3044](../groundtruth/query/dev_006.sql#L3044) — Biosubtyl-II hộp 25 gói T11/2025: tổng gói nhập trừ tổng gói bán?
- `q_dbb084b9361d` · dev_002 · gold `number` · [SQL L1348](../groundtruth/query/dev_002.sql#L1348) — 5/25 quan thu ve bao nhieu doanh thu?
- `q_dcd34fbf05f0` · dev_013 · gold `percent` · [SQL L1233](../groundtruth/query/dev_013.sql#L1233) — T2/2026, tính theo số bịch, bỉm Huggies chiếm bao nhiêu % lượng bỉm tiệm bán?
- `q_dd2362109dd4` · dev_003 · gold `percent` · [SQL L3302](../groundtruth/query/dev_003.sql#L3302) — Từ khi Bạc xỉu (M) lên 35.000 đồng/ly, 14 ngày đầu bán nhiều hay ít ly hơn 14 ngày liền trước mấy % z?
- `q_e966e0e6802e` · dev_001 · gold `date` · [SQL L1988](../groundtruth/query/dev_001.sql#L1988) — T3/2026 tới T5/2026, tháng nào dthu caonhất trong 3 tháng đó?
- `q_effb17cba303` · dev_003 · gold `number` · [SQL L3509](../groundtruth/query/dev_003.sql#L3509) — Dem giup minh so don T9/2025 co tien hang tu 55.000d tro len nhe
- `q_f56bee880344` · dev_008 · gold `number` · [SQL L2457](../groundtruth/query/dev_008.sql#L2457) — Ca th8/2025 quan ban duoc tong cong bao nhieu tien vay?
- `q_f56deeb4120b` · dev_004 · gold `date` · [SQL L2960](../groundtruth/query/dev_004.sql#L2960) — Tính 3 tháng 12/2025, 1/2026, 2/2026, tháng nào doanh thu cao nhất vậy?
- `q_f5fae09ccd1e` · dev_001 · gold `number` · [SQL L2108](../groundtruth/query/dev_001.sql#L2108) — Tháng 8/2025 có mấy bữa tiệm bán được từ 10 củ trở lên?
- `q_fb4bf09137a7` · dev_008 · gold `boolean` · [SQL L2591](../groundtruth/query/dev_008.sql#L2591) — dthu th9/2025 wa th10/2025 rui th11/2025 co tang lien tuc khoong??
- `q_fbaf2023cfb6` · dev_006 · gold `number` · [SQL L3447](../groundtruth/query/dev_006.sql#L3447) — Thang 6 nam 2025 nhap ve bnhiu vien Tiffy Dey hop 25 vi x 4 vien?
- `q_ff354156a3c4` · dev_006 · gold `percent` · [SQL L3549](../groundtruth/query/dev_006.sql#L3549) — Dthu nhóm khách sỉ chiếm mấy % tổng dthu tháng 6/26?

### Sửa xe: lượt, biển số, thợ, hoa hồng (19)


- `q_027f5441831d` · dev_012 · gold `number` · [SQL L7](../groundtruth/query/dev_012.sql#L7) — Tháng 8/2025 thợ Đoàn Bảo Phúc lãnh bao nhiêu tiền huê hồng?
- `q_05cde771f4c3` · dev_012 · gold `number` · [SQL L26](../groundtruth/query/dev_012.sql#L26) — Th2/2026 không tính xe quay lại bảo hành, bình quân 1 phiếu sửa hết bnhiu tiền?
- `q_06b7f437fcc4` · dev_012 · gold `number` · [SQL L39](../groundtruth/query/dev_012.sql#L39) — Tho Dam Lan An thang nay lam duoc tong bao nhieu tien roi?
- `q_07e2508ad671` · dev_012 · gold `number` · [SQL L52](../groundtruth/query/dev_012.sql#L52) — check jum, shop mik thang nay bn chiec SH Mode khac nhau zo sua hen
- `q_1c0046277ff9` · dev_012 · gold `table` · [SQL L81](../groundtruth/query/dev_012.sql#L81) — Bảng hoa hồng thợ th7/2026, ai nhiều tiền thì xếp lên trên nghe.
- `q_20b7bbf203c7` · dev_012 · gold `table` · [SQL L102](../groundtruth/query/dev_012.sql#L102) — Hoa hồng từng thợ th 3/26, cho bảng xếp tiền giảm dần nghe?
- `q_32733a8ce625` · dev_012 · gold `string` · [SQL L162](../groundtruth/query/dev_012.sql#L162) — 10/2025 dòng xe mô đem lại nhiều tiền sửa nhất?
- `q_34a5b4766a27` · dev_012 · gold `number` · [SQL L191](../groundtruth/query/dev_012.sql#L191) — Phiếu có thu tiền tháng 8 năm 2025 trung bình 1 phiếu bao nhiêu tiền hè?
- `q_3da612131082` · dev_012 · gold `string` · [SQL L231](../groundtruth/query/dev_012.sql#L231) — Th2/2026 thợ mô hoa hồng cao nhất?
- `q_569dcd86abb4` · dev_012 · gold `number` · [SQL L353](../groundtruth/query/dev_012.sql#L353) — Th3/2026 trung bình mỗi thứ Tư tiệm xửa mấy nượt xe?
- `q_7de8d58e315c` · dev_012 · gold `number` · [SQL L423](../groundtruth/query/dev_012.sql#L423) — Tháng 9/2025 tiệm thay dầu láp cho bao nhiêu lượt xe?
- `q_7f91e434b0fc` · dev_012 · gold `number` · [SQL L436](../groundtruth/query/dev_012.sql#L436) — Tháng 10 năm 2025 có mấy chiếc xe vô sửa từ 2 lần trở lênn?
- `q_82711851c76a` · dev_012 · gold `number` · [SQL L452](../groundtruth/query/dev_012.sql#L452) — Tháng 5 năm 2026 thợ Đoàn Bảo Phúc sửa được nhiêu lượt xe hè?
- `q_8ce765944937` · dev_012 · gold `number` · [SQL L465](../groundtruth/query/dev_012.sql#L465) — ê, kac ngay thứ 3 thang nay trung binh 1 ngay kó bnhiu luot xe zô shop mik z nè 📊
- `q_9f2824253517` · dev_012 · gold `number` · [SQL L496](../groundtruth/query/dev_012.sql#L496) — xem júp mik nha, tháng này thợ Đàm Lan An làm đc mí phiếu sửa xe hen
- `q_c3158f13ca1c` · dev_012 · gold `number` · [SQL L623](../groundtruth/query/dev_012.sql#L623) — Th9/2025 đến hết th11/2025 tiệm có bnhiu xe khách quen, tức xe vô sửa từ 2 lần trở lên z?
- `q_c69505022fd3` · dev_012 · gold `table` · [SQL L652](../groundtruth/query/dev_012.sql#L652) — e ơi cko a xin cái bảng tien hoa hồng kua mọi thợ th11/2025 nha, xep tu cao xuong thap
- `q_eb606434a18e` · dev_012 · gold `number` · [SQL L715](../groundtruth/query/dev_012.sql#L715) — 08/2026 tiệm nhận mấy phiếu bảo hành rứa?
- `q_ec8d9cfa0f6b` · dev_012 · gold `number` · [SQL L728](../groundtruth/query/dev_012.sql#L728) — Tính bình quân 1 phiếu thu tiền th1/2026 được nhiêu rứa?

### Gold unanswerable: bỏ lỡ nhận diện thiếu dữ liệu (17)


- `q_008fdebb6ec9` · dev_002 · gold `unanswerable` · [SQL L7](../groundtruth/query/dev_002.sql#L7) — Tháng 11 năm 2025, nhóm trà có mặt hàng nào bán được nhiều ly nhất?
- `q_15711c61bb0d` · dev_008 · gold `unanswerable` · [SQL L198](../groundtruth/query/dev_008.sql#L198) — Quán mình bạn nhân viên nào phục vụ khách thân thiện nhất nhỉ?
- `q_1bd68f25b288` · dev_005 · gold `unanswerable` · [SQL L534](../groundtruth/query/dev_005.sql#L534) — Tiệm mình thường đông khách nhất dào mấy giờ z?
- `q_1e3b66ee62f2` · dev_001 · gold `unanswerable` · [SQL L274](../groundtruth/query/dev_001.sql#L274) — Thang ni doanh thu ban tai quay voi ban qua dien thoai lan luot la bao nhieu dong vay?
- `q_20221903b95b` · dev_004 · gold `unanswerable` · [SQL L286](../groundtruth/query/dev_004.sql#L286) — Th3/2025 có mấy đơn bị huỷ vì giao trễ z?
- `q_29efb04a938b` · dev_006 · gold `unanswerable` · [SQL L438](../groundtruth/query/dev_006.sql#L438) — Khach nu 5-2025 dong gop may phan tram tong doanh thu?
- `q_35b891c4eebe` · dev_012 · gold `unanswerable` · [SQL L204](../groundtruth/query/dev_012.sql#L204) — Trong tháng 3/2026, ai là thợ nhiệt tình nhất?
- `q_459109bda652` · dev_002 · gold `unanswerable` · [SQL L496](../groundtruth/query/dev_002.sql#L496) — Tháng 10/2025 nhóm cà phê chiếm bao nhiêu % doanh thu?
- `q_6e929cf36203` · dev_003 · gold `unanswerable` · [SQL L1721](../groundtruth/query/dev_003.sql#L1721) — Khách trung thực nhất tháng 10/2025 là ai?
- `q_76bdadbeb802` · dev_010 · gold `unanswerable` · [SQL L866](../groundtruth/query/dev_010.sql#L866) — Khách thân thiện nhất tháng 12/2025 là ai?
- `q_95aa9007198f` · dev_008 · gold `unanswerable` · [SQL L1534](../groundtruth/query/dev_008.sql#L1534) — Tháng 10/2025, trong các khách hàng, ai khó tính nhất?
- `q_a897b21c864d` · dev_003 · gold `unanswerable` · [SQL L2648](../groundtruth/query/dev_003.sql#L2648) — T9/2025 có mấy đơn khách trả lại vì gọi nhầm món?
- `q_ae10c252dc7a` · dev_002 · gold `unanswerable` · [SQL L1083](../groundtruth/query/dev_002.sql#L1083) — Tháng 9/2025 nhóm trà sữa bán được bao nhiêu ly?
- `q_e2e4e0639619` · dev_007 · gold `unanswerable` · [SQL L1449](../groundtruth/query/dev_007.sql#L1449) — Trong tháng 11/2025, sản phẩm nào ngon nhất?
- `q_ed4d0362d039` · dev_004 · gold `unanswerable` · [SQL L2847](../groundtruth/query/dev_004.sql#L2847) — Mặt hàng có doanh thu cao nhất của nhóm sơn trong tháng 11/2025 là mặt hàng nào?
- `q_ef77106ccec0` · dev_004 · gold `unanswerable` · [SQL L2890](../groundtruth/query/dev_004.sql#L2890) — Tỉ trọng của nhóm điện trong doanh thu tháng 11/2025 là bao nhiêu %?
- `q_fcc5aeef7f8d` · dev_004 · gold `unanswerable` · [SQL L3100](../groundtruth/query/dev_004.sql#L3100) — Tháng 9/2025 có bao nhiêu đơn mua hàng nhóm điện?

### Điện thoại: payable, thu cũ, dòng máy, bảo hành (17)


- `q_25af2ef67065` · dev_014 · gold `percent` · [SQL L296](../groundtruth/query/dev_014.sql#L296) — Quý 3/2026 lượt bảo hành so với số máy bán đc chiếm bnhiu %?
- `q_3a9665052018` · dev_014 · gold `percent` · [SQL L580](../groundtruth/query/dev_014.sql#L580) — Đơn có thu lại máy cũ 4-2026 chiếm mấy % tổng đơn?
- `q_3ac94b30991c` · dev_014 · gold `percent` · [SQL L623](../groundtruth/query/dev_014.sql#L623) — Th4/2026 máy mới chiếm mấy % tiền bán máy?
- `q_4162fa76a222` · dev_014 · gold `number` · [SQL L701](../groundtruth/query/dev_014.sql#L701) — iPhone 13 th này bán đc mấy chiếc rồi?
- `q_473593cb045c` · dev_014 · gold `list` · [SQL L791](../groundtruth/query/dev_014.sql#L791) — Quy 1/2026, 3 dong may nao ban duoc nhieu may nhat, xep tu nhieu den it?
- `q_4c24acd737a8` · dev_014 · gold `number` · [SQL L867](../groundtruth/query/dev_014.sql#L867) — Đơn bán 02/2026, trừ tiền bớt với tiền máy cũ thu lại rồi, khách phải trả tổng cộng bao nhiêu vậy?
- `q_603c21ebef86` · dev_014 · gold `percent` · [SQL L1168](../groundtruth/query/dev_014.sql#L1168) — Th này bnhiu % đh có thu máy cũ của khách z?
- `q_763243ad81fd` · dev_014 · gold `number` · [SQL L1347](../groundtruth/query/dev_014.sql#L1347) — thang 12/25 cac don ban ra tru tien bot va tien may cu thu lai thi khach phai tra tong cong bao nhieu
- `q_78b9ca050ca1` · dev_014 · gold `number` · [SQL L1425](../groundtruth/query/dev_014.sql#L1425) — Th này khách phải trả tiệm tổng cộng bnhiu, xau khi trừ tiền bớt và tiền thu máy cũ?
- `q_7c8c12f20aa2` · dev_014 · gold `number` · [SQL L1508](../groundtruth/query/dev_014.sql#L1508) — Máy bán ra tháng 8/2025, tới hnay có bao nhiêu máy đã mang lại bảo hành rồi?
- `q_86a32a09633a` · dev_014 · gold `number` · [SQL L1589](../groundtruth/query/dev_014.sql#L1589) — 8-2025 cộng tiền thu máy cũ của khách được bnhiu?
- `q_8e50e264d157` · dev_014 · gold `number` · [SQL L1647](../groundtruth/query/dev_014.sql#L1647) — Th này ko tính phụ kiện, trung bình 1 máy đt bán đc bnhiu tiền?
- `q_94f634ace6b1` · dev_014 · gold `number` · [SQL L1698](../groundtruth/query/dev_014.sql#L1698) — 08/2025 tinh tien khach phai tra sau khi tru bot va tien may cu thu lai, binh quan mot don la may dong?
- `q_b2eb16844a32` · dev_014 · gold `number` · [SQL L1849](../groundtruth/query/dev_014.sql#L1849) — Tính đến hôm nay, bao nhiêu máy bán tháng 7/2026 đã được mang tới bảo hành ít nhất một lần?
- `q_e0ac213834f6` · dev_014 · gold `number` · [SQL L2134](../groundtruth/query/dev_014.sql#L2134) — Cho tôi hỏi 6-2026 trung bình mỗi đơn khách phải trả bao nhiêu?
- `q_e4fc0d18d409` · dev_014 · gold `number` · [SQL L2249](../groundtruth/query/dev_014.sql#L2249) — 1-2026 bán được bao nhiêu chiếc Xiaomi Redmi Note 14?
- `q_f30748b72898` · dev_014 · gold `number` · [SQL L2339](../groundtruth/query/dev_014.sql#L2339) — 8-2026 mỗi đơn khách phải trả trung bình bnhiu, đã trừ bớt và máy cũ thu lại?

### Điện thoại: trả góp / nợ / lịch kỳ (16)


- `q_0594583b3d46` · dev_014 · gold `number` · [SQL L7](../groundtruth/query/dev_014.sql#L7) — Đến hết hôm nay, các hợp đồng trả góp còn lại bao nhiêu tiền chưa góp, tính cả kỳ chưa tới hạn?
- `q_101a2b744e56` · dev_014 · gold `number` · [SQL L179](../groundtruth/query/dev_014.sql#L179) — Hết hnay, khách Tạ Dũng Long góp tới hạn mấy kỳ rồi, tính luôn kỳ hạn hôm nay nha?
- `q_16852a1ac5f7` · dev_014 · gold `number` · [SQL L197](../groundtruth/query/dev_014.sql#L197) — Den ngay 13/03/2026 co may khach tra gop con no ky gop qua han?
- `q_338d0179f66d` · dev_014 · gold `number` · [SQL L479](../groundtruth/query/dev_014.sql#L479) — nè, hết ngày 8/2/2026 shop mik kó mí ngừi trả góp kòn kỳ quá hạn chưa đóng
- `q_435a38fb843b` · dev_014 · gold `number` · [SQL L736](../groundtruth/query/dev_014.sql#L736) — Đến hết hôm nay, khách Ông Hiếu Anh còn thiếu bao nhiêu tiền góp, tính cả kỳ chưa tới hạn?
- `q_51b4d4e4e063` · dev_014 · gold `number` · [SQL L985](../groundtruth/query/dev_014.sql#L985) — Hết ngày hôm nay, tổng số tiền góp khách chưa trả, kể cả các kỳ chưa tới hạn, là bao nhiêu?
- `q_527c4e439966` · dev_014 · gold `number` · [SQL L1039](../groundtruth/query/dev_014.sql#L1039) — Tại ngày 02/09/2026 có bnhiu khách quá hạn góp z?
- `q_5c0acaa8786b` · dev_014 · gold `number` · [SQL L1113](../groundtruth/query/dev_014.sql#L1113) — Đến hết hôm nay, khách Ngô Nam Ngân còn thiếu bao nhiêu tiền góp, tính cả kỳ chưa tới hạn?
- `q_6d42e3d7b79b` · dev_014 · gold `number` · [SQL L1249](../groundtruth/query/dev_014.sql#L1249) — Den het ngay 01/06/2026, khach con chua dong bao nhieu tien thuoc cac ky gop da qua han?
- `q_8e44f654589f` · dev_014 · gold `number` · [SQL L1629](../groundtruth/query/dev_014.sql#L1629) — Tới bữa ni khách Triệu Thu Trang tới hạn mấy kỳ góp rồi, tính cả kỳ hạn đúng bữa ni?
- `q_a8d7ce013c6d` · dev_014 · gold `number` · [SQL L1789](../groundtruth/query/dev_014.sql#L1789) — Hết ngày 26/11/2025 tiền chậm góp của khách trả góp tổng cộng bnhiu?
- `q_b33016c0dd71` · dev_014 · gold `number` · [SQL L1890](../groundtruth/query/dev_014.sql#L1890) — Tính tới hôm nay, tiền góp quá hạn khách chưa trả là bao nhiêu?
- `q_e2ad9e83d06a` · dev_014 · gold `number` · [SQL L2174](../groundtruth/query/dev_014.sql#L2174) — chị ơi, tih toi het ngay 27/9/2026 tong tien khach kòn nợ shop mik bnhiu đó ha chị
- `q_e734e6e62c7c` · dev_014 · gold `number` · [SQL L2284](../groundtruth/query/dev_014.sql#L2284) — Tới hôm nay, khoản trả góp của khách Lương Khoa Hoàng còn lại bao nhiêu tiền chưa góp, kể cả kỳ chưa tới hạn?
- `q_f37ffc2cfd0c` · dev_014 · gold `list` · [SQL L2379](../groundtruth/query/dev_014.sql#L2379) — Đến ngày 23/09/2026 tiền khách còn nợ chia theo tuổi nợ 0–7, 8–15 và trên 15 ngày, mỗi nhóm bnhiu?
- `q_ff9f21f3aa6c` · dev_014 · gold `number` · [SQL L2495](../groundtruth/query/dev_014.sql#L2495) — Chéc giùm tại ngày 02/06/2026 tiệm còn mấy khách có công nợ?

### Giá vốn / lợi nhuận / chi phí (13)


- `q_06dfe652d857` · dev_003 · gold `number` · [SQL L34](../groundtruth/query/dev_003.sql#L34) — Lãi ròng của quán trong 10/2025 là bao nhiêu?
- `q_07ceefc30333` · dev_003 · gold `string` · [SQL L66](../groundtruth/query/dev_003.sql#L66) — T4/2026 tính cả tháng thì sp nào lãi gộp nhiều nhất?
- `q_101e84f9b702` · dev_003 · gold `number` · [SQL L177](../groundtruth/query/dev_003.sql#L177) — trog tháng 6 wán mik lãi gộp đc bnhiu dzạ 🤔
- `q_1c2ff6b4820f` · dev_006 · gold `string` · [SQL L384](../groundtruth/query/dev_006.sql#L384) — 2/2026 hàng mô lãi gộp nhiều nhất rứa?
- `q_481f40acc2f3` · dev_003 · gold `number` · [SQL L1089](../groundtruth/query/dev_003.sql#L1089) — Lai gop th6/2025 duoc bao nhieu z?
- `q_57028085023b` · dev_006 · gold `number` · [SQL L1184](../groundtruth/query/dev_006.sql#L1184) — Lợi nhuận gộp 2/2026 được bnhiu?
- `q_65b2eba9c91c` · dev_003 · gold `number` · [SQL L1611](../groundtruth/query/dev_003.sql#L1611) — Laix gộp 5/2025 bnhiu?
- `q_6cb40ee1f329` · dev_006 · gold `number` · [SQL L1672](../groundtruth/query/dev_006.sql#L1672) — Cho mình xem Costar Omega 3 1000mg lọ 100 viên trong T12/2025 bán được bao nhiêu lọ?
- `q_94acd8f437f4` · dev_006 · gold `string` · [SQL L2093](../groundtruth/query/dev_006.sql#L2093) — T5/2026 sp nao lai gop nhieu nhat?
- `q_b24515210e17` · dev_006 · gold `number` · [SQL L2462](../groundtruth/query/dev_006.sql#L2462) — Th 6/25 lãi gộp được nhiêu vậy?
- `q_c4eef10ab4ae` · dev_003 · gold `string` · [SQL L3037](../groundtruth/query/dev_003.sql#L3037) — 1-2026 món nào đem về lãi gộp cao nhất?
- `q_d76d6563e547` · dev_006 · gold `number` · [SQL L3013](../groundtruth/query/dev_006.sql#L3013) — 11/25 tiem lai gop bao nhieu z?
- `q_f9fee7c180b4` · dev_003 · gold `number` · [SQL L3652](../groundtruth/query/dev_003.sql#L3652) — 1-2026 tru chi phi xong quan loi that duoc bao nhieu?

### Dược: lô, hạn dùng, tồn kho tại ngày (12)


- `q_0ca19cd317cb` · dev_006 · gold `list` · [SQL L290](../groundtruth/query/dev_006.sql#L290) — Kể giúp các sp còn lô tồn hết hạn trong 90 ngày tới.
- `q_210d0cfc81e5` · dev_006 · gold `date` · [SQL L418](../groundtruth/query/dev_006.sql#L418) — Tinh tai ngay 08/08/2026, Berocca Performance vien sui tuyp 10 vien con lo gan het han nhat la het han ngay may?
- `q_393267cfdee1` · dev_006 · gold `number` · [SQL L518](../groundtruth/query/dev_006.sql#L518) — Mấy lô còn tồn có hạn dùng từ 08/08/2026 tới hết 06/12/2026 đang đọng bnhiu tiền vốn ha?
- `q_411cb8ae0f94` · dev_006 · gold `date` · [SQL L648](../groundtruth/query/dev_006.sql#L648) — Lô Oresol 245 DHG hộp 20 gói gần hết hạn nhất, hsd là ngày mấy z?
- `q_481401f5b908` · dev_006 · gold `date` · [SQL L799](../groundtruth/query/dev_006.sql#L799) — Tính tại ngày 08/08/2026, lô Augmentin 625mg hộp 2 vỉ x 7 viên cận date nhứt hết hạn ngày nào?
- `q_4d20e306e0bc` · dev_006 · gold `number` · [SQL L1028](../groundtruth/query/dev_006.sql#L1028) — Cuoi ngay hom nay co may mat hang dang chay hang?
- `q_6c4f54f5fb85` · dev_006 · gold `list` · [SQL L1650](../groundtruth/query/dev_006.sql#L1650) — Nhung sp nao con hang trong kho co hsd tu 08/08/2026 toi het 05/01/2027 vay?
- `q_b01bee67cde2` · dev_006 · gold `number` · [SQL L2408](../groundtruth/query/dev_006.sql#L2408) — Hết ngày hôm nay tiệm đang đứt hàng mấy mặt hàng?
- `q_c1a3be0d7376` · dev_006 · gold `number` · [SQL L2705](../groundtruth/query/dev_006.sql#L2705) — Cuoi ngay 01/06/2025 tiem co may mat hang het hang?
- `q_c3439f11c9b0` · dev_006 · gold `number` · [SQL L2720](../groundtruth/query/dev_006.sql#L2720) — Hàng sẽ hết hạn trong 180 ngày tới còn tồn bao nhiêu tiền vốn?
- `q_f1c0ff1d2330` · dev_006 · gold `number` · [SQL L3230](../groundtruth/query/dev_006.sql#L3230) — Hết ngày 08/08/2026, hàng tồn trong kho tính giá vốn là bao nhiêu tiền?
- `q_fb409424a396` · dev_006 · gold `number` · [SQL L3433](../groundtruth/query/dev_006.sql#L3433) — nè mik hỏi xíu, hiện kòn bn lô chua ban het mà hạn dùng rơi zô 120 ngay toi

### Công nợ ngoài trả góp điện thoại (6)


- `q_0a9819711554` · dev_006 · gold `list` · [SQL L209](../groundtruth/query/dev_006.sql#L209) — Le Son Trung T7/2026: no them bnhiu tien, tra no bnhiu?
- `q_67412073e116` · dev_008 · gold `table` · [SQL L1105](../groundtruth/query/dev_008.sql#L1105) — Tính đến hết ngày 22/07/2026, 5 khách nào đang nợ nhiều nhất, mỗi người còn nợ bao nhiêu?
- `q_8a85aa9be5ef` · dev_008 · gold `list` · [SQL L1430](../groundtruth/query/dev_008.sql#L1430) — Đến hết ngày 22/07/2026, nợ còn lại chia theo tuổi nợ: nhóm 0–7 ngày, 8–15 ngày, trên 15 ngày mỗi nhóm bao nhiêu?
- `q_db00aee1a23d` · dev_008 · gold `number` · [SQL L2176](../groundtruth/query/dev_008.sql#L2176) — Đến hết ngày 22/07/2026, số khách còn công nợ với cửa hàng là bao nhiêu?
- `q_f9a0fa4ed236` · dev_008 · gold `number` · [SQL L2508](../groundtruth/query/dev_008.sql#L2508) — Đến hết ngày 22/07/2026, các khoản nợ có tuổi quá 10 ngày còn bao nhiêu tiền?
- `q_fbf739189e42` · dev_008 · gold `number` · [SQL L2622](../groundtruth/query/dev_008.sql#L2622) — Tính đến hết ngày 22/07/2026, khách hàng còn nợ cửa hàng tổng cộng bao nhiêu tiền?

### Vật liệu: giao nhiều đợt / liên kết đơn (6)


- `q_59f27903845e` · dev_004 · gold `number` · [SQL L735](../groundtruth/query/dev_004.sql#L735) — Tới hôm nay, xe đã giao tổng cộng mấy cuộn Dây điện Cadivi VCmd 2x2.5 cuộn 100m cho khách đặt tháng 4/2025?
- `q_76edb5c73d98` · dev_004 · gold `number` · [SQL L1293](../groundtruth/query/dev_004.sql#L1293) — Các đơn đặt tháng 3/2026, tới hôm nay đã chở đi bao nhiêu thùng Sơn Dulux Weathershield Powerflexx 5L?
- `q_7be6937cf882` · dev_004 · gold `number` · [SQL L1335](../groundtruth/query/dev_004.sql#L1335) — Tới hôm nay, mấy đơn đặt tháng 6/2025 đã được chở thành 2 đợt trở lên?
- `q_936c6ef612b2` · dev_004 · gold `number` · [SQL L1577](../groundtruth/query/dev_004.sql#L1577) — Tới hnay, đơn đặt th3/2026 có mấy đơn đã giao từ 2 đợt trở lên?
- `q_c78fdf218577` · dev_004 · gold `number` · [SQL L2335](../groundtruth/query/dev_004.sql#L2335) — T7/2025 tiem giao duoc bao nhieu dot hang?
- `q_cf2c969d8471` · dev_004 · gold `number` · [SQL L2436](../groundtruth/query/dev_004.sql#L2436) — Các đơn đặt tháng 5/2025, tới hôm nay đã chở đi bao nhiêu thùng Gạch ốp tường Viglacera 30x60 thùng 8 viên?

### Đầu ra nhiều giá trị: list / table (6)


- `q_51f4751e4eb3` · dev_006 · gold `list` · [SQL L1116](../groundtruth/query/dev_006.sql#L1116) — Th3/2026, dthu các đơn trả xi ô đi và các đơn trả ví điện tử lần lượt là bnhiu?
- `q_62010007db00` · dev_003 · gold `list` · [SQL L1459](../groundtruth/query/dev_003.sql#L1459) — Dthu th4, th5, th6 mỗi tháng được nhiêu z?
- `q_682e548226be` · dev_006 · gold `list` · [SQL L1462](../groundtruth/query/dev_006.sql#L1462) — Doanh thu 3 thang lien nhau tinh toi 3-2026, tung thang bao nhieu, xep tu thang cu toi thang gan nhat?
- `q_9d4a0d4b4bcd` · dev_001 · gold `list` · [SQL L1029](../groundtruth/query/dev_001.sql#L1029) — cko xin dthu th7/2025, th8/2025, th9/2025 nhé 🙏
- `q_aea7033d3c8c` · dev_013 · gold `list` · [SQL L944](../groundtruth/query/dev_013.sql#L944) — alo, th5/2026 đơn bán trên sàn thương mại điện tử với đơn bán wa Zalo OA, tung ben dthu bnhiu
- `q_be70a1626009` · dev_005 · gold `list` · [SQL L2942](../groundtruth/query/dev_005.sql#L2942) — Cho xin doanh thu lần lượt từng T2/2026, T3/2026, T4/2026 nha

### Dược: tìm thời điểm đổi giá và so cửa sổ (3)


- `q_501cc0b20b1b` · dev_006 · gold `percent` · [SQL L1076](../groundtruth/query/dev_006.sql#L1076) — Kể từ ngày Acyclovir Stella kem 5% tuýp 5g tăng giá lên 18.000đ/tuýp, số tuýp bán trong 30 ngày đầu so với 30 ngày ngay trước đó nhiều hơn hay ít hơn bao nhiêu phần trăm?
- `q_5e7b3b2822b9` · dev_006 · gold `percent` · [SQL L1279](../groundtruth/query/dev_006.sql#L1279) — Tu khi Hapacol 250 hop 24 goi tang gia len 2.100d/goi, so goi ban trong 7 ngay ke tu ngay tang so voi 7 ngay lien truoc nhieu hay it hon bao nhieu %?
- `q_8c88fcb609eb` · dev_006 · gold `percent` · [SQL L1985](../groundtruth/query/dev_006.sql#L1985) — Phosphalugel hộp 26 gói từ hồi lên giá 5.400 đồng/gói, 30 ngày đầu bán nhiều hay ít hơn 30 ngày liền trước bao nhiêu %, tính theo số gói?

</details>
