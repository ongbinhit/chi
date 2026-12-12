# 3. Data

Thư mục `chi/Data`. Thay `MockStore` bằng SwiftData và repository. Tầng này dùng `ChiDomain` và SwiftData, không import SwiftUI.

## 3.1 Nguyên tắc

| Mã | Quyết định |
|---|---|
| PD-3-01 | Một `ModelContainer` cho cả app, tạo trong `AppDependencies` (1.5). Tệp lưu ở thư mục mặc định của SwiftData trong Application Support, có Data Protection mặc định của iOS (`completeUntilFirstUserAuthentication`) |
| PD-3-02 | Repository là `@MainActor @Observable final class`, dùng chung `container.mainContext`. Dữ liệu dự kiến ≤ 20.000 giao dịch nên chạy trên luồng chính đủ nhanh (SD 1.6). Đo ở S5; chậm hơn 0,5 giây mới chuyển phần tổng hợp sang `@ModelActor` |
| PD-3-03 | Không dùng quan hệ (`@Relationship`) của SwiftData. Khóa ngoại lưu dạng `UUID`; ràng buộc DI-02..07 do repository giữ. Lý do: `#Predicate` trên quan hệ tùy chọn hay lỗi, và ánh xạ sang `…Item` (có sẵn khóa `UUID`) đơn giản hơn |
| PD-3-04 | Mỗi thao tác nghiệp vụ là một hàm repository: kiểm tra → thay đổi → `try context.save()` một lần. Lỗi ở bất kỳ bước nào → `context.rollback()` rồi ném `RepositoryError`. `autosaveEnabled = false` |
| PD-3-05 | **Đã hiện thực:** một `DataChanges.revision` dùng chung cho mọi repository, tăng sau mỗi lần ghi thành công (thao tác danh mục cũng đổi giao dịch, nên một bộ đếm đơn giản và đúng hơn mỗi repository một bộ đếm). Repository không cần `@Observable`. Trước đó dự kiến: repository có `private(set) var revision: Int`, tăng sau mỗi lần ghi thành công. Model màn hình đọc `revision` trong hàm tính để Observation tự tính lại (BR-STAT-08) |
| PD-3-06 | Repository không trả `…Record` ra ngoài. Đọc trả `…Item`; giao diện không giữ tham chiếu tới đối tượng SwiftData |
| PD-3-07 | Enum lưu bằng `rawValue` (`String`) để dùng được trong `#Predicate` |

## 3.2 Schema

```swift
enum ChiSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] {
        [TransactionRecord.self, PayeeRecord.self, CategoryRecord.self, RecurringExpenseRecord.self]
    }
}

enum ChiMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [ChiSchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}
```

```swift
@Model final class TransactionRecord {
    #Index<TransactionRecord>([\.occurredAt], [\.categoryID, \.occurredAt], [\.payeeID, \.occurredAt])
    #Unique<TransactionRecord>([\.id])
    var id: UUID
    var amount: Int64                 // DI-01: > 0
    var title: String?                // Bản ghi cũ; W05 luôn ghi nil
    var occurredAt: Date
    var sourceRaw: String             // TransactionSource.rawValue
    var categoryID: UUID              // DI-03
    var payeeID: UUID?                // DI-02
    var transferContent: String?      // ≤ 25, BR-PAY-11
    var note: String?                 // ≤ 200
    var bankAppID: String?
    var recurringID: UUID?            // DI-05
    var createdAt: Date
    var updatedAt: Date
}

@Model final class PayeeRecord {
    #Unique<PayeeRecord>([\.id], [\.bankBin, \.accountNumber])
    var id: UUID
    var bankBin: String               // 6 chữ số
    var accountNumber: String         // ≤ 19
    var qrName: String?
    var rememberCategory: Bool
    var defaultCategoryID: UUID?      // nil khi rememberCategory == false
    var lastPaidAt: Date?
    var createdAt: Date
}

@Model final class CategoryRecord {
    #Index<CategoryRecord>([\.parentID, \.sortOrder])
    #Unique<CategoryRecord>([\.id])
    var id: UUID
    var name: String                  // ≤ 30, BR-DM-01
    var parentID: UUID?               // DI-06
    var iconKey: String
    var colorKey: String
    var sortOrder: Int
    var isHidden: Bool
    var isFavorite: Bool
    var defaultKey: String?
    var createdAt: Date
}

@Model final class RecurringExpenseRecord {
    #Unique<RecurringExpenseRecord>([\.id])
    var id: UUID
    var title: String                 // 1–50
    var amount: Int64                 // > 0
    var categoryID: UUID
    var frequencyRaw: String
    var startDate: Date               // 00:00 Asia/Ho_Chi_Minh
    var nextDueDate: Date             // 00:00 Asia/Ho_Chi_Minh
    var isActive: Bool
    var note: String?
    var createdAt: Date
    var updatedAt: Date
}
```

Không có bảng `Settings`: cài đặt ở `UserDefaults` (3.9).

## 3.3 Ánh xạ

`Schema/RecordMapping.swift`:

```swift
extension TransactionRecord {
    convenience init(_ item: TransactionItem)
    var item: TransactionItem            // sourceRaw không hợp lệ → .manual và ghi log lỗi
    func apply(_ item: TransactionItem)  // Gán mọi trường trừ id, createdAt
}
// Tương tự cho PayeeRecord, CategoryRecord, RecurringExpenseRecord.
```

## 3.4 Lỗi

```swift
enum RepositoryError: Error, Equatable {
    case notFound                          // id không còn (đã xóa ở màn hình khác)
    case invalidAmount                     // DI-01 → MSG-E09
    case futureDate                        // BR-TXN-02 → MSG-E15
    case category(CategoryRuleError)       // BR-DM → MSG-E11, E16, E17
    case saveFailed                        // Lỗi SwiftData → MSG-E18
}
```

MSG-E18 "Không lưu được dữ liệu. Vui lòng thử lại." cho lỗi ghi không lường trước (đã duyệt 28/11/2026); chi tiết lỗi chỉ ghi log (4.7).

## 3.5 `TransactionRepository`

```swift
@MainActor @Observable
final class TransactionRepository {
    private(set) var revision = 0
    init(context: ModelContext, now: @escaping () -> Date)

    // Đọc
    func items(in interval: DateInterval?) -> [TransactionItem]   // nil = tất cả. Sắp xếp BR-TXN-07
    func item(_ id: UUID) -> TransactionItem?
    func recent(limit: Int) -> [TransactionItem]                   // W01 mục 6
    func items(payeeID: UUID) -> [TransactionItem]                 // BR-PAY-12, BR-CAT-03

    // Ghi
    func addManual(_ draft: ManualDraft) throws(RepositoryError) -> TransactionItem
    func update(_ id: UUID, with edit: TransactionEdit) throws(RepositoryError) -> TransactionItem
    func delete(_ id: UUID) throws(RepositoryError)
    func recordPayment(_ input: PaymentInput) throws(RepositoryError) -> TransactionItem
}

struct ManualDraft { var amount: Money; var occurredAt: Date; var categoryID: UUID; var note: String? }
struct TransactionEdit { var amount: Money; var occurredAt: Date; var categoryID: UUID; var note: String? }
struct PaymentInput {
    var payload: VietQRPayload        // BIN, số tài khoản, tên trong QR
    var amount: Money
    var categoryID: UUID
    var note: String?
    var transferContent: String?      // Đã qua TransferContent.make
    var bankAppID: String
    var savePayee: Bool               // Công tắc "Lưu người nhận"
}
```

`items(in:)` dùng `FetchDescriptor` với `#Predicate { $0.occurredAt >= start && $0.occurredAt < end }`, `sortBy: [SortDescriptor(\.occurredAt, order: .reverse), SortDescriptor(\.createdAt, order: .reverse)]`.

**`addManual`** (BR-TXN-01, 02):
1. `amount.dong > 0` và ≤ 13 chữ số, sai → `.invalidAmount`.
2. `occurredAt <= now()`, sai → `.futureDate`.
3. Danh mục tồn tại, sai → `.notFound`.
4. Chèn `TransactionRecord` với `source = .manual`, `title = nil`, `note` đã cắt khoảng trắng (rỗng → nil), `createdAt = updatedAt = now()`.
5. `save()`, `revision += 1`.

**`update`** (BR-TXN-03, BR-CAT-05):
1. Kiểm tra như `addManual` bước 1–3; không tìm thấy giao dịch → `.notFound`.
2. Gán `amount`, `occurredAt`, `categoryID`, `note`; `title = nil` (W05 gộp tên vào ghi chú); `updatedAt = now()`. Không đổi `payeeID`, `transferContent`, `source`, `bankAppID`.
3. Nếu `source == .qr`, danh mục đổi, và người nhận `rememberCategory == true` → `payee.defaultCategoryID = categoryID` (BR-CAT-05).
4. `save()`, `revision += 1`.

**`delete`** (BR-TXN-04, DI-04): xóa giao dịch, giữ người nhận. `save()`, `revision += 1`.

**`recordPayment`** (BR-PAY-05, BR-CAT-04, Q15) — một lần `save()`:
1. Kiểm tra số tiền, danh mục như trên.
2. Tìm `PayeeRecord` theo (`bankBin`, `accountNumber`). Không có thì tạo mới (`rememberCategory = false`, `createdAt = now()`). Người nhận luôn được tạo vì DI-02 bắt buộc `payeeID`, W07 và Chuyển lại cần thông tin này (giả định Q15).
3. `payload.recipientName` khác nil → `qrName = recipientName`. `lastPaidAt = now()`.
4. `savePayee == true` → `rememberCategory = true`, `defaultCategoryID = categoryID`. `false` → giữ nguyên hai trường **[Đề xuất Q15]**.
5. Chèn `TransactionRecord`: `source = .qr`, `occurredAt = createdAt = updatedAt = now()`, `payeeID`, `transferContent`, `note`, `bankAppID`.
6. `save()`, `revision += 1`, trả `item`.

## 3.6 `CategoryRepository`

```swift
@MainActor @Observable
final class CategoryRepository {
    private(set) var revision = 0
    private(set) var all: [CategoryItem] = []      // Nạp lại sau mỗi lần ghi
    init(context: ModelContext, settings: SettingsStore, now: @escaping () -> Date)

    // Đọc
    func category(_ id: UUID?) -> CategoryItem?
    func children(of parentID: UUID?, includeHidden: Bool) -> [CategoryItem]   // Đã sắp xếp theo categorySortMode (BR-DM-12)
    func visibleTopLevel() -> [CategoryItem]                                    // Thứ tự C01
    func usage(_ id: UUID) -> CategoryUsage
    func suggestions(payeeID: UUID?) -> [CategoryItem]                          // CategorySuggester.suggestions

    // Ghi
    func save(_ draft: CategoryDraft) throws(RepositoryError) -> CategoryItem   // Tạo hoặc sửa
    func setHidden(_ id: UUID, _ hidden: Bool) throws(RepositoryError)
    func setFavorite(_ id: UUID, _ favorite: Bool) throws(RepositoryError)
    func move(parentID: UUID?, from: IndexSet, to: Int) throws(RepositoryError)
    func delete(_ id: UUID) throws(RepositoryError)
    func delete(_ id: UUID, movingTo target: UUID) throws(RepositoryError)
    func merge(_ source: UUID, into target: UUID) throws(RepositoryError) -> Int
    func restoreDefaults() throws(RepositoryError)
}

struct CategoryDraft {
    var id: UUID?            // nil = tạo mới
    var name: String
    var parentID: UUID?
    var iconKey: String
    var colorKey: String?    // nil khi tạo con: lấy màu cha (BR-DM-04 [Đề xuất])
    var isFavorite: Bool
}
```

| Hàm | Xử lý trong một lần ghi |
|---|---|
| `save` | `CategoryRules.validatedName` (MSG-E11), `validateParent` (DI-06). Tạo mới: `sortOrder` = số anh em hiện có, `createdAt = now()`. Sửa: đổi cha thì đặt `sortOrder` cuối nhóm mới (BR-DM-04, 13) |
| `setHidden(true)` | `CategoryRules.validateHide` (MSG-E16). Chỉ đổi cờ của chính nó; con ẩn theo DI-09 khi đọc |
| `move` | Chỉ trong cùng `parentID`; gán lại `sortOrder` 0…n−1 theo thứ tự mới (BR-DM-13). Chỉ gọi khi `categorySortMode == .manual` |
| `delete(_:)` | `deleteDecision` phải là `.confirmDelete`; còn con → `.category(.hasChildren)` (MSG-E17) |
| `delete(_:movingTo:)` | Đích thuộc `deleteTargets`. Đổi `categoryID` của mọi giao dịch và định kỳ, `defaultCategoryID` của mọi người nhận từ nguồn sang đích; xóa nguồn (BR-DM-08, DI-03) |
| `merge` | `CategoryRules.mergePlan`; áp `reassign` cho giao dịch, định kỳ, người nhận; `reparent` đặt `parentID = target`, `sortOrder` nối tiếp; xóa `delete`. Trả số giao dịch đã chuyển cho MSG-I07 |
| `restoreDefaults` | Áp `DefaultCategories.restorePlan` (BR-DM-14) |

`children` dùng `CategorySorter.sorted` với `stats` tính từ giao dịch 90 ngày (đọc `TransactionRecord` cùng context). Kết quả lưu bộ nhớ đệm theo cặp (`revision` của hai repository, `categorySortMode`).

## 3.7 `PayeeRepository`

Chỉ đọc. Ghi người nhận diễn ra trong `TransactionRepository.recordPayment` và các hàm danh mục.

```swift
@MainActor @Observable
final class PayeeRepository {
    init(context: ModelContext)
    func payee(_ id: UUID?) -> PayeeItem?
    func payee(bankBin: String, accountNumber: String) -> PayeeItem?   // BR-CAT-01, BR-CAT-06
}
```

## 3.8 `RecurringRepository`

```swift
@MainActor @Observable
final class RecurringRepository {
    private(set) var revision = 0
    init(context: ModelContext, now: @escaping () -> Date)

    func all() -> [RecurringItem]                                        // Sắp theo nextDueDate tăng dần
    func save(_ draft: RecurringDraft) throws(RepositoryError) -> RecurringItem
    func setActive(_ id: UUID, _ active: Bool) throws(RepositoryError)
    func delete(_ id: UUID) throws(RepositoryError)                      // DI-05
    @discardableResult func generateDue() throws(RepositoryError) -> Int  // BR-REC-01..03
}

struct RecurringDraft {
    var id: UUID?
    var title: String
    var amount: Money
    var categoryID: UUID
    var frequency: Frequency
    var startDate: Date
    var note: String?
}
```

| Hàm | Xử lý |
|---|---|
| `save` (tạo) | Tên 1–50 ký tự, số tiền hợp lệ, danh mục tồn tại. `startDate = startOfDay`, `nextDueDate = startDate`, `isActive = true` |
| `save` (sửa) | Đổi `startDate` hoặc `frequency` → `nextDueDate` = kỳ đầu tiên của lịch mới không trước hôm nay **[Đề xuất]**. Không đổi thì giữ `nextDueDate` |
| `delete` | Đặt `recurringID = nil` cho giao dịch đã sinh (DI-05), xóa bản ghi định kỳ |
| `generateDue` | Với mỗi khoản: `RecurringSchedule.due(item, now:)`; mỗi ngày tạo một `TransactionRecord` (`source = .recurring`, `occurredAt` = ngày đó 00:00, `title = item.title`, `note = item.note`, `recurringID`); đặt `nextDueDate` mới. Tất cả trong một `save()` (BR-REC-02). Trả số giao dịch đã tạo |

## 3.9 Cài đặt và dữ liệu khởi tạo

### `SettingsStore`

`@MainActor @Observable final class SettingsStore`, đọc ghi `UserDefaults` (khóa có tiền tố `chi.`). Mỗi thuộc tính ghi ngay khi gán.

| Thuộc tính | Khóa | Kiểu | Mặc định |
|---|---|---|---|
| `defaultBankBin` | `chi.defaultBankBin` | `String` | `"970436"` |
| `monthlyBudget` | `chi.monthlyBudget` | `Money?` (lưu `Int64`, không có khóa = nil) | nil |
| `appLockEnabled` | `chi.appLockEnabled` | `Bool` | `false` |
| `appearance` | `chi.appearance` | `Appearance` | `.system` |
| `categorySortMode` | `chi.categorySortMode` | `CategorySortMode` | `.manual` |
| `defaultCategoriesSeeded` | `chi.defaultCategoriesSeeded` | `Bool` | `false` |

`var defaultPaymentApps: [PaymentApp]` (tính từ `defaultBankBin` qua `BankDirectory` và `PaymentApps.ordered`) đặt ở extension trong Features, không ở Data (Data không biết Platform).

### `Seeder`

```swift
enum Seeder {
    /// Chạy một lần sau khi tạo container (1.5). Đã seed → bỏ qua.
    @MainActor static func seedIfNeeded(context: ModelContext, settings: SettingsStore, now: Date) throws
}
```

Nếu `settings.defaultCategoriesSeeded == false`: chèn 15 `CategoryRecord` từ `DefaultCategories.all` (`sortOrder` 0…14, `defaultKey`, `createdAt = now`), `save()`, rồi đặt cờ. Lỗi → ghi log và thử lại ở lần mở sau (cờ chưa đặt).

## 3.10 Sao lưu và xuất dữ liệu

```swift
@MainActor
final class BackupService {
    init(context: ModelContext, settings: SettingsStore, repositories: [any RevisionBumping], now: @escaping () -> Date)

    /// BR-BAK-01, 02. Ghi tệp vào thư mục tạm, trả URL để mở Share sheet.
    func makeBackup(appVersion: String) throws -> URL

    /// BR-BAK-04 bước đọc: trả BackupFile để W09-08 hiện MSG-C04 kèm ngày tạo.
    func read(_ url: URL) throws(BackupError) -> BackupFile

    /// BR-BAK-04 bước ghi: xóa toàn bộ bản ghi, chèn lại từ tệp, áp cài đặt, một lần save().
    /// Lỗi → rollback, dữ liệu cũ còn nguyên. Thành công → tăng revision mọi repository.
    func restore(_ file: BackupFile) throws(RepositoryError)
}

@MainActor
enum CSVExporter {
    /// BR-EXP-05. Lấy giao dịch trong khoảng, dựng CSVRow (BR-EXP-02), ghi tệp tạm, trả URL.
    static func export(interval: DateInterval, transactions: TransactionRepository, categories: CategoryRepository, payees: PayeeRepository) throws -> URL
}
```

| Mã | Quyết định |
|---|---|
| PD-3-08 | Tệp tạm ghi vào `FileManager.default.temporaryDirectory` với tùy chọn `.completeFileProtection`; xóa sau khi Share sheet đóng |
| PD-3-09 | `read` dùng quyền truy cập tệp bảo mật (`startAccessingSecurityScopedResource`) vì URL đến từ `fileImporter` |
| PD-3-10 | Khôi phục không đụng `appLockEnabled` (BR-BAK-02) |
| PD-3-11 | **Thay vị trí ở PD-3-01.** Store nằm trong App Group (`group.download.homelabx.chi`, `Library/Application Support/default.store`) để share extension (W10) ghi được. `StoreLocation.prepareForApp()` chạy trước khi app mở store: còn store cũ trong thư mục của app thì chuyển sang bằng `NSPersistentStoreCoordinator.replacePersistentStore` (mang theo WAL), rồi xóa bản cũ; chuyển lỗi thì mở chỗ cũ, không mất dữ liệu. Extension chỉ mở khi store dùng chung đã có (`sharedIfReady`). `DataStack` luôn nhận URL cụ thể, không để SwiftData tự chọn App Group. App quay lại từ nền thì gọi `DataChanges.storeMayHaveChanged()` để màn hình đọc lại |

## 3.11 Danh sách ngân hàng

`BankDirectory.shared` (có sẵn) nạp `Resources/banks.json` một lần; `bank(bin:) -> Bank?`. Không tìm thấy BIN → giao diện hiện "Ngân hàng (BIN xxxxxx)" (SD 4.1). Logo: `Assets.xcassets/BankLogos/bank-<code>`.
