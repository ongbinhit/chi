import ChiDomain
import Foundation

/// The banks bundled in Resources/banks.json, with logos in Assets.xcassets/BankLogos (docs/sd/03-data.md, 3.6).
/// Source: github.com/Ngochiendev/vietqr-core (MIT), logos from cdn.vietqr.io. Updated with app releases.
final class BankDirectory: Sendable {
    static let shared = BankDirectory()

    /// Sorted by short name.
    let banks: [Bank]
    private let byBin: [String: Bank]

    init(bundle: Bundle = .main) {
        let banks = Self.load(from: bundle)
        self.banks = banks.sorted { $0.shortName.localizedCaseInsensitiveCompare($1.shortName) == .orderedAscending }
        byBin = Dictionary(banks.map { ($0.bin, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func bank(bin: String) -> Bank? {
        byBin[bin]
    }

    private struct File: Decodable {
        let banks: [Bank]
    }

    private static func load(from bundle: Bundle) -> [Bank] {
        guard let url = bundle.url(forResource: "banks", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(File.self, from: data)
        else {
            assertionFailure("banks.json is missing or malformed")
            return []
        }
        return file.banks
    }
}
