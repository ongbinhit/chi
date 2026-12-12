# Ghi chú phát triển

Ứng dụng iOS của chi. (bundle id `download.homelabx.chi`). Mọi màn hình ở `docs/sd/02-screens.md` đã chạy trên dữ liệu thật lưu trên máy (SwiftData) và quy tắc nghiệp vụ có test. Bộ giao diện lấy từ [Dime](https://github.com/rafsoh/dimeApp).

## Chạy thử

1. Mở `chi.xcodeproj` bằng Xcode 26 trở lên.
2. Chọn scheme `chi`, chọn một iPhone simulator, nhấn Run.

Hoặc từ terminal:

```sh
xcodebuild -project chi.xcodeproj -scheme chi -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
cd Packages/ChiDomain && swift test   # test quy tắc trên macOS, không cần simulator
cd Packages/ChiData && swift test     # test lưu trữ (SwiftData trong bộ nhớ)
```

## Dữ liệu

App lưu dữ liệu thật bằng SwiftData trên máy (`Packages/ChiData`), quy tắc nghiệp vụ ở `Packages/ChiDomain`. Thiết kế chi tiết: [docs/pd](pd/README.md). Mở lần đầu app chỉ có 15 danh mục mặc định. App không có dữ liệu mẫu hay công cụ debug nào.

| Việc | Lệnh |
|---|---|
| Test nghiệp vụ | `cd Packages/ChiDomain && swift test` |
| Test dữ liệu | `cd Packages/ChiData && swift test` |

Màn hình đọc ghi qua `App/AppData.swift`. Lỗi ghi được chuyển thành thông báo ở `App/AppMessage.swift`. Trên simulator không có camera và app ngân hàng, nên luồng quét QR và "Tiếp tục" cần thử trên iPhone thật.

## Nguồn gốc và giấy phép

Mã trong `chi/DesignSystem` và tài nguyên trong `chi/Resources` lấy từ Dime (https://github.com/rafsoh/dimeApp, commit `b1f024f`). Dime phát hành theo **GNU GPL v3**, nên project này cũng chịu GPL v3; xem [LICENSE](LICENSE). Nếu phát hành chi. (kể cả trên App Store), mã nguồn phải được công bố theo GPL v3.


Danh sách 76 ngân hàng (`chi/Resources/banks.json`) lấy từ [vietqr-core](https://github.com/Ngochiendev/vietqr-core) (MIT). Logo (`Assets.xcassets/BankLogos`) tải một lần từ `cdn.vietqr.io` và thu về rộng 300 px; logo là nhãn hiệu của từng ngân hàng. App không tải gì từ mạng lúc chạy. Cập nhật danh sách: tải lại `banks.json` và logo rồi build bản mới.

## Cấu trúc

Theo `docs/sd/07-architecture.md`.

```
chi.xcodeproj          Project Xcode. Thư mục chi/ được đồng bộ tự động: thêm file vào là có trong target
Config/                Info.plist (quyền camera, Face ID, scheme app ngân hàng, scheme chi://), Info.plist và entitlements của widget và share extension, App Group
Packages/ChiDomain/    Swift package: quy tắc nghiệp vụ thuần Swift. Swift 6, có test
Packages/ChiData/      Swift package: SwiftData, repository, cài đặt, sao lưu. Swift 6, có test
chi/
  App/                 ChiApp, RootView, AppRouter, AppData, AppLifecycle, ChiTabBar, AppMessage (chương 5), WidgetSnapshotWriter
  Features/
    Home/              W01
    Payment/           W02, W03, C05
    Transactions/      W05, W06, W07, C02
    Insights/          W08, W08-01
    Categories/        W09-03, W09-04, W09-12, W09-13, C01
    Recurring/         W09-05, W09-06
    AppLock/           W09-07, C03
    Settings/          W09, W09-01, W09-02, W09-08, W09-09, W09-10, W09-11
    Shared/            View dùng chung có biết kiểu ChiDomain: dòng giao dịch, số tiền
  DesignSystem/        Bộ giao diện lấy từ Dime
    Chi/               Phần thêm cho chi.: màu lime, nút, thẻ, biểu tượng danh mục, ô nhập tiền
    Components/        Nút xác nhận, chọn danh mục, feature tip
    Shapes/            DonutSemicircle
    Views/             CustomTabBar
    Utilities/         Glass components, toast, bottom sheet, wiggle, font, màu, bàn phím, pull-to-search…
    Models/            Kiểu dữ liệu hiển thị dùng cho các component
  Data/                Danh sách ngân hàng (BankDirectory)
  Platform/            Camera, đọc QR từ ảnh, mở app ngân hàng, Face ID
  Resources/
    Assets.xcassets    Màu, màu danh mục, icon, icon tab bar, logo ngân hàng, logo chi.
    banks.json         76 ngân hàng
chiWidgets/            Widget extension: widget Thống kê lấy từ InsightsWidget của Dime (GPL v3), màu copy từ app
chiShare/              Share extension W10: ghi khoản chi từ ảnh biên lai (Vision + Foundation Models trên máy)
```

Không dùng thư viện bên thứ ba. Chữ dùng SF Pro Rounded của hệ thống, biểu đồ dùng Swift Charts của Apple.

## Không lấy từ Dime

| Phần | Lý do |
|---|---|
| Các màn hình (HomeView, LogView, InsightsView, TransactionView, CategoryView, BudgetView, Settings…) | Gắn chặt với Core Data và DataController của Dime. Sẽ chuyển dần từng màn hình khi làm màn hình tương ứng của chi. |
| Lớp dữ liệu (Core Data, CloudKit, sao lưu, CSV, tỷ giá) | chi. có thiết kế dữ liệu riêng (`docs/sd/03-data.md`) |
| Các widget khác, Siri Intents, Shortcuts | Ngoài phạm vi phiên bản 1. Chỉ lấy widget Insights (xem `chiWidgets/`) |
| Sentry | Trái nguyên tắc không gửi dữ liệu ra ngoài |
| `ConversionNote`, `CurrencyPicker` | Chỉ dùng cho đa tiền tệ; chi. chỉ dùng VND |
| Icon ứng dụng của Dime (`AppIcon*`, `app-icon`) | Là nhận diện thương hiệu Dime. `AppIcon` hiện để trống, chờ icon của chi. |
| Thư viện Popovers, SwiftUI-Introspect, CrookedText, IsScrolling, CloudKitSyncMonitor, Alamofire, ConfettiSwiftUI | Không màn hình nào của chi. dùng tới |
| Font đi kèm (Allo, Atkinson, Fraunces, Geist) và bộ chọn font | chi. chỉ dùng SF Pro Rounded |
| Toolbar, LineGraph, InsightsStyle, NumberPad, SuggestedTransactions, Ring, CustomCapsule, Pencil, RoundedTriangle… | Đã copy rồi gỡ bỏ ngày 28/11/2026 vì không màn hình nào dùng |

## Thay đổi so với mã gốc của Dime

Mỗi file đã sửa có ghi chú `chi:` ở chỗ sửa.

| File | Thay đổi |
|---|---|
| `TransactionCategoryPicker.swift` | Nhận mảng `PickerCategory` thay vì đọc Core Data. Nút sửa danh mục gọi callback `onEditCategories` thay vì mở `CategoryView` của Dime. Bỏ init chọn danh mục cho ngân sách |
| `CustomTabBar.swift` | Bỏ phụ thuộc `AppLockViewModel` và modifier `addTransactionSheet` (mở màn hình của Dime) |
| `FeatureTips.swift` | Bỏ kiểm tra `DemoDataset` dùng cho ảnh chụp App Store của Dime |
| `TabBarHiding.swift` | Bọc các API iOS 27.1 bằng `#if compiler(>=6.4)`, để build được bằng Xcode 26 |
| `FontExtension.swift` | Chỉ còn SF Pro Rounded, bỏ bộ chọn font |
| Mọi file dùng App Group của Dime | Dùng `UserDefaults.standard`; chi. không có App Group |

Các file tách ra từ file lớn của Dime, giữ nguyên nội dung: `Uncategorised`, `CategoryEditorTitle`, `LocaleCurrencySymbol`. File mới viết cho chi.: `PickerCategory`.

## Việc còn lại

- **Bundle ID** là `download.homelabx.chi` (domain `chi.homelabx.download`), ký bằng Personal Team. Cần tài khoản Apple Developer trước khi phát hành.
- **Chữ tiếng Anh còn sót** trong vài component của Dime chưa dùng tới (`CategoryPickerSheet`, `NewCategoryCapsule`…). Mọi màn hình của chi. đã viết tiếng Việt.
- **Deployment target** là iOS 18 (Q01 đã chốt).
- **Cảnh báo deprecated** (`onChange(of:perform:)`, `Locale.languageCode`…) đến từ mã gốc viết cho iOS 15. Chưa sửa để giữ nguyên mã Dime.
- **Biểu tượng danh mục:** dùng SF Symbols theo `docs/sd/03-data.md` (Dime dùng emoji). Bộ 45 biểu tượng và bảng 25 màu nằm ở `DesignSystem/Chi/CategoryStyle.swift`.
- **Nhóm đề xuất của C01** đang theo giả định của Q14 (danh mục ghi nhớ, gần đây, yêu thích), chờ phần còn lại của đặc tả danh mục.
