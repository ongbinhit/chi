# chi. — Thiết kế cơ bản

| | |
|---|---|
| Sản phẩm | chi. (Cash History & Insights) |
| Phiên bản tài liệu | 0.1, bản nháp |
| Ngày cập nhật | 27/11/2026 |
| Trạng thái | Chờ duyệt các mục **[Đề xuất]** và [vấn đề mở](06-open-issues.md) |

## Mục đích

Tài liệu mô tả chi. ở mức chức năng: màn hình, dữ liệu, xử lý nghiệp vụ và thông báo. Đây là căn cứ để làm thiết kế chi tiết, lập trình và viết test case. Tài liệu không quy định cách cài đặt cụ thể như class, hàm hay thư viện.

## Tài liệu nguồn

- [Hướng dẫn sử dụng](../user-guide.md): mô tả màn hình W01–W09 theo prototype.
- [Đặc tả quản lý danh mục](../category-management-spec.md): danh mục con, ẩn, yêu thích, gộp, khôi phục mặc định, sắp xếp.
- [CLAUDE.md](../../CLAUDE.md): nguyên tắc nghiệp vụ, quyền riêng tư và quy ước.

## Mục lục

| # | Tài liệu | Nội dung |
|---|---|---|
| 1 | [Tổng quan hệ thống](01-overview.md) | Phạm vi, danh sách chức năng, kiến trúc, yêu cầu phi chức năng |
| 2 | [Thiết kế màn hình](02-screens.md) | Danh sách màn hình, sơ đồ chuyển màn hình, chi tiết từng màn hình |
| 3 | [Thiết kế dữ liệu](03-data.md) | Mô hình dữ liệu, enum, dữ liệu khởi tạo, ràng buộc |
| 4 | [Thiết kế xử lý](04-business-logic.md) | Đọc VietQR, luồng thanh toán, gợi ý danh mục, thống kê, ngân sách, sao lưu |
| 5 | [Danh sách thông báo](05-messages.md) | Thông báo lỗi, xác nhận, thông tin |
| 6 | [Vấn đề mở & PoC](06-open-issues.md) | Việc cần kiểm chứng và câu hỏi chờ quyết định |
| 7 | [Kiến trúc phần mềm](07-architecture.md) | Tầng, quy tắc phụ thuộc, thư mục theo tính năng, điều hướng, dữ liệu, kiểm thử |

Thiết kế chi tiết để lập trình (chữ ký hàm, schema SwiftData, luồng từng màn hình, ca kiểm thử, kế hoạch hiện thực) ở [docs/pd](../pd/README.md).

## Quy ước

- **Mã màn hình:** W01–W09 theo hướng dẫn sử dụng. Màn hình con của Cài đặt là `W09-xx`. Thành phần dùng chung là `Cxx`.
- **Mã khác:** chức năng `Fxx`, quy tắc nghiệp vụ `BR-xxx-nn`, thông báo `MSG-Xnn`, PoC `Pxx`, câu hỏi `Qxx`.
- **[Đề xuất]:** quyết định thiết kế không có trong tài liệu nguồn, cần xác nhận trước khi chốt.
- **Tiền:** VND, lưu số nguyên, hiển thị dạng `125.000 ₫`.
- **Thời gian:** gom nhóm theo múi giờ `Asia/Ho_Chi_Minh`. Tuần bắt đầu từ thứ Hai.

## Giả định

| Mã | Giả định | Căn cứ |
|---|---|---|
| A1 | Nền tảng là iOS, giao diện viết bằng SwiftUI | Tài liệu nguồn nhắc Face ID/Touch ID và SF Pro. Chưa chốt, xem Q01 |
| A2 | Một người dùng trên một thiết bị, không có tài khoản hay đăng nhập | Dữ liệu lưu trên thiết bị |
| A3 | Phiên bản 1 chỉ ghi nhận khoản chi, không có khoản thu | Các màn hình chỉ mô tả chi tiêu. Xem Q02 |
| A4 | Người dùng chọn ngân hàng mặc định trong toàn bộ danh sách. Mở được và điền sẵn được thông tin cho ứng dụng của ngân hàng nào là kết quả của PoC P01; mặc định là Vietcombank | Review mockup 27/11/2026 |
| A5 | Ứng dụng không kết nối mạng | Lưu trữ cục bộ, không có server |

## Thuật ngữ

| Thuật ngữ | Ý nghĩa |
|---|---|
| VietQR | Chuẩn mã QR chuyển khoản liên ngân hàng của NAPAS, dựa trên EMVCo Merchant-Presented QR |
| BIN | Mã 6 chữ số định danh ngân hàng trong VietQR, ví dụ `970436` là Vietcombank |
| QR tĩnh | VietQR không chứa số tiền. Người dùng tự nhập số tiền |
| QR động | VietQR có sẵn số tiền. W03 điền sẵn số tiền này, người dùng vẫn sửa được |
| Người nhận | Một cặp (BIN, số tài khoản). Dùng làm khóa để ghi nhớ danh mục |
| Chuyển lại | Mở lại ứng dụng ngân hàng từ W07 với người nhận, số tiền và nội dung chuyển khoản của một giao dịch QR đã ghi nhận, khi lần chuyển trước chưa thành công. Không tạo giao dịch mới |

## Lịch sử thay đổi

| Phiên bản | Ngày | Nội dung |
|---|---|---|
| 0.1 | 27/11/2026 | Bản nháp đầu tiên |
| 0.2 | 27/11/2026 | Bổ sung quản lý danh mục theo đặc tả mới: danh mục con 2 cấp, ẩn, yêu thích, gộp, khôi phục mặc định, các chế độ sắp xếp. Thêm W08-01, W09-12, W09-13 |
| 0.3 | 27/11/2026 | Thêm chương 7 Kiến trúc phần mềm |
| 0.4 | 27/11/2026 | Chương 7: thêm `Features/Shared`, thư mục `Mock` tạm thời cho giai đoạn mockup, `AppRoute` dùng chung cho các tab |
| 0.5 | 27/11/2026 | W03 theo review mockup: số tiền luôn sửa được, bỏ tên gợi nhớ, thêm "Lưu người nhận", ẩn nội dung chuyển khoản, ô ghi chú cao hơn. Thêm Q15 |
| 0.6 | 27/11/2026 | W03: danh mục thành lưới 5 ô đề xuất + "Xem thêm" mở C01; bỏ công tắc ghi nhớ danh mục, "Lưu người nhận" thay thế |
| 0.7 | 27/11/2026 | W03: nút "Tiếp tục", chuyển số tiền, số tài khoản và mã giao dịch chi. sang ngân hàng (BR-PAY-11). W05 cùng bố cục với W03. Thêm Q16 |
| 0.8 | 27/11/2026 | Bỏ phương thức thanh toán khỏi dữ liệu và màn hình. Ngân hàng mặc định chọn trong toàn bộ 76 ngân hàng có logo (nguồn vietqr-core) |
| 0.9 | 28/11/2026 | W03 giao cho ứng dụng ngân hàng bằng ảnh VietQR (P01, 4.3). W09-01 đổi tên "Ngân hàng", chỉ còn Vietcombank và MoMo |
| 1.0 | 28/11/2026 | Bỏ trạng thái giao dịch và màn hình xác nhận W04: mở được ứng dụng ngân hàng là ghi nhận khoản chi (BR-PAY-05, 06). Thêm C04 Chuyển khoản bằng ứng dụng và nút "Chuyển lại" ở W07 (BR-PAY-08). W07 có biểu tượng danh mục, bỏ dòng lưu ý. W08: sheet khoảng tùy chọn mở theo kỳ đang xem. W09-11 làm lại theo thiết kế mới. W05 gộp tên khoản chi và ghi chú làm một ô (BR-FMT-04). Thêm Q17 |
| 1.1 | 28/11/2026 | W03 điền sẵn ghi chú của lần chuyển trước cho người nhận đã lưu (BR-PAY-12) |
| 1.2 | 28/11/2026 | W02 thiết kế lại: nút Đóng dạng chữ, khung ngắm lớn hơn, dòng hướng dẫn, hàng nút Chọn ảnh / Dán QR/STK / Ghi tay |
| 1.3 | 28/11/2026 | W03 và W05 gọn lại, số tiền là trọng tâm, nội dung không bị bàn phím số che; W05 đưa ngày giờ xuống dưới số tiền. W06 mở từ W01, W08, W08-01 được push vào tab đang đứng, có nút quay lại |
| 1.4 | 28/11/2026 | W03: người nhận hiện 3 dòng (chủ TK, STK, tên đầy đủ ngân hàng); nội dung CK trong QR đưa vào ghi chú (BR-PAY-12). Thêm Q18 |
| 1.5 | 28/11/2026 | Tiếp tục ở W03 và Chuyển lại ở W07 mở thẳng ứng dụng ngân hàng, bỏ C04. Nội dung chuyển khoản lấy từ ghi chú: bỏ dấu, tối đa 25 ký tự (BR-PAY-11); bỏ mã `CHI…` |
| 1.6 | 28/11/2026 | Thêm [thiết kế chi tiết](../pd/README.md). Bỏ `Payee.alias` (Q09). Thêm P05 (link màn chuyển tiền MoMo), MSG-E18 [Đề xuất]. Sửa 7.4, 7.8 theo luồng ghi nhận khi mở ngân hàng |
| 1.7 | 28/11/2026 | Tiếp tục không lưu ảnh QR vào thư viện ảnh nữa; chỉ đặt nội dung VietQR vào clipboard (4.3, S5) |
| 1.8 | 28/11/2026 | BR-QR-10: mã không có tên chủ TK thì đọc tên in bên cạnh mã trên máy (chốt Q18) |
| 1.9 | 28/11/2026 | Tiếp tục chép **ảnh** mã VietQR vào clipboard, tự xóa sau 120 giây, giống cách "mở + dán" của app Nếp với Vietcombank và MoMo |
| 1.10 | 28/11/2026 | P05 xong: MoMo mở thẳng màn "Chuyển tiền ngân hàng" bằng `momo://?refId=sacombank_cashout` |
