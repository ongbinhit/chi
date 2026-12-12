# 2. ChiDomain

Package `Packages/ChiDomain`. Chỉ import Foundation. Mọi kiểu công khai là `Sendable`; hàm là hàm thuần (cùng đầu vào cho cùng kết quả), thời gian và lịch được truyền vào.

## 2.1 Nguyên tắc

| Mã | Quyết định |
|---|---|
| PD-2-01 | Hàm nghiệp vụ là `static func` trong một `enum` không có case (namespace), trừ khi cần giữ trạng thái (`AmountExpression`, `TransactionFilter`) |
| PD-2-02 | Lỗi nghiệp vụ dùng typed throws của Swift 6: `throws(VietQRError)`. Tầng Features ánh xạ lỗi sang `AppMessage` (5.1) |
| PD-2-03 | Hàm cần "bây giờ" nhận `now: Date`; hàm cần lịch nhận `calendar: Calendar = .chi` (Gregorian, `Asia/Ho_Chi_Minh`, tuần bắt đầu thứ Hai, locale `vi_VN`). `Calendar.chi` đổi từ `internal` thành `public` |
| PD-2-04 | Hàm tổng hợp nhận mảng `TransactionItem` đã lọc thô theo khoảng thời gian ở Data (3.5), tự lọc chính xác lại theo khoảng nửa mở |

## 2.2 Tiền và định dạng (có sẵn)

| API | Quy tắc | Ghi chú |
|---|---|---|
| `Money(_ dong: Int64)`, `.zero`, `+`, `-`, `<` | SD 3.2 | Không có phép nhân chia trên `Money` |
| `Money.maximumDigits = 13` | BR-PAY-01, MSG-E09 | |
| `money.formatted` → `"125.000 ₫"` | BR-FMT-01 | Đổi `internal` → `public` |
| `money.formattedNumber` → `"125.000"` | BR-FMT-01 | Đổi `internal` → `public` |
| `money.compact` → `"1,2tr"`, `"350k"` | BR-FMT-02 | Đổi `internal` → `public` |
| `AmountExpression` | Bàn phím số W03, W05 | Nhân chia trước, cộng trừ sau, chia làm tròn nửa lên; tràn số → `result = nil` |
| `DisplayFormat.date/time/dateTime/dayMonth/dayTitle` | BR-FMT-03 | |
| `DisplayFormat.maskedAccount(_:)` → `"•••• 6789"` | BR-FMT-05 | Dùng để hiển thị |
| `DisplayFormat.logAccount(_:)` → `"****6789"` | BR-FMT-05 | **Mới**, chỉ dùng cho log (4.7) |
| `DisplayFormat.transactionTitle(_:payee:bank:categoryName:)` | BR-FMT-04 | Xem dưới |
| `DisplayFormat.payeeName(_:bank:)` | BR-FMT-04 | `qrName` → `"{shortName} •••• {4 số cuối}"` |
| `DisplayFormat.categoryPath(_:parent:)` → `"Ăn uống › Ăn sáng"` | BR-FMT-06 | **Mới**, chuyển từ `TransactionDisplay` |

`transactionTitle` theo thứ tự: `title` khác rỗng → nếu có người nhận: `payeeName` → dòng đầu khác rỗng của `note` → tên danh mục.

| Mã | Quyết định |
|---|---|
| PD-2-04a | Bỏ `PayeeItem.alias` và cột `alias` (Q09 đã chốt không có tên gợi nhớ). `payeeName` không còn bước alias |

## 2.3 Kiểu dữ liệu thuần

Theo SD 3.3. Thay đổi so với mã hiện tại:

```swift
public struct TransactionItem: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var amount: Money
    public var title: String?            // Chỉ bản ghi cũ (BR-FMT-04)
    public var occurredAt: Date
    public var source: TransactionSource
    public var categoryID: UUID
    public var payeeID: UUID?            // DI-02: bắt buộc khi source == .qr
    public var transferContent: String?  // BR-PAY-11, tối đa 25 ký tự ASCII
    public var note: String?             // Tối đa 200 ký tự
    public var bankAppID: String?        // Mới: "VCB", "momo"
    public var recurringID: UUID?        // Mới: DI-05
    public var createdAt: Date           // Mới: BR-TXN-07 khi trùng occurredAt
    public var updatedAt: Date           // Mới
}

public struct PayeeItem {               // Bỏ alias (PD-2-04a)
    public let id: UUID
    public var bankBin: String
    public var accountNumber: String
    public var qrName: String?
    public var rememberCategory: Bool
    public var defaultCategoryID: UUID?
    public var lastPaidAt: Date?         // Mới
    public var createdAt: Date           // Mới
}
```

`CategoryItem` thêm `createdAt: Date`. `RecurringItem` thêm `createdAt`, `updatedAt`. Các `init` có giá trị mặc định cho trường mới để test ngắn gọn.

## 2.4 VietQR

### TLV

```swift
struct TLV: Equatable, Sendable {      // internal
    let id: String                     // 2 ký tự số
    let value: [UInt8]
    var string: String? { String(bytes: value, encoding: .utf8) }

    /// Tách toàn bộ dãy byte thành các trường. Thiếu byte, độ dài không phải 2 chữ số, hay còn dư → nil.
    static func parse(_ bytes: ArraySlice<UInt8>) -> [TLV]?
}
```

| Mã | Quyết định |
|---|---|
| PD-2-05 | Làm việc trên `Array(text.utf8)`. Độ dài trong TLV tính bằng **byte UTF-8**, khớp với `VietQREncoder`. **[Đề xuất]** — kiểm lại bằng mã thật có tên tiếng Việt có dấu (P03) |

### Parser

```swift
public enum VietQRError: Error, Equatable, Sendable {
    case notVietQR            // BR-QR-01, 04, 05, mã dịch vụ lạ → MSG-E02
    case crcMismatch          // BR-QR-02 → MSG-E03
    case malformed            // BR-QR-03, 06, 09 → MSG-E03
    case cardNotSupported     // BR-QR-07 → MSG-E04
    case unsupportedCurrency  // BR-QR-08 → MSG-E05
}

public enum VietQRParser {
    public static func parse(_ text: String) throws(VietQRError) -> VietQRPayload
}
```

Thứ tự xử lý, dừng ở lỗi đầu tiên:

| Bước | Xử lý | Lỗi |
|---|---|---|
| 1 | `s = text.trimmingCharacters(in: .whitespacesAndNewlines)`; `b = Array(s.utf8)`. `b.count ≥ 8`, 8 byte cuối là `"6304"` + 4 ký tự hex | `.notVietQR` |
| 2 | `crc16(b[0 ..< count-4])` so với 4 byte cuối, không phân biệt hoa thường | `.crcMismatch` |
| 3 | `TLV.parse(b[0 ..< count-4] + "6304"…)`: tách cả chuỗi (gồm trường 63) không lỗi | `.malformed` |
| 4 | Trường `00` tồn tại và bằng `"01"` | `.notVietQR` |
| 5 | Trường `38` tồn tại; tách trường con; `38.00 == "A000000727"` | `.notVietQR` |
| 6 | `38.01` tách được; `38.01.00` đúng 6 chữ số ASCII; `38.01.01` khác rỗng, tối đa 19 ký tự, chỉ chữ và số ASCII | `.malformed` |
| 7 | `38.02`: `"QRIBFTTA"` → tiếp; `"QRIBFTTC"` → lỗi thẻ; thiếu hoặc giá trị khác | `.cardNotSupported` / `.notVietQR` |
| 8 | Trường `53` bằng `"704"` | `.unsupportedCurrency` |
| 9 | Nếu có `54`: khớp `^[0-9]{1,13}(\.0{1,2})?$`, giá trị > 0 | `.malformed` |
| 10 | `59` → `recipientName` (cắt khoảng trắng, rỗng thành nil). `62.08` → `transferContent` (như trên) | — |

Kết quả `VietQRPayload(bankBin:accountNumber:amount:recipientName:transferContent:)`. Trường lạ khác bỏ qua. Không kiểm tra trường `01`, `58` (SD 4.1).

### Encoder (có sẵn)

`VietQREncoder.payload(bankBin:accountNumber:amount:content:) -> String`. Ràng buộc với đầu vào: `content` đã qua `TransferContent.make` (ASCII, ≤ 25). Vòng thử: `parse(payload(...))` phải trả lại đúng đầu vào (T-DOM-QR-12).

### Tên in trên thẻ (BR-QR-10)

```swift
public enum PrintedName {
    /// `lines` từ trên xuống. Ưu tiên dòng sau nhãn "Tên chủ TK", "Chủ tài khoản", "Account name"; không có nhãn thì dòng
    /// chữ in hoa 2–6 từ, chỉ có chữ, không phải tên ngân hàng (`ignoring`) hay từ trong danh sách loại trừ. Không có → nil.
    public static func find(in lines: [String], ignoring: [String] = []) -> String?
}
```

## 2.5 Thanh toán

| API | Quy tắc | Mô tả |
|---|---|---|
| `TransferContent.make(from note: String) -> String?` | BR-PAY-11 | Có sẵn. Bỏ dấu, đ → d, chỉ chữ số ASCII và một khoảng trắng, ≤ 25, cắt theo từ |
| `PayeeHistory.lastNote(payeeID:in:) -> String?` | BR-PAY-12 | Có sẵn. Ghi chú khác rỗng gần nhất theo `occurredAt` |
| `PaymentPrefill.note(qrContent:lastNote:) -> String` | BR-PAY-12 | **Mới.** `qrContent` cắt khoảng trắng, khác rỗng → 200 ký tự đầu; không thì `lastNote ?? ""` |
| `PastedRecipient.parse(_ text: String) -> PastedRecipient?` | W02 Dán QR/STK | **Mới**, xem dưới |

```swift
public enum PastedRecipient: Equatable, Sendable {
    case qr(VietQRPayload)        // Chuỗi VietQR hợp lệ
    case accountNumber(String)    // Chỉ có số tài khoản, cần chọn ngân hàng

    /// 1. VietQRParser.parse thành công → .qr.
    /// 2. Bỏ khoảng trắng, dấu chấm, gạch ngang; còn 6–19 chữ số → .accountNumber.
    /// 3. Còn lại → nil (W02 hiện MSG-E02).
    public static func parse(_ text: String) -> PastedRecipient?
}
```

Chuỗi VietQR hợp lệ về cấu trúc nhưng lỗi ở bước 2–9 vẫn trả `nil` thay vì báo lỗi riêng. **[Đề xuất]**

## 2.6 Thống kê (`Insights`)

```swift
public struct TrendBucket: Hashable, Sendable {
    public let start: Date      // Đầu ngày hoặc đầu tháng
    public let total: Money
}

public enum Insights {
    /// BR-STAT-01. Chỉ cộng giao dịch có occurredAt ∈ [start, end).
    public static func total(_ items: [TransactionItem], in interval: DateInterval) -> Money

    /// BR-STAT-03. nil khi previous == 0 (hiển thị "—"). Làm tròn .toNearestOrAwayFromZero.
    public static func changePercent(current: Money, previous: Money) -> Int?

    /// BR-STAT-06, 07, 10. Một dòng cho mỗi danh mục cấp 1 có tổng > 0, gồm cả danh mục con và danh mục ẩn.
    /// Sắp xếp total giảm dần, bằng nhau theo sortOrder. Phần tử đầu là danh mục cao nhất (BR-STAT-07).
    public static func topLevelTotals(_ items: [TransactionItem], categories: [CategoryItem], in interval: DateInterval) -> [CategoryTotal]

    /// BR-STAT-09. Các danh mục con có tổng > 0, cộng dòng "(chung)" (isDirectParentRow) nếu giao dịch gán thẳng vào cha > 0.
    public static func childTotals(_ items: [TransactionItem], parentID: UUID, categories: [CategoryItem], in interval: DateInterval) -> [CategoryTotal]

    /// BR-STAT-06. "37%", "<1%" khi 0 < tỷ lệ < 1, "0%" khi part == 0 hoặc total == 0.
    public static func shareText(_ part: Money, of total: Money) -> String

    /// BR-STAT-05. Tuần: 7 ngày. Tháng: mỗi ngày. Năm: 12 tháng. Tùy chọn ≤ 31 ngày theo ngày, dài hơn theo tháng.
    /// Ngày/tháng không có giao dịch vẫn có bucket với total = 0.
    public static func trend(_ items: [TransactionItem], period: StatsPeriod, calendar: Calendar = .chi) -> [TrendBucket]

    /// W01 mục 3: tổng lũy kế theo ngày trong tháng, từ ngày 1 đến hết ngày chứa `upTo`.
    public static func cumulativeByDay(_ items: [TransactionItem], month: DateInterval, upTo: Date, calendar: Calendar = .chi) -> [(day: Int, total: Money)]
}
```

`StatsPeriod` (có sẵn) giữ: `containing(_:kind:)`, `custom(from:to:)`, `shifted(by:)`, `previousComparable(now:)` (BR-STAT-04), `title()`.

## 2.7 Ngân sách (`BudgetStatus`)

```swift
public struct BudgetStatus: Equatable, Sendable {
    public enum Level: Sendable { case normal, warning, exceeded }   // lime / warning / danger
    public enum Threshold: Sendable { case eightyPercent, exceeded }  // MSG-I03 / MSG-I04

    public let budget: Money        // > 0
    public let spent: Money         // BR-BUD-02: tổng chi tháng hiện tại
    public var remaining: Money { budget - spent }        // Âm: "Vượt X ₫"
    public var percent: Int { ... }                        // spent × 100 / budget, làm tròn xuống
    public var level: Level { ... }                        // < 80 normal, 80..<100 warning, ≥ 100 exceeded

    /// BR-BUD-03: mốc bị vượt qua bởi một lần ghi. Vượt cả hai trong một lần thì trả .exceeded.
    public static func crossed(before: Money, after: Money, budget: Money) -> Threshold?
}
```

`crossed` trả mốc khi `before < mốc ≤ after`, với mốc 80% là `budget × 8 / 10` (phép chia số nguyên làm tròn lên). Chỉ gọi cho giao dịch thuộc tháng hiện tại (5.4, 5.7).

## 2.8 Danh mục

### `CategoryRules`

```swift
public enum CategoryRuleError: Error, Equatable, Sendable {
    case emptyName                 // BR-DM-01 (nút Lưu đã bị vô hiệu, không có MSG)
    case nameTooLong               // BR-DM-01 (ô nhập đã chặn 30 ký tự)
    case duplicateName(String)     // BR-DM-01 → MSG-E11
    case tooDeep                   // DI-06 (giao diện không cho chọn, không có MSG)
    case lastVisible               // DI-08 → MSG-E16
    case hasChildren(String)       // DI-07, BR-DM-09 → MSG-E17
    case invalidTarget             // BR-DM-08, 10 (giao diện không cho chọn)
}

public enum CategoryRules {
    public static let maxNameLength = 30

    /// Trả tên đã cắt khoảng trắng. So trùng không phân biệt hoa thường, theo locale vi, chỉ trong cùng parentID, bỏ qua `id`.
    public static func validatedName(_ name: String, parentID: UUID?, excluding id: UUID?, in all: [CategoryItem]) throws(CategoryRuleError) -> String

    /// DI-06: parent phải là cấp 1 và khác chính nó; danh mục đang có con không được có cha.
    public static func validateParent(_ parentID: UUID?, for id: UUID?, in all: [CategoryItem]) throws(CategoryRuleError)

    /// DI-09.
    public static func isVisible(_ category: CategoryItem, in all: [CategoryItem]) -> Bool

    /// DI-08: sau khi ẩn (cùng các con nếu là cha) còn ít nhất một danh mục hiển thị.
    public static func validateHide(_ id: UUID, in all: [CategoryItem]) throws(CategoryRuleError)

    /// BR-DM-07..09.
    public static func deleteDecision(_ id: UUID, usage: CategoryUsage, in all: [CategoryItem]) throws(CategoryRuleError) -> DeleteDecision

    /// BR-DM-08: hiển thị, khác id, không phải con của id. Thứ tự theo C01.
    public static func deleteTargets(for id: UUID, in all: [CategoryItem]) -> [CategoryItem]

    /// BR-DM-10: khác nguồn, không phải con của nguồn; nguồn có con thì đích phải là cấp 1.
    public static func mergeTargets(for sourceID: UUID, in all: [CategoryItem]) -> [CategoryItem]

    /// BR-DM-10: kế hoạch gộp để Data thực hiện trong một lần ghi.
    public static func mergePlan(source: UUID, target: UUID, in all: [CategoryItem]) throws(CategoryRuleError) -> MergePlan
}

public struct CategoryUsage: Equatable, Sendable {
    public var transactions: Int
    public var recurring: Int
    public var rememberingPayees: Int
    public var isEmpty: Bool { transactions + recurring + rememberingPayees == 0 }
}

public enum DeleteDecision: Equatable, Sendable {
    case confirmDelete        // BR-DM-07: MSG-C03 rồi xóa
    case chooseTargetOrHide   // BR-DM-08: mở W09-12
}

public struct MergePlan: Equatable, Sendable {
    /// Mọi id có giao dịch/định kỳ/người nhận cần chuyển → id đích tương ứng.
    public var reassign: [UUID: UUID]
    /// Danh mục con của nguồn chuyển sang làm con của đích (không trùng tên).
    public var reparent: [UUID]
    /// Danh mục bị xóa sau khi chuyển: nguồn và các con trùng tên đã gộp.
    public var delete: [UUID]
}
```

`mergePlan`: `reassign[source] = target`. Với mỗi con `c` của nguồn: nếu đích có con cùng tên (không phân biệt hoa thường) `d` thì `reassign[c] = d`, `delete += c` **[Đề xuất BR-DM-10]**; ngược lại `reparent += c`. Cuối cùng `delete += source`. Nguồn có con mà đích không phải cấp 1 → `.invalidTarget`.

### `CategorySorter` (BR-DM-12)

```swift
public struct CategoryStats: Sendable { public var count: Int; public var amount: Money }

public enum CategorySorter {
    public static let usageWindowDays = 90

    /// Sắp xếp một nhóm anh em (cùng parentID). Bằng nhau thì theo sortOrder, rồi theo createdAt.
    public static func sorted(_ siblings: [CategoryItem], mode: CategorySortMode, stats: [UUID: CategoryStats]) -> [CategoryItem]

    /// Thống kê 90 ngày tính đến `now`, danh mục cha cộng cả con.
    public static func stats(_ items: [TransactionItem], categories: [CategoryItem], now: Date, calendar: Calendar = .chi) -> [UUID: CategoryStats]
}
```

Theo tên: `lhs.name.compare(rhs.name, options: [.caseInsensitive], locale: Locale(identifier: "vi_VN")) == .orderedAscending`.

### `CategorySuggester` (BR-CAT-02, 03, BR-DM-11)

```swift
public enum CategorySuggester {
    /// BR-CAT-02: danh mục chọn sẵn ở W03. Chỉ khi payee.rememberCategory và danh mục còn hiển thị (BR-DM-06).
    public static func preselected(payee: PayeeItem?, categories: [CategoryItem]) -> UUID?

    /// Nhóm đề xuất của C01 khi mở từ W03, không trùng, chỉ danh mục hiển thị, theo thứ tự:
    /// 1. danh mục ghi nhớ của người nhận; 2. danh mục giao dịch gần nhất tới người nhận (BR-CAT-03);
    /// 3. danh mục yêu thích theo thứ tự C01 (BR-DM-11).
    public static func suggestions(payee: PayeeItem?, lastCategoryID: UUID?, categories: [CategoryItem], sortedTopLevel: [CategoryItem]) -> [CategoryItem]

    /// Lưới 5 ô ở W03/W05: suggestions, thêm danh mục cấp 1 theo thứ tự C01 cho đủ 5.
    /// Danh mục đang chọn mà không nằm trong 5 ô thì đứng đầu.
    public static func quickPicks(suggestions: [CategoryItem], sortedTopLevel: [CategoryItem], selected: CategoryItem?, count: Int = 5) -> [CategoryItem]
}
```

### `DefaultCategories` (SD 3.5, BR-DM-14)

```swift
public struct DefaultCategory: Sendable {
    public let key: String, name: String, iconKey: String, colorKey: String
}

public enum DefaultCategories {
    public static let all: [DefaultCategory]   // 15 mục theo SD 3.5, màu lấy lần lượt trong palette
    public static let palette: [String]        // 12 khóa màu của CategoryPalette (DesignSystem)

    /// BR-DM-14. Kế hoạch khôi phục; Data thực hiện trong một lần ghi.
    public static func restorePlan(current: [CategoryItem]) -> [RestoreStep]
}

public enum RestoreStep: Equatable, Sendable {
    case reset(id: UUID, to: DefaultCategory, sortOrder: Int)      // Còn theo defaultKey
    case adopt(id: UUID, key: String, sortOrder: Int)              // Có cấp 1 trùng tên: gán defaultKey, giữ tên
    case create(DefaultCategory, sortOrder: Int)                   // Đã bị xóa
    case reorder(id: UUID, sortOrder: Int)                         // Danh mục người dùng tạo, xếp sau 15 mục
}
```

`reset` đặt tên, biểu tượng, màu, `parentID = nil`, `isHidden = false`; nếu đang có cấp 1 khác trùng tên với tên mặc định thì **giữ tên hiện tại** (BR-DM-14). Danh mục con của một danh mục được `reset` vẫn giữ quan hệ (danh mục cha vẫn là cấp 1).

## 2.9 Chi phí định kỳ (`RecurringSchedule`)

```swift
public enum RecurringSchedule {
    public static let maxCatchUp = 12   // BR-REC-03

    /// BR-REC-04. Kỳ kế tiếp sau `date`. Hằng tháng/năm dùng `anchorDay` (ngày của startDate); tháng thiếu ngày
    /// thì lấy ngày cuối tháng. Kết quả là 00:00 theo calendar.
    public static func next(after date: Date, frequency: Frequency, anchorDay: Int, calendar: Calendar = .chi) -> Date

    /// BR-REC-01, 03. Các ngày đến hạn từ nextDueDate đến hết hôm nay, tối đa 12, và nextDueDate mới.
    public static func due(_ item: RecurringItem, now: Date, calendar: Calendar = .chi) -> (dates: [Date], nextDueDate: Date)
}
```

`due`: nếu `!item.isActive` → `([], item.nextDueDate)`. Lặp `d = nextDueDate` khi `d < startOfDay(now) + 1 ngày` và chưa đủ 12: thêm `d`, `d = next(after: d)`. Kỳ bị bỏ quá 12 thì vẫn nhảy `nextDueDate` tới kỳ đầu tiên sau hôm nay (không sinh bù) **[Đề xuất]**.

## 2.10 Giao dịch

### `SearchText` (BR-TXN-06)

```swift
public enum SearchText {
    /// Chữ thường, bỏ dấu (folding vi_VN), đ → d, gộp khoảng trắng.
    public static func normalize(_ text: String) -> String

    /// Mỗi từ của query (sau normalize) phải nằm trong ít nhất một trường. Query rỗng → true.
    public static func matches(_ query: String, fields: [String?]) -> Bool
}
```

Trường tìm: tên hiển thị (BR-FMT-04), `title`, `transferContent`, `note`. Features chuẩn hóa sẵn trường một lần cho mỗi lần tải danh sách (5.5).

### `TransactionFilter`

Chuyển từ `Features/Transactions/TransactionFilter.swift` vào Domain, giữ API hiện có (`Period`, `presets`, `title()`, `interval(now:)`, `isDefault`), thêm:

```swift
extension TransactionFilter {
    /// BR-TXN-08: categoryIDs rỗng = tất cả; có cha thì gồm mọi con. directCategoryID: chỉ giao dịch gán thẳng.
    public func matchesCategory(_ categoryID: UUID, categories: [CategoryItem]) -> Bool
}

public enum TransactionOrder {
    /// BR-TXN-07: occurredAt giảm dần, bằng nhau thì createdAt giảm dần.
    public static func newestFirst(_ a: TransactionItem, _ b: TransactionItem) -> Bool
}
```

## 2.11 Sao lưu và CSV

### `BackupFile` (BR-BAK-01, 02, 04)

```swift
public struct BackupFile: Codable, Equatable, Sendable {
    public static let currentFormatVersion = 1
    public var formatVersion: Int
    public var appVersion: String
    public var createdAt: Date
    public var categories: [CategoryItem]
    public var payees: [PayeeItem]
    public var transactions: [TransactionItem]
    public var recurring: [RecurringItem]
    public var settings: BackupSettings   // defaultBankBin, monthlyBudget, appearance, categorySortMode. Không có appLockEnabled

    public static func fileName(createdAt: Date, calendar: Calendar = .chi) -> String  // "chi-backup-yyyyMMdd-HHmm.json"
    public func encoded() throws -> Data                                                 // JSON, sortedKeys, ISO 8601 có offset
    public static func decode(_ data: Data) throws(BackupError) -> BackupFile
}

public enum BackupError: Error, Equatable, Sendable {
    case invalidFile      // Không đọc được JSON, thiếu trường, vi phạm DI-01/02/03/06 → MSG-E12
    case newerVersion     // formatVersion > currentFormatVersion → MSG-E13
}
```

`decode` kiểm tra thêm: mọi `categoryID`, `payeeID`, `defaultCategoryID`, `parentID` trỏ tới phần tử có trong tệp; `amount > 0`; danh mục tối đa 2 cấp. Sai → `.invalidFile`.

### `CSVExport` (BR-EXP-01..04)

```swift
public struct CSVRow: Sendable {
    public var occurredAt: Date
    public var title: String           // BR-FMT-04
    public var amount: Money
    public var category: String        // Cấp 1
    public var subcategory: String     // Rỗng nếu gán vào cấp 1
    public var bankName: String
    public var accountNumber: String
    public var transferContent: String
    public var note: String
}

public enum CSVExport {
    public static let header = ["Ngày giờ", "Tên", "Số tiền", "Danh mục", "Danh mục con", "Ngân hàng", "Số tài khoản", "Nội dung chuyển khoản", "Ghi chú"]
    public static func fileName(from: Date, to: Date, calendar: Calendar = .chi) -> String   // "chi-giao-dich-yyyyMMdd-yyyyMMdd.csv"
    /// BOM UTF-8 + dòng tiêu đề + các dòng, phân cách dấu phẩy, xuống dòng CRLF (RFC 4180).
    public static func make(_ rows: [CSVRow], calendar: Calendar = .chi) -> Data
    /// BR-EXP-04 rồi RFC 4180: thêm "'" nếu bắt đầu bằng = + - @; bao "…" nếu có , " CR LF; " thành "".
    static func escape(_ field: String) -> String
}
```

Số tiền ghi `String(amount.dong)` (BR-EXP-03), không qua `escape` vì luôn là số dương.
