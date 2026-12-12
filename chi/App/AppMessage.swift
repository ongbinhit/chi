import ChiData
import ChiDomain
import Foundation

/// Every message in docs/sd/05-messages.md. Change the wording in both places.
enum AppMessage: Hashable {
    case cameraDenied // MSG-E01
    case notVietQR // MSG-E02
    case unreadableQR // MSG-E03
    case cardTransferUnsupported // MSG-E04
    case notVND // MSG-E05
    case noQRInImage // MSG-E06
    case bankAppMissing(String) // MSG-E07
    case bankAppFailed(String) // MSG-E08
    case invalidAmount // MSG-E09
    case duplicateCategory(String) // MSG-E11
    case invalidBackup // MSG-E12
    case newerBackup // MSG-E13
    case noPasscode // MSG-E14
    case futureDate // MSG-E15
    case keepOneVisible // MSG-E16
    case hasSubcategories(String) // MSG-E17
    case saveFailed // MSG-E18

    case recorded // MSG-I01
    case budgetUsed(percent: Int) // MSG-I03
    case budgetExceeded(Money) // MSG-I04
    case restored // MSG-I05
    case accountCopied // MSG-I06
    case merged(into: String) // MSG-I07
    case defaultsRestored // MSG-I08

    var isError: Bool {
        switch self {
        case .recorded, .budgetUsed, .budgetExceeded, .restored, .accountCopied, .merged, .defaultsRestored:
            false
        default:
            true
        }
    }

    var text: String {
        switch self {
        case .cameraDenied: "chi. cần quyền dùng camera để quét mã QR. Bạn có thể bật trong Cài đặt hoặc chọn ảnh có mã QR."
        case .notVietQR: "Mã này không phải VietQR chuyển khoản. chi. chưa hỗ trợ loại mã này."
        case .unreadableQR: "Mã QR bị lỗi hoặc không đọc được đầy đủ. Hãy thử quét lại."
        case .cardTransferUnsupported: "chi. chưa hỗ trợ chuyển khoản đến số thẻ."
        case .notVND: "chi. chỉ hỗ trợ mã QR thanh toán bằng VND."
        case .noQRInImage: "Không tìm thấy mã QR trong ảnh."
        case let .bankAppMissing(app): "Chưa cài \(app) trên máy."
        case let .bankAppFailed(app): "Không mở được \(app). Vui lòng thử lại."
        case .invalidAmount: "Số tiền phải lớn hơn 0 và tối đa 13 chữ số."
        case let .duplicateCategory(name): "Đã có danh mục tên “\(name)” trong cùng nhóm."
        case .invalidBackup: "Tệp này không phải bản sao lưu của chi. hoặc đã bị hỏng."
        case .newerBackup: "Bản sao lưu được tạo từ phiên bản chi. mới hơn. Hãy cập nhật ứng dụng rồi thử lại."
        case .noPasscode: "Thiết bị chưa đặt mật mã nên chi. đã tắt khóa ứng dụng."
        case .futureDate: "Ngày giao dịch không được ở tương lai."
        case .keepOneVisible: "Cần giữ ít nhất một danh mục đang hiển thị."
        case let .hasSubcategories(name): "“\(name)” còn danh mục con. Hãy chuyển, gộp hoặc xóa các danh mục con trước."
        case .saveFailed: "Không lưu được dữ liệu. Vui lòng thử lại."
        case .recorded: "Đã ghi nhận khoản chi."
        case let .budgetUsed(percent): "Bạn đã dùng \(percent)% ngân sách tháng này."
        case let .budgetExceeded(amount): "Bạn đã vượt ngân sách tháng này \(amount.formatted)."
        case .restored: "Đã khôi phục dữ liệu."
        case .accountCopied: "Đã sao chép số tài khoản."
        case let .merged(name): "Đã gộp vào “\(name)”."
        case .defaultsRestored: "Đã khôi phục danh mục mặc định."
        }
    }
}

/// The confirmation dialogs in docs/sd/05-messages.md, 5.2.
enum AppConfirmation: Hashable {
    case deleteRecord // MSG-C01
    case deleteCategory(String) // MSG-C03
    case restoreBackup(createdAt: String) // MSG-C04
    case backupWarning // MSG-C05
    case discardChanges // MSG-C06
    case mergeCategory(source: String, target: String, count: Int) // MSG-C07
    case restoreDefaults // MSG-C08

    var title: String {
        switch self {
        case .deleteRecord: "Xóa bản ghi này?"
        case let .deleteCategory(name): "Xóa danh mục “\(name)”?"
        case .restoreBackup: "Khôi phục dữ liệu?"
        case .backupWarning: "Tạo bản sao lưu"
        case .discardChanges: "Bỏ các thay đổi chưa lưu?"
        case .mergeCategory: "Gộp danh mục?"
        case .restoreDefaults: "Khôi phục danh mục mặc định?"
        }
    }

    var message: String {
        switch self {
        case .deleteRecord: "Thao tác chỉ xóa trong chi., không ảnh hưởng giao dịch tại ngân hàng."
        case .deleteCategory: "Danh mục chưa có giao dịch nào."
        case let .restoreBackup(date): "Khôi phục sẽ thay toàn bộ dữ liệu hiện tại bằng dữ liệu trong tệp sao lưu (\(date)). Không thể hoàn tác."
        case .backupWarning: "Tệp sao lưu chứa số tài khoản và lịch sử giao dịch, không được mã hóa. Hãy lưu ở nơi an toàn."
        case .discardChanges: "Những gì bạn vừa nhập sẽ mất."
        case let .mergeCategory(source, target, count): "Gộp “\(source)” vào “\(target)”? \(count) giao dịch sẽ chuyển sang “\(target)” và “\(source)” sẽ bị xóa. Không thể hoàn tác."
        case .restoreDefaults: "Đưa các danh mục mặc định về tên, biểu tượng, màu và thứ tự ban đầu? Danh mục bạn tự tạo và lịch sử giao dịch được giữ nguyên."
        }
    }

    var actionTitle: String {
        switch self {
        case .deleteRecord, .deleteCategory: "Xóa"
        case .restoreBackup, .restoreDefaults: "Khôi phục"
        case .backupWarning: "Tiếp tục"
        case .discardChanges: "Bỏ"
        case .mergeCategory: "Gộp"
        }
    }
}

extension AppMessage {
    /// docs/pd/05-features.md, 5.1. Nil for errors the screen handles itself (a record that is gone, or input the
    /// form already prevents).
    init?(_ error: RepositoryError) {
        switch error {
        case .notFound, .invalidText: return nil
        case .invalidAmount: self = .invalidAmount
        case .futureDate: self = .futureDate
        case .saveFailed: self = .saveFailed
        case let .category(rule): self.init(rule)
        }
    }

    init?(_ error: CategoryRuleError) {
        switch error {
        case let .duplicateName(name): self = .duplicateCategory(name)
        case .lastVisible: self = .keepOneVisible
        case let .hasChildren(name): self = .hasSubcategories(name)
        case .emptyName, .nameTooLong, .tooDeep, .invalidTarget: return nil
        }
    }

    init(_ error: VietQRError) {
        switch error {
        case .notVietQR: self = .notVietQR
        case .crcMismatch, .malformed: self = .unreadableQR
        case .cardNotSupported: self = .cardTransferUnsupported
        case .unsupportedCurrency: self = .notVND
        }
    }

    init(_ error: BackupError) {
        switch error {
        case .invalidFile: self = .invalidBackup
        case .newerVersion: self = .newerBackup
        }
    }

    /// BR-BUD-03: the message after a new expense, given this month's spending before and after it.
    static func afterRecording(before: Money, after: Money, budget: Money?) -> AppMessage {
        guard let budget else { return .recorded }
        switch BudgetStatus.crossed(before: before, after: after, budget: budget) {
        case .eightyPercent: return .budgetUsed(percent: BudgetStatus(budget: budget, spent: after).percent)
        case .exceeded: return .budgetExceeded(after - budget)
        case nil: return .recorded
        }
    }
}

extension AppRouter {
    /// Shows the message for a failed write, if it has one.
    func show(error: any Error) {
        if let error = error as? RepositoryError, let message = AppMessage(error) {
            show(message)
        }
    }
}
