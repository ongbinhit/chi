# 3. Thiết kế dữ liệu

Mô hình dưới đây là mô hình logic, không phụ thuộc SwiftData hay Core Data (Q01).

## 3.1 Sơ đồ quan hệ

```mermaid
erDiagram
  CATEGORY ||--o{ TRANSACTION : "phân loại"
  CATEGORY ||--o{ RECURRING_EXPENSE : "phân loại"
  CATEGORY |o--o{ PAYEE : "danh mục ghi nhớ"
  CATEGORY |o--o{ CATEGORY : "danh mục con"
  PAYEE |o--o{ TRANSACTION : "người nhận"
  RECURRING_EXPENSE |o--o{ TRANSACTION : "sinh ra"
```

## 3.2 Quy ước kiểu dữ liệu

| Kiểu | Ý nghĩa |
|---|---|
| `UUID` | Khóa chính, sinh trên thiết bị |
| `Money` | Số nguyên 64 bit, đơn vị đồng. Không dùng số thực |
| `DateTime` | Thời điểm tuyệt đối. Chỉ quy đổi sang `Asia/Ho_Chi_Minh` khi hiển thị và khi gom nhóm |
| `Date` | Ngày lịch, không có giờ, theo `Asia/Ho_Chi_Minh` |
| `String(n)` | Chuỗi tối đa n ký tự, đã cắt khoảng trắng hai đầu |

## 3.3 Bảng dữ liệu

### Transaction — Giao dịch

| Trường | Kiểu | Bắt buộc | Mô tả |
|---|---|---|---|
| `id` | UUID | Có | |
| `amount` | Money | Có | Lớn hơn 0 |
| `title` | String(50) | Không | Tên khoản chi. Rỗng thì hiển thị theo BR-FMT-04 |
| `occurredAt` | DateTime | Có | Thời điểm giao dịch. Giao dịch QR: lúc mở được ứng dụng ngân hàng (BR-PAY-05) |
| `source` | TransactionSource | Có | |
| `categoryId` | → Category | Có | |
| `payeeId` | → Payee | Không | Chỉ có ở giao dịch QR |
| `transferContent` | String(25) | Không | Nội dung chuyển khoản đã gửi sang ngân hàng, tạo từ ghi chú theo BR-PAY-11. Không sửa được. Chuyển lại dùng lại nội dung này |
| `note` | String(200) | Không | Ghi chú cá nhân |
| `bankAppId` | String | Không | Ứng dụng ngân hàng đã mở, ví dụ `vcb` |
| `recurringExpenseId` | → RecurringExpense | Không | Giao dịch sinh từ chi phí định kỳ |
| `createdAt` | DateTime | Có | |
| `updatedAt` | DateTime | Có | |

### Payee — Người nhận

| Trường | Kiểu | Bắt buộc | Mô tả |
|---|---|---|---|
| `id` | UUID | Có | |
| `bankBin` | String(6) | Có | 6 chữ số |
| `accountNumber` | String(19) | Có | |
| `qrName` | String | Không | Tên lấy từ QR (tag 59). Cập nhật theo lần quét gần nhất nếu có |
| ~~`alias`~~ | — | — | Bỏ: Q09 đã chốt không có tên gợi nhớ (PD-2-04a) |
| `rememberCategory` | Bool | Có | Mặc định `false` |
| `defaultCategoryId` | → Category | Không | Danh mục ghi nhớ. Chỉ có giá trị khi `rememberCategory = true` |
| `lastPaidAt` | DateTime | Không | Lần gần nhất mở ứng dụng ngân hàng để trả cho người nhận này |
| `createdAt` | DateTime | Có | |

Ràng buộc duy nhất: (`bankBin`, `accountNumber`).

### Category — Danh mục

| Trường | Kiểu | Bắt buộc | Mô tả |
|---|---|---|---|
| `id` | UUID | Có | |
| `name` | String(30) | Có | Duy nhất trong cùng danh mục cha, không phân biệt hoa thường |
| `parentId` | → Category | Không | Danh mục cha. Rỗng nghĩa là danh mục cấp 1. Tối đa 2 cấp (DI-06) |
| `iconKey` | String | Có | Khóa trong bộ biểu tượng có sẵn |
| `colorKey` | String | Có | Khóa trong bảng màu có sẵn |
| `sortOrder` | Int | Có | Thứ tự thủ công trong cùng danh mục cha |
| `isHidden` | Bool | Có | Mặc định `false`. Ẩn khỏi màn hình chọn danh mục, vẫn giữ trong lịch sử và thống kê |
| `isFavorite` | Bool | Có | Mặc định `false`. Ưu tiên hiển thị khi chuyển khoản |
| `defaultKey` | String | Không | Mã danh mục mặc định, ví dụ `food`. Rỗng với danh mục người dùng tạo. Dùng khi khôi phục mặc định |
| `createdAt` | DateTime | Có | |

Số lượng danh mục không giới hạn.

### RecurringExpense — Chi phí định kỳ

| Trường | Kiểu | Bắt buộc | Mô tả |
|---|---|---|---|
| `id` | UUID | Có | |
| `title` | String(50) | Có | |
| `amount` | Money | Có | Lớn hơn 0 |
| `categoryId` | → Category | Có | |
| `frequency` | Frequency | Có | |
| `startDate` | Date | Có | Ngày đến hạn đầu tiên. Ngày trong tháng của `startDate` là mốc cho các kỳ sau |
| `nextDueDate` | Date | Có | Kỳ đến hạn tiếp theo chưa tạo giao dịch |
| `isActive` | Bool | Có | |
| `note` | String(200) | Không | |
| `createdAt`, `updatedAt` | DateTime | Có | |

### Settings — Cài đặt (key–value)

| Khóa | Kiểu | Mặc định | Mô tả |
|---|---|---|---|
| `defaultBankBin` | String | `970436` (Vietcombank) | Ngân hàng mặc định chọn ở W09-01 |
| `monthlyBudget` | Money? | không có | Không có = chưa đặt ngân sách |
| `appLockEnabled` | Bool | `false` | |
| `appearance` | Appearance | `system` | |
| `categorySortMode` | CategorySortMode | `manual` | Áp dụng cho W09-03 và mọi nơi mở C01 (BR-DM-12) |
| `defaultCategoriesSeeded` | Bool | `false` | Đã tạo danh mục mặc định chưa |

## 3.4 Enum

**TransactionSource**: `qr` (quét VietQR), `manual` (W05), `recurring` (chi phí định kỳ).

**Frequency**: `weekly` (hằng tuần), `monthly` (hằng tháng), `yearly` (hằng năm).

**Appearance**: `light`, `dark`, `system`.

**CategorySortMode**: `manual` (Thủ công), `name` (Theo tên), `frequency` (Theo tần suất), `amount` (Theo số tiền đã chi).

## 3.5 Dữ liệu khởi tạo

Chỉ tạo một lần, khi cài ứng dụng lần đầu, sau đó đặt `defaultCategoriesSeeded = true`. Danh sách lấy theo hướng dẫn sử dụng, tất cả đều là danh mục cấp 1 (Q11). Biểu tượng là gợi ý trong SF Symbols. Màu lấy lần lượt trong bảng màu.

| # | Danh mục | `defaultKey` | Biểu tượng gợi ý |
|---|---|---|---|
| 1 | Ăn uống | `food` | `fork.knife` |
| 2 | Cà phê | `coffee` | `cup.and.saucer` |
| 3 | Mua sắm | `shopping` | `bag` |
| 4 | Di chuyển | `transport` | `car` |
| 5 | Xăng xe | `fuel` | `fuelpump` |
| 6 | Nhà cửa | `home` | `house` |
| 7 | Điện nước | `utilities` | `bolt` |
| 8 | Sức khỏe | `health` | `cross.case` |
| 9 | Giải trí | `entertainment` | `gamecontroller` |
| 10 | Giáo dục | `education` | `book` |
| 11 | Gia đình | `family` | `figure.2.and.child.holdinghands` |
| 12 | Du lịch | `travel` | `airplane` |
| 13 | Dịch vụ định kỳ | `subscriptions` | `arrow.triangle.2.circlepath` |
| 14 | Quà tặng | `gifts` | `gift` |
| 15 | Khác | `other` | `ellipsis.circle` |

## 3.6 Tài nguyên tĩnh

Đóng gói trong ứng dụng, cập nhật theo bản phát hành.

| Tài nguyên | Nội dung | Nguồn |
|---|---|---|
| Danh sách ngân hàng | 76 ngân hàng: BIN, mã (`VCB`), tên viết tắt, tên đầy đủ trong `Resources/banks.json`; logo trong `Assets.xcassets/BankLogos/bank-<mã>` | `banks.json` của github.com/Ngochiendev/vietqr-core (MIT). Logo tải một lần từ `cdn.vietqr.io` lúc build và đóng gói, ứng dụng không tải gì lúc chạy |
| Ứng dụng ngân hàng | Mã (`vcb`), tên hiển thị, cách mở | Kết quả PoC (P01) |
| Bộ biểu tượng danh mục | Khoảng 40–60 biểu tượng | Chọn khi thiết kế chi tiết |
| Bảng màu danh mục | 12 màu, đọc được ở cả chế độ sáng và tối | Chọn khi thiết kế chi tiết |

## 3.7 Ràng buộc toàn vẹn

| Mã | Ràng buộc |
|---|---|
| DI-01 | `Transaction.amount` và `RecurringExpense.amount` lớn hơn 0 |
| DI-02 | Giao dịch có `source = qr` phải có `payeeId` |
| DI-03 | Giao dịch, chi phí định kỳ và danh mục ghi nhớ của người nhận luôn trỏ tới danh mục còn tồn tại. Trước khi xóa hoặc gộp một danh mục, mọi dữ liệu trỏ tới nó phải được chuyển sang danh mục đích (BR-DM-08, BR-DM-10) |
| DI-04 | Xóa giao dịch không xóa người nhận, để giữ danh mục ghi nhớ |
| DI-05 | Xóa chi phí định kỳ không xóa giao dịch đã sinh ra. `recurringExpenseId` của các giao dịch đó đặt rỗng |
| DI-06 | Tối đa 2 cấp: danh mục cha phải là danh mục cấp 1. Danh mục đang có danh mục con không được làm con của danh mục khác |
| DI-07 | Không xóa danh mục đang có danh mục con |
| DI-08 | Luôn có ít nhất một danh mục đang hiển thị |
| DI-09 | Danh mục con chỉ hiển thị khi cả nó và danh mục cha đều không bị ẩn |

## 3.8 Chỉ mục

| Bảng | Chỉ mục | Phục vụ |
|---|---|---|
| Transaction | (`occurredAt`) | Thống kê, W01, W06 |
| Transaction | (`categoryId`, `occurredAt`) | Thống kê theo danh mục, lọc |
| Transaction | (`payeeId`, `occurredAt`) | Gợi ý danh mục gần đây (BR-CAT-03) |
| Payee | (`bankBin`, `accountNumber`), duy nhất | Tra người nhận khi quét |
| Category | (`parentId`, `sortOrder`) | Hiển thị danh mục 2 cấp theo thứ tự |
