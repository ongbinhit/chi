# chi. — Thiết kế chi tiết

| Mục | Nội dung |
|---|---|
| Tài liệu | Thiết kế chi tiết (PD) cho chi. — Cash History & Insights |
| Dựa trên | [Thiết kế cơ bản](../sd/README.md) bản 1.5 (28/11/2026) |
| Mã nguồn | [thư mục gốc repo](../..) |
| Trạng thái | Bản đầu, dùng để code thay phần mockup |
| Ngày | 28/11/2026 |

## Mục đích

Thiết kế cơ bản (SD) trả lời *làm gì*: màn hình, dữ liệu, quy tắc nghiệp vụ. Tài liệu này trả lời *code thế nào*: mỗi quy tắc nằm ở kiểu nào, hàm nào, chữ ký ra sao, xử lý theo thứ tự nào, lỗi trả về gì, test bằng ca nào. Người code (hoặc Claude) đọc một mục ở đây là viết được file tương ứng mà không phải đoán.

Khi SD và PD khác nhau thì SD quyết định về nghiệp vụ, PD quyết định về cách hiện thực. Phát hiện chỗ SD thiếu hoặc mâu thuẫn thì ghi vào [06 — Vấn đề mở](../sd/06-open-issues.md), không tự chọn trong code.

## Mục lục

| Chương | Nội dung |
|---|---|
| [1. Cấu trúc mã nguồn](01-structure.md) | Target, package, danh sách file và trách nhiệm, cấu hình build, Info.plist |
| [2. ChiDomain](02-domain.md) | API của package nghiệp vụ: VietQR, tiền, định dạng, thống kê, ngân sách, danh mục, định kỳ, tìm kiếm, sao lưu/CSV |
| [3. Data](03-data.md) | Schema SwiftData, repository, cài đặt, dữ liệu khởi tạo, sao lưu và xuất dữ liệu |
| [4. Platform](04-platform.md) | Camera và đọc QR, mở ứng dụng ngân hàng, thư viện ảnh, Face ID, vòng đời ứng dụng, log |
| [5. Features](05-features.md) | Model và luồng xử lý của từng màn hình W01–W09, C01–C03 |
| [6. Đặc tả kiểm thử](06-test-spec.md) | Ca kiểm thử theo tầng, có mã để tra ngược |
| [7. Kế hoạch hiện thực](07-implementation-plan.md) | Thứ tự thay mockup bằng mã thật, tiêu chí hoàn thành từng bước |

## Cách đọc

- Mã màn hình (W03), mã quy tắc (BR-PAY-05), mã thông báo (MSG-E07), ràng buộc (DI-03) giữ nguyên như SD.
- Mã mới của tài liệu này:

| Tiền tố | Ý nghĩa | Ví dụ |
|---|---|---|
| `PD-<chương>-<số>` | Một quyết định hiện thực | PD-3-02: repository chạy trên `@MainActor` |
| `T-<tầng>-<số>` | Một ca kiểm thử ở [chương 6](06-test-spec.md) | T-DOM-QR-04 |
| `S<số>` | Một bước trong [kế hoạch](07-implementation-plan.md) | S3 |

- Chữ ký hàm viết bằng Swift. Kiểu `Money`, `TransactionItem`, `CategoryItem`… là kiểu đã có trong `ChiDomain`.
- **[Đề xuất]** là chỗ PD tự chọn vì SD chưa nói rõ. Cần duyệt như các mục [Đề xuất] của SD.
- Code phải ghi mã quy tắc trong comment ở chỗ hiện thực (`// BR-PAY-11`) và mã ca kiểm thử trong tên test (`@Test("T-DOM-QR-04 CRC sai → crcMismatch")`).

## Trạng thái hiện tại của mã nguồn

Đã hiện thực theo tài liệu này (xem [7.3](07-implementation-plan.md#73-trạng-thái-28112026)). App chạy trên dữ liệu thật lưu trên máy; không còn dữ liệu giả, dữ liệu mẫu, UI Gallery hay tham số khởi động để debug.

| Phần | Hiện có |
|---|---|
| `ChiDomain` | Mọi quy tắc ở chương 2; 93 test |
| `ChiData` | Schema, repository, cài đặt, khởi tạo, sao lưu, CSV (chương 3); 18 test |
| Platform | Camera, đọc QR từ ảnh, mở ứng dụng ngân hàng, Face ID (chương 4) |
| Features | Mọi màn hình W01–W09, C01–C03, C05, đọc ghi qua `AppData` (PD-5-06) |
| App | `ChiApp`, `RootView`, `AppRouter`, `AppData`, `AppLifecycle`, `AppMessage`, `ChiTabBar` |

## Truy vết SD → PD

| SD | PD |
|---|---|
| 2. Màn hình | 5. Features |
| 3. Dữ liệu | 3. Data (schema), 2.3 (kiểu thuần) |
| 4.1 BR-QR | 2.4 `VietQRParser`, 4.2 đọc QR |
| 4.2–4.3 BR-PAY | 2.5, 3.5 `TransactionRepository.recordPayment`, 4.3 `BankHandoff`, 5.3 W03 |
| 4.4 BR-CAT | 2.8 `CategorySuggester`, 3.6 |
| 4.5 BR-STAT | 2.6 `Insights` |
| 4.6 BR-BUD | 2.7 `BudgetStatus` |
| 4.7 BR-REC | 2.9 `RecurringSchedule`, 3.8 |
| 4.8 BR-TXN | 2.10 `SearchText`, `TransactionFilter`, 3.5 |
| 4.9 BR-DM | 2.8 `CategoryRules`, 3.6 |
| 4.10–4.11 BR-BAK, BR-EXP | 2.11, 3.10 |
| 4.12 BR-LOCK | 4.5, 4.6, 5.9 |
| 4.13 BR-FMT | 2.2 `DisplayFormat`, `Money` |
| 5. Thông báo | 5.1 `AppMessage` |
| 7. Kiến trúc | 1. Cấu trúc mã nguồn |

## Lịch sử thay đổi

| Phiên bản | Ngày | Nội dung |
|---|---|---|
| 0.1 | 28/11/2026 | Bản đầu, theo SD 1.5 |
| 0.4 | 28/11/2026 | Gỡ toàn bộ phần debug và dữ liệu giả: UI Gallery, dữ liệu mẫu, `DebugLaunch`, nút mã mẫu ở W02; component, ảnh, font của Dime không dùng; ConfettiSwiftUI |
| 0.3 | 28/11/2026 | Hiện thực S1–S9 (xem 7.3). Quyết định lúc code: PD-1-07 (`ChiData` là package), PD-3-05 (một bộ đếm thay đổi), PD-5-06 (`AppData`). Bundle id `download.homelabx.chi` |
| 0.2 | 28/11/2026 | Duyệt: iOS 18 (Q01), C05, nút dán của hệ thống, clipboard chỉ trên máy và hết hạn 10 phút, MSG-E18 |
