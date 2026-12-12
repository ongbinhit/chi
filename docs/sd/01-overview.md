# 1. Tổng quan hệ thống

## 1.1 Mục tiêu

chi. ghi nhận chi tiêu ngay trong lúc thanh toán. Người dùng quét VietQR trong chi., chọn danh mục, rồi chuyển khoản bằng ứng dụng ngân hàng. Khi quay lại và xác nhận thành công, khoản chi đã có sẵn trong lịch sử và thống kê, không cần nhập lại.

## 1.2 Phạm vi phiên bản 1

**Trong phạm vi:** các chức năng F01–F18 ở mục 1.3.

**Ngoài phạm vi:**

- Khoản thu, chuyển tiền giữa các tài khoản của chính người dùng (xem Q02).
- Nhiều loại tiền tệ.
- Đồng bộ đám mây, dùng trên nhiều thiết bị.
- Tự động đọc kết quả giao dịch từ SMS, thông báo biến động số dư hay API ngân hàng.
- Ngân sách theo từng danh mục (xem Q04).
- Siri Shortcuts, thông báo đẩy.

## 1.3 Danh sách chức năng

| Mã | Chức năng | Màn hình | Mô tả |
|---|---|---|---|
| F01 | Quét VietQR | W02 | Quét bằng camera hoặc từ ảnh, có đèn flash, báo lỗi khi mã không hợp lệ |
| F02 | Xem trước chuyển khoản | W03 | Hiển thị thông tin người nhận, nhập số tiền khi QR tĩnh, chọn danh mục và ghi chú |
| F03 | Mở ứng dụng ngân hàng | W03, W07 | Bấm Tiếp tục là mở thẳng ứng dụng ngân hàng với số tiền, số tài khoản và nội dung chuyển khoản (lấy từ ghi chú). Chuyển lại từ W07 khi lần trước chưa thành công |
| F04 | Ghi nhận khoản chi QR | W03 | Mở được ứng dụng ngân hàng là ghi nhận, không hỏi kết quả. Chuyển không thành công thì xóa bản ghi hoặc Chuyển lại |
| F05 | Ghi nhớ danh mục theo người nhận | W03, W07 | Tự chọn sẵn danh mục cho người nhận đã ghi nhớ |
| F06 | Thêm khoản chi thủ công | W05 | Ghi nhận khoản chi không qua QR, ví dụ tiền mặt |
| F07 | Tra cứu giao dịch | W06 | Tìm kiếm, lọc theo thời gian, danh mục |
| F08 | Sửa, xóa giao dịch | W05, W07 | Chỉ thay đổi bản ghi trong chi. |
| F09 | Tổng quan | W01 | Tổng chi tháng, so sánh tháng trước, xu hướng, ngân sách, giao dịch gần đây |
| F10 | Thống kê | W08, W08-01 | Theo tuần, tháng, năm hoặc khoảng tùy chọn; theo danh mục cha, đi sâu vào danh mục con; so sánh kỳ trước |
| F11 | Ngân sách tháng | W09-02, W01 | Đặt hạn mức tổng cho mỗi tháng, cảnh báo khi gần chạm và khi vượt |
| F12 | Quản lý danh mục | W09-03, W09-04, W09-12, W09-13, C01 | Thêm, sửa, sắp xếp, ẩn, xóa, danh mục con (2 cấp), yêu thích, gộp, khôi phục mặc định |
| F13 | Chi phí định kỳ | W09-05, W09-06 | Khai báo khoản chi lặp lại; đến hạn thì tự ghi nhận khoản chi **[Đề xuất]** |
| F14 | Khóa ứng dụng | W09-07, C03 | Mở khóa bằng Face ID/Touch ID hoặc mật mã thiết bị |
| F15 | Sao lưu và khôi phục | W09-08 | Xuất toàn bộ dữ liệu ra tệp, khôi phục từ tệp |
| F16 | Xuất dữ liệu | W09-09 | Xuất lịch sử giao dịch ra CSV mở được bằng Excel |
| F17 | Giao diện | W09-10 | Sáng, tối, theo hệ thống |
| F19 | Ghi khoản chi từ ảnh biên lai | W10 | Chia sẻ ảnh chụp biên lai của app ngân hàng hoặc ví sang chi.; đọc ngay trên máy số tiền, thời gian, người nhận, nội dung; chọn danh mục rồi lưu. Không gửi ảnh ra ngoài |
| F18 | Widget Thống kê | Màn hình chính | Widget cỡ vừa lấy từ Dime: đã chi tuần, tháng hoặc năm này, cột theo ngày/tháng có đường trung bình, tỷ lệ 3 danh mục lớn nhất, hai nút Quét QR (W02) và Thêm khoản chi (W05). Chạm widget mở W08 |
| F18 | Ngân hàng | W09-01 | Chọn ứng dụng dùng để thanh toán: Vietcombank hoặc MoMo |

## 1.4 Kiến trúc

```mermaid
flowchart TB
  subgraph APP[chi.]
    UI[Giao diện<br/>W01–W09, C01–C03]
    subgraph DOMAIN[Nghiệp vụ]
      QR[VietQR Parser]
      PAY[Payment Coordinator]
      BL[Bank Launcher]
      CAT[Category Suggester]
      ST[Stats & Budget]
      REC[Recurring Scheduler]
      BK[Backup & Export]
      LOCK[App Lock]
    end
    DB[(Cơ sở dữ liệu cục bộ)]
    RES[[Tài nguyên tĩnh<br/>ngân hàng, biểu tượng, màu]]
  end
  UI --> DOMAIN
  DOMAIN --> DB
  QR --> RES
  CAM[Camera, thư viện ảnh] --> QR
  BL --> VCB[VCB Digibank]
  LOCK --> BIO[Face ID / Touch ID]
  BK --> FILES[Files, Share sheet]
```

| Thành phần | Trách nhiệm | Quy tắc |
|---|---|---|
| VietQR Parser | Kiểm tra CRC, tách dữ liệu VietQR, tra tên ngân hàng theo BIN | BR-QR |
| Payment Coordinator | Ghi nhận giao dịch khi mở được ứng dụng ngân hàng; Chuyển lại không tạo giao dịch mới | BR-PAY |
| Bank Launcher | Mở ứng dụng ngân hàng theo cách được chọn sau PoC | BR-PAY, P01 |
| Category Suggester | Gợi ý danh mục theo người nhận, cập nhật danh mục ghi nhớ | BR-CAT |
| Stats & Budget | Tính tổng chi, tỷ lệ danh mục, so sánh kỳ trước, tiến độ ngân sách | BR-STAT, BR-BUD |
| Recurring Scheduler | Tạo giao dịch khi chi phí định kỳ đến hạn | BR-REC |
| Backup & Export | Sao lưu, khôi phục, xuất CSV | BR-BAK, BR-EXP |
| App Lock | Khóa và mở khóa ứng dụng | BR-LOCK |

Sơ đồ trên là góc nhìn chức năng. Cách tổ chức mã nguồn, các tầng và công nghệ đề xuất (SwiftUI, SwiftData, iOS 18) ở [chương 7](07-architecture.md). Thiết kế dữ liệu ở [chương 3](03-data.md) không phụ thuộc lựa chọn lưu trữ.

## 1.5 Hệ thống bên ngoài

| Hệ thống | Cách tương tác | Ghi chú |
|---|---|---|
| VCB Digibank | chi. chỉ mở ứng dụng. Không có API, không nhận kết quả trả về | Cách mở và khả năng truyền sẵn thông tin cần PoC (P01) |
| Camera, thư viện ảnh | Đọc mã QR | Chọn ảnh từ thư viện không cần xin quyền truy cập toàn bộ thư viện |
| Face ID / Touch ID | Xác thực mở khóa | Cho phép dùng mật mã thiết bị khi sinh trắc học thất bại |
| Files, Share sheet | Lưu tệp sao lưu, tệp CSV; chọn tệp để khôi phục | Người dùng tự chọn nơi lưu |

chi. không có server và không gọi mạng.

## 1.6 Yêu cầu phi chức năng

| Hạng mục | Yêu cầu |
|---|---|
| Quyền riêng tư | Không kết nối mạng. Không dùng SDK analytics, quảng cáo hay báo cáo lỗi. Không ghi log số tài khoản đầy đủ, chỉ ghi dạng `****1234` |
| Bảo mật | Dữ liệu nằm trong sandbox của ứng dụng, bật Data Protection của iOS. Không lưu mật khẩu, PIN hay OTP ngân hàng. Khi bật khóa ứng dụng, che nội dung trong app switcher |
| Độ tin cậy | Không mất giao dịch nếu ứng dụng bị tắt giữa phiên thanh toán (BR-PAY-02). Mỗi thao tác ghi dữ liệu là atomic |
| Hiệu năng **[Đề xuất]** | Mở W03 dưới 1 giây kể từ khi mã QR nằm trong khung. W01, W06, W08 hiển thị dưới 0,5 giây với 20.000 giao dịch |
| Khả năng sử dụng | Nút Quét QR ở giữa tab bar. Thao tác chính nằm trong vùng ngón cái. Hỗ trợ Dynamic Type và VoiceOver. Độ tương phản chữ tối thiểu 4.5:1 |
| Ngôn ngữ | Tiếng Việt |
| Giao diện | Sáng, tối, theo hệ thống |
| Nâng cấp | Dữ liệu cũ được migrate khi đổi schema. Mỗi lần đổi schema có test migration |
