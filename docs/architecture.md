# DataMate Agent Architecture

## 1. System Overview

Hệ thống DataMate là một agentic Text-to-SQL đầu cuối, được thiết kế để phân tích và trả lời các truy vấn dữ liệu kinh doanh phức tạp bằng ngôn ngữ tự nhiên (tiếng Việt) trên các cơ sở dữ liệu bán hàng không đồng nhất.

Hệ thống kết hợp giữa mô hình ngôn ngữ lớn, engine cơ sở dữ liệu phân tích nhúng hiệu năng cao (DuckDB), và cơ chế tự động hóa ngữ nghĩa theo kiến trúc đa tầng.

---

## 2. Data Pipeline

```
[Questions & Rulebook] + [Raw Data Files]
                 │
                 ▼
     ┌───────────────────────┐
     │ 1. Data Ingestion     │  Đọc đa nguồn (CSV, XLSX, SQLite), chuẩn hóa kiểu dữ liệu,
     │    (src/ingest.py)    │  tự động sửa header và nạp vào in-memory DuckDB.
     └───────────┬───────────┘
                 │
                 ▼
     ┌───────────────────────┐
     │ 2. Schema Profiling   │  Trích xuất cấu trúc bảng, phân loại ưu tiên quan hệ,
     │    (src/schema.py)    │  nén gọn schema tối ưu cho giới hạn context window của LLM.
     └───────────┬───────────┘
                 │
                 ▼
     ┌───────────────────────┐
     │ 3. Semantic Layer     │  LLM tự động tổng hợp các Canonical Views (v_sales, v_orders)
     │ (src/views, debts.py) │  và các macro tài chính (công nợ, doanh thu thuần).
     └───────────┬───────────┘
                 │
                 ▼
     ┌───────────────────────┐
     │ 4. Question Analysis  │  Bóc tách khung thời gian, nhận diện thực thể
     │    (src/hints.py)     │  và trích xuất ví dụ tương đồng.
     └───────────┬───────────┘
                 │
                 ▼
     ┌───────────────────────┐
     │ 5. Synthesis & Sandbox│  Sinh đa luồng K câu lệnh SQL,
     │ (src/llm, sqlexec.py) │  thực thi sandbox và tự động sửa lỗi.
     └───────────┬───────────┘
                 │
                 ▼
     ┌───────────────────────┐
     │ 6. Consensus Voting   │  Bỏ phiếu đa số theo dấu vết kết quả,
     │    (src/voting.py)    │  quyết định trả lời có độ tin cậy cao hoặc chủ động abstain.
     └───────────┬───────────┘
                 │
                 ▼
        [Final Predictions]
```

---

## 3. Core Subsystems

### 3.1. Data Ingestion & Normalization

* **Hỗ trợ đa định dạng:** Tự động phát hiện và đọc dữ liệu từ tệp SQLite, bảng tính Excel đa sheet, và CSV với nhiều loại dấu phân cách (`,`, `;`, `\t`) cùng bảng mã khác nhau (`utf-8`, `cp1258`).
* **Heuristic Header Discovery:** Tự động định vị hàng tiêu đề chính xác trong các bảng biểu phi cấu trúc, xử lý các ô bị gộp và dòng tổng phụ.
* **Chuẩn hóa kiểu dữ liệu:** Tự động ép kiểu chuỗi số (tiền tệ VND, số lượng viết tắt như `k`, `tr`), định dạng ngày tháng đa chuẩn (`dd/mm/yyyy`, `yyyy-mm-dd`, `d thg m yyyy`) và các cờ trạng thái đơn hàng (hoàn tất, hủy, đổi trả).

### 3.2. Adaptive Schema Management

* **Table Prioritization:** Tự động nhận diện và phân cấp giữa bảng nhật ký giao dịch chính, bảng danh mục và các bảng tra cứu phụ.
* **Adaptive Schema Compression:** Nén gọn các bảng tra cứu ít quan trọng về dạng chữ ký cột (`signature`), đồng thời giữ lại thông tin thống kê và mẫu giá trị cho các bảng cốt lõi. Cơ chế này đảm bảo prompt luôn tối ưu trong giới hạn context window của mô hình ngôn ngữ mà không làm mất thông tin quan trọng.

### 3.3. Dynamic Semantic Layer

* **Canonical Views (`v_sales`, `v_orders`):** Mô hình tự động xây dựng câu lệnh ánh xạ từ các bảng dữ liệu thô sang một lược đồ chung chuẩn hóa, bao gồm mã đơn, ngày giao dịch, mã/tên sản phẩm, số lượng theo đơn vị cơ bản, và doanh thu thực tế.
* **Financial & Debt Modeling:** Trừu tượng hóa các quy tắc kế toán phức tạp (công nợ lũy kế theo thời gian, thanh toán sau mua) thành các DuckDB Table Macros (như `debt_at(date)`), giúp các câu truy vấn phân tích luôn nhất quán về mặt số liệu.

### 3.4. Code Synthesis & Sandboxed Execution

* **Multi-Path Self-Consistency:** Áp dụng đồng thời nhiều biến thể system prompt với góc nhìn nghiệp vụ khác nhau để sinh tập mẫu SQL đa dạng.
* **Sandboxed Execution:** Mọi truy vấn SQL được thực thi trong môi trường DuckDB Read-Only có kiểm soát thời gian (Timeout) và giới hạn tài nguyên.
* **Iterative Auto-Repair:** Khi câu truy vấn phát sinh lỗi cú pháp hoặc ngoại lệ dữ liệu (như chia cho 0, kiểu dữ liệu không khớp, kết quả rỗng), thông báo lỗi chi tiết được phản hồi về mô hình để thực hiện lượt tự sửa lỗi có định hướng.

### 3.5. Consensus Voting & Abstention

* **Execution Fingerprinting:** Gom cụm kết quả dựa trên giá trị dữ liệu thực tế sau thực thi (thay vì so sánh chuỗi SQL thô), chuẩn hóa số thập phân và chuỗi văn bản.
* **Selective Abstain:** Chỉ đưa ra đáp án khi đạt ngưỡng đồng thuận đa số cao ($\ge 50\%$). Đối với các trường hợp dữ liệu thiếu căn cứ hoặc độ phân tán cao, hệ thống chủ động bỏ phiếu trắng (`abstain`) nhằm bảo vệ tối đa độ chính xác của toàn hệ thống.
