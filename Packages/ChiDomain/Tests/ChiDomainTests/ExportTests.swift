@testable import ChiDomain
import Foundation
import Testing

struct ExportTests {
    private func sample() -> BackupFile {
        let food = category("Ăn uống", key: "food")
        let payee = PayeeItem(bankBin: "970436", accountNumber: "0123456789", qrName: "BUN BO CO BA", rememberCategory: true, defaultCategoryID: food.id, lastPaidAt: testNow, createdAt: testNow)
        let payment = TransactionItem(amount: Money(55_000), occurredAt: testNow, source: .qr, categoryID: food.id, payeeID: payee.id, transferContent: "Thanh toan", note: "Bún bò", bankAppID: "VCB")
        let rent = RecurringItem(title: "Tiền nhà", amount: Money(5_500_000), categoryID: food.id, frequency: .monthly, startDate: date(2026, 1, 5), nextDueDate: date(2026, 12, 5))
        let settings = BackupSettings(defaultBankBin: "970436", monthlyBudget: Money(20_000_000), appearance: .dark, categorySortMode: .name)
        return BackupFile(appVersion: "0.1.0", createdAt: testNow, categories: [food], payees: [payee], transactions: [payment], recurring: [rent], settings: settings)
    }

    @Test("T-DOM-EXP-01 sao lưu đọc lại bằng hệt")
    func roundTrip() throws {
        let file = sample()
        #expect(try BackupFile.decode(file.encoded()) == file)
    }

    @Test("T-DOM-EXP-01 thời điểm giữ được đến mili giây")
    func milliseconds() throws {
        var file = sample()
        file.transactions[0].occurredAt = testNow.addingTimeInterval(0.123)
        let restored = try BackupFile.decode(file.encoded())
        #expect(abs(restored.transactions[0].occurredAt.timeIntervalSince(file.transactions[0].occurredAt)) < 0.001)
    }

    @Test("T-DOM-EXP-02 bản sao lưu mới hơn")
    func newer() throws {
        var file = sample()
        file.formatVersion = 2
        #expect(throws: BackupError.newerVersion) { try BackupFile.decode(file.encoded()) }
    }

    @Test("T-DOM-EXP-03 tệp hỏng hoặc dữ liệu không nhất quán")
    func invalid() throws {
        #expect(throws: BackupError.invalidFile) { try BackupFile.decode(Data("{".utf8)) }

        var orphan = sample()
        orphan.transactions[0].categoryID = UUID()
        #expect(throws: BackupError.invalidFile) { try BackupFile.decode(orphan.encoded()) }

        var zero = sample()
        zero.transactions[0].amount = .zero
        #expect(throws: BackupError.invalidFile) { try BackupFile.decode(zero.encoded()) }
    }

    @Test("T-DOM-EXP-04 tên tệp sao lưu")
    func backupName() {
        #expect(BackupFile.fileName(createdAt: date(2026, 11, 28, 9, 5)) == "chi-backup-20261128-0905.json")
        #expect(CSVExport.fileName(from: date(2026, 11, 1), to: date(2026, 11, 30)) == "chi-giao-dich-20261101-20261130.csv")
    }

    @Test("T-DOM-EXP-05 CSV có BOM, tiêu đề, CRLF")
    func csvLayout() {
        let data = CSVExport.make([CSVRow(occurredAt: date(2026, 11, 28, 9, 5), title: "Phở", amount: Money(45_000), category: "Ăn uống", subcategory: "Ăn sáng")])
        #expect(Array(data.prefix(3)) == [0xEF, 0xBB, 0xBF])
        let text = String(decoding: data.dropFirst(3), as: UTF8.self)
        let lines = text.components(separatedBy: "\r\n")
        #expect(lines[0] == CSVExport.header.joined(separator: ","))
        #expect(lines[1] == "28/11/2026 09:05,Phở,45000,Ăn uống,Ăn sáng,,,,")
    }

    @Test("T-DOM-EXP-06 chống chèn công thức và bao chuỗi")
    func escaping() {
        #expect(CSVExport.escape("=SUM(A1)") == "'=SUM(A1)")
        #expect(CSVExport.escape("a,b") == "\"a,b\"")
        #expect(CSVExport.escape("He said \"hi\"") == "\"He said \"\"hi\"\"\"")
        #expect(CSVExport.escape("-5") == "'-5")
    }

    @Test("T-DOM-EXP-07 số tiền là số nguyên không dấu phân cách")
    func amount() {
        let text = String(decoding: CSVExport.make([CSVRow(occurredAt: testNow, title: "x", amount: Money(1_250_000), category: "c")]), as: UTF8.self)
        #expect(text.contains(",1250000,"))
    }
}
