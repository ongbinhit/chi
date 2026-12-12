# 5. Features

Thư mục `chi/Features`. Màn hình giữ nguyên bố cục mockup hiện tại (đã duyệt); chương này thay nguồn dữ liệu `MockStore` bằng model và repository, và đặc tả hành vi.

## 5.1 Quy ước chung

### Model

| Mã | Quyết định |
|---|---|
| PD-5-06 | **Đã hiện thực (28/11/2026):** một `AppData` (`@Observable`, ở App) thay `MockStore`, giữ gần như cùng API cho màn hình, đọc ghi qua repository của ChiData và tính bằng ChiDomain. Mọi hàm đọc chạm `DataChanges.revision`, nên màn hình nào đọc dữ liệu cũng tự vẽ lại sau mỗi lần ghi (BR-STAT-08) mà không cần `refresh()`. Hàm ghi ném `RepositoryError`; màn hình gọi `router.show(error:)`. Model riêng (PD-5-01, 02) chỉ viết khi một màn hình có luồng đủ phức tạp, hiện chưa có. Lý do: tránh viết lại 20 màn hình đã duyệt, theo coding.md "tránh trừu tượng thừa" |
| PD-5-01 | Model là `@MainActor @Observable final class`, màn hình giữ bằng `@State`, tạo trong `init` của màn hình từ phụ thuộc lấy qua `@Environment` |
| PD-5-02 | Dữ liệu tổng hợp tính lại trong `refresh()`. Màn hình gọi `.task(id: RefreshKey(...)) { model.refresh() }` với `RefreshKey` gồm `revision` của các repository liên quan, kỳ đang xem và các bộ lọc (BR-STAT-08) |
| PD-5-03 | Giao dịch đưa ra giao diện dưới dạng `TransactionDisplay` dựng bằng `TransactionDisplay.make(_:categories:payees:)`: tên (BR-FMT-04), danh mục và cha (BR-FMT-06), người nhận, ngân hàng |
| PD-5-04 | Thông báo nổi (toast) đi qua `AppRouter.show(_:)`. Màn hình nằm trong modal toàn màn hình (W02, W03) hiện lỗi tại chỗ vì toast của `RootView` bị modal che |

### Ánh xạ lỗi → thông báo

`AppMessage` có các hàm tạo:

| Nguồn | Giá trị | Thông báo |
|---|---|---|
| `VietQRError` | `.notVietQR` / `.crcMismatch`, `.malformed` / `.cardNotSupported` / `.unsupportedCurrency` | MSG-E02 / MSG-E03 / MSG-E04 / MSG-E05 |
| `BankHandoff.Outcome` | `.notInstalled(name)` / `.failed(name)` | MSG-E07 / MSG-E08 (thay "VCB Digibank" bằng tên ứng dụng) |
| `RepositoryError` | `.invalidAmount` / `.futureDate` / `.saveFailed` / `.notFound` | MSG-E09 / MSG-E15 / MSG-E18 / không hiện, đóng màn hình |
| `CategoryRuleError` | `.duplicateName(n)` / `.lastVisible` / `.hasChildren(n)` | MSG-E11 / MSG-E16 / MSG-E17 |
| `BackupError` | `.invalidFile` / `.newerVersion` | MSG-E12 / MSG-E13 |
| `BudgetStatus.Threshold` | `.eightyPercent` / `.exceeded` | MSG-I03 / MSG-I04 (thay MSG-I01) |

## 5.2 W01 Tổng quan — `HomeModel`

| Thuộc tính | Nguồn |
|---|---|
| `monthTotal: Money` | `Insights.total` tháng hiện tại (BR-STAT-01) |
| `changePercent: Int?` | So với `StatsPeriod.previousComparable(now:)` (BR-STAT-03, 04) |
| `thisMonth`, `lastMonth: [(day, total)]` | `Insights.cumulativeByDay` (W01 mục 3) |
| `budget: BudgetStatus?` | nil khi chưa đặt ngân sách (W01 mục 4) |
| `recent: [TransactionDisplay]` | `transactions.recent(limit: 5)` (W01 mục 6) |
| `isEmpty: Bool` | Chưa có giao dịch nào |

| Thao tác | Xử lý |
|---|---|
| Thêm khoản chi | Sheet W05 `.add` |
| Xem tất cả | `router.push(.transactions(.default))` |
| Chạm ngân sách | `router.push(.monthlyBudget)` |
| Chạm giao dịch | `router.push(.transactionDetail(id))` |

## 5.3 W02 Quét QR — `ScannerModel`

| Thuộc tính | Ý nghĩa |
|---|---|
| `permission: CameraPermission.Status` | Quyết định hiện camera hay MSG-E01 |
| `error: AppMessage?` | Hiện dưới khung ngắm, tự ẩn sau 3 giây |
| `isTorchOn: Bool` | |
| `pendingAccountNumber: String?` | Có giá trị → mở C05 chọn ngân hàng |

| Sự kiện | Xử lý |
|---|---|
| Xuất hiện | `notDetermined` → `request()`. `denied` → MSG-E01 + nút "Mở Cài đặt"; ba nút dưới vẫn dùng được |
| Camera đọc được chuỗi | `VietQRParser.parse`. Thành công → rung nhẹ, dừng camera, `onScan(payload)` → W03. Lỗi → `error` (PD-4-06 chống lặp) |
| Chọn ảnh | `QRImageReader.codes`; xử lý như SD W02 (4.2) |
| Dán QR/STK | `PastedRecipient.parse`: `.qr` → như camera; `.accountNumber` → `pendingAccountNumber`; nil → MSG-E02 |
| C05 chọn ngân hàng xong | `onScan(VietQRPayload(bankBin: bank.bin, accountNumber: account))` → W03 như QR tĩnh |
| Ghi tay | Sheet W05 `.add` trên W02; lưu xong đóng cả modal (`onSaved`) |
| Đóng | `router.isScanning = false` |

**C05 Chọn ngân hàng** (đã duyệt, SD 2.4 C05). Sheet danh sách 76 ngân hàng của `BankDirectory` (logo, tên viết tắt, tên đầy đủ), ô tìm kiếm dùng `SearchText`, ngân hàng của W09-01 ở đầu.

## 5.4 W03 Xem trước chuyển khoản — `PaymentPreviewModel`

```swift
@MainActor @Observable
final class PaymentPreviewModel {
    let payload: VietQRPayload
    let amount = AmountInput()          // Có sẵn ở Features/Shared
    var categoryID: UUID?
    var note: String = ""
    var savePayee = true
    private(set) var isOpening = false
    private(set) var openError: AppMessage?
    var showsErrors = false

    init(payload: VietQRPayload, transactions: TransactionRepository, categories: CategoryRepository,
         payees: PayeeRepository, settings: SettingsStore, handoff: any BankHandoffing, now: @escaping () -> Date)

    var payee: PayeeItem? { get }        // BR-CAT-01
    var bank: Bank? { get }
    var holderName: String? { get }      // payload.recipientName ?? payee?.qrName (W03 mục 3)
    var quickPicks: [CategoryItem] { get }   // CategorySuggester.quickPicks
    var isValid: Bool { get }            // BR-PAY-01

    func load()
    func proceed() async -> Bool         // true = đã ghi nhận, đóng modal
}
```

**`load()`** (một lần):
1. `amount.load(payload.amount?.dong)`: không có số tiền thì mở bàn phím số.
2. `categoryID = CategorySuggester.preselected(payee:categories:)` (BR-CAT-02).
3. `note = PaymentPrefill.note(qrContent: payload.transferContent, lastNote: payee?.rememberCategory == true ? PayeeHistory.lastNote(...) : nil)` (BR-PAY-12).

**`proceed()`** (BR-PAY-01..05, 11):
1. `isValid` sai → `showsErrors = true`, trả `false`.
2. `isOpening = true`, `openError = nil`.
3. `content = TransferContent.make(from: note)`; `code = VietQREncoder.payload(bankBin:accountNumber:amount:content:)`.
4. `outcome = await handoff.open(PaymentApps.ordered(defaultBankCode: bank của settings.defaultBankBin), payload: code, accountNumber:)`.
5. Không phải `.opened` → `openError` (MSG-E07/E08), `isOpening = false`, trả `false`.
6. `before = Insights.total(tháng hiện tại)`; `transactions.recordPayment(PaymentInput(..., bankAppID: appID, savePayee:))`; `after = before + amount`.
7. Thông báo: `BudgetStatus.crossed(before:after:budget:)` → MSG-I03/I04, không thì MSG-I01.
8. Trả `true`; màn hình đặt `router.isScanning = false`.
9. Bước 6 lỗi (rất hiếm, ứng dụng ngân hàng đã mở) → ghi log, `router.show(.saveFailed)` để người dùng thấy khi quay lại.

Màn hình: hàng người nhận (logo; chủ TK hoặc "Mã QR không có tên chủ TK"; "STK …" chạm để sao chép, MSG-I06; tên đầy đủ ngân hàng; nút "✓ Lưu"), số tiền lớn ở giữa, lưới 5 ô + "Xem thêm" (C01 ngữ cảnh `.payment`), ghi chú 1–2 dòng, nút Tiếp tục (mờ khi `!isValid || isOpening`), `openError` ngay trên nút.

## 5.5 W06 Giao dịch — `TransactionListModel`

| Thuộc tính | Ý nghĩa |
|---|---|
| `filter: TransactionFilter` | Tab: mặc định tháng này. Push từ W01/W08/W08-01: bộ lọc truyền vào (`AppRoute.transactions(filter)`) |
| `search: String` | Ô tìm kiếm |
| `days: [(day: Date, items: [TransactionDisplay])]` | Nhóm theo ngày `Calendar.chi`, mới nhất trước (BR-TXN-07) |
| `total: Money`, `count: Int` | Tổng các giao dịch đang hiện (W06 mục 3) |

**`refresh()`**:
1. `items = transactions.items(in: filter.interval(now))`.
2. Giữ giao dịch có `filter.matchesCategory(categoryID, categories:)` (BR-TXN-08, `directCategoryID`).
3. Dựng `TransactionDisplay`, kèm chuỗi tìm kiếm đã chuẩn hóa một lần (tên hiển thị, `title`, `transferContent`, `note`).
4. `search` khác rỗng → `SearchText.matches` (BR-TXN-06).
5. Nhóm theo ngày, tính tổng.

| Thao tác | Xử lý |
|---|---|
| Vuốt Xóa | MSG-C01 → `transactions.delete` |
| Bộ lọc | C02 chỉnh bản sao của `filter`; Áp dụng thì gán lại |
| Không có kết quả | "Không có giao dịch phù hợp" + "Xóa bộ lọc" (`filter = .default`, `search = ""`) |

## 5.6 W07 Chi tiết giao dịch

Không có model riêng (SD 7.5); màn hình gọi repository.

| Thao tác | Xử lý |
|---|---|
| Hiện | `transactions.item(id)`; nil → "Giao dịch không còn tồn tại" |
| Đổi danh mục | C01 (ngữ cảnh `.general`, vẫn hiện danh mục ẩn đang gán) → `transactions.update(id, with: …categoryID mới)` (BR-CAT-05) |
| Chuyển lại | Chỉ giao dịch QR có người nhận. `VietQREncoder.payload(bankBin:accountNumber:amount: item.amount, content: item.transferContent)` → `handoff.open` (BR-PAY-08). Không ghi gì. Lỗi → MSG-E07/E08 |
| Sao chép số tài khoản | MSG-I06 |
| Sửa | Sheet W05 `.edit(id)` |
| Xóa bản ghi | MSG-C01 → `transactions.delete` → đóng màn hình |

## 5.7 W05 Thêm / sửa khoản chi — `TransactionFormModel`

```swift
@MainActor @Observable
final class TransactionFormModel {
    enum Mode: Equatable { case add, edit(UUID) }
    let amount = AmountInput()
    var date: Date
    var categoryID: UUID?
    var note: String
    var showsErrors = false
    var isValid: Bool { get }          // Số tiền hợp lệ, đã chọn danh mục
    var hasChanges: Bool { get }       // MSG-C06 khi Hủy

    func load()                        // .edit: ghép title + note vào note (BR-FMT-04)
    func save() throws(RepositoryError) -> AppMessage?   // Thông báo cần hiện, nil nếu không
}
```

`save()`:
1. `date > now` → `.futureDate` (MSG-E15). Giao diện đã chặn bằng `DatePicker(in: ...now)`.
2. `.add` → `addManual`; `.edit` → `update` (ghi `title = nil`).
3. Chỉ `.add` và ngày thuộc tháng hiện tại: tính ngưỡng ngân sách như W03 bước 6–7 → MSG-I03/I04, không thì MSG-I01. `.edit` không hiện thông báo.

## 5.8 W08, W08-01 Thống kê — `InsightsModel`

| Thuộc tính | Nguồn |
|---|---|
| `kind: StatsPeriod.Kind`, `period: StatsPeriod` | Mặc định tháng hiện tại. Kỳ tùy chọn thì `kind = .custom` (không mục nào sáng) |
| `total`, `changePercent` | BR-STAT-01, 03, 04 |
| `rows: [CategoryTotal]` | `Insights.topLevelTotals` (W08) hoặc `childTotals` (W08-01) |
| `top: CategoryTotal?` | `rows.first` (BR-STAT-07) |
| `trend: [TrendBucket]` | BR-STAT-05 |

| Thao tác | Xử lý |
|---|---|
| ‹ › | `period.shifted(by: ±1)`; › mờ khi kỳ sau bắt đầu sau `now` |
| Chạm nhãn kỳ | Sheet chọn khoảng: mở sẵn ngày đầu đến ngày cuối của kỳ đang xem, ngày cuối không quá hôm nay |
| Danh mục có con | `router.push(.categoryInsights(id, period))` |
| Danh mục không con / con / "(chung)" | `router.push(.transactions(filter))` với kỳ và `categoryIDs` hoặc `directCategoryID` |

## 5.9 Khóa ứng dụng — `AppLock`

```swift
@MainActor @Observable
final class AppLock {
    private(set) var isLocked: Bool
    init(settings: SettingsStore, biometrics: any Biometric)
    func lockIfNeeded(afterBackground: TimeInterval?)   // nil = khởi động
    func unlock() async                                 // C03
    func setEnabled(_ on: Bool) async -> AppMessage?    // W09-07
}
```

| Hàm | Xử lý |
|---|---|
| `lockIfNeeded` | `appLockEnabled` và (khởi động hoặc nền ≥ 60 giây) → `isLocked = true` (BR-LOCK-01) |
| `unlock` | `availability() == .none` → tắt khóa, `isLocked = false`, MSG-E14 (BR-LOCK-04). Ngược lại `authenticate`; thành công → `isLocked = false` |
| `setEnabled(true)` | `.none` → giữ tắt, MSG-E14. Ngược lại xác thực một lần; thành công mới bật |
| `setEnabled(false)` | Tắt ngay |

C03 tự gọi `unlock()` khi xuất hiện. Không hiển thị dữ liệu chi tiêu dưới lớp khóa.

## 5.10 Danh mục

### C01 `CategoryPicker`

| Ngữ cảnh | Nhóm đề xuất | Danh mục hiện |
|---|---|---|
| `.payment(payeeID)` (W03) | `CategorySuggester.suggestions` | Hiển thị (DI-09) |
| `.general` (W05, W07, W09-06) | Không | Hiển thị + danh mục đang chọn dù đã ẩn (BR-DM-05) |
| `.target(excluding:)` (W09-12, W09-13) | Không | `deleteTargets` hoặc `mergeTargets` |

Ô tìm kiếm dùng `SearchText`. Danh mục cấp 1 có con: chạm mở hàng con với ô đầu "{cha} (chung)" (BR-TXN-09).

### W09-03 `CategoryListModel`

| Thao tác | Xử lý |
|---|---|
| Đổi chế độ sắp xếp | `settings.categorySortMode` |
| Kéo thả | Chỉ chế độ thủ công → `categories.move` |
| Ẩn / hiện | `setHidden` (MSG-E16) |
| Xóa | `CategoryRules.deleteDecision`: `.confirmDelete` → MSG-C03 → `delete`; `.chooseTargetOrHide` → W09-12; còn con → MSG-E17 |
| W09-12 chọn đích | `delete(_:movingTo:)`. Chọn "Ẩn thay vì xóa" → `setHidden(true)` |
| Gộp (W09-13) | Chọn đích (C01 `.target`) → MSG-C07 với số giao dịch → `merge` → MSG-I07 |
| Khôi phục mặc định | MSG-C08 → `restoreDefaults` → MSG-I08 |

### W09-04 `CategoryEditorModel`

`name` (tối đa 30, đếm ký tự khi nhập), `parentID` (chỉ danh mục cấp 1 không phải chính nó; danh mục đang có con thì khóa ô này), `iconKey` (bộ biểu tượng của `CategoryStyle`), `colorKey` (12 màu), `isFavorite`. Lưu → `categories.save` (MSG-E11). Hủy khi có thay đổi → MSG-C06.

## 5.11 W09-05, W09-06 Chi phí định kỳ — `RecurringEditorModel`

Danh sách dùng `recurring.all()`, công tắc bật tắt → `setActive`. Editor: tên (1–50), số tiền (bàn phím số, MSG-E09), danh mục (C01 `.general`), chu kỳ, ngày bắt đầu, ghi chú; Lưu → `recurring.save`; Xóa → xác nhận → `delete` (DI-05). Chân danh sách: "Đến hạn, chi. tự ghi nhận một khoản chi."

## 5.12 Cài đặt

| Màn hình | Xử lý |
|---|---|
| W09 | Hàng "Ngân hàng" hiện tên ứng dụng đang chọn |
| W09-01 | Chọn Vietcombank hoặc MoMo → `settings.defaultBankBin` = BIN tương ứng trong `banks.json` (`970436`, `971025`) |
| W09-02 | Nhập ngân sách (MSG-E09) → `settings.monthlyBudget`; "Bỏ ngân sách" → nil |
| W09-07 | Công tắc → `AppLock.setEnabled` |
| W09-08 `BackupModel` | Tạo: MSG-C05 → `backup.makeBackup` → Share sheet. Khôi phục: `fileImporter(.json)` → `backup.read` (MSG-E12/E13) → MSG-C04 với ngày tạo → `backup.restore` → MSG-I05 |
| W09-09 | Khoảng thời gian (có sẵn hoặc tùy chọn) → `CSVExporter.export` → Share sheet |
| W09-10 | `settings.appearance`; `RootView` áp `preferredColorScheme` |
| W09-11 | Phiên bản, build từ `Bundle.main`; nội dung tĩnh. Giấy phép: Q17 |

## 5.13 Gắn phụ thuộc vào cây view

```swift
// ChiApp
WindowGroup {
    RootView(lifecycle: deps.lifecycle)
        .environment(deps.transactions)
        .environment(deps.categories)
        .environment(deps.payees)
        .environment(deps.recurring)
        .environment(deps.settings)
        .environment(deps.lock)
        .environment(router)
        .environment(\.bankHandoff, deps.bankHandoff)    // EnvironmentKey cho protocol
}
.modelContainer(deps.container)
```

`RootView` gọi `lifecycle.handle(scenePhase)` trong `.onChange(of: scenePhase)` và một lần ở `.task`.
