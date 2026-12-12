# 6. Đặc tả kiểm thử

| Nhóm | Tầng | Công cụ | Chạy |
|---|---|---|---|
| T-DOM | `ChiDomain` | Swift Testing | `cd Packages/ChiDomain && swift test` |
| T-DATA | Repository, sao lưu | Swift Testing, `DataStack(inMemory: true)` | `cd Packages/ChiData && swift test` (PD-1-07) |
| T-FEAT | Model màn hình | Như T-DATA, `BankHandoffing` và `Biometric` giả | Như trên |
| T-DEV | Trên iPhone thật | Thủ công | Theo bảng 6.4 |

Quy ước: tên test bắt đầu bằng mã, ví dụ `@Test("T-DOM-QR-02 CRC sai → crcMismatch")`. Thời gian cố định `now = 2026-11-28T10:00:00+07:00` trừ khi ghi khác. Hàm trợ giúp `withCRC(_ body: String) -> String` nối `"6304"` và CRC để tạo mã thử.

## 6.1 T-DOM

### VietQR (2.4)

| Mã | Đầu vào | Kỳ vọng |
|---|---|---|
| T-DOM-QR-01 | `crc16("123456789")` | `"29B1"` (có) |
| T-DOM-QR-02 | Mã tĩnh SD 4.1 (`…63040F40`) | BIN `970436`, TK `0123456789`, `amount == nil`, nội dung "Thanh toan don 123" |
| T-DOM-QR-03 | Mã động SD 4.1 (`…63048787`) | `amount == 50.000` |
| T-DOM-QR-04 | Mã T-DOM-QR-02 đổi CRC thành `0F41` | `.crcMismatch` |
| T-DOM-QR-05 | CRC viết thường `0f40` | Đọc được |
| T-DOM-QR-06 | Chuỗi rỗng, `"hello"`, URL | `.notVietQR` |
| T-DOM-QR-07 | Độ dài trường `38` sai (CRC tính lại đúng) | `.malformed` |
| T-DOM-QR-08 | `00` = `02` | `.notVietQR` |
| T-DOM-QR-09 | GUID khác `A000000727` (mã ví) | `.notVietQR` |
| T-DOM-QR-10 | BIN 5 chữ số; TK rỗng; TK 20 ký tự | `.malformed` |
| T-DOM-QR-11 | Mã dịch vụ `QRIBFTTC` | `.cardNotSupported` |
| T-DOM-QR-12 | `parse(VietQREncoder.payload(...))` với có/không số tiền, có/không nội dung | Trả đúng đầu vào |
| T-DOM-QR-13 | `53` = `840` | `.unsupportedCurrency` |
| T-DOM-QR-14 | `54` = `50000.00` / `50000.50` / `0` / 14 chữ số | 50.000 / `.malformed` / `.malformed` / `.malformed` |
| T-DOM-QR-15 | Có `59` = `"VO NGOC HIEN"` | `recipientName == "VO NGOC HIEN"` |
| T-DOM-QR-16 | Khoảng trắng và xuống dòng hai đầu | Đọc được |

### Thanh toán (2.5)

| Mã | Đầu vào | Kỳ vọng |
|---|---|---|
| T-DOM-PAY-01..03 | `TransferContent` | Có sẵn: bỏ dấu, ≤ 25 cắt theo từ, rỗng → nil |
| T-DOM-PAY-04 | `PayeeHistory.lastNote` | Có sẵn |
| T-DOM-PAY-05 | `PaymentPrefill.note(qrContent: " Thanh toan cafe ", lastNote: "x")` | `"Thanh toan cafe"` |
| T-DOM-PAY-06 | `qrContent: nil, lastNote: "Tiền nhà"` / cả hai nil | `"Tiền nhà"` / `""` |
| T-DOM-PAY-08..11 | `PrintedName.find`: thẻ Vietcombank thật; dòng có nhãn; không có dòng giống tên; chữ có dấu, 1 từ, quá 6 từ | "NGUYEN THI XUAN PHUONG"; tên sau nhãn; nil; theo quy tắc |
| T-DOM-PAY-07 | `PastedRecipient.parse`: mã T-DOM-QR-02 / `"0123 456 789"` / `"012-345"` / `"abc"` | `.qr` / `.accountNumber("0123456789")` / `.accountNumber("012345")` / nil |

### Thống kê (2.6)

| Mã | Tình huống | Kỳ vọng |
|---|---|---|
| T-DOM-STAT-01 | Giao dịch đúng `end` của kỳ | Không tính (nửa mở) |
| T-DOM-STAT-02 | Tuần chứa 28/11/2026 | 23/11 00:00 → 30/11 00:00 (có) |
| T-DOM-STAT-03 | `changePercent(150, 100)`, `(50, 100)`, `(1, 0)`, `(0, 0)` | `50`, `-50`, nil, nil |
| T-DOM-STAT-04 | `changePercent(1005, 1000)` (0,5%) | `1` (làm tròn xa 0) |
| T-DOM-STAT-05 | Cha có con: cha 100k trực tiếp, con 300k | Dòng cha 400k; `childTotals`: con 300k, "(chung)" 100k |
| T-DOM-STAT-06 | "(chung)" bằng 0 | Không có dòng "(chung)" |
| T-DOM-STAT-07 | `shareText(1, of: 1000)`, `(0, 1000)`, `(370, 1000)` | `"<1%"`, `"0%"`, `"37%"` |
| T-DOM-STAT-08 | Danh mục ẩn có giao dịch | Vẫn có dòng (BR-STAT-10) |
| T-DOM-STAT-09 | `trend` tuần / tháng 11 / năm / tùy chọn 31 ngày / 32 ngày | 7 / 30 / 12 / 31 bucket ngày / bucket tháng |
| T-DOM-STAT-10 | `previousComparable` lúc 27/11 10:00 kỳ tháng 11 | 1/10 00:00 → 27/10 10:00 (có) |
| T-DOM-STAT-11 | `previousComparable` lúc 31/3 cho tháng 3 | Kết thúc ở 1/3 00:00 (hết tháng 2) |

### Ngân sách (2.7)

| Mã | Đầu vào | Kỳ vọng |
|---|---|---|
| T-DOM-BUD-01 | budget 1.000.000; spent 799.999 / 800.000 / 1.000.000 | `.normal` / `.warning` / `.exceeded` |
| T-DOM-BUD-02 | `crossed(before: 700k, after: 850k, budget: 1tr)` | `.eightyPercent` |
| T-DOM-BUD-03 | `crossed(700k, 1.2tr, 1tr)` | `.exceeded` |
| T-DOM-BUD-04 | `crossed(850k, 900k, 1tr)` | nil |
| T-DOM-BUD-05 | spent 1.200.000 | `remaining == -200.000` |

### Danh mục (2.8)

| Mã | Tình huống | Kỳ vọng |
|---|---|---|
| T-DOM-CAT-01 | Tên `"  Ăn sáng "` | Trả `"Ăn sáng"` |
| T-DOM-CAT-02 | Tên trùng `"ăn SÁNG"` cùng cha / khác cha | `.duplicateName` / hợp lệ |
| T-DOM-CAT-03 | Sửa chính nó giữ nguyên tên | Hợp lệ (`excluding`) |
| T-DOM-CAT-04 | Rỗng; 31 ký tự | `.emptyName`; `.nameTooLong` |
| T-DOM-CAT-05 | Cha là danh mục cấp 2; danh mục có con được gán cha | `.tooDeep` |
| T-DOM-CAT-06 | Ẩn danh mục hiển thị cuối cùng; ẩn cha mà mọi danh mục còn lại là con của nó | `.lastVisible` |
| T-DOM-CAT-07 | Con của cha bị ẩn | `isVisible == false` |
| T-DOM-CAT-08 | `deleteDecision`: không dùng / có giao dịch / có con | `.confirmDelete` / `.chooseTargetOrHide` / `.hasChildren` |
| T-DOM-CAT-09 | `mergePlan` nguồn có con "Phở" và "Bún", đích có con "phở" | `reassign` nguồn→đích, Phở→phở; `reparent` [Bún]; `delete` [Phở, nguồn] |
| T-DOM-CAT-10 | `mergePlan` nguồn có con, đích là cấp 2 | `.invalidTarget` |
| T-DOM-CAT-11 | `sorted` theo tên: "Ăn uống", "Xăng", "Đi lại", "An toàn" | Thứ tự tiếng Việt: An toàn, Ăn uống, Đi lại, Xăng |
| T-DOM-CAT-12 | `stats` 90 ngày: giao dịch ngày thứ 91 | Không tính; con cộng vào cha |
| T-DOM-CAT-13 | `preselected`: nhớ danh mục ẩn | nil (BR-DM-06) |
| T-DOM-CAT-14 | `quickPicks` có danh mục đang chọn không thuộc 5 ô | Danh mục đó đứng đầu, vẫn 5 ô |
| T-DOM-CAT-15 | `restorePlan`: mặc định bị đổi tên/ẩn/thành con; một mặc định đã xóa; có cấp 1 trùng tên mặc định | `reset` đủ trường; `create`; `adopt` giữ tên; danh mục người dùng `reorder` sau 15 |

### Định kỳ (2.9)

| Mã | Đầu vào | Kỳ vọng |
|---|---|---|
| T-DOM-REC-01 | Hằng tháng, mốc 31: sau 31/1/2027 | 28/2/2027, rồi 31/3/2027 |
| T-DOM-REC-02 | Mốc 29, năm nhuận 2028 | 29/2/2028 |
| T-DOM-REC-03 | Hằng tuần / hằng năm (29/2 → năm không nhuận) | +7 ngày / 28/2 |
| T-DOM-REC-04 | `due`: nextDueDate = hôm nay | 1 ngày, nextDueDate = kỳ sau |
| T-DOM-REC-05 | `due`: bỏ lỡ 20 kỳ hằng tuần | 12 ngày, nextDueDate sau hôm nay |
| T-DOM-REC-06 | `due`: `isActive == false` | Rỗng, giữ nextDueDate |

### Giao dịch (2.10)

| Mã | Đầu vào | Kỳ vọng |
|---|---|---|
| T-DOM-TXN-01 | `matches("pho", ["Phở bò"])`, `("do xang", ["Đổ xăng"])`, `("PHO BO", ["phở bò"])` | true, true, true |
| T-DOM-TXN-02 | `matches("pho ga", ["Phở bò"])` | false (mọi từ phải khớp) |
| T-DOM-TXN-03 | `matchesCategory`: lọc theo cha, giao dịch thuộc con | true (BR-TXN-08) |
| T-DOM-TXN-04 | `directCategoryID = cha`, giao dịch thuộc con | false |
| T-DOM-TXN-05 | `newestFirst`: cùng `occurredAt`, `createdAt` khác | `createdAt` mới hơn trước |

### Sao lưu và CSV (2.11)

| Mã | Tình huống | Kỳ vọng |
|---|---|---|
| T-DOM-EXP-01 | `BackupFile` encode → decode | Bằng nhau |
| T-DOM-EXP-02 | `formatVersion = 2` | `.newerVersion` |
| T-DOM-EXP-03 | JSON hỏng; giao dịch trỏ danh mục không có; `amount = 0` | `.invalidFile` |
| T-DOM-EXP-04 | `fileName` 28/11/2026 09:05 | `"chi-backup-20261128-0905.json"` |
| T-DOM-EXP-05 | `CSVExport.make` | 3 byte đầu `EF BB BF`; dòng đầu là `header`; CRLF |
| T-DOM-EXP-06 | Ghi chú `=SUM(A1)`, `a,b`, `He said "hi"` | `'=SUM(A1)`, `"a,b"`, `"He said ""hi"""` |
| T-DOM-EXP-07 | Số tiền 1.250.000 | Ô `1250000` |

## 6.2 T-DATA

| Mã | Tình huống | Kỳ vọng |
|---|---|---|
| T-DATA-01 | Container mới | Seed 15 danh mục, cờ `defaultCategoriesSeeded`; gọi lại không seed thêm |
| T-DATA-02 | `recordPayment` người nhận mới, `savePayee = true` | 1 giao dịch `.qr` + 1 người nhận `rememberCategory`, `lastPaidAt`; `revision` +1 |
| T-DATA-03 | `recordPayment` lần 2 cùng (BIN, TK), QR có tên mới | Không tạo người nhận thứ hai; `qrName` cập nhật |
| T-DATA-04 | `recordPayment`, `savePayee = false`, người nhận đang nhớ danh mục | Giữ `rememberCategory`, `defaultCategoryID` (Q15) |
| T-DATA-05 | `addManual` ngày tương lai / số tiền 0 | `.futureDate` / `.invalidAmount`; không có bản ghi mới |
| T-DATA-06 | `update` đổi danh mục giao dịch QR, người nhận nhớ danh mục | `defaultCategoryID` đổi theo (BR-CAT-05); `title` = nil |
| T-DATA-07 | `delete` giao dịch QR | Người nhận còn (DI-04) |
| T-DATA-08 | `delete(_:movingTo:)` danh mục có giao dịch, định kỳ, người nhận | Tất cả trỏ sang đích; nguồn bị xóa |
| T-DATA-09 | `merge` theo T-DOM-CAT-09 | Đúng kế hoạch, một lần `save` |
| T-DATA-10 | Lỗi giữa chừng khi gộp (giả lập) | `rollback`, dữ liệu như trước |
| T-DATA-11 | `generateDue` hai lần liên tiếp cùng `now` | Lần 2 không tạo thêm (BR-REC-02) |
| T-DATA-12 | Xóa định kỳ đã sinh giao dịch | Giao dịch còn, `recurringID = nil` (DI-05) |
| T-DATA-13 | Sao lưu → xóa hết → khôi phục | Dữ liệu và cài đặt giống hệt, trừ `appLockEnabled` |
| T-DATA-14 | Chèn trùng (BIN, TK) bằng hai `recordPayment` | Một người nhận (`#Unique`) |
| T-DATA-15 | 20.000 giao dịch giả: `items(in:)` tháng + `topLevelTotals` | < 0,5 giây trên simulator (SD 1.6) |

## 6.3 T-FEAT

| Mã | Tình huống | Kỳ vọng |
|---|---|---|
| T-FEAT-PAY-01 | W03 `proceed`, handoff `.opened("VCB")` | 1 giao dịch, `bankAppID == "VCB"`, `transferContent` theo BR-PAY-11, trả `true` |
| T-FEAT-PAY-02 | handoff `.notInstalled` / `.failed` | Không có giao dịch; `openError` MSG-E07 / E08 |
| T-FEAT-PAY-03 | `load` QR có nội dung, người nhận có ghi chú cũ | `note` = nội dung QR |
| T-FEAT-PAY-04 | `load` QR không nội dung, người nhận nhớ danh mục | `note` = ghi chú cũ, `categoryID` chọn sẵn |
| T-FEAT-PAY-05 | Chi tiêu tháng 750k / ngân sách 1tr, `proceed` 100k | Thông báo MSG-I03 |
| T-FEAT-PAY-06 | Chuyển lại ở W07 | Handoff nhận đúng payload (nội dung cũ), không có giao dịch mới |
| T-FEAT-TXN-01 | W06 tìm "pho" | Ra giao dịch "Phở" |
| T-FEAT-TXN-02 | W06 push với `directCategoryID` | Chỉ giao dịch gán thẳng vào cha |
| T-FEAT-TXN-03 | W05 sửa bản ghi cũ có `title` và `note` | Ô ghi chú = "title\nnote"; lưu xong `title == nil` |
| T-FEAT-LOCK-01 | Bật khóa, nền 59 giây / 60 giây | Không khóa / khóa |
| T-FEAT-LOCK-02 | `availability == .none` khi `unlock` | Tắt khóa, MSG-E14, mở ứng dụng |
| T-FEAT-SCAN-01 | Cùng chuỗi lỗi hai lần trong 2 giây | Báo một lần |

## 6.4 T-DEV (iPhone thật)

| Mã | Bước | Kỳ vọng |
|---|---|---|
| T-DEV-01 | Quét VietQR thật của 10 ngân hàng và 2 ví (P03) | Đọc đúng hoặc báo đúng mã lỗi |
| T-DEV-02 | Tiếp tục với Vietcombank | Mở VCB không qua màn hình trung gian; không có ảnh mới trong thư viện ảnh |
| T-DEV-03 | Tiếp tục với MoMo | MoMo mở thẳng màn "Chuyển tiền ngân hàng" (`momo://?refId=sacombank_cashout`); dán ảnh QR trong clipboard |
| T-DEV-04 | Nội dung 25 ký tự, 50 ký tự, có dấu (P02) | Ghi lại giới hạn thực tế của VCB và MoMo |
| T-DEV-05 | Tiếp tục với MoMo, bấm "Dán" trên thanh tìm kiếm | Màn chuyển tiền điền sẵn ngân hàng, số tài khoản, số tiền, nội dung |
| T-DEV-06 | Clipboard sau 120 giây; Mac cùng tài khoản iCloud | Hết hạn; không xuất hiện trên Mac (`localOnly`); clipboard chỉ có ảnh QR, không có chữ |
| T-DEV-07 | Khóa ứng dụng, app switcher | Nội dung bị che |
| T-DEV-08 | Mở W03 từ lúc mã nằm trong khung (P04) | < 1 giây |
