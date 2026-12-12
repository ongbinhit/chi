# 4. Platform

Thư mục `chi/Platform`. Bọc API của iOS (AVFoundation, Vision, Photos, LocalAuthentication, UIKit) thành dịch vụ nhỏ. Không import Data hay Features.

## 4.1 Nguyên tắc

| Mã | Quyết định |
|---|---|
| PD-4-01 | Dịch vụ chạy trên `@MainActor`, trừ phiên camera (hàng đợi riêng, 4.2) |
| PD-4-02 | Dịch vụ cần thay trong test có protocol: `BankHandoffing`, `Biometric`. Còn lại dùng kiểu cụ thể |
| PD-4-03 | Không gửi gì ra mạng. Clipboard chỉ trên máy, không đồng bộ Universal Clipboard, tự xóa sau 120 giây (4.3) |

## 4.2 Quét và đọc QR

### Quyền camera

```swift
enum CameraPermission {
    enum Status { case notDetermined, authorized, denied }   // restricted gộp vào denied
    static var status: Status { get }                          // AVCaptureDevice.authorizationStatus(for: .video)
    static func request() async -> Bool                        // AVCaptureDevice.requestAccess(for: .video)
    static func openSettings()                                 // UIApplication.openSettingsURLString
}
```

### Camera

```swift
/// Bọc AVCaptureSession. Trả chuỗi QR thô; phân tích VietQR là việc của ScannerModel (5.3).
final class QRScannerController: NSObject, AVCaptureMetadataOutputObjectsDelegate, @unchecked Sendable {
    var onCode: (@MainActor (String) -> Void)?
    private(set) var hasTorch: Bool
    func start()                        // startRunning trên sessionQueue
    func stop()                         // stopRunning trên sessionQueue
    func setTorch(_ on: Bool)
    var previewLayer: AVCaptureVideoPreviewLayer { get }
}

struct QRScannerView: UIViewRepresentable {
    let controller: QRScannerController
    /// Vùng khung ngắm trong toạ độ view, để đặt rectOfInterest (chỉ đọc mã nằm trong khung).
    var regionOfInterest: CGRect
}
```

| Mã | Quyết định |
|---|---|
| PD-4-04 | Camera sau góc rộng (`.builtInWideAngleCamera`, `.back`), `sessionPreset = .high`, `metadataObjectTypes = [.qr]`. Thiết bị hỗ trợ thì bật lấy nét gần (`autoFocusRangeRestriction = .near`) |
| PD-4-05 | `start/stop` chạy trên một `DispatchQueue` riêng (`download.homelabx.chi.camera`). `stop()` khi W02 biến mất, khi app vào nền và khi đã đọc được mã hợp lệ |
| PD-4-06 | Cùng một chuỗi chỉ gửi lên một lần mỗi 2 giây (W02: "Cùng một mã lỗi được nhận diện lại — không báo lại trong 2 giây") |
| PD-4-07 | Đèn flash: ẩn nút khi `hasTorch == false`. Tắt đèn khi rời W02 |

### Đọc QR từ ảnh

```swift
enum QRImageReader {
    /// Vision VNDetectBarcodesRequest, symbologies [.qr]. Trả mọi chuỗi đọc được, theo thứ tự Vision trả về.
    static func codes(in image: CGImage) async -> [String]
}
```

ScannerModel lấy chuỗi đầu tiên `VietQRParser` đọc được; không có chuỗi nào → MSG-E06; có chuỗi nhưng không đọc được → lỗi của chuỗi đầu tiên (SD W02: "Nhiều mã thì lấy mã VietQR hợp lệ đầu tiên"). Ảnh lấy từ `PhotosPicker` dạng `Data`, giải mã bằng `CGImageSourceCreateWithData`, thu nhỏ cạnh dài về 2048 px trước khi đọc.

### Đọc tên in trên thẻ (BR-QR-10)

`QRImageReader.read(_:)` chạy cùng lúc `VNDetectBarcodesRequest` và `VNRecognizeTextRequest` (ngôn ngữ `vi-VT`, `en-US`, mức `.accurate`) trên ảnh đã chọn. Với camera, `QRScannerController` giữ khung hình mới nhất bằng `AVCaptureVideoDataOutput`; khi mã hợp lệ không có tên, W02 lấy `currentFrame()` và đọc chữ tối đa 1,2 giây trước khi mở W03. Các dòng chữ được xếp từ trên xuống rồi đưa cho `PrintedName.find`, bỏ qua tên 76 ngân hàng.

### Dán QR/STK

| Mã | Quyết định |
|---|---|
| PD-4-08 | Dùng `PasteButton(payloadType: String.self)` của SwiftUI thay vì đọc `UIPasteboard` trực tiếp. Lý do: không hiện hộp thoại "cho phép dán" của iOS (yêu cầu không có popup). Nút vẽ bằng `.labelStyle(.iconOnly)`, `.buttonBorderShape(.circle)`, nhãn "Dán QR/STK" đặt bên dưới như hai nút còn lại |
| PD-4-09 | Chuỗi dán được đưa cho `PastedRecipient.parse` (2.5) |

## 4.3 Mở ứng dụng ngân hàng

### Danh sách ứng dụng

```swift
struct PaymentApp: Identifiable, Hashable {
    let id: String              // Mã ngân hàng trong banks.json, cũng là tên logo: "VCB", "momo"
    let name: String
    let scheme: String          // Khai báo trong LSApplicationQueriesSchemes
    let transferURL: URL?       // Link mở thẳng màn chuyển khoản, nếu đã kiểm chứng (P05). nil: mở màn hình chính
    var url: URL? { URL(string: "\(scheme)://") }
}

enum PaymentApps {
    static let all: [PaymentApp] = [
        PaymentApp(id: "VCB", name: "Vietcombank", scheme: "vietcombankmobile", transferURL: nil),
        PaymentApp(id: "momo", name: "MoMo", scheme: "momo", transferURL: URL(string: "momo://?refId=sacombank_cashout"))   // P05
    ]
    static func ordered(defaultBankCode: String?) -> [PaymentApp]   // Ứng dụng đã chọn đứng đầu
}
```

| Ứng dụng | Cách mở | Clipboard | Người dùng làm gì |
|---|---|---|---|
| Vietcombank | `vietcombankmobile://`, chỉ mở màn hình chính. VCB chỉ nhận dữ liệu từ đối tác có mã xác thực (P01) | Ảnh mã VietQR | Dán mã trong VCB |
| MoMo | `momo://?refId=sacombank_cashout`: mở thẳng màn "Chuyển tiền ngân hàng" (P05) | Ảnh mã VietQR | Dán mã: MoMo mở màn chuyển tiền ngân hàng với ngân hàng, số tài khoản, số tiền điền sẵn |

**P05 (đã tìm 28/11/2026).** MoMo mở màn hình nội bộ bằng `refId`. Mã của "Chuyển tiền ngân hàng" là `sacombank_cashout`. Cách tìm, dùng lại được cho app khác:
1. Cắm iPhone vào Mac. Tắt hẳn app đích (`xcrun devicectl device process terminate --pid …`).
2. Trong app tham khảo (ở đây là Nếp), bấm mở app đích một lần để app đích khởi động mới.
3. Thu nhật ký: `sudo log collect --device-udid <UDID> --last 3m --output x.logarchive`.
4. Tìm URL: iOS che URL trong nhật ký hệ thống (`momo:<private>`), nhưng SDK Airbridge trong MoMo ghi `handleDeeplink … URL: …` không che: `log show --archive x.logarchive --predicate 'subsystem CONTAINS[c] "airbridge"'`.
5. Xóa tệp nhật ký ngay sau đó vì chứa dữ liệu cá nhân của máy.

### `BankHandoff`

```swift
protocol BankHandoffing {
    @MainActor func open(_ apps: [PaymentApp], payload: String) async -> BankHandoff.Outcome
}

@MainActor
struct BankHandoff: BankHandoffing {
    enum Outcome: Equatable { case opened(appID: String), notInstalled(appName: String), failed(appName: String) }
}
```

Thứ tự trong `open` (BR-PAY-02, 03):
1. Chọn ứng dụng đầu tiên trong `apps` mà `canOpenURL(url)` trả `true`. Không có → `.notInstalled(apps.first?.name)` (MSG-E07).
2. `QRCodeImage.make(payload)`; đặt clipboard một mục duy nhất `public.png` (không có chữ), với tùy chọn `[.localOnly: true, .expirationDate: now + 120 giây]` (PD-4-03). Không lưu ảnh vào thư viện ảnh (review 28/11/2026).
3. `UIApplication.shared.open(transferURL ?? url)`. Trả `true` → `.opened(appID)`; `false` → `.failed(name)` (MSG-E08).

| Mã | Quyết định |
|---|---|
| PD-4-10 | `Outcome.opened` mang `appID` để ghi `bankAppID` (BR-PAY-05). Mã hiện tại trả `.opened` không có tham số: sửa ở S4 |
| PD-4-11 | Không có màn hình hay hộp thoại nào giữa Tiếp tục và ứng dụng ngân hàng (BR-PAY-02). Không xin quyền nào |

## 4.4 Ảnh QR

`QRCodeImage.make(_ text: String) -> UIImage?`: `CIQRCodeGenerator`, mức sửa lỗi `M`, viền tĩnh 4 ô nền trắng, phóng nguyên lần tới cạnh ≥ 600 px. Ảnh chỉ đưa vào clipboard; chi. không lưu gì vào thư viện ảnh (review 28/11/2026).

## 4.5 Sinh trắc học

```swift
enum BiometricAvailability: Equatable { case faceID, touchID, passcodeOnly, none }

protocol Biometric {
    func availability() -> BiometricAvailability
    /// Policy .deviceOwnerAuthentication: thất bại sinh trắc học thì iOS cho nhập mật mã (BR-LOCK-03).
    func authenticate(reason: String) async -> Bool
}
```

Bản thật dùng `LAContext`. `availability() == .none` (thiết bị không có mật mã) → BR-LOCK-04. Chuỗi lý do: "Mở khóa chi.".

## 4.6 Vòng đời ứng dụng

```swift
@MainActor @Observable
final class AppLifecycle {
    init(recurring: RecurringRepository, lock: AppLock, now: @escaping () -> Date)
    func handle(_ phase: ScenePhase)
}
```

| Sự kiện | Xử lý, theo thứ tự |
|---|---|
| Khởi động (lần `.active` đầu tiên) | 1. `recurring.generateDue()` (BR-REC-01). 2. `lock.lockIfNeeded(afterBackground: nil)` (BR-LOCK-01) |
| `.background` | Ghi `backgroundedAt = now()`. Dừng camera nếu đang mở (PD-4-05). Ghi dữ liệu widget nếu có thay đổi (4.8) |
| `.active` sau nền | 1. `recurring.generateDue()`. 2. `lock.lockIfNeeded(afterBackground: now() − backgroundedAt)`: khóa khi ≥ 60 giây. 3. `changes.storeMayHaveChanged()`: share extension có thể đã ghi (PD-3-11) |
| `.inactive` và `appLockEnabled` | Phủ lớp che nội dung (logo trên nền) để app switcher không lộ dữ liệu (BR-LOCK-02) |

Lỗi của `generateDue` chỉ ghi log, không chặn mở app.

## 4.7 Log

```swift
enum Log {
    static let data = Logger(subsystem: "download.homelabx.chi", category: "data")
    static let payment = Logger(subsystem: "download.homelabx.chi", category: "payment")
    static let qr = Logger(subsystem: "download.homelabx.chi", category: "qr")
    static let lifecycle = Logger(subsystem: "download.homelabx.chi", category: "lifecycle")
}
```

| Được ghi | Không được ghi |
|---|---|
| Mã lỗi (`VietQRError`, `RepositoryError`), loại thao tác, số lượng bản ghi | Số tài khoản đầy đủ (chỉ `DisplayFormat.logAccount`, kèm `privacy: .private`) |
| BIN, mã ứng dụng ngân hàng | Tên người nhận, ghi chú, nội dung chuyển khoản, số tiền |
| Thời gian thực hiện | Chuỗi QR thô |

Không có SDK phân tích hay báo lỗi (CLAUDE.md, SD 1.6).

## 4.8 Widget

Target `chiWidgets` (WidgetKit extension, bundle id `download.homelabx.chi.widgets`), nhúng trong app. Có một widget: **Thống kê**, cỡ vừa, lấy từ `InsightsWidget` của Dime (GPL v3).

| Phần | Nội dung |
|---|---|
| Cấu hình | `AppIntentConfiguration`, chọn Tuần này / Tháng này / Năm nay (mặc định tuần) |
| Bên trái | "Đã chi tuần này…", tổng tiền, cột theo ngày (tuần, tháng) hoặc tháng (năm); hôm nay đậm, đường trung bình "TB" khi đủ dữ liệu |
| Bên phải | Thanh tỷ lệ, 3 danh mục cấp 1 lớn nhất kèm %, hai nút icon Quét QR (`chi://scan`) và Thêm khoản chi (`chi://new-expense`) |
| Chạm widget | `chi://insights`: mở tab Thống kê |
| Timeline | Hai mục: bây giờ và nửa đêm tới (`Calendar.chi`), rồi tải lại |

**Dữ liệu.** App và widget chung App Group `group.download.homelabx.chi`. App ghi `SpendingSnapshot` (ChiDomain) thành `spending-snapshot.json` ở gốc thư mục group: tổng tiền theo ngày và danh mục cấp 1 trong 400 ngày, cùng tên, icon, màu của các danh mục đó. Không có người nhận, số tài khoản, ghi chú, nội dung chuyển khoản. Widget tự tính tuần/tháng/năm từ đó nên vẫn đúng khi qua ngày mà không mở app.

**Khi nào ghi.** `WidgetSnapshotWriter` (ở `chi/App`, vì cần `DataStack`) chạy lúc app sang `.inactive` hoặc `.background` (4.6), chỉ khi `DataChanges.revision` đã đổi từ lần ghi trước, rồi gọi `WidgetCenter.reloadAllTimelines()`. Ghi ở `.inactive` khi app vẫn ở foreground nên lần tải lại không bị tính vào hạn mức của widget.

**Widget không đọc SwiftData**, chỉ đọc `spending-snapshot.json`. Ghi snapshot dùng chung `DataStack.writeSpendingSnapshot()` (ChiData) cho app và share extension.

**Liên kết `chi://`.** `AppRouter.open(_:)` xử lý `insights`, `scan`, `new-expense`. W02 và W05 chỉ hiện sau khi mở khóa (C03), không bao giờ hiện đè lên màn hình khóa.

## 4.9 Share extension

Target `chiShare` (bundle id `download.homelabx.chi.share`), nhúng trong app, nhận đúng 1 ảnh (`NSExtensionActivationSupportsImageWithMaxCount = 1`). Hiện W10.

| Bước | Cách làm |
|---|---|
| Mở CSDL | `StoreLocation.sharedIfReady` (PD-3-11); chưa có thì báo mở app trước |
| Lấy ảnh | `NSItemProvider` dạng `public.image`, không được thì `UIImage`; thu nhỏ tối đa 2048 px |
| Đọc chữ | `VNRecognizeTextRequest` (accurate, `vi-VT`/`en-US`, không sửa chính tả) → `ReceiptLine` (chữ, vị trí, chiều cao, gốc trên trái) |
| Model | iOS 26+ và `SystemLanguageModel.default` sẵn sàng: `LanguageModelSession` với `@Generable ReceiptFields` (số tiền, tên người nhận, nội dung), đầu vào là `ReceiptReader.rows` (mỗi hàng "nhãn \| giá trị"). Model chạy trên máy. `FoundationModels` liên kết yếu (`-weak_framework`) để extension vẫn chạy trên iOS 18 |
| Quyết định | `ReceiptReader` (ChiDomain, có test): số tiền BR-RCP-02, thời gian BR-RCP-03, ghi chú BR-RCP-05, trùng BR-RCP-04 |
| Form | Chính `TransactionFormScreen` (W05) với `prefill: ManualPrefill` và `close` (extension không tự `dismiss` được vì W05 là gốc), môi trường `AppData(stack:)` và `AppRouter`. Lưu qua `addManual` như W05, `onSaved` ghi `writeSpendingSnapshot()` và gọi `WidgetCenter.reloadAllTimelines()` |

**Dùng chung mã với app.** Các tệp W05 cần được biên dịch thêm vào `chiShare` bằng ngoại lệ thành viên của thư mục `chi` (`PBXFileSystemSynchronizedBuildFileExceptionSet`): `AppData`, `AppRouter`, `AppMessage`, `BankDirectory`, `TransactionFormScreen`, `AmountEntryCard`, `AmountCalculatorPad`, `TransactionDisplay`, `CategoryQuickGrid`, `CategoryPicker`, `ChiStyle`, `CategoryStyle`, `AlertButtons`, `AlertToast`, `Color`, `FontExtension`, `GlassStyle`, `CustomTabBar`, và tài nguyên `banks.json` (`AppData` đọc danh sách ngân hàng khi khởi tạo; thiếu tệp thì bản Debug dừng ở `assertionFailure`). Extension không được gọi `UIApplication.shared`, nên phần dùng nó tách khỏi các tệp trên: `AppData.paymentApps` nằm ở `BankLauncher.swift`, `BankHandoff.Outcome.message` ở `BankHandoff.swift`, `glassBackground`/`sheetBackground`/`glassTint` ở `GlassStyle.swift`. Thêm tệp vào W05 mà extension báo thiếu thì thêm vào danh sách này. Màu và icon là bản sao trong `chiShare/Assets.xcassets`.
