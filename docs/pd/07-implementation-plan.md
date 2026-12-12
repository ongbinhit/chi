# 7. Kế hoạch hiện thực

Thay mockup bằng mã thật theo từng bước nhỏ. Hết mỗi bước app vẫn build và chạy được; màn hình chưa tới lượt vẫn đọc `MockStore`.

## 7.1 Tiêu chí hoàn thành chung

Một bước chỉ xong khi:

1. Build Debug cho simulator và iPhone không lỗi, không thêm cảnh báo mới.
2. Mọi ca kiểm thử của bước chạy qua; ca cũ không hỏng.
3. Chỗ hiện thực quy tắc có comment mã quy tắc; test có mã ca.
4. Không còn `// MOCK:` hay `// TODO(logic):` trong phần đã làm.
5. Hành vi khác SD/PD thì sửa tài liệu trong cùng thay đổi.

## 7.2 Các bước

| Bước | Việc | File chính | Hoàn thành khi |
|---|---|---|---|
| S1 | **Hoàn thiện ChiDomain.** Thêm trường mới cho `…Item`, bỏ `alias` (2.3). Viết `TLV`, `VietQRParser`, `PaymentPrefill`, `PastedRecipient`, `Insights`, `BudgetStatus`, `CategoryRules`, `CategorySorter`, `CategorySuggester`, `DefaultCategories`, `RecurringSchedule`, `SearchText`, `BackupFile`, `CSVExport`; chuyển `TransactionFilter` vào package; đổi `Money.formatted…`, `Calendar.chi` sang `public` | `Packages/ChiDomain/Sources/**` | Toàn bộ T-DOM qua bằng `swift test` |
| S2 | **Data.** Schema V1, ánh xạ, `RepositoryError`, bốn repository, `SettingsStore`, `Seeder`, `AppDependencies`. Tạo target `chiTests` | `chi/Data/**`, `chi/App/AppDependencies.swift` | T-DATA-01..12, 14 qua |
| S3 | **Khung ứng dụng.** `ChiApp` tạo `AppDependencies` và gắn môi trường (5.13). `AppLifecycle`, `Biometrics`, `AppLock` thật. Cài đặt (W09-01, 02, 07, 10) đọc ghi `SettingsStore` | `chi/App/**`, `Features/AppLock/**`, `Features/Settings/**` | T-FEAT-LOCK qua; mở app thấy 15 danh mục mặc định, không còn dữ liệu giả ở Cài đặt |
| S4 | **Luồng thanh toán.** Camera, đọc QR từ ảnh, `PasteButton`, C05; `ScannerModel`; `PaymentPreviewModel`; `BankHandoff` trả `appID`, clipboard `localOnly` + hết hạn 10 phút, dùng `transferURL` khi có (4.3); W07 Chuyển lại | `Platform/QRScanning/**`, `Platform/BankLaunch/**`, `Features/Payment/**`, `TransactionDetailScreen` | T-FEAT-PAY, T-FEAT-SCAN qua; T-DEV-01..06 trên iPhone |
| S5 | **Giao dịch.** `TransactionDisplay.make`, `TransactionListModel`, `TransactionFormModel`, W07 đọc ghi repository | `Features/Transactions/**`, `Features/Shared/TransactionDisplay.swift` | T-FEAT-TXN qua; T-DATA-15 đạt |
| S6 | **Tổng quan và Thống kê.** `HomeModel`, `InsightsModel` | `Features/Home/**`, `Features/Insights/**` | Số liệu khớp T-DOM-STAT trên dữ liệu thử; đổi giao dịch thì W01, W06, W08 cập nhật ngay (BR-STAT-08) |
| S7 | **Danh mục.** C01, W09-03, 04, 12, 13 qua `CategoryRepository` | `Features/Categories/**` | Thao tác theo T-DATA-08..10 làm được từ giao diện; MSG-E11, E16, E17, C03, C07, C08, I07, I08 hiện đúng |
| S8 | **Định kỳ, sao lưu, xuất dữ liệu.** `RecurringEditorModel`, `BackupModel`, `CSVExporter` | `Features/Recurring/**`, `Features/Settings/BackupScreen.swift`, `Data/Backup/**` | T-DATA-11..13 qua; mở CSV bằng Excel/Numbers đúng tiếng Việt và số |
| S9 | **Bỏ mockup và mã debug.** Xóa `Mock/`, `Gallery/`, `DebugLaunch`, dữ liệu mẫu, nút mã mẫu ở W02; gỡ phần của Dime không dùng | `chi/Mock/**`, `chi/Gallery/**`, `chi/App/DebugLaunch.swift` | `grep -rni "mock\|sample\|gallery\|#if DEBUG" chi` không còn mã debug; Release build sạch |

Việc chạy song song, không chặn các bước trên:

| Việc | Liên quan |
|---|---|
| P05: tìm link mở thẳng màn chuyển tiền ngân hàng của MoMo, điền `transferURL` | 4.3, T-DEV-03 |
| P02: đo giới hạn nội dung chuyển khoản của VCB và MoMo, nới `TransferContent.maxLength` nếu được | 2.5, T-DEV-04 |
| P03: thu mã VietQR thật, bổ sung T-DOM-QR | 2.4 |
| Q01: chốt iOS 18 (PD-1-01) trước S2 | 1.1 |

## 7.3 Trạng thái (28/11/2026)

| Bước | Trạng thái |
|---|---|
| S1 | Xong. 93 test T-DOM qua |
| S2 | Xong, dạng package `ChiData` (PD-1-07). 18 test T-DATA qua, gồm T-DATA-15 (20.000 giao dịch) |
| S3 | Xong: `ChiApp` mở `DataStack`, `AppLifecycle`, Face ID thật (`Biometrics`, `AppLock`), lớp che app switcher |
| S4 | Xong phần code: camera AVFoundation, đọc QR từ ảnh (Vision), đèn flash, nút dán của hệ thống, C05, `BankHandoff` trả `appID`, clipboard `localOnly` + 10 phút. Còn T-DEV-01..06 trên iPhone |
| S5–S8 | Xong qua `AppData` (PD-5-06): giao dịch, tổng quan, thống kê, danh mục, định kỳ, sao lưu, khôi phục, CSV |
| S9 | Xong: không còn `MockStore`, dữ liệu mẫu, UI Gallery, tham số khởi động, nút mã mẫu; gỡ 26 file DesignSystem, 61 ảnh/màu, 13 font của Dime không dùng và thư viện ConfettiSwiftUI; tên App Group giữ chỗ của Dime thay bằng `UserDefaults.standard` |
| Còn lại | T-FEAT (chưa có target test cho app), T-DEV trên iPhone, P02, P03, P05 |

## 7.4 Bảng thay thế `MockStore`

| Hiện tại | Thay bằng | Bước |
|---|---|---|
| `store.categories`, `category(_:)`, `categories(parent:includeHidden:)`, `sortedCategories` | `CategoryRepository.all`, `category(_:)`, `children(of:includeHidden:)` | S2, S7 |
| `store.payee(bin:account:)`, `payee(_:)` | `PayeeRepository` | S2, S4 |
| `store.bank(bin:)`, `banks`, `defaultBank` | `BankDirectory.shared` + `SettingsStore.defaultBankBin` | S3 |
| `store.transaction(_:)`, `display(_:)` | `TransactionRepository.item(_:)` + `TransactionDisplay.make` | S5 |
| `store.transactions(matching:search:)` | `TransactionListModel.refresh()` | S5 |
| `store.recentTransactions`, `total`, `cumulative` | `HomeModel` + `Insights` | S6 |
| `store.categoryTotals`, `trend` | `InsightsModel` + `Insights` | S6 |
| `store.suggestedCategories(payeeID:)` | `CategoryRepository.suggestions(payeeID:)` | S4 |
| `store.add`, `update`, `deleteTransaction` | `TransactionRepository.addManual`, `update`, `delete` | S5 |
| `store.recordPayment` | `TransactionRepository.recordPayment` | S4 |
| `store.save(category)`, `deleteCategory`, `merge`, `moveCategories` | `CategoryRepository.save`, `delete`, `merge`, `move` | S7 |
| `store.save(recurring)`, `deleteRecurring` | `RecurringRepository.save`, `delete` | S8 |
| `store.monthlyBudget`, `appearance`, `categorySortMode`, `appLockEnabled`, `defaultBankBin` | `SettingsStore` | S3 |
| `store.hasChildren`, `transactionCount`, `recurringCount` | `CategoryRepository.usage`, `children` | S7 |

## 7.5 Rủi ro

| Rủi ro | Ảnh hưởng | Cách giảm |
|---|---|---|
| Q01 giữ iOS 17 | Không có `#Unique`, `#Index` | Phương án dự phòng ở PD-1-01 |
| Mã VietQR thật khác đặc tả (độ dài theo ký tự, thiếu mã dịch vụ) | Báo lỗi nhầm mã hợp lệ | P03 trước khi phát hành; nới quy tắc có kiểm soát bằng test |
| MoMo không có link màn chuyển tiền | T-DEV-03 chỉ tới màn hình chính | Giữ cách "Dán" trên thanh tìm kiếm; ghi rõ trong hướng dẫn |
| Ghi giao dịch lỗi sau khi ứng dụng ngân hàng đã mở | Mất một bản ghi | Hiếm; báo MSG-E18 khi quay lại (5.4 bước 9) |
| SwiftData chậm với 20.000 giao dịch | W06/W08 chậm | Đo ở S5 (T-DATA-15); chuyển tổng hợp sang `@ModelActor` |
