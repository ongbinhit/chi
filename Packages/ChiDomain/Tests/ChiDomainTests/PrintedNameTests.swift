import ChiDomain
import Testing

struct PrintedNameTests {
    @Test("T-DOM-PAY-08 thẻ QR của Vietcombank: dòng chữ in hoa là tên, bỏ qua tên ngân hàng, VIETQR, mã QR, chi nhánh")
    func vietcombankCard() {
        let lines = ["Vietcombank", "VIETQR", "napas 247", "ct", "NGUYEN THI XUAN PHUONG", "QRGD029100000548501", "Trụ sở CN Gia Lai"]
        #expect(PrintedName.find(in: lines) == "NGUYEN THI XUAN PHUONG")
    }

    @Test("T-DOM-PAY-09 dòng có nhãn được ưu tiên, kể cả tên ở dòng sau nhãn")
    func labelled() {
        let card = ["Số tiền: 2.000 VND", "Nội dung CK: Thanh toan cafe", "Tên chủ TK: VO NGOC HIEN", "Số TK: 056789799999", "NH TMCP Quan Doi"]
        #expect(PrintedName.find(in: card) == "VO NGOC HIEN")
        #expect(PrintedName.find(in: ["CHU TAI KHOAN", "TRAN THI MAI", "VIETCOMBANK"]) == "TRAN THI MAI")
        #expect(PrintedName.find(in: ["Account name:  le  van  an "]) == "LE VAN AN")
    }

    @Test("T-DOM-PAY-10 không có dòng nào giống tên thì để trống")
    func nothing() {
        #expect(PrintedName.find(in: ["VIETQR", "NAPAS 247", "QUET MA DE THANH TOAN", "0123456789"]) == nil)
        #expect(PrintedName.find(in: ["MB BANK", "VIETCOMBANK"], ignoring: ["MB Bank", "Vietcombank"]) == nil)
        #expect(PrintedName.find(in: []) == nil)
    }

    @Test("T-DOM-PAY-11 chữ có dấu vẫn nhận, một từ hay quá 6 từ thì không")
    func shapes() {
        #expect(PrintedName.find(in: ["NGUYỄN VĂN ĐỨC"]) == "NGUYỄN VĂN ĐỨC")
        #expect(PrintedName.find(in: ["PHUONG"]) == nil)
        #expect(PrintedName.find(in: ["MOT HAI BA BON NAM SAU BAY"]) == nil)
    }
}
