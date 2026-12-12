# 6. Vấn đề mở và PoC

## 6.1 Việc cần kiểm chứng (PoC)

| Mã | Câu hỏi | Ảnh hưởng | Cách làm |
|---|---|---|---|
| P01 | **Đã thử 28/11/2026:** VCB (`vietcombankmobile`) và MoMo (`momo`) mở được nhưng không nhận dữ liệu điền sẵn; dùng S5: nội dung VietQR trong clipboard (xem 4.3). Còn mở cho các ngân hàng khác, và cho việc MoMo có điền số tiền khi dán nội dung VietQR không. Ứng dụng của từng ngân hàng (trước hết là VCB Digibank) mở được bằng URL scheme hay universal link nào? Có nhận sẵn số tài khoản, số tiền, nội dung chuyển khoản không? Có kiểm tra được ứng dụng đã cài không? | Chọn cách mở ở mục 4.3 (S1 hay S2), nội dung MSG-E07 | Thử trên máy thật đã cài VCB Digibank, xem tài liệu công khai của Vietcombank và NAPAS |
| P02 | VCB Digibank và MoMo nhận nội dung chuyển khoản từ VietQR dài tối đa bao nhiêu ký tự? Có dấu được không? | Giới hạn 25 ký tự không dấu của BR-PAY-11 (theo EMVCo) có nới ra được không | Quét VietQR có nội dung 25, 50, 95 ký tự và có dấu trong từng ứng dụng |
| P03 | Parser có đọc đúng VietQR của các ngân hàng và ví phổ biến không? | BR-QR | Thu mã QR thật của ít nhất 10 ngân hàng và vài ví điện tử, viết test |
| P04 | Thời gian từ lúc mã nằm trong khung đến lúc mở W03 trên máy cấu hình thấp nhất được hỗ trợ | Yêu cầu hiệu năng ở 1.6 | Đo trên máy thật |
| P05 | MoMo có link mở thẳng màn "Chuyển tiền ngân hàng" không? | **Đã tìm 28/11/2026:** `momo://?refId=sacombank_cashout`. Đọc từ nhật ký iPhone khi app Nếp mở MoMo (SDK Airbridge trong MoMo ghi URL nhận được lúc khởi động mới) | Đã đưa vào `PaymentApp.transferURL` của MoMo. Link nội bộ, MoMo không công bố, có thể đổi khi MoMo cập nhật |

## 6.2 Câu hỏi chờ quyết định

| Mã | Câu hỏi | Tài liệu đang giả định |
|---|---|---|
| Q01 | Chốt nền tảng và công nghệ: chỉ iOS? SwiftData hay Core Data? Phiên bản iOS tối thiểu? | **Đã chốt 28/11/2026:** chỉ iOS, SwiftUI, SwiftData, iOS 18 trở lên (KT-01, KT-02, PD-1-01) |
| Q02 | Tab Giao dịch được mô tả là "lịch sử thu chi". Phiên bản 1 có ghi nhận khoản thu không? | Chỉ khoản chi |
| Q03 | CLAUDE.md ghi thống kê "theo ngày, tháng, năm". Hướng dẫn sử dụng ghi "tuần, tháng, năm". Dùng cái nào? | Tuần / Tháng / Năm + khoảng tùy chọn, theo hướng dẫn sử dụng |
| Q04 | Có cần ngân sách theo từng danh mục không? Ngân sách có khác nhau giữa các tháng không? | Một ngân sách tổng, giống nhau mọi tháng |
| Q05 | Chi phí định kỳ hoạt động thế nào? Chỉ để nhắc, hay tự tạo giao dịch chờ xác nhận khi đến hạn? Có cần thông báo đẩy không? | Tự ghi nhận khoản chi khi đến hạn, không có thông báo đẩy (BR-REC) |
| Q06 | Tệp sao lưu có cần mã hóa bằng mật khẩu không? | Không mã hóa, có cảnh báo MSG-C05 |
| Q07 | "Xuất Excel/CSV": CSV mở được bằng Excel có đủ không, hay cần tệp `.xlsx`? | Chỉ CSV |
| Q08 | W09-01 hiện những ngân hàng nào? | **Đã chốt 28/11/2026:** chỉ Vietcombank và MoMo, hai ứng dụng đã thử mở được (P01). Màn hình đổi tên thành "Ngân hàng" |
| Q09 | Mã VietQR thường không có tên người nhận. Có cho người dùng đặt tên gợi nhớ cho người nhận không? Nếu không, lịch sử sẽ hiển thị "VCB •••• 1234" | **Đã chốt: không.** Bỏ ô tên gợi nhớ ở W03 theo review mockup 27/11/2026. Trường `Payee.alias` có thể bỏ khỏi chương 3 |
| Q10 | Có hỗ trợ VietQR chuyển đến số thẻ (`QRIBFTTC`) không? | Không, báo MSG-E04 |
| Q11 | Danh mục mặc định có chuyển sang dạng cha – con không? Ví dụ trong đặc tả đặt Cà phê dưới Ăn uống và Xăng xe dưới Di chuyển, còn danh sách mặc định để chúng ở cấp 1. Prototype có "Công nghệ", danh sách mặc định không có | Giữ 15 danh mục cấp 1 theo hướng dẫn sử dụng |
| Q12 | "Khôi phục mặc định" nghĩa là gì: chỉ đưa danh mục mặc định về như ban đầu, hay xóa hết danh mục người dùng tạo? | Chỉ đặt lại danh mục mặc định, giữ danh mục người dùng tạo (BR-DM-14) |
| Q13 | Có cho gán giao dịch thẳng vào danh mục cha đang có danh mục con không? | Có, hiển thị là "{tên cha} (chung)" (BR-TXN-09) |
| Q14 | Mục 5 của đặc tả danh mục bị cắt ở câu "nên chia thành hai nhóm:". Hai nhóm đó là gì? | Nhóm đề xuất (ghi nhớ, gần đây với người nhận, yêu thích) và nhóm tất cả danh mục (C01) |
| Q15 | Công tắc "Lưu người nhận" ở W03 tắt thì sao? Không lưu người nhận nghĩa là W07 không còn ngân hàng, số tài khoản để hiển thị, và không ghi nhớ danh mục được. Có lưu số tài khoản vào chính giao dịch không? | Mockup vẫn giữ thông tin người nhận để W07 hiển thị và để Chuyển lại (BR-PAY-08); không ghi nhớ danh mục |
| Q16 | Mã QR của cửa hàng thường có sẵn nội dung (mã đơn hàng) để cửa hàng đối soát. BR-PAY-11 thay nội dung đó bằng mã của chi., nên cửa hàng có thể không nhận ra khoản thanh toán. Có giữ nội dung của QR khi có, và chỉ dùng mã chi. cho QR không có nội dung? Hoặc ghép cả hai nếu ngân hàng cho đủ độ dài (P02)? | **Đã chốt 28/11/2026:** bỏ mã chi. Nội dung chuyển khoản lấy từ ghi chú (BR-PAY-11), mà ghi chú tự điền nội dung của QR (BR-PAY-12), nên mặc định nội dung QR được gửi lại (bỏ dấu, tối đa 25 ký tự) |
| Q17 | W09-11 đã bỏ phần giấy phép bên thứ ba (review 28/11/2026). Giao diện lấy từ Dime theo GPL v3; GPL v3 mục 5d yêu cầu ứng dụng có giao diện tương tác hiện thông báo pháp lý phù hợp. Hiện lại ở đâu, ví dụ một dòng "Giấy phép mã nguồn mở" mở trang riêng? | Danh sách giấy phép ghi trong `apps/chiApp/README.md`, chưa hiện trong app |
| Q18 | Mã VietQR không chứa tên chủ tài khoản thì lấy tên ở đâu? | **Đã chốt 28/11/2026:** đọc chữ in bên cạnh mã bằng nhận dạng chữ trên máy (BR-QR-10). Đã thử với thẻ "Mã QR nhận tiền" của Vietcombank: đọc đúng tên |

## 6.3 Các mục [Đề xuất] cần duyệt

Các quyết định không có trong tài liệu nguồn, đánh dấu **[Đề xuất]** trong tài liệu:

| Mục | Chỗ |
|---|---|
| Biểu đồ lũy kế tháng này so với tháng trước ở W01 | [02 — W01](02-screens.md#w01-tổng-quan) |
| Số dòng giao dịch gần đây ở W01 | [02 — W01](02-screens.md#w01-tổng-quan) |
| Gộp danh mục dưới 3% thành "Còn lại" trên biểu đồ tròn | [02 — W08](02-screens.md#w08-thống-kê) |
| Số danh mục ở W09-03 là số danh mục cấp 1 đang hiển thị | [02 — W09-03](02-screens.md#w09-03-danh-mục) |
| Ô tìm kiếm trong C01 | [02 — C01](02-screens.md#c01-chọn-danh-mục) |
| Danh mục con mới lấy màu của danh mục cha | [04 — BR-DM-04](04-business-logic.md#49-quản-lý-danh-mục-br-dm) |
| Gộp danh mục con trùng tên khi gộp danh mục cha | [04 — BR-DM-10](04-business-logic.md#49-quản-lý-danh-mục-br-dm) |
| Sắp xếp theo tần suất và số tiền tính trên 90 ngày gần nhất | [04 — BR-DM-12](04-business-logic.md#49-quản-lý-danh-mục-br-dm) |
| Cách khôi phục danh mục mặc định | [04 — BR-DM-14](04-business-logic.md#49-quản-lý-danh-mục-br-dm) |
| Lọc theo danh mục cha lấy cả danh mục con | [04 — BR-TXN-08](04-business-logic.md#48-quản-lý-giao-dịch-br-txn) |
| Gợi ý "Gần đây với người nhận này" | [04 — BR-CAT-03](04-business-logic.md#44-gợi-ý-danh-mục-br-cat) |
| So sánh cùng kỳ khi kỳ hiện tại chưa kết thúc | [04 — BR-STAT-04](04-business-logic.md#45-thống-kê-br-stat) |
| Mốc cảnh báo ngân sách 80% và 100% | [04 — BR-BUD-03](04-business-logic.md#46-ngân-sách-br-bud) |
| Khóa lại sau 60 giây ở nền | [04 — BR-LOCK-01](04-business-logic.md#412-khóa-ứng-dụng-br-lock) |
| Mục tiêu hiệu năng | [01 — 1.6](01-overview.md#16-yêu-cầu-phi-chức-năng) |
