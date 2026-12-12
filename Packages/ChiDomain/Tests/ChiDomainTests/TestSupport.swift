import ChiDomain
import Foundation

/// A moment in Asia/Ho_Chi_Minh, for readable test data.
func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
    Calendar.chi.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)) ?? .distantPast
}

/// The fixed "now" of docs/pd/06-test-spec.md.
let testNow = date(2026, 11, 28, 10)

func tlv(_ id: String, _ value: String) -> String {
    id + String(format: "%02d", value.utf8.count) + value
}

/// Appends "6304" and the CRC, so a test can build any code and still pass BR-QR-02.
func withCRC(_ body: String) -> String {
    let head = body + "6304"
    return head + VietQREncoder.crc16(head)
}

/// A VietQR code built field by field; override any part to break one rule at a time.
func vietQR(
    format: String = "01",
    bin: String = "970436",
    account: String = "0123456789",
    service: String? = "QRIBFTTA",
    guid: String = "A000000727",
    currency: String = "704",
    amount: String? = nil,
    name: String? = nil,
    content: String? = nil
) -> String {
    var merchant = tlv("00", guid) + tlv("01", tlv("00", bin) + tlv("01", account))
    if let service { merchant += tlv("02", service) }
    var body = tlv("00", format) + tlv("01", amount == nil ? "11" : "12") + tlv("38", merchant) + tlv("53", currency)
    if let amount { body += tlv("54", amount) }
    body += tlv("58", "VN")
    if let name { body += tlv("59", name) }
    if let content { body += tlv("62", tlv("08", content)) }
    return withCRC(body)
}

func category(_ name: String, parent: CategoryItem? = nil, order: Int = 0, hidden: Bool = false, favorite: Bool = false, key: String? = nil) -> CategoryItem {
    CategoryItem(name: name, parentID: parent?.id, iconKey: "bag", colorKey: "1", sortOrder: order, isHidden: hidden, isFavorite: favorite, defaultKey: key)
}

func spend(_ dong: Int64, _ category: CategoryItem, at moment: Date = testNow, note: String? = nil) -> TransactionItem {
    TransactionItem(amount: Money(dong), occurredAt: moment, source: .manual, categoryID: category.id, note: note)
}
