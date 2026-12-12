import Foundation

/// One EMVCo field: a two-digit ID, a two-digit length and the value (docs/sd/04-business-logic.md, 4.1).
/// Lengths count UTF-8 bytes, as `VietQREncoder` writes them (docs/pd/02-domain.md, PD-2-05).
struct TLV: Equatable, Sendable {
    let id: String
    let value: [UInt8]

    var string: String { String(decoding: value, as: UTF8.self) }

    /// Splits a whole run of bytes into fields. Nil when an ID or length is not two digits, a value runs past the
    /// end, or bytes are left over (BR-QR-03).
    static func parse<Bytes: Collection<UInt8>>(_ bytes: Bytes) -> [TLV]? {
        let bytes = Array(bytes)
        var fields: [TLV] = []
        var index = 0
        while index < bytes.count {
            guard index + 4 <= bytes.count,
                  let id = digits(bytes[index ..< index + 2]),
                  let length = digits(bytes[index + 2 ..< index + 4]).flatMap(Int.init),
                  index + 4 + length <= bytes.count
            else { return nil }
            fields.append(TLV(id: id, value: Array(bytes[index + 4 ..< index + 4 + length])))
            index += 4 + length
        }
        return fields
    }

    private static func digits(_ slice: ArraySlice<UInt8>) -> String? {
        guard slice.allSatisfy({ (0x30 ... 0x39).contains($0) }) else { return nil }
        return String(decoding: slice, as: UTF8.self)
    }
}

extension [TLV] {
    func field(_ id: String) -> TLV? {
        first { $0.id == id }
    }
}
