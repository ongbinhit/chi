# 5. Danh sách thông báo

Loại: **E** lỗi, **C** hộp thoại xác nhận, **I** thông tin (toast tự ẩn sau 2–3 giây). Chữ trong `{}` được thay bằng giá trị thực tế.

## 5.1 Lỗi

| Mã | Nội dung | Hiển thị tại | Khi nào |
|---|---|---|---|
| MSG-E01 | chi. cần quyền dùng camera để quét mã QR. Bạn có thể bật trong Cài đặt hoặc chọn ảnh có mã QR. | W02 | Quyền camera bị từ chối |
| MSG-E02 | Mã này không phải VietQR chuyển khoản. chi. chưa hỗ trợ loại mã này. | W02 | BR-QR-01, 04, 05 |
| MSG-E03 | Mã QR bị lỗi hoặc không đọc được đầy đủ. Hãy thử quét lại. | W02 | BR-QR-02, 03, 06, 09 |
| MSG-E04 | chi. chưa hỗ trợ chuyển khoản đến số thẻ. | W02 | BR-QR-07 |
| MSG-E05 | chi. chỉ hỗ trợ mã QR thanh toán bằng VND. | W02 | BR-QR-08 |
| MSG-E06 | Không tìm thấy mã QR trong ảnh. | W02 | Ảnh chọn từ thư viện không có mã QR |
| MSG-E07 | Chưa cài VCB Digibank trên máy. | W03, W07 | BR-PAY-03. Kèm nút "Mở App Store" |
| MSG-E08 | Không mở được VCB Digibank. Vui lòng thử lại. | W03, W07 | BR-PAY-03 |
| MSG-E09 | Số tiền phải lớn hơn 0 và tối đa 13 chữ số. | W03, W05, W09-02, W09-06 | Số tiền không hợp lệ |
| MSG-E11 | Đã có danh mục tên “{tên}” trong cùng nhóm. | W09-04 | BR-DM-01 |
| MSG-E12 | Tệp này không phải bản sao lưu của chi. hoặc đã bị hỏng. | W09-08 | BR-BAK-04 |
| MSG-E13 | Bản sao lưu được tạo từ phiên bản chi. mới hơn. Hãy cập nhật ứng dụng rồi thử lại. | W09-08 | BR-BAK-04 |
| MSG-E14 | Thiết bị chưa đặt mật mã nên chi. đã tắt khóa ứng dụng. | C03, W09-07 | BR-LOCK-04, hoặc bật khóa khi thiết bị không có mật mã |
| MSG-E15 | Ngày giao dịch không được ở tương lai. | W05 | BR-TXN-02 |
| MSG-E16 | Cần giữ ít nhất một danh mục đang hiển thị. | W09-03, W09-04, W09-12 | BR-DM-05, DI-08 |
| MSG-E17 | “{tên}” còn danh mục con. Hãy chuyển, gộp hoặc xóa các danh mục con trước. | W09-03, W09-04 | BR-DM-09 |
| MSG-E18 | Không lưu được dữ liệu. Vui lòng thử lại. | Mọi màn hình ghi dữ liệu | Lỗi ghi không lường trước (PD 3.4) |

## 5.2 Xác nhận

| Mã | Nội dung | Nút | Hiển thị tại |
|---|---|---|---|
| MSG-C01 | Xóa bản ghi này? Thao tác chỉ xóa trong chi., không ảnh hưởng giao dịch tại ngân hàng. | Xóa (đỏ) / Hủy | W06, W07 |
| MSG-C03 | Xóa danh mục “{tên}”? | Xóa (đỏ) / Hủy | W09-03, W09-04 |
| MSG-C04 | Khôi phục sẽ thay toàn bộ dữ liệu hiện tại bằng dữ liệu trong tệp sao lưu ({ngày tạo}). Không thể hoàn tác. | Khôi phục (đỏ) / Hủy | W09-08 |
| MSG-C05 | Tệp sao lưu chứa số tài khoản và lịch sử giao dịch, không được mã hóa. Hãy lưu ở nơi an toàn. | Tiếp tục / Hủy | W09-08 |
| MSG-C06 | Bỏ các thay đổi chưa lưu? | Bỏ (đỏ) / Tiếp tục sửa | W05, W09-04, W09-06 |
| MSG-C07 | Gộp “{nguồn}” vào “{đích}”? {n} giao dịch sẽ chuyển sang “{đích}” và “{nguồn}” sẽ bị xóa. Không thể hoàn tác. | Gộp (đỏ) / Hủy | W09-13 |
| MSG-C08 | Đưa các danh mục mặc định về tên, biểu tượng, màu và thứ tự ban đầu? Danh mục bạn tự tạo và lịch sử giao dịch được giữ nguyên. | Khôi phục / Hủy | W09-03 |

## 5.3 Thông tin

| Mã | Nội dung | Hiển thị tại |
|---|---|---|
| MSG-I01 | Đã ghi nhận khoản chi. | W03, W05 |
| MSG-I03 | Bạn đã dùng {p}% ngân sách tháng này. | Sau W03, W05 (BR-BUD-03) |
| MSG-I04 | Bạn đã vượt ngân sách tháng này {số tiền}. | Sau W03, W05 (BR-BUD-03) |
| MSG-I05 | Đã khôi phục dữ liệu. | W09-08 |
| MSG-I06 | Đã sao chép số tài khoản. | W03, W07 |
| MSG-I07 | Đã gộp vào “{đích}”. | W09-03 |
| MSG-I08 | Đã khôi phục danh mục mặc định. | W09-03 |

Mã MSG-E10 và MSG-C02 để trống có chủ ý: chưa chọn danh mục thì nút chính bị vô hiệu hóa thay vì báo lỗi, và hủy giao dịch không cần hộp thoại xác nhận vì có thể đổi lại ở W07.
