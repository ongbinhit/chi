import Foundation

public enum TransactionSource: String, CaseIterable, Codable, Sendable {
    /// Scanned VietQR.
    case qr
    /// Added on W05.
    case manual
    /// Made by a recurring expense falling due.
    case recurring
}

public enum Frequency: String, CaseIterable, Codable, Sendable {
    case weekly
    case monthly
    case yearly

    public var title: String {
        switch self {
        case .weekly: "Hằng tuần"
        case .monthly: "Hằng tháng"
        case .yearly: "Hằng năm"
        }
    }
}

/// BR-DM-12.
public enum CategorySortMode: String, CaseIterable, Codable, Sendable {
    case manual
    case name
    case frequency
    case amount

    public var title: String {
        switch self {
        case .manual: "Thủ công"
        case .name: "Theo tên"
        case .frequency: "Theo tần suất"
        case .amount: "Theo số tiền đã chi"
        }
    }
}

public enum Appearance: String, CaseIterable, Codable, Sendable {
    case light
    case dark
    case system

    public var title: String {
        switch self {
        case .light: "Sáng"
        case .dark: "Tối"
        case .system: "Theo hệ thống"
        }
    }
}
