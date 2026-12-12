<p align="center">
  <img src="docs/images/logo.svg" width="96" alt="chi.">
</p>

<h1 align="center">chi.</h1>

<p align="center">
  <b>Scan. Pay. Track.</b><br>
  Quét VietQR, mở app ngân hàng để trả tiền, và khoản chi được ghi lại luôn.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-18%2B-black" alt="iOS 18+">
  <img src="https://img.shields.io/badge/Swift-6-orange" alt="Swift 6">
  <img src="https://img.shields.io/badge/license-GPL--3.0-blue" alt="GPL-3.0">
</p>

<p align="center">
  <img src="docs/images/home.png" width="220" alt="Tổng quan">
  <img src="docs/images/scan.png" width="220" alt="Quét QR">
  <img src="docs/images/insights.png" width="220" alt="Thống kê">
  <img src="docs/images/new.png" width="220" alt="Thêm khoản chi">
</p>

<p align="center"><sub>Ảnh chụp từ simulator với dữ liệu giả.</sub></p>

## chi. là gì?

**chi.** (Cash History & Insights) là app quản lý chi tiêu cá nhân cho iPhone, viết cho người dùng ở Việt Nam.

Mỗi lần trả tiền bằng mã QR, bạn quét mã trong chi. thay vì trong app ngân hàng. chi. đọc thông tin người nhận và số tiền, mở app ngân hàng để bạn chuyển khoản, và ghi lại khoản chi. Bạn không phải nhập tay sau mỗi lần thanh toán.

## Tính năng

- **Quét VietQR**: đọc mã bằng camera hoặc từ ảnh, kiểm tra CRC theo chuẩn EMVCo/NAPAS. Mã sai thì báo lỗi, không đoán.
- **Chuyển khoản**: mở app ngân hàng (hiện có Vietcombank và MoMo). chi. không bao giờ hỏi mật khẩu hay OTP.
- **Tự phân loại**: gợi ý danh mục theo lần trước trả cho cùng người nhận (ngân hàng + số tài khoản).
- **Thống kê**: theo tuần, tháng, năm và theo danh mục.
- **Ngân sách tháng**: xem đã dùng bao nhiêu, còn lại bao nhiêu.
- **Chi định kỳ**: tự ghi các khoản lặp lại như tiền nhà, gói cước.
- **Ghi từ biên lai**: chia sẻ ảnh biên lai vào chi., app đọc chữ ngay trên máy.
- **Widget** màn hình chính, **khoá bằng Face ID**, **sao lưu / khôi phục** và **xuất CSV**.

## Quyền riêng tư

- Dữ liệu chỉ nằm trên iPhone của bạn (SwiftData). Không có server, không analytics, không gửi crash log.
- App không tải gì từ mạng khi chạy.
- Không dùng thư viện bên thứ ba.

## Cài đặt

chi. chưa có trên App Store. Bạn tự build từ mã nguồn:

**Cần có:** máy Mac, Xcode 26 trở lên, iPhone chạy iOS 18 trở lên. Tài khoản Apple miễn phí là đủ.

1. Clone repo:
   ```sh
   git clone https://github.com/ongbinhit/chi.git
   ```
2. Mở `chi.xcodeproj` bằng Xcode.
3. Với từng target `chi`, `chiWidgets`, `chiShare`: vào **Signing & Capabilities**, chọn Team của bạn.
4. Nếu Xcode báo bundle id đã có người dùng, đổi `download.homelabx.chi` thành id của bạn (ví dụ `com.tenban.chi`) ở cả 3 target, và đổi App Group `group.download.homelabx.chi` trong các file `Config/*.entitlements` và trong `SpendingSnapshot.appGroupID` cho khớp.
5. Cắm iPhone, chọn scheme `chi`, bấm **Run**.

> Với tài khoản Apple miễn phí, app hết hạn sau 7 ngày và cần build lại. `scripts/auto-install.sh` có thể tự build và cài lại khi sắp hết hạn.

Simulator không có camera và app ngân hàng, nên quét QR và chuyển khoản cần thử trên iPhone thật.

## Chạy test

```sh
cd Packages/ChiDomain && swift test   # quy tắc nghiệp vụ: VietQR, tiền, ngân sách, thống kê…
cd Packages/ChiData && swift test     # lưu trữ, sao lưu
```

## Cấu trúc

```
chi/                 App chính (SwiftUI)
chiWidgets/          Widget màn hình chính
chiShare/            Share extension: ghi khoản chi từ ảnh biên lai
Packages/ChiDomain/  Quy tắc nghiệp vụ, thuần Swift, có test
Packages/ChiData/    Lưu trữ SwiftData, sao lưu, xuất CSV
docs/                Hướng dẫn sử dụng và tài liệu thiết kế
```

Tài liệu thêm:

- [Hướng dẫn sử dụng](docs/user-guide.md)
- [Ghi chú phát triển](docs/development.md)
- [Đặc tả màn hình và nghiệp vụ](docs/sd/README.md)
- [Thiết kế chi tiết](docs/pd/README.md)

## Đóng góp

Mọi góp ý đều được chào đón. Mở [issue](https://github.com/ongbinhit/chi/issues) để báo lỗi hoặc đề xuất, hoặc gửi pull request.

## Giấy phép và ghi công

- Mã nguồn phát hành theo [GNU GPL v3](LICENSE). Bộ giao diện lấy từ [Dime](https://github.com/rafsoh/dimeApp) (GPL v3), nên chi. cũng theo GPL v3.
- Danh sách ngân hàng lấy từ [vietqr-core](https://github.com/Ngochiendev/vietqr-core) (MIT).
- Logo ngân hàng là nhãn hiệu của từng ngân hàng, chỉ dùng để nhận diện.
- chi. là dự án cá nhân, không liên kết với NAPAS, VietQR hay bất kỳ ngân hàng nào.
