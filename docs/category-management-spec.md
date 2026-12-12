# chi. — Đặc tả quản lý danh mục

> Nguồn: nội dung gửi ngày 27/11/2026. Mục 5 bị cắt sau câu đầu tiên.

## 1. Chức năng quản lý danh mục

| Chức năng | Mô tả |
|---|---|
| Thêm mới | Tự định nghĩa danh mục chi tiêu |
| Chỉnh sửa | Thay đổi tên, biểu tượng, màu sắc |
| Sắp xếp | Kéo thả để thay đổi thứ tự hiển thị |
| Ẩn danh mục | Ẩn danh mục không còn sử dụng |
| Xóa danh mục | Xóa danh mục không cần thiết |
| Danh mục con | Phân loại chi tiết theo từng nhóm |
| Yêu thích | Ưu tiên hiển thị khi chuyển khoản |
| Gộp danh mục | Gộp các danh mục có cùng mục đích |
| Khôi phục mặc định | Khôi phục danh mục ban đầu |

## 2. Prototype màn hình quản lý danh mục

**Màn hình Danh mục**
- Tiêu đề "Danh mục", nút "Sắp xếp".
- Dòng "6 danh mục chi tiêu".
- Danh sách: Ăn uống, Cà phê, Mua sắm, Di chuyển, Gia đình, Công nghệ.

**Form Danh mục mới**
- Tên danh mục.
- Biểu tượng (lưới biểu tượng).
- Màu sắc.
- Nút Hủy, Lưu.

Prototype tương tác cho thử thêm danh mục, chọn biểu tượng, màu sắc và đổi thứ tự bằng nút lên/xuống. Ứng dụng thực tế sẽ hỗ trợ kéo thả.

## 3. Hỗ trợ danh mục cha – con

Hỗ trợ tối đa 2 cấp để quản lý chi tiết mà không quá phức tạp. Ví dụ:

- **Ăn uống:** Ăn sáng, Ăn trưa, Ăn tối, Cà phê, Ăn vặt
- **Di chuyển:** Xăng xe, Gửi xe, Grab / Taxi, Bảo dưỡng xe
- **Công nghệ:** Thiết bị, Phần mềm, Dịch vụ AI, Hosting / Server

Khi thống kê, người dùng có thể xem tổng chi tiêu theo danh mục cha hoặc đi sâu vào từng danh mục con.

## 4. Quy tắc xử lý nghiệp vụ

- Danh mục mặc định chỉ được khởi tạo khi cài đặt ứng dụng lần đầu.
- Người dùng được phép chỉnh sửa cả danh mục mặc định.
- Thứ tự do người dùng thiết lập phải được lưu lại và áp dụng trên tất cả màn hình chọn danh mục.
- Đổi tên, màu sắc hoặc icon không làm mất lịch sử giao dịch.
- Nếu xóa danh mục đã có giao dịch, phải yêu cầu chuyển giao dịch sang danh mục khác hoặc lưu trữ danh mục cũ.
- Danh mục bị ẩn không xuất hiện khi tạo giao dịch mới nhưng vẫn được giữ trong lịch sử và thống kê.
- Không giới hạn số lượng danh mục.
- Hỗ trợ sắp xếp thủ công, theo tên, theo tần suất sử dụng hoặc theo số tiền đã chi.

## 5. Tự động đề xuất khi chuyển khoản

Khi người dùng quét QR, màn hình chọn danh mục nên chia thành hai nhóm:

_(Nội dung tiếp theo chưa có.)_
