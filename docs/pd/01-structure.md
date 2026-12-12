# 1. Cấu trúc mã nguồn

Chương này cụ thể hóa [SD 7 — Kiến trúc](../sd/07-architecture.md) thành danh sách target, thư mục và file. Cột **Trạng thái** so với mã nguồn ngày 28/11/2026: *có* (giữ), *sửa* (đổi nội dung), *mới* (viết mới), *xóa* (bỏ khi xong bước ở [chương 7](07-implementation-plan.md)).

## 1.1 Target và package

| Thành phần | Loại | Ngôn ngữ | Nền tảng | Ghi chú |
|---|---|---|---|---|
| `chi` | App target | Swift 5 mode | iOS 18 (PD-1-01) | Bundle id `download.homelabx.chi` |
| `ChiDomain` | Swift package cục bộ `Packages/ChiDomain` | Swift 6, tools 6.0 | iOS 18, macOS 15 | Không import SwiftUI, UIKit, SwiftData |
| `ChiDomainTests` | Test target của package | Swift 6 | macOS | Swift Testing, chạy `swift test` |
| `ChiData` | Swift package cục bộ `Packages/ChiData` (PD-1-07) | Swift 6, tools 6.0 | iOS 18, macOS 15 | SwiftData, repository, cài đặt, sao lưu. Phụ thuộc `ChiDomain`, không import SwiftUI |
| `ChiDataTests` | Test target của `ChiData` | Swift 6 | macOS | Swift Testing, SwiftData trong bộ nhớ, chạy `swift test` |

| Mã | Quyết định |
|---|---|
| PD-1-01 | Nâng deployment target lên iOS 18 để dùng `#Unique`, `#Index` của SwiftData (SD KT-01). Đã chốt (Q01, 28/11/2026). Phương án dự phòng nếu phải hạ về iOS 17: bỏ `#Unique`/`#Index`, kiểm tra trùng (BIN, số tài khoản) trong `PayeeRepository` trước khi chèn, chấp nhận truy vấn chậm hơn |
| PD-1-02 | App target giữ Swift 5 mode cho tới khi sửa xong cảnh báo của mã DesignSystem từ Dime. Mã mới trong app vẫn viết theo kiểu Swift 6: `@MainActor` rõ ràng, kiểu `Sendable` khi qua ranh giới luồng |
| PD-1-07 | Data là package `ChiData` thay vì thư mục trong app target (quyết định lúc code, 28/11/2026). Lý do: trình biên dịch chặn Data import SwiftUI hay Features; test chạy bằng `swift test` trong vài giây, không cần simulator; không phải thêm target test vào `project.pbxproj` bằng tay. Đánh đổi: thêm một package |
| PD-1-08 | Không có mã debug trong app: không dữ liệu mẫu, không tham số khởi động, không màn hình xem thử component (yêu cầu 28/11/2026). Kiểm tra trên simulator bằng dữ liệu nhập tay, trên iPhone bằng VietQR thật |
| PD-1-03 | Không thêm thư viện bên thứ ba. Camera dùng AVFoundation, đọc QR từ ảnh dùng Vision, Face ID dùng LocalAuthentication |

## 1.2 Cây thư mục đích

```
apps/chiApp/
├─ chi.xcodeproj                         PBXFileSystemSynchronizedRootGroup: thêm file vào thư mục là vào target
├─ Config/Info.plist                     1.4
├─ Packages/ChiDomain/
│  ├─ Package.swift
│  ├─ Sources/ChiDomain/                 Chương 2
│  └─ Tests/ChiDomainTests/              Chương 6, nhóm T-DOM
├─ chi/
│  ├─ App/
│  ├─ Features/
│  ├─ Data/                              Chương 3
│  ├─ Platform/                          Chương 4
│  ├─ DesignSystem/                      Có, từ Dime. Không đổi trừ ChiStyle/CategoryStyle
│  └─ Resources/
   (Packages/ChiData/)                   Chương 3, nhóm T-DATA (PD-1-07)
```

## 1.3 Danh sách file

### ChiDomain

| File | Kiểu chính | Trạng thái | Quy tắc | Chương |
|---|---|---|---|---|
| `Money/Money.swift` | `Money` | có | BR-FMT-01, 02 | 2.2 |
| `Money/AmountExpression.swift` | `AmountExpression` | có | Bàn phím số W03/W05 | 2.2 |
| `Models/Enums.swift` | `TransactionSource`, `Frequency`, `CategorySortMode`, `Appearance` | có | SD 3.4 | 2.3 |
| `Models/Items.swift` | `CategoryItem`, `Bank`, `PayeeItem`, `TransactionItem`, `RecurringItem`, `VietQRPayload` | sửa: thêm `createdAt`, `recurringID`, `bankAppID` cho `TransactionItem`; `lastPaidAt` cho `PayeeItem` | SD 3.3 | 2.3 |
| `Formatting/DisplayFormat.swift` | `DisplayFormat`, `Calendar.chi` | có | BR-FMT-03..06 | 2.2 |
| `VietQR/VietQREncoder.swift` | `VietQREncoder` | có | BR-QR-02, BR-PAY-02 | 2.4 |
| `VietQR/VietQRParser.swift` | `VietQRParser`, `VietQRError` | mới | BR-QR-01..09 | 2.4 |
| `VietQR/TLV.swift` | `TLV` | mới | BR-QR-03 | 2.4 |
| `Payment/TransferContent.swift` | `TransferContent` | có | BR-PAY-11 | 2.5 |
| `Payment/PayeeHistory.swift` | `PayeeHistory` | có | BR-PAY-12 | 2.5 |
| `Payment/PastedRecipient.swift` | `PastedRecipient` | mới | W02 "Dán QR/STK" | 2.5 |
| `Insights/StatsPeriod.swift` | `StatsPeriod` | có | BR-STAT-02, 04 | 2.6 |
| `Insights/CategoryTotal.swift` | `CategoryTotal` | có | BR-STAT-06, 09 | 2.6 |
| `Insights/Insights.swift` | `Insights` | mới | BR-STAT-01, 03, 05..07, 09, 10 | 2.6 |
| `Budget/BudgetStatus.swift` | `BudgetStatus` | mới | BR-BUD-02, 03 | 2.7 |
| `Categories/CategoryRules.swift` | `CategoryRules`, `CategoryRuleError` | mới | BR-DM-01, 04, 05, 08..10, DI-06..09 | 2.8 |
| `Categories/CategorySorter.swift` | `CategorySorter` | mới | BR-DM-12 | 2.8 |
| `Categories/CategorySuggester.swift` | `CategorySuggester` | mới | BR-CAT-02, 03, BR-DM-11 | 2.8 |
| `Categories/DefaultCategories.swift` | `DefaultCategories` | mới | SD 3.5, BR-DM-14 | 2.8 |
| `Recurring/RecurringSchedule.swift` | `RecurringSchedule` | mới | BR-REC-01, 03, 04 | 2.9 |
| `Transactions/SearchText.swift` | `SearchText` | mới | BR-TXN-06 | 2.10 |
| `Transactions/TransactionFilter.swift` | `TransactionFilter` | mới (chuyển từ app) | BR-TXN-07, 08 | 2.10 |
| `Export/BackupFile.swift` | `BackupFile` | mới | BR-BAK-01, 02, 04 | 2.11 |
| `Export/CSVExport.swift` | `CSVExport` | mới | BR-EXP-01..04 | 2.11 |

### App

| File | Kiểu chính | Trạng thái | Trách nhiệm |
|---|---|---|---|
| `ChiApp.swift` | `ChiApp` | sửa | Tạo `AppDependencies`, gắn `modelContainer`, đưa phụ thuộc vào `.environment` |
| `AppDependencies.swift` | `AppDependencies` | mới | Giữ `ModelContainer`, các repository, `SettingsStore`, dịch vụ Platform (1.5) |
| `AppLifecycle.swift` | `AppLifecycle` | mới | Chạy việc khi khởi động và trở lại foreground (4.6) |
| `RootView.swift` | `RootView` | sửa | Bỏ `MockStore`, nhận `AppLifecycle` |
| `AppRouter.swift` | `AppRouter`, `AppRoute`, `AppTab` | có | Điều hướng (SD 7.7) |
| `AppMessage.swift` | `AppMessage`, `AppConfirmation` | sửa | Thêm ánh xạ từ lỗi Domain/Data (5.1) |
| `ChiTabBar.swift` | `ChiTabBar` | có | |

### Data

| File | Kiểu chính | Trạng thái | Chương |
|---|---|---|---|
| `Schema/ChiSchemaV1.swift` | `ChiSchemaV1` (`VersionedSchema`), `TransactionRecord`, `PayeeRecord`, `CategoryRecord`, `RecurringExpenseRecord` | mới | 3.2 |
| `Schema/ChiMigrationPlan.swift` | `ChiMigrationPlan` | mới | 3.2 |
| `Schema/RecordMapping.swift` | `extension …Record { var item: …Item }` | mới | 3.3 |
| `Repositories/RepositoryError.swift` | `RepositoryError` | mới | 3.4 |
| `Repositories/TransactionRepository.swift` | `TransactionRepository` | mới | 3.5 |
| `Repositories/CategoryRepository.swift` | `CategoryRepository` | mới | 3.6 |
| `Repositories/PayeeRepository.swift` | `PayeeRepository` | mới | 3.7 |
| `Repositories/RecurringRepository.swift` | `RecurringRepository` | mới | 3.8 |
| `Settings/SettingsStore.swift` | `SettingsStore` | mới | 3.9 |
| `Seed/Seeder.swift` | `Seeder` | mới | 3.9 |
| `Backup/BackupService.swift` | `BackupService` | mới | 3.10 |
| `Backup/CSVExporter.swift` | `CSVExporter` | mới | 3.10 |
| `BankDirectory.swift` | `BankDirectory` | có | 3.11 |

### Platform

| File | Kiểu chính | Trạng thái | Chương |
|---|---|---|---|
| `QRScanning/QRScannerView.swift` | `QRScannerView` (`UIViewRepresentable`) | mới | 4.2 |
| `QRScanning/QRScannerController.swift` | `QRScannerController` | mới | 4.2 |
| `QRScanning/QRImageReader.swift` | `QRImageReader` | mới | 4.2 |
| `QRScanning/CameraPermission.swift` | `CameraPermission` | mới | 4.2 |
| `BankLaunch/BankLauncher.swift` | `PaymentApp`, `PaymentApps`, `BankLauncher` | sửa: thêm `transferURL` (4.3) | 4.3 |
| `BankLaunch/BankHandoff.swift` | `BankHandoff` | có | 4.3 |
| `Biometrics/Biometrics.swift` | `Biometrics` | mới (tách từ `AppLock`) | 4.5 |
| `Logging/Log.swift` | `Log` | mới | 4.7 |

### Features

| Thư mục | Màn hình (có) | Model (mới) | Chương |
|---|---|---|---|
| `Home/` | `HomeScreen` | `HomeModel` | 5.2 |
| `Payment/` | `ScannerScreen` (+ `PaymentFlowView`), `PaymentPreviewScreen` | `ScannerModel`, `PaymentPreviewModel` | 5.3, 5.4 |
| `Transactions/` | `TransactionListScreen`, `TransactionFilterSheet`, `TransactionDetailScreen`, `TransactionFormScreen` | `TransactionListModel`, `TransactionFormModel` | 5.5–5.7 |
| `Insights/` | `InsightsScreen`, `CategoryInsightsScreen` | `InsightsModel` | 5.8 |
| `Categories/` | `CategoryListScreen`, `CategoryEditorScreen`, `CategoryDeleteSheet` (+ `CategoryMergeSheet`), `CategoryPicker`, `CategoryQuickGrid` | `CategoryListModel`, `CategoryEditorModel` | 5.10 |
| `Recurring/` | `RecurringListScreen` (+ editor) | `RecurringEditorModel` | 5.11 |
| `AppLock/` | `LockScreen`, `SecuritySettingsScreen` | `AppLock` (sửa thành model thật) | 5.9 |
| `Settings/` | `SettingsScreen`, `BankAppScreen`, `BackupScreen` (+ `ExportScreen`), `MonthlyBudgetScreen`, `AppearanceScreen`, `AboutScreen` | `BackupModel` | 5.12 |
| `Shared/` | `TransactionRow`, `MoneyText`, `AmountEntryCard`, `AmountCalculatorPad`, `NoteCard`, `TransactionDisplay` | — | 5.1 |

`Features/Transactions/TransactionFilter.swift` đã chuyển sang `ChiDomain` (2.10). Đã xóa: `Mock/`, `Gallery/`, `DebugLaunch.swift`, dữ liệu mẫu (S9), cùng component, ảnh và font của Dime không màn hình nào dùng.

## 1.4 Info.plist

| Khóa | Giá trị | Lý do |
|---|---|---|
| `NSCameraUsageDescription` | "chi. dùng camera để quét mã VietQR." | W02 (mới) |
| `NSFaceIDUsageDescription` | "chi. dùng Face ID để khóa ứng dụng." | BR-LOCK-03 (mới) |
| `LSApplicationQueriesSchemes` | `vietcombankmobile`, `momo` | `canOpenURL` (có) |
| `ITSAppUsesNonExemptEncryption` | `NO` | Không mã hóa riêng |

Không cần quyền đọc thư viện ảnh: `PhotosPicker` chạy ngoài tiến trình của app.

## 1.5 Tiêm phụ thuộc

| Mã | Quyết định |
|---|---|
| PD-1-04 | **Đã hiện thực:** `DataStack` (trong ChiData) gom container, repository và `SettingsStore`; `ChiApp` tạo một `DataStack` rồi bọc trong `AppData` (PD-5-06). Trước đó dự kiến: một `AppDependencies` tạo một lần trong `ChiApp`. Không dùng singleton toàn cục, trừ `BankDirectory.shared` (dữ liệu tĩnh) |
| PD-1-05 | Repository và `SettingsStore` đưa vào view bằng `.environment(...)` (đều là `@Observable`). Model của màn hình nhận repository qua `init`, do màn hình tạo bằng `@State` |
| PD-1-06 | Dịch vụ Platform có thể thay trong test được khai báo bằng protocol nhỏ: `BankHandoffing`, `Biometric`. Các dịch vụ khác dùng thẳng kiểu cụ thể |

```swift
@MainActor
final class AppDependencies {
    let container: ModelContainer
    let settings: SettingsStore
    let transactions: TransactionRepository
    let categories: CategoryRepository
    let payees: PayeeRepository
    let recurring: RecurringRepository
    let backup: BackupService
    let bankHandoff: any BankHandoffing
    let biometrics: any Biometric
    let lock: AppLock                 // 5.9
    let lifecycle: AppLifecycle       // 4.6

    /// `inMemory` cho test và Preview. Lỗi tạo container ở bản thật là lỗi không phục hồi được: ghi log rồi dừng app.
    init(inMemory: Bool = false, defaults: UserDefaults = .standard, now: @escaping () -> Date = Date.init)
}
```

Thứ tự trong `init`: tạo `ModelContainer(for: ChiSchemaV1.models, migrationPlan: ChiMigrationPlan.self)`; tạo `SettingsStore(defaults)`; tạo repository dùng chung `container.mainContext`; chạy `Seeder.seedIfNeeded` (3.9); tạo `AppLock(settings:biometrics:)` rồi `AppLifecycle(recurring:lock:now:)`.

## 1.6 Quy ước

- Theo [SD 7.13](../sd/07-architecture.md#713-quy-ước-mã-nguồn). Thêm:
- Kiểu Domain hậu tố `Item` (giá trị thuần), kiểu SwiftData hậu tố `Record`, model màn hình hậu tố `Model`, màn hình hậu tố `Screen`/`Sheet`.
- Hàm Domain nhận `now: Date` và `calendar: Calendar = .chi` khi cần thời gian; không gọi `Date()` bên trong.
- Repository không trả `…Record` ra ngoài; luôn trả `…Item` hoặc kiểu hiển thị.
- Không `try!`, không force unwrap ngoài test.
- Chuỗi hiển thị bằng tiếng Việt, đặt trong view hoặc `AppMessage`; Domain chỉ chứa chuỗi khi quy tắc định nghĩa chuỗi (ví dụ BR-FMT).
