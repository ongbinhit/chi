import ChiDomain
import Testing

struct TransferContentTests {
    @Test("BR-PAY-11 bỏ dấu, đ thành d, chỉ giữ chữ, số và khoảng trắng")
    func plainASCII() {
        #expect(TransferContent.make(from: "Tiền nhà + điện nước") == "Tien nha dien nuoc")
        #expect(TransferContent.make(from: "Đi chợ\nmua rau") == "Di cho mua rau")
        #expect(TransferContent.make(from: "Thanh toan cafe") == "Thanh toan cafe")
    }

    @Test("BR-PAY-11 tối đa 25 ký tự, cắt theo từ")
    func maxLength() {
        #expect(TransferContent.maxLength == 25)
        #expect(TransferContent.make(from: "Tiền nhà điện nước tháng 11 và tiền rác") == "Tien nha dien nuoc thang")
        #expect(TransferContent.make(from: "abcdefghijklmnopqrstuvwxyz0123") == "abcdefghijklmnopqrstuvwxy")
    }

    @Test("BR-PAY-11 ghi chú trống thì không có nội dung")
    func empty() {
        #expect(TransferContent.make(from: "") == nil)
        #expect(TransferContent.make(from: "  !!! \n ") == nil)
    }
}
