import ChiDomain
import FoundationModels
import ImageIO
import UIKit
import UniformTypeIdentifiers
import Vision

/// What W10 fills in from a receipt; anything missing is left for the person to enter.
struct ReceiptReading {
    var amount: Money?
    var occurredAt: Date?
    var note: String?
}

/// Reads a shared receipt on the device (BR-RCP-01): Vision for the text and its layout, Apple's on-device language
/// model for the payee name and content where Apple Intelligence is on. Nothing leaves the phone. The amount and the
/// time are decided by `ReceiptReader`; the model's amount only breaks a tie.
enum ReceiptScanner {
    /// Screenshots are about 1200 × 2600; text stays readable well below this.
    static let maxPixelSize = 2048

    static func read(_ provider: NSItemProvider, now: Date) async -> ReceiptReading {
        guard let image = await loadImage(provider) else { return ReceiptReading() }
        let lines = await recognize(image)
        guard !lines.isEmpty else { return ReceiptReading() }
        let fields = await askModel(ReceiptReader.rows(lines).joined(separator: "\n"))
        return ReceiptReading(
            amount: ReceiptReader.amount(lines, modelPick: fields?.amount.map { Money(Int64($0)) }),
            occurredAt: ReceiptReader.occurredAt(lines, now: now),
            note: ReceiptReader.note(name: fields?.recipientName, content: fields?.content)
        )
    }

    // MARK: Image

    private static func loadImage(_ provider: NSItemProvider) async -> CGImage? {
        let data: Data? = await withCheckedContinuation { continuation in
            _ = provider.loadDataRepresentation(for: .image) { data, _ in continuation.resume(returning: data) }
        }
        if let data, let image = downscaled(data) { return image }
        // Some apps share an image object rather than a file.
        let object: UIImage? = await withCheckedContinuation { continuation in
            _ = provider.loadObject(ofClass: UIImage.self) { object, _ in continuation.resume(returning: object as? UIImage) }
        }
        return object?.pngData().flatMap(downscaled)
    }

    private static func downscaled(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    // MARK: Text

    /// Every line with its place on the image, origin top left as `ReceiptLine` wants.
    private static func recognize(_ image: CGImage) async -> [ReceiptLine] {
        await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false
            let supported = (try? request.supportedRecognitionLanguages()) ?? []
            request.recognitionLanguages = ["vi-VT", "vi-VN", "en-US"].filter(supported.contains)
            try? VNImageRequestHandler(cgImage: image).perform([request])
            return (request.results ?? []).compactMap { observation -> ReceiptLine? in
                guard let text = observation.topCandidates(1).first?.string else { return nil }
                let box = observation.boundingBox
                return ReceiptLine(text: text, minX: box.minX, midY: 1 - box.midY, height: box.height)
            }
        }.value
    }

    // MARK: Language model

    private static let instructions = """
    Văn bản là chữ đọc được từ ảnh chụp biên lai chuyển tiền của ngân hàng hoặc ví điện tử ở Việt Nam. Mỗi dòng là một \
    hàng trên màn hình; nhãn và giá trị cách nhau bởi "|". Lấy số tiền đã chuyển, tên người nhận tiền và nội dung chuyển \
    khoản. Người nhận là người ở mục Tới, Người nhận, Tên người nhận hoặc Người thụ hưởng, không phải mục Từ. Nội dung có \
    thể nằm trên nhiều dòng liền nhau. Chỉ lấy những gì có trong văn bản; không có thì để trống. Không lấy số tài khoản, \
    số điện thoại, mã giao dịch hay tên ngân hàng làm tên người nhận.
    """

    private static func askModel(_ text: String) async -> (amount: Int?, recipientName: String?, content: String?)? {
        guard #available(iOS 26, *) else { return nil }
        guard case .available = SystemLanguageModel.default.availability else { return nil }
        let session = LanguageModelSession(instructions: instructions)
        guard let fields = try? await session.respond(to: text, generating: ReceiptFields.self).content else { return nil }
        return (fields.amount, fields.recipientName, fields.content)
    }
}

@available(iOS 26, *)
@Generable
struct ReceiptFields {
    @Guide(description: "Số tiền đã chuyển, tính bằng đồng, chỉ gồm chữ số")
    var amount: Int?
    @Guide(description: "Tên người nhận tiền, đúng như in trên biên lai")
    var recipientName: String?
    @Guide(description: "Nội dung hoặc lời nhắn chuyển khoản")
    var content: String?
}
