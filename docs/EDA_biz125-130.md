# Shops biz_125 to biz_130 review

This review covers six shops and their 552 questions from `train.zip`. The full training set contains 30 shops and 3,000 questions. The aim is to identify what each shop records, what needs cleaning, and which questions the data can answer.

All six shops are restaurants or drinking venues. They share a menu of about 61 items, including beer, hotpot, grilled dishes and salads. Each shop’s README also contains the same carton and crate conversion table. The main differences are the file formats and the information recorded.

## 1 Shop overview

| Shop | Source files | Date range | Item rows | Orders | Questions |
|---|---|---|---|---|---|
| 125 | One flat CSV (`ban_hang.csv`) | 01/01/2025 – 11/05/2026 | 79,052 | 20,977 | 40 |
| 126 | One manually maintained Excel sheet (`SoBanHang.xlsx`) | 01/01/2025 – 06/06/2026 | 66,429 | No order IDs | 40 |
| 127 | Five linked CSVs: orders, items, products, customers and payments | 01/03/2025 – 28/07/2026 | 131,192 | 33,874 | 118 |
| 128 | Eight KiotViet-style Excel files; invoices split into monthly sheets | 01/04/2025 – 07/09/2026 | 99,650 | 26,505 | 118 |
| 129 | Five linked CSVs, similar to 127 but with different column names | 01/01/2025 – 14/08/2026 | 145,479 | 38,499 | 118 |
| 130 | Two detailed sales files and a product catalogue | 01/02/2025 – 29/08/2026 | 171,936 | 45,878 | 118 |

For biz_130, the row count excludes daily summary rows. Dates throughout this report use day/month/year. Short shop numbers such as 125 refer to biz_125.

## 2 What each shop records

| **Information**                | **125**   | **126** | **127**                 | **128**        | **129**      | **130**        |
|--------------------------------|-----------|---------|-------------------------|----------------|--------------|----------------|
| Order ID                       | Yes       | No      | Yes                     | Yes            | Yes          | Yes            |
| Customer details               | Name only | No      | ID                      | ID and group   | ID and group | No             |
| Payment method or debt         | No        | No      | Yes                     | Debt on order  | Yes          | No             |
| Sales channel                  | No        | No      | store / zalo_oa / phone | No             | No           | No             |
| Product category               | No        | No      | Yes                     | Yes            | Yes          | Yes            |
| Order time                     | No        | No      | No                      | Yes            | No           | No             |
| Table, area and guest count    | No        | No      | No                      | Yes            | No           | No             |
| Purchases and suppliers        | No        | No      | No                      | Yes            | No           | No             |
| Stock balance                  | No        | No      | No                      | Final day only | No           | No             |
| Cost price                     | No        | No      | No                      | No             | No           | Catalogue only |
| Line discount                  | Yes       | Yes     | No                      | Yes            | Yes          | Yes            |
| Order discount or delivery fee | No        | No      | Yes                     | Yes            | Yes          | No             |

biz_128 has the widest range of information. It is the only shop with order times, table details, supplier purchases and a stock report. However, its stock report only gives the balance on the final day.

biz_130 has cost prices in its product catalogue, but no customer or stock data. Questions that need those missing details cannot be answered from its files.

## 3 Cleaning issues and handling rules

The issues below are grouped by their effect on the results. The first four can directly change the revenue answer. The remaining issues need care when cleaning, grouping or interpreting the data.

### a) Duplicate order lines in shops 127 and 128

biz_127 has 2,899 duplicate detail rows across 2,779 orders, and biz_128 has 1,143. These are exact duplicates within an order, caused by the file export. Remove them with `drop_duplicates` on the order details, as specified in rulebook section 8. Keeping them adds 11,179,000 to biz_128’s August 2025 revenue and 21,185,500 to biz_127’s May 2026 in-store revenue.

### b) Repeated rows in shop 126 must stay

biz_126 has 5,713 identical rows, but the file has no order IDs. The repeated rows must be kept under rulebook section 8. This treatment was checked against three monthly revenue answers. The duplicate-removal rule for shops 127 and 128 should not be applied here.

### c) Money values use several formats

Examples include 125000, 125,000, 79.000đ and 15,995.0000. biz_127 also uses 1tr299, while biz_129 uses 1,25tr and 1,5tr. The parser supports `tr` (millions, both `1tr299` and `1,25tr`), currency suffixes (`đ`, `vnd`), dot thousand separators, comma separators, and decimals. All amounts across shops 125 to 130 are non-negative. The original checks report that parsed line amounts reconcile with order totals; the order-level discounts and delivery fees described below must still be accounted for.

### d) Daily totals in shop 130 are not sales lines

There are 594 rows labelled “TỔNG NGÀY dd/mm”. These are daily summaries and have no order ID. Read the column header from row 4, then remove rows without Mã đơn hàng. Keeping the daily totals would count revenue twice.

### e) Quantities in shop 130 sometimes include units

In 85,969 rows, Số lượng contains text such as “2 đĩa” rather than just a number. Extract the numeric part. The unit in the text always matches Đơn vị tính. Use Số lượng quy đổi when a quantity in the base unit is needed.

### f) One order in shop 130 spans both files

The two sales files split at 03/01/2026, and order ORD026603 appears in both. Combine the files and group the rows by order ID. Do not remove rows simply because the same order appears in both files.

## 4 Other issues that affect calculations

### a) Product names are inconsistent

Shops 125, 126 and 128 contain differences in capitalisation, spacing and accents, such as Rau muong xao toi, Bia Tiger lon and NƯỚC SUỐI. In biz_128, 21 product codes have more than one name, and names in BaoCaoTonKho also differ from the catalogue. Group by product code where possible. For shops 125 and 126, standardise case and spaces and remove accents for matching. Use the catalogue name or an accepted code in the answer.

### b) Status labels need a common mapping

Map the source labels to done, cancel, return or shipping using `STATUS` with Unicode NFC normalization and lowercasing. biz_128 uses seven labels for these four states: xong / Thành công, hủy / Huỷ đơn, hàng trả về / Đổi trả, and Đang giao hàng. biz_125’s Đang xử lý and biz_126’s đang gửi are treated as shipping. Any unmapped labels fallback safely (defaulting to done with a warning) to avoid throwing fatal assertion errors in offline Docker runs. Mapping Đổi trả to return is still an assumption; no question has tested it yet.

### c) Order totals and line totals are different in shops 127 and 129

An order can be 10,000 lower than its line total because of an order discount, 15,000 higher because of delivery, or 5,000 higher when both apply. For revenue, sum the line amounts under the rulebook. Use the order total for debt calculations.

### d) Shop 128 also has order discounts and delivery fees

Its order discount is always either 0 or 10,000, and 2,625 orders include a 15,000 delivery fee. Use the same revenue rule as above. Cancelled orders have both Khách đã trả and Còn nợ set to 0.

### e) Outstanding balances need payment history

Shops 127, 128 and 129 have 15, 11 and 16 orders with outstanding balances, respectively. These include six COD orders in each of shops 127 and 129. Exclude COD from debt calculations under rulebook section 4. Also, 151 orders in shop 127 and 183 in shop 129 were paid in instalments. To calculate debt as of a particular date, use the `thanh_toan` payment records.

### f) Shop 126 mixes text dates and Excel dates

The date column contains both dd/mm/yyyy strings and 16,673 Excel datetime cells. The recorded checks found no day/month reversal: the datetime values fit the date sequence of the surrounding rows.

## 5 Additional notes on the data

### a) Stock is only recorded for the final day in shop 128

BaoCaoTonKho gives the closing balance on 07/09/2026. SP0056, the service fee, is missing, which is reasonable because it is not a physical product. Chanh đá and Sò huyết xào me both have zero stock. To work back to an earlier date, subtract subsequent purchases from the final balance and add subsequent sales, using consistent units.

### b) Opening purchases are included in shop 128

Purchase receipt PN00001 is dated 01/04/2025 and marked nhập đầu kỳ. Its value is 227,262,100, and it is still included in purchase spending. Purchase lines use units such as thùng, két and con. Across all 479 receipts, the line amounts match Cần trả NCC.

### c) Service fees count as revenue but not as products

All six shops record Phí phục vụ for air-conditioned seating. There are 3,190 such rows in shop 125, 2,653 in shop 126 and 2,440 in shop 128. Every service-fee row in shop 128 belongs to an order in the phòng lạnh area. Include these fees in revenue, but exclude them from product rankings and product counts.

### d) Shop 125 identifies customers by name only

There are no customer IDs, and 32,058 rows are labelled Khách lẻ. Group named customers using standardised names and exclude Khách lẻ from customer-level grouping. No customer names were found to differ only in capitalisation or spacing.

### e) Shop 130 has limited cost and customer information

Cost prices use formats such as 15,995.0000, and one product has a cost price of 0. These prices appear in the catalogue only. The shop has no customer or stock records, so questions requiring either should be marked unanswerable.

### f) Time cutoffs, relative periods and ranking rules

Under rulebook section 2, "tháng này" runs from the 1st of the month only up to and including `as_of_date` (not the whole month), and any transactions after `as_of_date` are treated as not yet occurred. Under rulebook section 3, rankings for "bán chạy" / "hot nhất" must be sorted by total quantity in the base unit (`qty_base`), excluding cancelled/returned orders and excluding service fees (`Phí phục vụ`).

## Code helpers and utilities

- `parse_money` handles strings with `tr`, `k`, `đ`, dot-thousand separators (including negative amounts), and decimals.
- `map_status` converts variations of status text to `done`, `cancel`, `return`, `shipping` safely with NFC normalization.
- `revenue` and `revenue_rulebook` calculate revenue according to rulebook section 1 and point-in-time cutoffs.
- `top_products` ranks best-selling products by `qty_base`, excluding service fees per rulebook section 3.
- `filter_shift` filters morning (06:00–13:59) and afternoon (14:00–21:59) shifts per rulebook section 2.
