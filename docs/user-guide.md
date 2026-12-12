# chi. — Tài liệu hướng dẫn sử dụng

**Scan. Pay. Track.**

## 1. Giới thiệu

chi. là ứng dụng quản lý chi tiêu cá nhân, kết hợp quét mã VietQR, chuyển khoản ngân hàng, ghi nhận giao dịch và thống kê chi tiêu.

Ứng dụng giúp người dùng hình thành thói quen quản lý tài chính mà không cần nhập lại thông tin sau mỗi lần chuyển khoản.

## 2. Cấu trúc ứng dụng

Ứng dụng gồm 5 tab chính trên thanh điều hướng:

| Tab | Chức năng |
|---|---|
| Tổng quan | Theo dõi tình hình chi tiêu |
| Giao dịch | Quản lý lịch sử thu chi |
| Quét QR | Quét mã và thực hiện chuyển khoản |
| Thống kê | Phân tích chi tiêu |
| Cài đặt | Quản lý cấu hình ứng dụng |

## 3. Hướng dẫn sử dụng từng màn hình

### W01. Tổng quan — Home

**Mục đích:** Giúp người dùng nắm bắt nhanh tình hình chi tiêu hiện tại.

**Nội dung hiển thị:**
- Tổng chi tiêu trong tháng.
- Tỷ lệ tăng hoặc giảm so với tháng trước.
- Biểu đồ xu hướng chi tiêu.
- Ngân sách đã sử dụng và ngân sách còn lại.
- Danh sách giao dịch gần đây.

**Thao tác:**
- Chọn **Quét QR** để thực hiện chuyển khoản.
- Chọn **Thêm khoản chi** để ghi nhận chi tiêu thủ công.
- Chọn **Xem tất cả** để mở lịch sử giao dịch.
- Chọn giao dịch để xem thông tin chi tiết.

### W02. Quét QR — QR Scanner

**Mục đích:** Đọc thông tin chuyển khoản từ mã VietQR.

**Thao tác:**
1. Chọn nút Quét QR trên thanh điều hướng.
2. Đưa mã QR vào khung camera.
3. Ứng dụng tự động nhận diện và phân tích mã QR.
4. Chuyển đến màn hình thông tin chuyển khoản.

**Chức năng hỗ trợ:**
- Bật/tắt đèn flash.
- Đọc mã QR từ thư viện ảnh.
- Thông báo khi mã QR không hợp lệ hoặc không được hỗ trợ.

### W03. Chuyển khoản — Payment Preview

**Mục đích:** Kiểm tra thông tin và phân loại chi tiêu trước khi chuyển khoản.

**Nội dung hiển thị:**
- Ngân hàng người nhận.
- Số tài khoản.
- Tên người nhận, nếu có.
- Số tiền chuyển khoản.
- Nội dung chuyển khoản.
- Danh mục chi tiêu.
- Ghi chú cá nhân.

**Thao tác:**
1. Kiểm tra thông tin người nhận.
2. Nhập số tiền nếu mã QR chưa có số tiền.
3. Chọn danh mục chi tiêu.
4. Nhập ghi chú nếu cần.
5. Chọn **Tiếp tục với VCB Digibank**.
6. Thực hiện và xác thực chuyển khoản trên ứng dụng ngân hàng.

**Ghi nhớ danh mục:**

Nếu người dùng bật chức năng ghi nhớ danh mục, ứng dụng sẽ tự động đề xuất danh mục tương ứng khi chuyển khoản đến cùng người nhận trong những lần tiếp theo.

### W04. Xác nhận thanh toán — Payment Confirmation

**Mục đích:** Xác định kết quả chuyển khoản trước khi ghi nhận chi tiêu.

Sau khi quay lại ứng dụng chi., người dùng lựa chọn:

| Thao tác | Kết quả |
|---|---|
| Đã chuyển khoản thành công | Ghi nhận vào lịch sử và thống kê |
| Xác nhận sau | Lưu giao dịch ở trạng thái chờ xác nhận |
| Hủy giao dịch | Đánh dấu giao dịch đã hủy |

Chỉ những giao dịch được xác nhận thành công mới được tính vào tổng chi tiêu và ngân sách.

### W05. Thêm khoản chi — Add Transaction

**Mục đích:** Ghi nhận các khoản chi không thực hiện thông qua chức năng quét QR, ví dụ thanh toán tiền mặt.

**Thông tin nhập:**
- Số tiền.
- Tên khoản chi.
- Danh mục.
- Ngày giao dịch.
- Phương thức thanh toán.
- Ghi chú.

Chọn **Lưu khoản chi** để ghi nhận giao dịch vào lịch sử và cập nhật thống kê.

### W06. Giao dịch — Transactions

**Mục đích:** Tra cứu và quản lý toàn bộ lịch sử giao dịch.

**Nội dung hiển thị:**
- Tổng chi tiêu trong khoảng thời gian đã chọn.
- Danh sách giao dịch theo thời gian, mới nhất ở trên.
- Tên người nhận hoặc tên khoản chi.
- Số tiền, danh mục và trạng thái giao dịch.

**Thao tác:**
- Tìm kiếm theo tên người nhận hoặc nội dung.
- Lọc theo thời gian, danh mục và trạng thái.
- Chọn giao dịch để xem chi tiết.
- Chỉnh sửa hoặc xóa giao dịch.
- Xác nhận các giao dịch đang chờ xử lý.

### W07. Chi tiết giao dịch — Transaction Detail

**Mục đích:** Xem và quản lý thông tin của một giao dịch cụ thể.

**Nội dung hiển thị:**
- Số tiền.
- Ngày giờ giao dịch.
- Thông tin người nhận.
- Ngân hàng và số tài khoản.
- Nội dung chuyển khoản.
- Danh mục chi tiêu.
- Phương thức thanh toán.
- Trạng thái giao dịch.
- Ghi chú cá nhân.

Người dùng có thể chỉnh sửa thông tin ghi nhận chi tiêu, thay đổi danh mục hoặc xóa bản ghi.

Việc chỉnh sửa hoặc xóa bản ghi không làm thay đổi giao dịch đã thực hiện tại ngân hàng.

### W08. Thống kê — Analytics

**Mục đích:** Giúp người dùng hiểu rõ tiền đã được sử dụng vào những mục đích nào.

**Nội dung hiển thị:**
- Tổng chi tiêu.
- Biểu đồ tròn theo danh mục.
- Số tiền và tỷ lệ chi tiêu của từng danh mục.
- Xu hướng chi tiêu.
- So sánh với kỳ trước.
- Danh mục có mức chi tiêu cao nhất.

**Thao tác:**
- Chuyển đổi giữa tuần, tháng và năm.
- Chọn khoảng thời gian cần thống kê.
- Chọn danh mục để xem các giao dịch tương ứng.

### W09. Cài đặt — Settings

**Mục đích:** Quản lý cấu hình và cá nhân hóa ứng dụng.

| Hạng mục | Chức năng |
|---|---|
| Ngân hàng mặc định | Chọn ứng dụng ngân hàng thanh toán |
| Ngân sách tháng | Thiết lập hạn mức chi tiêu |
| Quản lý danh mục | Thêm, sửa, xóa danh mục |
| Chi phí định kỳ | Quản lý các khoản thanh toán định kỳ |
| Bảo mật | Thiết lập Face ID hoặc Touch ID |
| Sao lưu dữ liệu | Sao lưu và khôi phục dữ liệu |
| Xuất dữ liệu | Xuất lịch sử giao dịch Excel/CSV |
| Giao diện | Light Mode, Dark Mode, System |
| Thông tin ứng dụng | Phiên bản và thông tin chi. |

## 4. Danh mục chi tiêu mặc định

- Ăn uống
- Cà phê
- Mua sắm
- Di chuyển
- Xăng xe
- Nhà cửa
- Điện nước
- Sức khỏe
- Giải trí
- Giáo dục
- Gia đình
- Du lịch
- Dịch vụ định kỳ
- Quà tặng
- Khác

Người dùng có thể tùy chỉnh tên, màu sắc và biểu tượng của từng danh mục.

## 5. Luồng sử dụng chính

**Thanh toán bằng QR:**

Mở chi. → Quét VietQR → Kiểm tra thông tin → Phân loại chi tiêu → Mở ứng dụng ngân hàng → Chuyển khoản → Quay lại chi. → Xác nhận → Lưu giao dịch.

**Ghi nhận chi tiêu thủ công:**

Mở chi. → Thêm khoản chi → Nhập thông tin → Chọn danh mục → Lưu.

**Theo dõi chi tiêu:**

Mở chi. → Thống kê → Chọn thời gian → Xem biểu đồ → Xem chi tiết theo danh mục.

## 6. Nguyên tắc xử lý dữ liệu

- Ưu tiên lưu trữ dữ liệu trên thiết bị.
- Không lưu mật khẩu ngân hàng, mã PIN ngân hàng hoặc OTP.
- Không tự động thực hiện chuyển khoản thay người dùng.
- Không ghi nhận giao dịch thành công chỉ dựa trên việc mở ứng dụng ngân hàng.
- Tự động cập nhật thống kê khi giao dịch được thêm, sửa, xóa hoặc xác nhận.
- Không tính giao dịch đang chờ xác nhận hoặc đã hủy vào tổng chi tiêu.
- Hạn chế thao tác nhập liệu thủ công.

## 7. Định hướng giao diện

- Phong cách Minimalist Fintech.
- Màu chủ đạo: đen `#161616`.
- Màu nhận diện: xanh lime `#A3E635`.
- Font chữ: SF Pro hoặc Inter.
- Hỗ trợ Light Mode và Dark Mode.
- Nút Quét QR luôn nằm ở giữa thanh điều hướng.
- Ưu tiên thao tác nhanh bằng một tay.
- Không quảng cáo, không hiển thị nội dung không cần thiết.

## 8. Phạm vi và lưu ý triển khai

Tài liệu mô tả chức năng dự kiến dựa trên prototype của ứng dụng chi.

Khả năng truyền trực tiếp thông tin chuyển khoản sang VCB Digibank cần được kiểm chứng trong giai đoạn PoC. Trong phiên bản đầu tiên, kết quả thanh toán có thể được xác nhận thủ công bởi người dùng.

**Mục tiêu cuối cùng: Quét nhanh, thanh toán tiện lợi, quản lý chi tiêu dễ dàng.**
