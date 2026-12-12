# 7. Kiến trúc phần mềm

Chi tiết hiện thực (chữ ký hàm, schema, luồng từng màn hình) ở [thiết kế chi tiết](../pd/README.md). Chương này quy định cách tổ chức mã nguồn của [thư mục gốc repo](../..) để hiện thực các màn hình ở [chương 2](02-screens.md) và quy tắc ở [chương 4](04-business-logic.md). Mục tiêu là người mới (hoặc Claude) nhìn mã ID màn hình hay mã quy tắc trong tài liệu là tìm ra ngay file tương ứng.

## 7.1 Ràng buộc ảnh hưởng đến kiến trúc

| Ràng buộc | Nguồn | Hệ quả |
|---|---|---|
| Chạy hoàn toàn trên thiết bị, không có server | A5, 1.6 | Không có tầng API. Toàn bộ nghiệp vụ nằm trong app |
| Nhiều quy tắc nghiệp vụ cần kiểm thử chính xác (VietQR, thống kê, ngân sách, chi phí định kỳ, gộp danh mục) | Chương 4 | Quy tắc tách khỏi giao diện và cơ sở dữ liệu để test nhanh |
| Giao diện tái sử dụng từ Dime | `docs/development.md` | Bộ giao diện là một tầng riêng, không biết gì về dữ liệu của chi. |
| Nhóm phát triển nhỏ | — | Tránh nhiều lớp trừu tượng. Một app target, một package nghiệp vụ |
| Không mất giao dịch khi app bị tắt giữa phiên thanh toán | BR-PAY-02 | Mọi thao tác ghi đi qua một chỗ, ghi một lần |

## 7.2 Quyết định kiến trúc

| Mã | Quyết định | Lý do |
|---|---|---|
| KT-01 | iOS 18 trở lên, SwiftUI. **Đề xuất, chờ chốt Q01** | iOS 18 hỗ trợ đúng các máy như iOS 17 (iPhone XS trở lên), nhưng SwiftData có thêm `#Unique` và `#Index` cần cho 3.7, 3.8. chiApp hiện đặt iOS 17, nâng khi chốt |
| KT-02 | Lưu trữ bằng SwiftData | Ít mã hơn Core Data, có `@Query` tự cập nhật giao diện, test bằng kho trong bộ nhớ. Dime dùng Core Data nên khi chuyển màn hình của Dime phải đổi `@FetchRequest` sang `@Query` |
| KT-03 | Thư mục chia theo **tính năng**, không theo màn hình hay theo loại file | Xem 7.5 |
| KT-04 | Quy tắc nghiệp vụ nằm trong Swift package riêng `ChiDomain`, Swift 6 | Trình biên dịch chặn việc import SwiftUI hay SwiftData vào nghiệp vụ. Test chạy bằng `swift test` trên macOS trong vài giây, không cần simulator |
| KT-05 | Không áp MVVM cho mọi màn hình. Màn hình chỉ hiển thị danh sách dùng `@Query`. Màn hình có logic dùng một model `@Observable` | Giữ đơn giản theo CLAUDE.md, chỉ thêm lớp khi có logic |
| KT-06 | Mọi thao tác ghi dữ liệu đi qua repository, giao diện không gọi `modelContext.insert/delete` | Đảm bảo ràng buộc DI-01 → DI-09 và ghi một lần (atomic) |
| KT-07 | `DesignSystem` chỉ nhận giá trị thuần (chuỗi, số, `PickerCategory`) | Giữ bộ giao diện độc lập, như đã làm khi tách khỏi Core Data của Dime |
| KT-08 | Không thư viện bên thứ ba (đã gỡ ConfettiSwiftUI, 28/11/2026) | Nguyên tắc quyền riêng tư ở 1.6 |

## 7.3 Các tầng và quy tắc phụ thuộc

```mermaid
flowchart TB
  APP[App<br/>khởi động, tab bar, điều hướng, vòng đời]
  FEAT[Features<br/>màn hình + model, chia theo tính năng]
  DS[DesignSystem<br/>component từ Dime]
  DATA[Data<br/>SwiftData, repository, sao lưu, cài đặt]
  PLAT[Platform<br/>camera, mở app ngân hàng, Face ID]
  DOM[ChiDomain package<br/>quy tắc nghiệp vụ thuần Swift]
  APP --> FEAT
  APP --> DATA
  APP --> PLAT
  FEAT --> DS
  FEAT --> DATA
  FEAT --> PLAT
  FEAT --> DOM
  DATA --> DOM
```

| Tầng | Được dùng | Không được dùng |
|---|---|---|
| `ChiDomain` | Foundation | SwiftUI, UIKit, SwiftData và mọi tầng khác |
| `Data` | ChiDomain, SwiftData | SwiftUI, Features, DesignSystem |
| `Platform` | UIKit, AVFoundation, Vision, LocalAuthentication | Features, Data |
| `DesignSystem` | SwiftUI, UIKit | ChiDomain, Data, Features |
| `Features` | Mọi tầng trừ App. Feature khác chỉ qua màn hình công khai của nó (7.6) | Ghi trực tiếp vào `ModelContext` |
| `App` | Tất cả | — |

`ChiDomain` là package nên quy tắc của nó được trình biên dịch kiểm tra. Các tầng còn lại cùng nằm trong app target, nên quy tắc được giữ bằng review.

## 7.4 Cấu trúc thư mục

```
apps/chiApp/
├─ chi.xcodeproj
├─ Config/Info.plist
├─ Packages/
│  └─ ChiDomain/                    Swift package, Swift 6, iOS 18 + macOS 15
│     ├─ Package.swift
│     ├─ Sources/ChiDomain/
│     │  ├─ Money/                  Money (Int64 VND), định dạng tiền (BR-FMT)
│     │  ├─ VietQR/                 Parser, CRC16, tra ngân hàng theo BIN (BR-QR)
│     │  ├─ Payment/                Nội dung chuyển khoản, ghi chú điền sẵn, dán QR/STK (BR-PAY)
│     │  ├─ Transactions/           Enum nguồn giao dịch; chuẩn hóa tìm kiếm (BR-TXN)
│     │  ├─ Categories/             Kiểm tra tên, 2 cấp, sắp xếp, gợi ý (BR-DM, BR-CAT)
│     │  ├─ Insights/               Kỳ thống kê, tổng hợp, so sánh (BR-STAT)
│     │  ├─ Budget/                 Mức cảnh báo (BR-BUD)
│     │  ├─ Recurring/              Tính ngày đến hạn (BR-REC)
│     │  └─ Export/                 Định dạng tệp sao lưu, ghi CSV (BR-BAK, BR-EXP)
│     └─ Tests/ChiDomainTests/
├─ chi/
│  ├─ App/                          ChiApp, RootView, AppDependencies, AppRouter, AppLifecycle, AppMessage
│  ├─ Features/                     Xem 7.5
│  │  └─ Shared/                    View dùng chung có biết kiểu ChiDomain: dòng giao dịch, số tiền
│  ├─ Data/
│  │  ├─ Schema/                    @Model, VersionedSchema, migration
│  │  ├─ Repositories/              TransactionRepository, CategoryRepository, PayeeRepository, RecurringRepository
│  │  ├─ Settings/                  SettingsStore (các khóa ở 3.3)
│  │  ├─ Backup/                    Sao lưu, khôi phục, xuất CSV
│  │  └─ Seed/                      Danh mục mặc định (3.5)
│  ├─ Platform/
│  │  ├─ QRScanning/                Quét camera, đọc QR từ ảnh
│  │  ├─ BankLaunch/                Protocol BankLauncher + bản cho VCB Digibank (P01)
│  │  └─ Biometrics/                Face ID / Touch ID
│  ├─ DesignSystem/                 Đã có, từ Dime
│  └─ Resources/                    Assets, banks.json
└─ chiTests/                        Test Data và luồng tích hợp, SwiftData trong bộ nhớ
```

## 7.5 Chia thư mục theo tính năng

**Vì sao không mỗi màn hình một thư mục:** nhiều màn hình đi chung một luồng và dùng chung trạng thái. W02 → W03 → ứng dụng ngân hàng là một luồng thanh toán. W05 và W07 cùng sửa một giao dịch. Năm màn hình danh mục cùng dùng `CategoryRepository` và quy tắc BR-DM. Tách mỗi màn hình một thư mục sẽ rải phần dùng chung ra nhiều nơi, và tạo nhiều thư mục chỉ có 1–2 file.

**Vì sao không chia theo loại file** (`Views/`, `ViewModels/`) như Dime: muốn sửa một tính năng phải mở nhiều thư mục. Thư mục `Views/` của Dime có file dài 2.400 dòng.

**Quy tắc:** mỗi tính năng một thư mục trong `chi/Features/`. Các file nằm phẳng trong thư mục đó. Khi một tính năng có hơn khoảng 8 file thì mới tách thư mục con theo màn hình. Component chỉ dùng trong tính năng đó đặt ở `Components/` của tính năng. Component dùng ở nhiều tính năng thì chuyển lên `DesignSystem` nếu chỉ nhận giá trị thuần, hoặc `Features/Shared/` nếu cần kiểu của ChiDomain (KT-07).

| Thư mục | Màn hình | File màn hình | Model | Dùng |
|---|---|---|---|---|
| `Home/` | W01 | `HomeScreen` | `HomeModel` | Insights, Budget (Domain), `TransactionRepository` |
| `Payment/` | W02, W03 | `ScannerScreen`, `PaymentPreviewScreen` | `ScannerModel`, `PaymentPreviewModel` | VietQR, `BankLauncher`, `CategorySuggester`, C01 |
| `Transactions/` | W05, W06, W07, C02 | `TransactionFormScreen`, `TransactionListScreen`, `TransactionDetailScreen`, `TransactionFilterSheet` | `TransactionFormModel`, `TransactionListModel` | Chuẩn hóa tìm kiếm, C01 |
| `Insights/` | W08, W08-01 | `InsightsScreen`, `CategoryInsightsScreen` | `InsightsModel` | Kỳ thống kê, tổng hợp |
| `Categories/` | W09-03, W09-04, W09-12, W09-13, C01 | `CategoryListScreen`, `CategoryEditorScreen`, `CategoryDeleteSheet`, `CategoryMergeSheet`, `CategoryPicker` | `CategoryListModel`, `CategoryEditorModel` | `CategoryRepository`, BR-DM |
| `Recurring/` | W09-05, W09-06 | `RecurringListScreen`, `RecurringEditorScreen` | `RecurringEditorModel` | `RecurringRepository`, BR-REC |
| `AppLock/` | W09-07, C03 | `SecuritySettingsScreen`, `LockScreen` | `AppLockModel` | `Biometrics` |
| `Settings/` | W09, W09-01, W09-02, W09-08, W09-09, W09-10, W09-11 | `SettingsScreen`, `BankAppScreen`, `MonthlyBudgetScreen`, `BackupScreen`, `ExportScreen`, `AppearanceScreen`, `AboutScreen` | `BackupModel` | `SettingsStore`, `Backup` |

Màn hình không có logic (W09, W09-01, W09-10, W09-11, W09-05) không cần model.

Ví dụ thư mục `Payment/`:

```
Features/Payment/
├─ ScannerScreen.swift              W02
├─ ScannerModel.swift
├─ PaymentPreviewScreen.swift       W03
├─ PaymentPreviewModel.swift        BR-PAY-01..05, BR-CAT-01..04
└─ Components/
   └─ RecipientCard.swift
```

## 7.6 Bên trong một tính năng

- **Màn hình** (`…Screen`, `…Sheet`) là SwiftUI view. Đầu file ghi mã màn hình và liên kết tài liệu: `/// W03 Xem trước chuyển khoản — docs/sd/02-screens.md`.
- **Model** (`…Model`) là `@Observable @MainActor final class`. Model giữ trạng thái màn hình, gọi Domain để tính và repository để ghi. Model nhận phụ thuộc qua `init`, nên test được bằng repository dùng SwiftData trong bộ nhớ và bản giả của `BankLauncher`, `Biometrics`.
- **Màn hình công khai:** feature khác chỉ được dùng màn hình công khai của một tính năng, không chạm vào model bên trong. Ví dụ W03, W05, W09-06 đều mở `CategoryPicker` (C01) của `Categories/`.
- Chỗ nào hiện thực quy tắc thì ghi mã quy tắc trong comment: `// BR-PAY-02: lưu giao dịch chờ trước khi mở ngân hàng`.

## 7.7 Điều hướng

| Thành phần | Vai trò |
|---|---|
| `RootView` | Tab bar của Dime (`CustomTabBar`) với 4 tab: Tổng quan, Giao dịch, Thống kê, Cài đặt; nút giữa mở W02 toàn màn hình |
| `NavigationStack` mỗi tab | Mỗi tab một `path`. Mọi tab dùng chung enum `AppRoute`, ví dụ `AppRoute.transactionDetail(id)`, vì W07 và W09-02 mở được từ nhiều tab |
| `AppRouter` (`@Observable`, ở App) | Giữ tab đang chọn, `path` của từng tab, màn hình toàn cục đang mở (W02). W06 mở từ W01, W08, W08-01 được push vào tab đang đứng bằng `AppRoute.transactions(filter)`, có nút quay lại; mỗi danh sách tự giữ bộ lọc, không chuyển tab |
| Lớp khóa | `LockScreen` (C03) phủ trên toàn bộ app khi cần (BR-LOCK) |

Sheet chỉ dùng trong một màn hình (C01, C02, W05 khi sửa) do màn hình đó tự mở bằng `.sheet`.

## 7.8 Dữ liệu và trạng thái

**Mô hình SwiftData.** Các lớp `@Model` có hậu tố `Record`: `TransactionRecord`, `CategoryRecord`, `PayeeRecord`, `RecurringExpenseRecord`. Hậu tố này tránh trùng với `SwiftUI.Transaction` (Dime đã gặp lỗi này) và phân biệt với kiểu trong Domain. Trường dữ liệu theo đúng [chương 3](03-data.md). Tiền là `Int64`.

**Đọc dữ liệu.**
- Danh sách đơn giản (W09-03, W09-05) dùng `@Query` ngay trong màn hình.
- Màn hình tổng hợp (W01, W08, W08-01) và W06 (có tìm kiếm) dùng model. Model lấy dữ liệu qua repository, chuyển thành giá trị thuần rồi đưa cho Domain tính.
- Repository là `@Observable` và có bộ đếm `revision`, tăng sau mỗi lần ghi. Model theo dõi bộ đếm này để tính lại, đáp ứng BR-STAT-08 mà không phụ thuộc thông báo nội bộ của SwiftData.

**Ghi dữ liệu.** Mỗi thao tác nghiệp vụ là một hàm repository, thay đổi xong mới gọi `save()` một lần, lỗi thì `rollback()`. Ví dụ:

| Hàm | Quy tắc |
|---|---|
| `TransactionRepository.recordPayment(…)` | BR-PAY-05: sau khi mở được ứng dụng ngân hàng, tạo giao dịch và tạo hoặc cập nhật người nhận |
| `CategoryRepository.delete(_:movingTo:)` | BR-DM-08, DI-03 |
| `CategoryRepository.merge(_:into:)` | BR-DM-10 |
| `CategoryRepository.restoreDefaults()` | BR-DM-14 |
| `RecurringRepository.generateDue(asOf:)` | BR-REC-01..03 |

**Giới hạn của SwiftData cần lưu ý.**
- Ràng buộc duy nhất nhiều cột (`bankBin`, `accountNumber`) và chỉ mục ở 3.8 cần `#Unique`, `#Index`, chỉ có từ iOS 18 (lý do của KT-01).
- `localizedStandardContains` bỏ dấu nhưng không coi `đ` như `d`. Tìm kiếm W06 (BR-TXN-06) nên lọc trên bộ nhớ: lấy giao dịch theo bộ lọc thời gian, danh mục bằng `#Predicate`, rồi lọc chữ bằng hàm chuẩn hóa trong Domain. 20.000 giao dịch vẫn lọc dưới vài chục mili giây.
- Nếu tổng hợp trên luồng chính không đạt mục tiêu 0,5 giây ở 1.6, chuyển sang `@ModelActor` chạy nền.

**Cài đặt** (khóa ở 3.3) lưu trong `UserDefaults` qua `SettingsStore`. Không dùng `@AppStorage` rải rác như Dime.

## 7.9 Vòng đời ứng dụng

Khi app khởi động hoặc trở lại foreground, `AppLifecycle` chạy theo thứ tự cố định:

```mermaid
sequenceDiagram
  participant S as Scene
  participant L as AppLifecycle
  participant R as RecurringRepository
  participant K as AppLock
  S->>L: active
  L->>R: generateDue(asOf: now) (BR-REC-01)
  L->>K: cần khóa? (BR-LOCK-01)
  K-->>L: đã mở khóa
```

Sinh chi phí định kỳ chạy trước vì không cần giao diện.

## 7.10 Lỗi, thông báo, log

- Lỗi nghiệp vụ là `enum` trong Domain, ví dụ `VietQRError.crcMismatch`. Tầng Features ánh xạ lỗi sang mã thông báo ở [chương 5](05-messages.md).
- `AppMessage` (ở App) là danh sách các mã `MSG-…` và câu chữ tiếng Việt, khớp 1–1 với chương 5. Sửa câu chữ thì sửa cả hai nơi.
- Chuỗi giao diện dùng String Catalog `Localizable.xcstrings`, chỉ tiếng Việt.
- Log dùng `os.Logger`. Số tài khoản ghi qua hàm che của Domain (`****1234`, BR-FMT-05) và đánh dấu `privacy: .private`. Không có SDK báo lỗi.

## 7.11 Kiểm thử

| Tầng | Cách test | Ví dụ |
|---|---|---|
| ChiDomain | Swift Testing, `swift test` trên macOS | Test vector VietQR ở 4.1, BR-STAT-02..07, mốc ngân sách 80/100%, ngày đến hạn 31/1 → 28/2 |
| Data | `chiTests`, SwiftData trong bộ nhớ | `recordPayment` tạo giao dịch và người nhận trong một lần ghi; xóa danh mục chuyển giao dịch; gộp danh mục có con; migration schema |
| Features | Test model với repository trong bộ nhớ và `BankLauncher` giả | W03 → ứng dụng ngân hàng: mở được thì ghi nhận, không mở được thì không ghi; Chuyển lại không tạo giao dịch mới; nội dung chuyển khoản theo BR-PAY-11 |
| Giao diện | Chụp màn hình simulator, thử trên iPhone thật | — |

Tên test ghi mã quy tắc để tra ngược: `@Test("BR-QR-02 CRC sai thì báo MSG-E03")`.

## 7.12 Tái sử dụng màn hình của Dime

Khi làm một màn hình, mở màn hình tương ứng của Dime trong `apps/dimeApp/app/dime/Views` để lấy bố cục, rồi viết lại trong thư mục tính năng với dữ liệu của chi.

| Màn hình chi. | Tham khảo trong Dime |
|---|---|
| RootView, tab bar | `HomeView` (khung tab), `CustomTabBar` (đã copy) |
| W01, W06 | `LogView` |
| W02, W03 | Không có, làm mới |
| W05 | `TransactionView` (bàn phím số đã copy) |
| W07 | Không có, dựng từ DesignSystem |
| W08, W08-01 | `InsightsView` |
| W09-02 | `BudgetView`, `NewBudgetView` |
| W09-03, W09-04 | `CategoryView` |
| W09 và màn hình con | `SettingsView`, `Settings Subviews/` (`SettingsAppearanceView`, `SettingsBackupsView`, `ExportPeriodSheet`) |
| C03 | `AppLockView` trong `HomeView.swift` |

Màn hình của Dime dùng `@FetchRequest` và `DataController`. Khi chuyển phải đổi sang `@Query` hoặc model và repository của chi. Không copy cả file.

## 7.13 Quy ước mã nguồn

- Mỗi file một kiểu chính, tên file trùng tên kiểu. Một file không nên dài quá khoảng 400 dòng. Màn hình lớn thì tách phần con thành view riêng trong `Components/`.
- Tiền luôn là `Money` / `Int64`. Chỉ đổi sang `Double` khi truyền vào component của DesignSystem cần `Double`.
- Thời gian lấy qua hàm `now` được truyền vào. Không gọi `Date()` trực tiếp trong Domain, để test được.
- `ChiDomain` dùng Swift 6. App target hiện để Swift 5 vì mã DesignSystem của Dime. Chuyển sang Swift 6 sau khi sửa xong các cảnh báo của DesignSystem.
- Không force unwrap trong Domain và Data.

## 7.14 Thứ tự dựng khung đề xuất

| Bước | Việc | Kiểm chứng |
|---|---|---|
| 1 | Tạo package `ChiDomain`: Money, VietQR, kỳ thống kê | `swift test` qua test vector ở 4.1 |
| 2 | Schema SwiftData, repository, dữ liệu khởi tạo | Test Data trong bộ nhớ |
| 3 | `RootView`, `AppRouter`, `AppLifecycle`, khóa ứng dụng | Chạy simulator, chuyển tab |
| 4 | Luồng thanh toán W02 → W03 → ngân hàng, cùng PoC P01 | Quét VietQR thật, mở VCB trên máy thật |
| 5 | Giao dịch W05, W06, W07 | Thêm, sửa, xóa, lọc, tìm "pho" ra "Phở" |
| 6 | Tổng quan W01, Thống kê W08 | Số liệu khớp với test BR-STAT |
| 7 | Danh mục W09-03 → W09-13, C01 | Test gộp, xóa, khôi phục |
| 8 | Cài đặt, sao lưu, xuất CSV, chi phí định kỳ | Sao lưu rồi khôi phục ra dữ liệu giống hệt |
