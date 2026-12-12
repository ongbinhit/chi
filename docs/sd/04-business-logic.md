# 4. Thiết kế xử lý

## 4.1 Đọc VietQR (BR-QR)

### Cấu trúc mã

VietQR theo định dạng TLV của EMVCo: mỗi trường gồm ID (2 ký tự), độ dài (2 chữ số) và giá trị. Một số trường chứa trường con cùng định dạng.

| ID | Tên | Bắt buộc | Dùng trong chi. |
|---|---|---|---|
| `00` | Payload Format Indicator | Có | Phải là `01` |
| `01` | Point of Initiation Method | Không | `11` tĩnh, `12` động. Chỉ tham khảo, không dùng để quyết định |
| `38` | Merchant Account Information (NAPAS) | Có | Xem bảng trường con |
| `53` | Transaction Currency | Có | Phải là `704` (VND) |
| `54` | Transaction Amount | Không | Có thì là QR động |
| `58` | Country Code | Có | `VN`. Không kiểm tra |
| `59` | Merchant Name | Không | Tên người nhận |
| `62` | Additional Data | Không | Trường con `08` là nội dung chuyển khoản |
| `63` | CRC | Có | Luôn là trường cuối |

Trường con của `38`:

| ID | Tên | Giá trị |
|---|---|---|
| `00` | GUID | `A000000727` |
| `01` | Beneficiary Organization | Trường con `00` là BIN (6 chữ số), trường con `01` là số tài khoản hoặc số thẻ |
| `02` | Service Code | `QRIBFTTA` chuyển đến tài khoản, `QRIBFTTC` chuyển đến thẻ |

### Các bước xử lý

| Bước | Kiểm tra | Lỗi |
|---|---|---|
| BR-QR-01 | Cắt khoảng trắng hai đầu. Chuỗi kết thúc bằng `6304` và 4 ký tự hex | MSG-E02 |
| BR-QR-02 | Tính CRC-16/CCITT-FALSE (đa thức `0x1021`, giá trị đầu `0xFFFF`, không đảo bit, không XOR cuối) trên toàn bộ chuỗi tính đến hết `6304`. So với 4 ký tự cuối, không phân biệt hoa thường | MSG-E03 |
| BR-QR-03 | Tách được toàn bộ TLV, độ dài khớp | MSG-E03 |
| BR-QR-04 | Trường `00` bằng `01` | MSG-E02 |
| BR-QR-05 | Có trường `38` và GUID bằng `A000000727`. Mã của ví điện tử hay cổng thanh toán khác không có GUID này | MSG-E02 |
| BR-QR-06 | BIN gồm đúng 6 chữ số, số tài khoản không rỗng | MSG-E03 |
| BR-QR-07 | Service Code là `QRIBFTTA`. **[Đề xuất]** `QRIBFTTC` (chuyển đến thẻ) chưa hỗ trợ ở phiên bản 1 (Q10) | MSG-E04 |
| BR-QR-08 | Trường `53` bằng `704` | MSG-E05 |
| BR-QR-09 | Nếu có trường `54`: là số dương. Cho phép dạng `50000` hoặc `50000.00`. Phần thập phân khác 0 là lỗi | MSG-E03 |
| BR-QR-10 | Mã hợp lệ nhưng không có trường `59` (nhiều mã của ngân hàng chỉ in tên bên cạnh mã): đọc chữ in trên ảnh đã chọn, hoặc trên khung hình camera lúc quét được mã, bằng nhận dạng chữ ngay trên máy, không gửi đi. Lấy dòng sau nhãn "Tên chủ TK"/"Chủ tài khoản"; không có nhãn thì dòng chữ in hoa 2–6 từ, không phải tên ngân hàng hay chữ như VIETQR, NAPAS. Không có dòng nào như vậy thì để trống, không đoán. Đọc camera tối đa 1,2 giây (review 28/11/2026, Q18) | — |

Kết quả: BIN, số tài khoản, số tiền (nếu có), tên người nhận (nếu có), nội dung chuyển khoản (nếu có). Tên ngân hàng tra theo BIN trong danh sách ngân hàng. Không tìm thấy BIN thì vẫn cho tiếp tục và hiển thị "Ngân hàng (BIN xxxxxx)".

### Dữ liệu kiểm thử

- Test vector CRC: `CRC("123456789") = 29B1`.
- QR tĩnh, Vietcombank, tài khoản `0123456789`, nội dung "Thanh toan don 123":
  `00020101021138540010A00000072701240006970436011001234567890208QRIBFTTA53037045802VN62220818Thanh toan don 12363040F40`
- Cùng mã trên, QR động 50.000 ₫:
  `00020101021238540010A00000072701240006970436011001234567890208QRIBFTTA53037045405500005802VN62220818Thanh toan don 12363048787`

Bộ kiểm thử thật cần mã QR của ít nhất 10 ngân hàng và vài ví điện tử (P03). Quy tắc trên cần đối chiếu lại với đặc tả VietQR chính thức của NAPAS.

## 4.2 Luồng thanh toán QR (BR-PAY)

```mermaid
sequenceDiagram
  actor U as Người dùng
  participant S as W02 Quét QR
  participant P as W03 Xem trước
  participant DB as Dữ liệu
  participant B as Ứng dụng ngân hàng
  U->>S: Đưa mã vào khung
  S->>P: VietQR hợp lệ
  U->>P: Nhập số tiền, chọn danh mục, sửa ghi chú
  U->>P: Tiếp tục
  P->>B: Ảnh VietQR mới (nội dung từ ghi chú, BR-PAY-11) vào clipboard, mở ứng dụng
  alt Không mở được
    P-->>U: MSG-E07 / MSG-E08, không ghi gì
  else Mở được
    P->>DB: Ghi nhận giao dịch, lưu người nhận (BR-PAY-05)
    U->>B: Chuyển khoản, xác thực
  end
  Note over U,B: Chuyển khoản không thành công: người dùng xóa bản ghi, hoặc nhấn Chuyển lại ở W07 (BR-PAY-08)
```

| Mã | Quy tắc |
|---|---|
| BR-PAY-01 | Kiểm tra trước khi tiếp tục: số tiền lớn hơn 0 và tối đa 13 chữ số, đã chọn danh mục |
| BR-PAY-02 | Nhấn Tiếp tục ở W03 thì tạo VietQR mới từ BIN, số tài khoản, số tiền và nội dung chuyển khoản (BR-PAY-11), rồi mở thẳng ứng dụng ngân hàng: không có màn hình trung gian, không hỏi xác nhận (review 28/11/2026). Ứng dụng là ứng dụng chọn ở W09-01; máy chưa cài thì ứng dụng còn lại |
| BR-PAY-03 | Mở qua Bank Launcher (4.3). Không mở được thì ở lại W03, hiện MSG-E07 (chưa cài ứng dụng nào) hoặc MSG-E08 (lỗi khác), không ghi gì. Không lưu ảnh vào thư viện ảnh (review 28/11/2026) |
| BR-PAY-04 | Mở được thì đóng modal W02/W03 |
| BR-PAY-05 | Mở được ứng dụng là ghi nhận khoản chi, trong một lần ghi: tạo giao dịch (`source = qr`, `occurredAt` = hiện tại, `bankAppId`, `transferContent` = nội dung đã gửi, `note` = ghi chú); tạo hoặc cập nhật người nhận theo BR-CAT-04, `lastPaidAt` = hiện tại (khi bật "Lưu người nhận", xem Q15). Hiện MSG-I01 và kiểm tra ngưỡng ngân sách (BR-BUD-03) |
| BR-PAY-06 | chi. không biết kết quả chuyển khoản và không hỏi lại: không có trạng thái chờ, không có bước xác nhận (review 28/11/2026). Chuyển khoản không thành công thì người dùng xóa bản ghi (BR-TXN-04) hoặc dùng Chuyển lại (BR-PAY-08) |
| BR-PAY-08 | Chuyển lại ở W07, chỉ cho giao dịch QR: mở thẳng ứng dụng ngân hàng (như BR-PAY-02, 03) với người nhận, số tiền và `transferContent` đã lưu của giao dịch đó. Không tạo giao dịch mới, không đổi `occurredAt` |
| BR-PAY-11 | Nội dung chuyển khoản lấy từ ghi chú ở W03 (review 28/11/2026): bỏ dấu tiếng Việt (đ → d), chỉ giữ chữ, số ASCII và một khoảng trắng giữa các từ, tối đa 25 ký tự, cắt theo từ (từ đầu tiên quá dài thì cắt ở ký tự thứ 25). Không còn gì thì VietQR không có nội dung và ứng dụng ngân hàng tự điền mặc định. 25 là giới hạn của EMVCo cho Purpose of Transaction (tag 62, sub-tag 08); ngân hàng có thể nhận dài hơn (P02). Ghi chú gốc vẫn giữ đủ trong chi. Không còn dùng mã `CHI…` |
| BR-PAY-12 | Khi mở W03, ô ghi chú điền sẵn theo thứ tự: (1) nội dung chuyển khoản trong QR (tag 62.08), cắt ở 200 ký tự; (2) nếu QR không có nội dung và người nhận đã lưu (`rememberCategory = true`): ghi chú khác rỗng gần nhất (theo `occurredAt`) của các giao dịch tới người nhận đó; (3) để trống. Người dùng sửa hoặc xóa được (review 28/11/2026) |

BR-PAY-07, 09 và 10 thuộc màn hình xác nhận W04, đã bỏ cùng W04 ở bản 1.0.

## 4.3 Mở ứng dụng ngân hàng (Bank Launcher)

Cách mở VCB Digibank chưa được kiểm chứng (P01). Bank Launcher che giấu cách mở để phần còn lại của ứng dụng không phụ thuộc kết quả PoC.

| Cách | Mô tả | Ưu điểm | Hạn chế |
|---|---|---|---|
| S1 | Mở VCB Digibank bằng URL scheme hoặc universal link có kèm thông tin chuyển khoản | Người dùng không phải nhập lại | Chưa biết VCB có hỗ trợ không |
| S2 | Mở VCB Digibank, đồng thời sao chép số tài khoản vào clipboard và hiện hướng dẫn ngắn | Không phụ thuộc VCB | Người dùng phải dán và nhập số tiền, nội dung |
| S3 | Lưu ảnh VietQR vào thư viện để người dùng quét từ ảnh trong VCB Digibank | Thông tin đầy đủ, VCB tự đọc | Cần quyền thêm ảnh, ảnh tích tụ trong thư viện. **Đã bỏ** (review 28/11/2026) |
| S5 | Đặt **ảnh** mã VietQR vào clipboard (tự xóa sau 120 giây) rồi mở ứng dụng; người dùng tự dán | Không cần quyền, không lưu gì vào thư viện ảnh | Người dùng phải dán trong ứng dụng |
| S4 | Dịch vụ deep link của bên thứ ba | | Gửi số tài khoản ra ngoài, trái nguyên tắc local-first. **Không dùng** nếu chưa có đồng ý rõ ràng |

Kết quả thử trên iPhone thật ngày 28/11/2026 (P01): VCB Digibank mở bằng `vietcombankmobile://`, MoMo mở bằng `momo://`, nhưng cả hai chỉ mở ở màn hình chính. Không có link công khai nào truyền sẵn dữ liệu: VCB chỉ nhận mã xác thực cấp cho đối tác, MoMo chỉ có link thanh toán cho cửa hàng đã ký hợp đồng. Vì vậy chi. dùng **S5** (review 28/11/2026, thay S3): tạo VietQR mới (người nhận, số tiền, nội dung chuyển khoản BR-PAY-11), đặt ảnh mã VietQR vào clipboard (chỉ trên máy, tự xóa sau 120 giây, không có chữ), rồi mở ứng dụng. Người dùng dán mã trong Vietcombank hoặc MoMo để có màn chuyển tiền điền sẵn. Cách này giống app Nếp với Vietcombank và MoMo ("mở + dán").

Ứng dụng được mở là ứng dụng chọn ở W09-01. VCB mở ở màn hình chính. MoMo mở thẳng màn "Chuyển tiền ngân hàng" bằng `momo://?refId=sacombank_cashout` (P05), giống app Nếp. Scheme của mỗi ứng dụng phải khai báo trong `LSApplicationQueriesSchemes` để kiểm tra đã cài hay chưa. Chi tiết: [PD 4.3](../pd/04-platform.md#43-mở-ứng-dụng-ngân-hàng).

## 4.4 Gợi ý danh mục (BR-CAT)

| Mã | Quy tắc |
|---|---|
| BR-CAT-01 | Khi mở W03, tìm người nhận theo (BIN, số tài khoản) |
| BR-CAT-02 | Người nhận có `rememberCategory = true` và danh mục ghi nhớ đang hiển thị (DI-09) thì chọn sẵn danh mục đó |
| BR-CAT-03 | **[Đề xuất]** Ngược lại, không chọn sẵn. Danh mục của giao dịch thành công gần nhất tới người nhận được đưa vào nhóm đề xuất của C01 |
| BR-CAT-04 | Khi nhấn Tiếp tục ở W03 với "Lưu người nhận" bật: `rememberCategory = true`, `defaultCategoryId` = danh mục đã chọn. Không còn công tắc ghi nhớ riêng (review mockup 27/11/2026). Khi tắt: xem Q15 |
| BR-CAT-05 | Đổi danh mục của giao dịch QR ở W05 hoặc W07: nếu người nhận đang `rememberCategory = true` thì cập nhật `defaultCategoryId` theo danh mục mới. Lần sửa sau cùng được ưu tiên |
| BR-CAT-06 | Người nhận được nhận diện bằng (BIN, số tài khoản), không bằng tên |

## 4.5 Thống kê (BR-STAT)

| Mã | Quy tắc |
|---|---|
| BR-STAT-01 | Tổng chi của một kỳ = tổng `amount` của mọi giao dịch có `occurredAt` trong kỳ |
| BR-STAT-02 | Kỳ là khoảng nửa mở [bắt đầu, kết thúc), theo `Asia/Ho_Chi_Minh`. Tuần: thứ Hai 00:00 đến thứ Hai tuần sau. Tháng: ngày 1 đến ngày 1 tháng sau. Năm: 1/1 đến 1/1 năm sau. Tùy chọn: 00:00 ngày bắt đầu đến 00:00 ngày sau ngày kết thúc |
| BR-STAT-03 | So với kỳ trước: Δ% = (hiện tại − trước) / trước × 100, làm tròn số nguyên. Kỳ trước bằng 0 thì hiển thị "—". Kỳ tùy chọn so với khoảng liền trước có cùng số ngày |
| BR-STAT-04 | **[Đề xuất]** Kỳ hiện tại chưa kết thúc thì so sánh cùng kỳ: kỳ trước chỉ tính đến cùng thời điểm tương ứng. Ví dụ 1–27/11 so với 1–27/10. Tháng trước ngắn hơn thì tính đến hết tháng trước |
| BR-STAT-05 | Biểu đồ xu hướng ở W08: Tuần thì 7 cột theo ngày. Tháng thì một cột mỗi ngày. Năm thì 12 cột theo tháng. Tùy chọn đến 31 ngày thì theo ngày, dài hơn thì theo tháng |
| BR-STAT-06 | W08 thống kê theo danh mục cấp 1. Tổng của danh mục cha gồm giao dịch gán trực tiếp vào nó và giao dịch của mọi danh mục con. Tỷ lệ = tổng danh mục / tổng chi × 100, làm tròn số nguyên. Lớn hơn 0 nhưng dưới 1% thì hiển thị "<1%". Tổng các tỷ lệ có thể lệch 100% do làm tròn |
| BR-STAT-07 | Danh mục cao nhất là danh mục cấp 1 có tổng chi lớn nhất trong kỳ |
| BR-STAT-08 | Mọi thay đổi giao dịch (thêm, sửa, xóa) và mọi thay đổi danh mục (đổi cha, gộp, xóa) cập nhật ngay W01, W06, W08 |
| BR-STAT-09 | W08-01 (chi tiết danh mục cha): liệt kê từng danh mục con và một dòng "{tên cha} (chung)" cho giao dịch gán trực tiếp vào danh mục cha. Dòng "(chung)" ẩn khi bằng 0. Tỷ lệ tính trên tổng của danh mục cha |
| BR-STAT-10 | Danh mục đã ẩn vẫn được tính và hiển thị trong thống kê như bình thường |

## 4.6 Ngân sách (BR-BUD)

| Mã | Quy tắc |
|---|---|
| BR-BUD-01 | Phiên bản 1 có một ngân sách tổng, áp dụng cho mọi tháng (Q04) |
| BR-BUD-02 | Đã dùng = tổng chi tháng hiện tại (BR-STAT-01). Còn lại = ngân sách − đã dùng. Âm thì hiển thị "Vượt X ₫" |
| BR-BUD-03 | **[Đề xuất]** Mức cảnh báo: dưới 80% bình thường (lime), từ 80% đến dưới 100% cảnh báo (`warning`), từ 100% vượt ngân sách (`danger`). Khi một giao dịch làm tỷ lệ vượt qua mốc 80% hoặc 100%, hiện MSG-I03 hoặc MSG-I04 một lần |
| BR-BUD-04 | Cảnh báo chỉ hiện trong ứng dụng, không gửi thông báo đẩy |

## 4.7 Chi phí định kỳ (BR-REC) — [Đề xuất]

Tài liệu nguồn chỉ nêu "Quản lý các khoản thanh toán định kỳ". Cách hoạt động dưới đây cần xác nhận (Q05).

| Mã | Quy tắc |
|---|---|
| BR-REC-01 | Mỗi khi ứng dụng khởi động hoặc trở lại foreground, với mỗi khoản đang bật có `nextDueDate` không sau hôm nay: tạo giao dịch `source = recurring`, `occurredAt` = 00:00 ngày đến hạn; rồi chuyển `nextDueDate` sang kỳ sau. Lặp đến khi `nextDueDate` sau hôm nay |
| BR-REC-02 | Tạo giao dịch và cập nhật `nextDueDate` trong cùng một lần ghi, để không sinh trùng |
| BR-REC-03 | Mỗi khoản sinh tối đa 12 kỳ bị bỏ lỡ mỗi lần chạy, tránh tạo hàng loạt khi lâu không mở ứng dụng |
| BR-REC-04 | Kỳ hằng tháng lấy ngày trong tháng của `startDate` làm mốc. Tháng không có ngày đó thì dùng ngày cuối tháng. Ví dụ mốc 31: 31/1, 28/2, 31/3 |
| BR-REC-05 | Giao dịch sinh ra là khoản chi bình thường. Kỳ nào không chi thì người dùng xóa ở W06 hoặc W07 |

## 4.8 Quản lý giao dịch (BR-TXN)

| Mã | Quy tắc |
|---|---|
| BR-TXN-01 | Giao dịch thêm ở W05: `source = manual` |
| BR-TXN-02 | `occurredAt` không được sau thời điểm hiện tại (MSG-E15) |
| BR-TXN-03 | Sửa được: số tiền, tên khoản chi, danh mục, ngày giờ, ghi chú. BIN, số tài khoản, nội dung chuyển khoản của giao dịch QR không sửa được |
| BR-TXN-04 | Xóa là xóa hẳn, sau khi xác nhận MSG-C01 |
| BR-TXN-06 | Tìm kiếm không phân biệt hoa thường và dấu tiếng Việt, coi `đ` như `d`. Ví dụ "pho" khớp "Phở". Tìm trong: tên hiển thị người nhận, tên khoản chi, nội dung chuyển khoản, ghi chú |
| BR-TXN-07 | Sắp xếp theo `occurredAt` giảm dần, trùng thì theo `createdAt` giảm dần |
| BR-TXN-08 | **[Đề xuất]** Lọc theo danh mục cha thì lấy cả giao dịch của các danh mục con |
| BR-TXN-09 | **[Đề xuất]** Giao dịch được gán vào danh mục cấp 1 hoặc cấp 2. Danh mục cha có con vẫn chọn được, dùng khi không có danh mục con phù hợp (Q13) |

## 4.9 Quản lý danh mục (BR-DM)

| Mã | Quy tắc |
|---|---|
| BR-DM-01 | Tên bắt buộc, 1–30 ký tự sau khi cắt khoảng trắng, không trùng với danh mục khác có cùng danh mục cha (không phân biệt hoa thường, MSG-E11). Không giới hạn số lượng danh mục |
| BR-DM-02 | Danh mục mặc định chỉ tạo một lần khi cài ứng dụng lần đầu (3.5). Người dùng sửa, ẩn, xóa, gộp được cả danh mục mặc định |
| BR-DM-03 | Đổi tên, biểu tượng, màu không ảnh hưởng lịch sử, vì giao dịch tham chiếu danh mục bằng `id` |
| BR-DM-04 | Danh mục con: tối đa 2 cấp (DI-06). **[Đề xuất]** Danh mục con mới mặc định dùng màu của danh mục cha. Đổi danh mục cha ở W09-04 giữ nguyên các giao dịch đã gán |
| BR-DM-05 | Ẩn: danh mục ẩn không xuất hiện trong C01 nhưng vẫn hiện trong lịch sử, chi tiết giao dịch, thống kê và bộ lọc C02. Ẩn danh mục cha thì các danh mục con ẩn theo (DI-09). Không ẩn được danh mục hiển thị cuối cùng (MSG-E16). Khi sửa giao dịch đang gán danh mục ẩn, C01 vẫn hiện danh mục đó |
| BR-DM-06 | Chi phí định kỳ gán danh mục ẩn vẫn sinh giao dịch bình thường. Người nhận ghi nhớ danh mục ẩn thì không được chọn sẵn (BR-CAT-02) |
| BR-DM-07 | Xóa danh mục chưa có giao dịch, chi phí định kỳ hay người nhận ghi nhớ: xác nhận MSG-C03 rồi xóa |
| BR-DM-08 | Xóa danh mục đã có giao dịch, chi phí định kỳ hoặc người nhận ghi nhớ: mở W09-12 để người dùng chọn (a) chuyển toàn bộ sang một danh mục đích rồi xóa, hoặc (b) ẩn danh mục thay vì xóa. Danh mục đích phải khác danh mục bị xóa và đang hiển thị. Phương án (a) thực hiện trong một lần ghi |
| BR-DM-09 | Không xóa được danh mục còn danh mục con (DI-07, MSG-E17) |
| BR-DM-10 | Gộp (W09-13): chuyển toàn bộ giao dịch, chi phí định kỳ và người nhận ghi nhớ từ danh mục nguồn sang danh mục đích, rồi xóa danh mục nguồn. Danh mục đích phải khác nguồn và không phải con của nguồn. Nếu nguồn có danh mục con thì các danh mục con chuyển sang làm con của đích, khi đó đích phải là danh mục cấp 1. **[Đề xuất]** Danh mục con trùng tên với một danh mục con sẵn có của đích thì gộp luôn vào danh mục con đó. Thực hiện trong một lần ghi, sau khi xác nhận MSG-C07 |
| BR-DM-11 | Yêu thích: danh mục yêu thích được ưu tiên trong nhóm đề xuất của C01 khi mở từ W03. Danh mục ẩn không hiện dù là yêu thích |
| BR-DM-12 | Sắp xếp theo `categorySortMode`, áp dụng cho W09-03 và mọi nơi mở C01. Sắp xếp trong từng cấp: danh mục cấp 1 với nhau, danh mục con trong cùng danh mục cha. **Thủ công:** theo `sortOrder`, chỉ chế độ này cho kéo thả. **Theo tên:** A→Z theo quy tắc so sánh tiếng Việt. **Theo tần suất:** số giao dịch thành công trong 90 ngày gần nhất, nhiều trước. **Theo số tiền đã chi:** tổng chi thành công trong 90 ngày gần nhất, nhiều trước. **[Đề xuất: 90 ngày]** Danh mục cha tính cả giao dịch của danh mục con. Bằng nhau thì theo thứ tự thủ công |
| BR-DM-13 | Kéo thả ở W09-03 chỉ đổi thứ tự trong cùng danh mục cha, cập nhật `sortOrder`. Đổi danh mục cha thực hiện ở W09-04 |
| BR-DM-14 | **[Đề xuất]** Khôi phục mặc định (Q12), sau khi xác nhận MSG-C08. Với mỗi danh mục trong 3.5: nếu còn tồn tại (tìm theo `defaultKey`) thì đặt lại tên, biểu tượng, màu, đưa về cấp 1 và bỏ ẩn; nếu đã bị xóa thì tạo lại. Nếu đang có danh mục cấp 1 khác trùng tên: khi tạo lại thì dùng luôn danh mục đó và gán `defaultKey`; khi đặt lại tên thì giữ tên hiện tại. Thứ tự thủ công đặt lại theo 3.5, danh mục người dùng tạo xếp sau. Không xóa danh mục người dùng tạo, không thay đổi giao dịch |

## 4.10 Sao lưu và khôi phục (BR-BAK)

| Mã | Quy tắc |
|---|---|
| BR-BAK-01 | Tệp JSON UTF-8, tên `chi-backup-yyyyMMdd-HHmm.json` |
| BR-BAK-02 | Nội dung: `formatVersion`, `appVersion`, `createdAt`, toàn bộ danh mục, người nhận, giao dịch, chi phí định kỳ và cài đặt. Không gồm `appLockEnabled` |
| BR-BAK-03 | Trước khi tạo, hiện MSG-C05: tệp chứa số tài khoản và lịch sử giao dịch, không được mã hóa (Q06) |
| BR-BAK-04 | Khôi phục: kiểm tra định dạng (MSG-E12) và `formatVersion` không mới hơn ứng dụng (MSG-E13). Sau khi xác nhận MSG-C04, thay toàn bộ dữ liệu trong một lần ghi rồi hiện MSG-I05. Lỗi giữa chừng thì giữ nguyên dữ liệu cũ |
| BR-BAK-05 | Phiên bản 1 không tự động sao lưu |

## 4.11 Xuất dữ liệu (BR-EXP)

| Mã | Quy tắc |
|---|---|
| BR-EXP-01 | CSV UTF-8 có BOM để Excel đọc đúng tiếng Việt. Dấu phân cách là dấu phẩy, bao chuỗi theo RFC 4180. Tên tệp `chi-giao-dich-yyyyMMdd-yyyyMMdd.csv` |
| BR-EXP-02 | Cột: Ngày giờ (`dd/MM/yyyy HH:mm`), Tên, Số tiền, Danh mục (cấp 1), Danh mục con (rỗng nếu giao dịch gán vào danh mục cấp 1), Ngân hàng, Số tài khoản, Nội dung chuyển khoản, Ghi chú |
| BR-EXP-03 | Số tiền ghi dạng số nguyên không có dấu phân cách, để Excel tính toán được |
| BR-EXP-04 | Ô bắt đầu bằng `=`, `+`, `-`, `@` được thêm dấu `'` phía trước, chống chèn công thức khi mở bằng Excel |
| BR-EXP-05 | Lọc theo khoảng thời gian đã chọn ở W09-09 |

## 4.12 Khóa ứng dụng (BR-LOCK)

| Mã | Quy tắc |
|---|---|
| BR-LOCK-01 | Khi bật, hiện C03 lúc khởi động và khi quay lại sau khi ở nền từ 60 giây trở lên **[Đề xuất: 60 giây]** |
| BR-LOCK-02 | Khi bật, che nội dung ứng dụng trong app switcher |
| BR-LOCK-03 | Xác thực bằng Face ID/Touch ID, cho phép dùng mật mã thiết bị khi sinh trắc học thất bại |
| BR-LOCK-04 | Thiết bị không còn cách xác thực nào (đã tắt mật mã) thì bỏ qua khóa, tắt `appLockEnabled` và hiện MSG-E14 |

## 4.13 Định dạng hiển thị (BR-FMT)

| Mã | Quy tắc |
|---|---|
| BR-FMT-01 | Tiền: dấu chấm phân cách hàng nghìn, ký hiệu ` ₫` phía sau. Ví dụ `125.000 ₫` |
| BR-FMT-02 | Tiền rút gọn trên trục biểu đồ: từ 1 triệu dùng `1,2tr`, từ 1 nghìn dùng `350k` |
| BR-FMT-03 | Ngày `dd/MM/yyyy`, giờ `HH:mm` (24 giờ) |
| BR-FMT-04 | Tên hiển thị của giao dịch, theo thứ tự ưu tiên: `title` → tên trong QR → `{tên ngân hàng} •••• {4 số cuối}` (giao dịch QR). Giao dịch khác: dòng đầu khác rỗng của `note` → tên danh mục. W05 không còn ô tên riêng, nên `title` chỉ còn ở bản ghi cũ |
| BR-FMT-05 | Số tài khoản hiển thị đầy đủ ở W03 và W07 để người dùng kiểm tra. Ở log chỉ ghi `****1234` |
| BR-FMT-06 | Ở W07 và C02, danh mục con hiển thị kèm danh mục cha: `Ăn uống › Ăn sáng`. Ở dòng giao dịch trong danh sách chỉ hiện tên danh mục con |

## 4.14 Ghi khoản chi từ ảnh biên lai (BR-RCP)

| Mã | Quy tắc |
|---|---|
| BR-RCP-01 | Mọi thứ chạy trên máy: Vision đọc chữ kèm vị trí, model ngôn ngữ trên máy của Apple (Foundation Models, iOS 26+, khi Apple Intelligence bật) đọc tên người nhận và nội dung. Không gửi ảnh hay chữ ra ngoài. Không có model thì vẫn đọc được số tiền và thời gian, tên và nội dung để trống |
| BR-RCP-02 | Số tiền do quy tắc quyết định, không giao hẳn cho model: chỉ tính các số có dấu phân cách hàng nghìn (`455.000`, `20,000,000`) hoặc kèm ký hiệu tiền (`50000đ`); bỏ hàng có chữ phí, số dư, xu, điểm. Số có cỡ chữ lớn nhất thắng nếu cao hơn mọi số khác ít nhất 1,3 lần; nếu không, lấy số model chọn khi nó nằm trong danh sách, còn không thì vẫn lấy số lớn nhất. Không có số nào thì để trống |
| BR-RCP-03 | Thời gian: ngày `dd/MM/yyyy` đầu tiên trên màn hình, giờ `HH:mm` cùng hàng với ngày (không có thì 12:00). Giờ trên thanh trạng thái nằm hàng riêng nên không bị lấy. Ngày không hợp lệ hoặc ở tương lai thì bỏ, dùng thời điểm hiện tại |
| BR-RCP-04 | Đã có giao dịch cùng số tiền trong vòng ±30 phút quanh thời gian đọc được thì coi là đã ghi (ví dụ đã chuyển qua chi.), hỏi trước khi ghi thêm |
| BR-RCP-05 | Ghi thành khoản chi thủ công (`source = manual`), không tạo người nhận: biên lai thường che bớt số tài khoản nên không nhận diện được theo ngân hàng + số tài khoản. Ghi chú: tên người nhận ở dòng đầu (để danh sách hiển thị, BR-FMT-04), nội dung ở dòng sau, tối đa 200 ký tự |
