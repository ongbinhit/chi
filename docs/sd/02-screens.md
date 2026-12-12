# 2. Thiết kế màn hình

## 2.1 Danh sách màn hình

| Mã | Tên | Kiểu hiển thị | Mở từ | Chức năng |
|---|---|---|---|---|
| W01 | Tổng quan | Tab | Tab bar | F09, F11 |
| W02 | Quét QR | Toàn màn hình (modal) | Nút giữa tab bar | F01 |
| W03 | Xem trước chuyển khoản | Push trong modal W02 | W02 | F02, F03, F05 |
| W05 | Thêm / sửa khoản chi | Sheet | W01, W02, W06, W07 | F06, F08 |
| W06 | Giao dịch | Tab, hoặc push | Tab bar; push từ W01, W08, W08-01 | F07, F08 |
| W07 | Chi tiết giao dịch | Push | W01, W06 | F03, F05, F08 |
| W08 | Thống kê | Tab | Tab bar | F10 |
| W08-01 | Chi tiết danh mục | Push | W08 | F10 |
| W09 | Cài đặt | Tab | Tab bar | — |
| W09-01 | Ngân hàng | Push | W09 | F18 |
| W09-02 | Ngân sách tháng | Push | W09, W01 | F11 |
| W09-03 | Danh mục | Push | W09 | F12 |
| W09-04 | Thêm / sửa danh mục | Sheet | W09-03 | F12 |
| W09-05 | Chi phí định kỳ | Push | W09 | F13 |
| W09-06 | Thêm / sửa chi phí định kỳ | Sheet | W09-05 | F13 |
| W09-07 | Bảo mật | Push | W09 | F14 |
| W09-08 | Sao lưu & khôi phục | Push | W09 | F15 |
| W09-09 | Xuất dữ liệu | Push | W09 | F16 |
| W09-10 | Giao diện | Push | W09 | F17 |
| W09-11 | Thông tin ứng dụng | Push | W09 | — |
| W09-12 | Xóa danh mục | Sheet | W09-03, W09-04 | F12 |
| W09-13 | Gộp danh mục | Sheet | W09-03, W09-04 | F12 |
| C01 | Chọn danh mục | Sheet | W03, W05, W07, W09-06, W09-12, W09-13 | F02, F06, F12 |
| C02 | Bộ lọc giao dịch | Sheet | W06 | F07 |
| C03 | Màn hình khóa | Phủ toàn màn hình | Khi mở ứng dụng hoặc quay lại từ nền (BR-LOCK) | F14 |
| C05 | Chọn ngân hàng | Sheet | W02 (Dán số tài khoản) | F01 |

## 2.2 Sơ đồ chuyển màn hình

```mermaid
flowchart LR
  subgraph TABS[Tab bar]
    W01[W01 Tổng quan]
    W06[W06 Giao dịch]
    W08[W08 Thống kê]
    W09[W09 Cài đặt]
  end
  TABS -->|nút giữa| W02[W02 Quét QR]
  W02 -->|đọc được VietQR| W03[W03 Xem trước chuyển khoản]
  W02 -->|Ghi tay| W05
  W03 -->|Tiếp tục: mở thẳng, ghi nhận khoản chi| VCB([Ứng dụng ngân hàng])
  VCB -->|quay lại chi.| TABS
  W01 -->|Thêm khoản chi| W05[W05 Thêm / sửa khoản chi]
  W06 -->|nút +| W05
  W01 -->|Xem tất cả| W06
  W01 -->|chọn giao dịch| W07[W07 Chi tiết giao dịch]
  W06 -->|chọn giao dịch| W07
  W07 -->|Sửa| W05
  W07 -->|Chuyển lại| VCB
  W08 -->|danh mục có con| W0801[W08-01 Chi tiết danh mục]
  W08 -->|danh mục không có con| W06
  W0801 -->|chọn danh mục| W06
  W09 --> SUB[W09-01 … W09-11]
```

Nhấn **Tiếp tục** ở W03 thì mở thẳng ứng dụng ngân hàng, không có màn hình hay câu hỏi nào ở giữa (review 28/11/2026). Mở được là chi. ghi nhận khoản chi và đóng modal W02/W03. Người dùng quay lại chi. ở tab đang mở, không có bước xác nhận kết quả. Chuyển khoản không thành công thì người dùng xóa bản ghi, hoặc mở giao dịch ở W07 và nhấn **Chuyển lại**.

## 2.3 Quy ước giao diện chung

**Màu sắc**

| Token | Sáng | Tối | Dùng cho |
|---|---|---|---|
| `ink` | `#161616` | `#F5F5F5` | Chữ chính, nút chính ở chế độ sáng |
| `background` | `#FFFFFF` | `#161616` | Nền màn hình |
| `lime` | `#A3E635` | `#A3E635` | Nút Quét QR, nút hành động chính, thanh tiến độ ngân sách |
| `warning` | Cam hệ thống | Cam hệ thống | Ngân sách từ 80% |
| `danger` | Đỏ hệ thống | Đỏ hệ thống | Vượt ngân sách, nút xóa |

- Chữ trên nền lime luôn là `#161616`. Độ tương phản khoảng 12:1.
- Không dùng lime làm màu chữ trên nền trắng. Độ tương phản chỉ khoảng 1.5:1.
- Màu nền phụ (thẻ, ô nhập) chọn khi làm thiết kế chi tiết.

**Bố cục và chữ**

- Font SF Pro (mặc định hệ thống), hỗ trợ Dynamic Type. Số tiền dùng chữ số cùng độ rộng (tabular).
- Tab bar gồm 5 vị trí: Tổng quan, Giao dịch, **Quét QR** (giữa, nổi bật, màu lime), Thống kê, Cài đặt.
- Nút hành động chính đặt ở cuối màn hình, trong vùng ngón cái.
- Định dạng tiền, ngày, tên người nhận theo BR-FMT ở [chương 4](04-business-logic.md#413-định-dạng-hiển-thị).

## 2.4 Chi tiết màn hình

### W01. Tổng quan

| # | Mục | Loại | Nội dung |
|---|---|---|---|
| 1 | Tổng chi tháng này | Số tiền | Tổng giao dịch trong tháng hiện tại (BR-STAT-01) |
| 2 | So với tháng trước | Nhãn | Phần trăm tăng/giảm so với cùng kỳ tháng trước (BR-STAT-03). Tăng chi tiêu hiển thị mũi tên lên |
| 3 | Xu hướng chi tiêu | Biểu đồ đường | **[Đề xuất]** Đường chi tiêu lũy kế theo ngày của tháng này (đến hôm nay) và tháng trước (cả tháng) |
| 4 | Ngân sách | Thanh tiến độ | Đã dùng, còn lại, phần trăm (BR-BUD). Chưa đặt ngân sách thì hiển thị liên kết "Đặt ngân sách" |
| 6 | Giao dịch gần đây | Danh sách | 5 giao dịch mới nhất **[Đề xuất: 5 dòng]** |
| 7 | Thêm khoản chi | Nút | |
| 8 | Xem tất cả | Liên kết | |

| Thao tác | Xử lý |
|---|---|
| Nhấn Thêm khoản chi | Mở W05 ở chế độ thêm |
| Nhấn Xem tất cả | Push W06 ngay trong tab Tổng quan (có nút quay lại), bộ lọc mặc định |
| Nhấn khu vực ngân sách | Mở W09-02 |
| Nhấn một giao dịch | Mở W07 |

Chưa có giao dịch nào: thay mục 3 và 6 bằng lời mời "Quét VietQR để ghi nhận khoản chi đầu tiên".

### W02. Quét QR

| # | Mục | Loại | Nội dung |
|---|---|---|---|
| 1 | Khung camera | Camera | Toàn màn hình, nhận diện mã QR liên tục |
| 2 | Khung ngắm | Hình | 4 góc bo tròn màu lime, giữa màn hình |
| 2a | Hướng dẫn | Nhãn | Dưới khung: "Đưa mã QR vào khung" và dòng phụ "Đọc được mã là chi. tự điền khoản chi" |
| 3 | Đèn flash | Nút tròn, góc trên phải | Bật/tắt. Ẩn nếu thiết bị không có đèn |
| 4 | Chọn ảnh | Nút tròn có nhãn, hàng dưới | Mở trình chọn ảnh hệ thống |
| 5 | Đóng | Nút chữ, góc trên trái | |
| 6 | Thông báo lỗi | Nhãn | Hiện dưới hướng dẫn, tự ẩn sau 3 giây |
| 7 | Dán QR/STK | Nút tròn có nhãn, hàng dưới | Đọc nội dung VietQR hoặc số tài khoản trong bộ nhớ tạm |
| 8 | Ghi tay | Nút tròn có nhãn, hàng dưới | Mở W05 chế độ thêm, cho khoản chi không có mã QR |

| Thao tác / sự kiện | Xử lý |
|---|---|
| Mở màn hình, chưa xin quyền camera | Xin quyền camera |
| Quyền camera bị từ chối | Ẩn camera, hiện MSG-E01 và nút "Mở Cài đặt". Nút Chọn ảnh vẫn dùng được |
| Nhận diện được mã QR | Phân tích theo BR-QR. Thành công thì rung nhẹ và mở W03. Lỗi thì hiện thông báo tương ứng và tiếp tục quét |
| Cùng một mã lỗi được nhận diện lại | Không báo lại trong 2 giây |
| Chọn ảnh | Tìm mã QR trong ảnh. Không có mã thì MSG-E06. Nhiều mã thì lấy mã VietQR hợp lệ đầu tiên |
| Dán QR/STK | Nội dung VietQR thì phân tích theo BR-QR rồi mở W03. Là số tài khoản (6–19 chữ số) thì mở C05 chọn ngân hàng rồi mở W03 như QR tĩnh. Không có nội dung hợp lệ thì MSG-E02. Dùng nút dán của hệ thống nên iOS không hỏi quyền dán (review 28/11/2026) |
| Ghi tay | Mở W05 chế độ thêm trên W02. Lưu xong thì đóng luôn W02; Hủy thì quay lại W02 |
| Nhấn Đóng | Đóng modal |

### W03. Xem trước chuyển khoản

Số tiền là trọng tâm. Toàn bộ màn hình vừa một trang trên iPhone hiện hành, kể cả khi bàn phím số đang mở: nội dung luôn nằm trên bàn phím, không bị che (review 28/11/2026). Mục 1–3a gom trong một hàng gọn: logo, 3 dòng (chủ tài khoản, "STK {số}", tên đầy đủ của ngân hàng) và nút "✓ Lưu" bên phải.

| # | Mục | Loại | Nội dung | Ghi chú |
|---|---|---|---|---|
| 1 | Ngân hàng | Logo + dòng 3 | Logo và tên đầy đủ theo BIN, ví dụ "Ngân hàng TMCP Quân đội" | BIN không có trong danh sách: "Ngân hàng (BIN xxxxxx)" |
| 2 | Số tài khoản | Dòng 2 | "STK {số}" đầy đủ, kèm biểu tượng sao chép | Nhấn hàng người nhận để sao chép, MSG-I06 |
| 3 | Chủ tài khoản | Dòng 1 | Tên trong QR (tag 59). Không có thì lấy tên đã đọc từ mã QR trước của cùng người nhận. Vẫn không có thì đọc tên in bên cạnh mã (BR-QR-10). Không đọc được thì hiện "Mã QR không có tên chủ TK", không đoán | Nhiều mã VietQR chỉ in tên bên cạnh mã, không chứa trong mã (vietqr-core, Vietcombank cũng vậy) |
| 3a | Lưu người nhận | Nút bật/tắt "✓ Lưu" (bật: nền lime) | Mặc định bật. Bật thì lưu người nhận và ghi nhớ danh mục đã chọn cho lần sau (BR-CAT-04) | Ý nghĩa khi tắt: Q15 |
| 4 | Số tiền | Số tiền cỡ lớn canh giữa, không khung; vạch lime dưới số khi đang nhập; chạm để sửa | Bắt buộc. QR có số tiền thì điền sẵn, người dùng vẫn sửa được. QR không có số tiền thì bàn phím tự mở | Bàn phím số kiểu Dime thay bàn phím hệ thống, có + − × ÷ =, C, ⌫, 000 và ✓. Nhân chia trước, cộng trừ sau, chia làm tròn đến đồng. Kết quả không dương thì báo MSG-E09 |
| 5 | Nội dung chuyển khoản | Không hiển thị riêng | Lấy từ Ghi chú (mục 8) theo BR-PAY-11: bỏ dấu, tối đa 25 ký tự. Ghi chú trống thì không gửi nội dung. Xem lại ở W07 | Ghi chú tự điền nội dung có sẵn trong QR (BR-PAY-12), nên mặc định nội dung QR được gửi lại |
| 6 | Danh mục | Lưới 3 cột ô thấp (biểu tượng và tên cùng hàng), không khung, không nhãn | Bắt buộc. 5 ô danh mục đề xuất (nhóm đề xuất của C01, thiếu thì lấy thêm danh mục cấp 1 theo thứ tự) và ô cuối "Xem thêm" mở C01 để chọn và tìm. Ô đang chọn nền lime. Danh mục chọn từ C01 mà không có trong lưới thì đứng đầu lưới. Chọn sẵn theo BR-CAT-02 | Ô cuối không gọi là "Khác" để khỏi trùng danh mục mặc định "Khác" |
| 8 | Ghi chú cá nhân | Ô nhập 1 dòng, tự giãn đến 2 dòng | Tùy chọn, tối đa 200 ký tự. Điền sẵn nội dung chuyển khoản trong QR; QR không có nội dung mà người nhận đã lưu thì điền ghi chú gần nhất của lần chuyển trước (BR-PAY-12). Người dùng sửa hoặc xóa được | |
| 9 | Tiếp tục | Nút chính | Mở thẳng ứng dụng ngân hàng đã chọn ở W09-01 (chưa cài thì ứng dụng còn lại) với số tiền, số tài khoản và nội dung chuyển khoản (BR-PAY-02..05, 11). Đang mở thì nút mờ | Bật khi số tiền hợp lệ và đã chọn danh mục |
| 10 | Quay lại | Nút | Về W02 | Không lưu gì |

| Thao tác | Xử lý |
|---|---|
| Nhập số tiền không hợp lệ | Hiện MSG-E09 dưới ô số tiền |
| Nhấn Tiếp tục | Kiểm tra BR-PAY-01, rồi mở ứng dụng ngân hàng (BR-PAY-02..05) |
| Không mở được ứng dụng ngân hàng | Ở lại W03, hiện MSG-E07 hoặc MSG-E08 ngay trên nút Tiếp tục. Không ghi nhận gì |

### W05. Thêm / sửa khoản chi

Chế độ thêm mở từ W01, W02 (Ghi tay), W06. Chế độ sửa mở từ W07 với dữ liệu điền sẵn. Bố cục giống W03 nhưng không có hàng người nhận: số tiền ở đầu màn hình, ngày giờ là hai ô nhỏ ngay dưới số tiền, rồi danh mục, ghi chú và nút chính ở cuối. Tên khoản chi và ghi chú gộp làm một ô (review 28/11/2026). Vừa một màn hình, không phải vuốt, nội dung không bị bàn phím số che.

| # | Mục | Loại | Bắt buộc | Nội dung |
|---|---|---|---|---|
| 2 | Ngày giao dịch | Hai ô giờ và ngày nhỏ, ngay dưới số tiền | Có | Mặc định là hiện tại. Không được ở tương lai |
| 4 | Số tiền | Như W03 mục 4 | Có | Bàn phím số có phép tính. Chế độ thêm: bàn phím tự mở |
| 5 | Danh mục | Như W03 mục 6 | Có | 5 ô đề xuất (danh mục yêu thích, rồi danh mục cấp 1) và "Xem thêm" mở C01, không có nhóm đề xuất |
| 6 | Ghi chú | Ô nhập 2 dòng | Không | Tối đa 200 ký tự. Dòng đầu là tên hiển thị của khoản chi (BR-FMT-04). Sửa bản ghi cũ có cả tên và ghi chú thì hai phần nối vào ô này, lưu xong `title` để trống |
| 7 | Lưu khoản chi | Nút chính | | Bật khi các mục bắt buộc hợp lệ. Khi bàn phím số đang mở thì bàn phím thay chỗ nút |
| 8 | Hủy | Nút trên thanh tiêu đề | | |

| Thao tác | Xử lý |
|---|---|
| Lưu (thêm) | Tạo giao dịch nguồn thủ công (BR-TXN-01). Hiện MSG-I01. Kiểm tra ngưỡng ngân sách |
| Lưu (sửa) | Cập nhật theo BR-TXN-03. Đổi danh mục của giao dịch QR thì áp dụng BR-CAT-05 |
| Hủy khi đã nhập dữ liệu | MSG-C06 |

### W06. Giao dịch

| # | Mục | Loại | Nội dung |
|---|---|---|---|
| 1 | Tìm kiếm | Ô tìm kiếm | Theo BR-TXN-06 |
| 2 | Bộ lọc | Nút + chip | Mở C02. Các chip hiển thị bộ lọc đang áp dụng, nhấn × để bỏ |
| 3 | Tổng chi | Số tiền | Tổng các giao dịch khớp bộ lọc và từ khóa |
| 4 | Danh sách giao dịch | Danh sách | Nhóm theo ngày, mới nhất ở trên (BR-TXN-07) |
| 4a | Tiêu đề nhóm ngày | Nhãn | "Hôm nay", "Hôm qua", "Thứ Hai, 24/11" |
| 4b | Dòng giao dịch | Dòng | Biểu tượng danh mục, tên hiển thị, tên danh mục, giờ, số tiền |
| 5 | Thêm | Nút + | Mở W05 |

Bộ lọc mặc định: tháng này, mọi danh mục.

| Thao tác | Xử lý |
|---|---|
| Nhấn dòng | Mở W07 |
| Vuốt dòng | Hiện nút Xóa (MSG-C01) |
| Không có kết quả | Hiện "Không có giao dịch phù hợp" và nút "Xóa bộ lọc" |

### W07. Chi tiết giao dịch

| # | Mục | Hiển thị khi |
|---|---|---|
| 1 | Số tiền | Luôn |
| 3 | Ngày giờ giao dịch | Luôn |
| 4 | Tên người nhận / tên khoản chi | Luôn |
| 5 | Ngân hàng, số tài khoản | Giao dịch QR. Có nút sao chép số tài khoản |
| 6 | Nội dung CK | Giao dịch QR có nội dung. Là nội dung chuyển khoản đã gửi sang ngân hàng (BR-PAY-11) |
| 7 | Danh mục | Luôn: biểu tượng danh mục và tên theo BR-FMT-06. Nhấn để đổi qua C01 |
| 9 | Ghi chú cá nhân | Có ghi chú |
| 10 | Chuyển lại | Giao dịch QR. Nút chính, mở thẳng ứng dụng ngân hàng với người nhận, số tiền và nội dung CK của giao dịch này (BR-PAY-08). Không tạo giao dịch mới. Không mở được thì hiện MSG-E07 hoặc MSG-E08 |
| 11 | Sửa | Luôn. Mở W05 chế độ sửa |
| 12 | Xóa bản ghi | Luôn. MSG-C01. Dùng khi chuyển khoản không thành công |

### W08. Thống kê

| # | Mục | Loại | Nội dung |
|---|---|---|---|
| 1 | Loại kỳ | Segmented | Tuần / Tháng / Năm. Mặc định Tháng. Đang xem khoảng tùy chọn thì không mục nào được chọn; nhấn một mục để về kỳ hiện tại của loại đó |
| 2 | Chọn kỳ | Nút ‹ › + nhãn | Chuyển kỳ trước/sau. Nhấn nhãn để chọn khoảng ngày tùy chọn: sheet mở sẵn từ ngày đầu đến ngày cuối của kỳ đang xem, không quá hôm nay. Không cho chuyển sang kỳ tương lai |
| 3 | Tổng chi | Số tiền | BR-STAT-01 |
| 4 | So với kỳ trước | Nhãn | BR-STAT-03 |
| 5 | Biểu đồ tròn | Biểu đồ donut | Tỷ lệ theo danh mục cấp 1 (BR-STAT-06). Danh mục dưới 3% gộp thành "Còn lại" trên biểu đồ **[Đề xuất]** |
| 6 | Danh mục cao nhất | Thẻ nổi bật | Tên, số tiền, tỷ lệ (BR-STAT-07) |
| 7 | Danh sách danh mục | Danh sách | Danh mục cấp 1: biểu tượng, tên, số tiền, tỷ lệ, số giao dịch. Sắp xếp số tiền giảm dần. Danh mục có con hiện dấu › |
| 8 | Xu hướng | Biểu đồ cột | BR-STAT-05 |

| Thao tác | Xử lý |
|---|---|
| Nhấn danh mục có danh mục con | Mở W08-01, giữ kỳ đang xem |
| Nhấn danh mục không có con | Push W06 ngay trong tab Thống kê (có nút quay lại) với bộ lọc: kỳ đang xem, danh mục đó |
| Không có giao dịch trong kỳ | Ẩn mục 5–8, hiện "Chưa có khoản chi nào trong kỳ này" |

### W08-01. Chi tiết danh mục

Mở khi nhấn một danh mục cấp 1 có danh mục con ở W08.

| # | Mục | Loại | Nội dung |
|---|---|---|---|
| 1 | Tiêu đề | Nhãn | Tên danh mục cha và kỳ đang xem |
| 2 | Tổng chi | Số tiền | Gồm cả danh mục con (BR-STAT-06) |
| 3 | So với kỳ trước | Nhãn | BR-STAT-03, tính riêng cho danh mục này |
| 4 | Biểu đồ tròn | Biểu đồ donut | Tỷ lệ theo danh mục con |
| 5 | Danh sách | Danh sách | Các danh mục con và dòng "{tên cha} (chung)" (BR-STAT-09). Sắp xếp số tiền giảm dần |

| Thao tác | Xử lý |
|---|---|
| Nhấn một danh mục con | Push W06 (có nút quay lại) với bộ lọc: kỳ đang xem, danh mục con đó |
| Nhấn dòng "(chung)" | Push W06 chỉ với giao dịch gán trực tiếp vào danh mục cha. Chip bộ lọc hiển thị "{tên cha} (chung)" |

### W09. Cài đặt và màn hình con

| Mã | Mục | Nội dung |
|---|---|---|
| W09-01 | Ngân hàng | Chỉ các ứng dụng chi. mở được: Vietcombank và MoMo. Mỗi dòng: logo, tên, tên đầy đủ, dòng "Chưa cài trên máy" nếu máy chưa có ứng dụng. Dòng đang chọn đánh dấu lime. Tiếp tục ở W03 và Chuyển lại ở W07 mở thẳng ứng dụng này; máy chưa cài thì mở ứng dụng còn lại. Hàng W09-01 ở W09 hiện tên ứng dụng đang chọn. Danh sách 76 ngân hàng vẫn giữ để hiện tên và logo ngân hàng người nhận |
| W09-02 | Ngân sách tháng | Ô nhập số tiền (lớn hơn 0), nút Lưu, nút "Bỏ ngân sách" |
| W09-03 | Danh mục | Xem mục W09-03 bên dưới |
| W09-04 | Thêm / sửa danh mục | Xem mục W09-04 bên dưới |
| W09-05 | Chi phí định kỳ | Danh sách: tên, số tiền, chu kỳ, ngày đến hạn tiếp theo, công tắc bật/tắt. Nút Thêm |
| W09-06 | Thêm / sửa chi phí định kỳ | Tên, số tiền, danh mục, chu kỳ (tuần / tháng / năm), ngày bắt đầu, ghi chú. Nút Xóa khi sửa |
| W09-07 | Bảo mật | Công tắc "Khóa bằng Face ID" (hoặc Touch ID theo thiết bị). Bật thì xác thực ngay một lần để kiểm tra |
| W09-08 | Sao lưu & khôi phục | Nút "Tạo bản sao lưu" (MSG-C05 rồi mở Share sheet). Nút "Khôi phục từ tệp" (mở trình chọn tệp, rồi MSG-C04) |
| W09-09 | Xuất dữ liệu | Chọn khoảng thời gian (mặc định tháng này), nút "Xuất CSV" mở Share sheet |
| W09-10 | Giao diện | Sáng / Tối / Theo hệ thống |
| W09-11 | Thông tin ứng dụng | Không dùng khung cho phần giới thiệu. Dưới logo: "Cash History & Insights", "Scan. Pay. Track.", dòng "Phiên bản {x} · Build {y}", câu "Hiểu rõ từng khoản chi, quản lý tài chính theo cách của bạn." Một thẻ "Riêng tư ngay từ thiết kế" / "Dữ liệu tài chính thuộc về bạn." với 3 dòng: Lưu trữ dữ liệu trên thiết bị; Không lưu thông tin đăng nhập ngân hàng; Không quảng cáo. Chân trang: "Made with ♡ in Vietnam", "© 2026 chi. All rights reserved." Giấy phép bên thứ ba: Q17 |

### W09-03. Danh mục

Theo prototype trong [đặc tả quản lý danh mục](../category-management-spec.md).

| # | Mục | Loại | Nội dung |
|---|---|---|---|
| 1 | Tiêu đề | Nhãn | "Danh mục" |
| 2 | Sắp xếp | Nút menu | Thủ công / Theo tên / Theo tần suất / Theo số tiền đã chi. Lựa chọn được lưu và áp dụng cho mọi nơi chọn danh mục (BR-DM-12) |
| 3 | Số danh mục | Nhãn | "{n} danh mục chi tiêu". **[Đề xuất]** n là số danh mục cấp 1 đang hiển thị |
| 4 | Danh sách | Danh sách 2 cấp | Danh mục cấp 1, bên dưới thụt lề là danh mục con. Mỗi dòng: biểu tượng trên nền màu, tên, dấu sao nếu yêu thích. Danh mục cha có nút thu gọn / mở rộng |
| 5 | Đã ẩn | Nhóm thu gọn | Danh mục đang ẩn, ở cuối danh sách. Không có thì ẩn nhóm |
| 6 | Danh mục mới | Nút | Mở W09-04 chế độ thêm |
| 7 | Menu … | Nút | "Khôi phục mặc định" (BR-DM-14, MSG-C08) |

| Thao tác | Xử lý |
|---|---|
| Nhấn một dòng | Mở W09-04 chế độ sửa |
| Kéo thả | Chỉ ở chế độ Thủ công, đổi thứ tự trong cùng danh mục cha (BR-DM-13). Ở chế độ khác, kéo thả bị tắt và hiện gợi ý "Chọn Sắp xếp › Thủ công để kéo thả" |
| Vuốt trái | Nút Ẩn (hoặc Hiện) và Xóa (BR-DM-05, 07, 08, 09) |
| Nhấn giữ | Menu: Yêu thích / Bỏ yêu thích, Thêm danh mục con (chỉ với danh mục cấp 1), Gộp vào… (W09-13), Ẩn / Hiện, Xóa |

### W09-04. Thêm / sửa danh mục

Tiêu đề "Danh mục mới" ở chế độ thêm, tên danh mục ở chế độ sửa.

| # | Mục | Loại | Bắt buộc | Nội dung |
|---|---|---|---|---|
| 1 | Tên danh mục | Ô nhập | Có | BR-DM-01 |
| 2 | Danh mục cha | Ô chọn | Không | "Không có" (danh mục cấp 1) hoặc một danh mục cấp 1 khác. Không hiện mục này nếu danh mục đang có danh mục con (DI-06). Mở từ "Thêm danh mục con" thì điền sẵn |
| 3 | Biểu tượng | Lưới | Có | Bộ biểu tượng có sẵn. Chế độ thêm chọn sẵn biểu tượng đầu tiên |
| 4 | Màu sắc | Bảng màu | Có | Chế độ thêm: màu của danh mục cha nếu có, nếu không thì màu đầu tiên (BR-DM-04) |
| 5 | Yêu thích | Công tắc | | BR-DM-11 |
| 6 | Ẩn danh mục | Công tắc | | Chỉ ở chế độ sửa (BR-DM-05) |
| 7 | Gộp vào… | Nút | | Chỉ ở chế độ sửa. Mở W09-13 |
| 8 | Xóa danh mục | Nút `danger` | | Chỉ ở chế độ sửa. BR-DM-07, 08, 09 |
| 9 | Hủy, Lưu | Nút | | Lưu bật khi tên hợp lệ. Hủy khi đã sửa thì MSG-C06 |

### W09-12. Xóa danh mục

Mở khi xóa danh mục đã có dữ liệu liên quan (BR-DM-08).

| # | Mục | Loại | Nội dung |
|---|---|---|---|
| 1 | Tóm tắt | Nhãn | "“{tên}” đang có {n} giao dịch." Thêm "{m} chi phí định kỳ" nếu có |
| 2 | Chuyển sang danh mục khác | Lựa chọn + ô chọn | Chọn danh mục đích qua C01 |
| 3 | Ẩn danh mục, giữ nguyên lịch sử | Lựa chọn | |
| 4 | Nút xác nhận | Nút `danger` | "Chuyển và xóa" hoặc "Ẩn danh mục" theo lựa chọn. Với lựa chọn 2, chỉ bật khi đã chọn danh mục đích |
| 5 | Hủy | Nút | |

### W09-13. Gộp danh mục

| # | Mục | Loại | Nội dung |
|---|---|---|---|
| 1 | Danh mục nguồn | Nhãn | Danh mục đang thao tác |
| 2 | Gộp vào | Ô chọn | Chọn danh mục đích qua C01, theo điều kiện BR-DM-10 |
| 3 | Tóm tắt | Nhãn | "{n} giao dịch và {m} danh mục con sẽ chuyển sang “{đích}”. “{nguồn}” sẽ bị xóa." |
| 4 | Gộp | Nút `danger` | MSG-C07, rồi thực hiện BR-DM-10 và hiện MSG-I07 |
| 5 | Hủy | Nút | |

### C01. Chọn danh mục

| # | Mục | Nội dung |
|---|---|---|
| 1 | Tìm kiếm | **[Đề xuất]** Lọc theo tên, không phân biệt dấu, vì số danh mục không giới hạn |
| 2 | Nhóm đề xuất | Chỉ khi mở từ W03. **Chờ bổ sung mục 5 của đặc tả (Q14).** Tài liệu đang giả định gồm, theo thứ tự và không trùng lặp: danh mục ghi nhớ của người nhận (BR-CAT-02), danh mục gần đây với người nhận (BR-CAT-03), các danh mục yêu thích (BR-DM-11) |
| 3 | Tất cả danh mục | Lưới danh mục cấp 1 theo thứ tự BR-DM-12. Mỗi ô có biểu tượng trên nền màu và tên |
| 4 | Danh mục con | Nhấn danh mục cấp 1 có danh mục con thì mở hàng danh mục con ngay bên dưới. Ô đầu tiên của hàng là "{tên cha} (chung)" để chọn chính danh mục cha (BR-TXN-09) |

- Chỉ hiện danh mục đang hiển thị (DI-09). Khi sửa giao dịch đang gán danh mục ẩn, danh mục đó vẫn hiện.
- Danh mục đang chọn được đánh dấu.
- Chọn danh mục không có con, hoặc chọn một ô trong hàng danh mục con, thì đóng sheet ngay.
- Mở từ W09-12 hoặc W09-13 để chọn danh mục đích: không có nhóm đề xuất, không hiện các danh mục không hợp lệ theo BR-DM-08 và BR-DM-10.

### C02. Bộ lọc giao dịch

| Mục | Lựa chọn |
|---|---|
| Thời gian | Tuần này, Tháng này, Tháng trước, Năm nay, Tất cả, Tùy chọn (từ ngày – đến ngày) |
| Danh mục | Chọn nhiều, hiển thị 2 cấp, gồm cả danh mục đã ẩn. Chọn danh mục cha là chọn cả danh mục con (BR-TXN-08). Không chọn = tất cả |
| Nút | Áp dụng, Đặt lại |

### C03. Màn hình khóa

- Logo chi. và nút "Mở khóa".
- Tự gọi Face ID/Touch ID khi màn hình hiện. Xác thực thất bại thì cho dùng mật mã thiết bị.
- Không hiển thị bất kỳ dữ liệu chi tiêu nào.

### C05. Chọn ngân hàng

Mở khi dán ở W02 chỉ có số tài khoản. Danh sách 76 ngân hàng trong `banks.json` (logo, tên viết tắt, tên đầy đủ), ô tìm kiếm không phân biệt dấu (BR-TXN-06), ngân hàng của W09-01 đứng đầu. Chọn một ngân hàng thì mở W03 với BIN đó và số tài khoản đã dán, như QR tĩnh. Đóng thì quay lại W02.

### W10. Ghi khoản chi từ ảnh

Share extension: chụp màn hình biên lai trong app ngân hàng hoặc ví → Chia sẻ → **chi.** Trong bảng chia sẻ:

1. "Đang đọc ảnh…" trong lúc đọc (BR-RCP-01).
2. Nếu khoản chi đã có (BR-RCP-04): "Khoản chi này đã có trong chi." kèm số tiền và thời gian của bản ghi có sẵn; nút **Đóng** và **Vẫn ghi**.
3. Còn lại là chính màn hình W05 (Thêm khoản chi) với số tiền, thời gian và ghi chú đã điền từ ảnh; phần không đọc được để trống. Mọi thứ như W05: bàn phím số, chọn danh mục, Lưu khoản chi, Hủy (hỏi bỏ thay đổi khi đã sửa so với lúc đọc). Giao diện theo sáng/tối của hệ thống và thứ tự danh mục mặc định, vì cài đặt của app nằm riêng trong app.

Lưu xong bảng chia sẻ đóng, widget cập nhật. Nếu app chưa từng mở (chưa có CSDL dùng chung, PD-3-11): "Mở chi. một lần trước khi ghi khoản chi từ ảnh." và nút Đóng.
