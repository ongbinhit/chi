import CoreGraphics
import Foundation
import ImageIO
import Vision

/// Reads QR codes and printed text from images on the device (docs/pd/04-platform.md, 4.2). Nothing leaves the phone.
/// Runs off the main thread.
enum QRImageReader {
    /// Large photos are scaled down first; QR codes and printed names stay readable well below this.
    static let maxPixelSize = 2048

    struct Result: Sendable {
        /// QR strings, in the order Vision returns them.
        var codes: [String]
        /// Text lines, top to bottom, for BR-QR-10.
        var lines: [String]
    }

    /// A photo chosen on W02: its QR codes and its printed text in one pass.
    static func read(_ imageData: Data) async -> Result {
        await Task.detached(priority: .userInitiated) {
            guard let image = image(from: imageData) else { return Result(codes: [], lines: []) }
            let barcodes = VNDetectBarcodesRequest()
            barcodes.symbologies = [.qr]
            let text = textRequest()
            try? VNImageRequestHandler(cgImage: image).perform([barcodes, text])
            return Result(codes: (barcodes.results ?? []).compactMap(\.payloadStringValue), lines: lines(from: text))
        }.value
    }

    /// Printed text in a camera frame, top to bottom (BR-QR-10).
    static func lines(in image: CGImage) async -> [String] {
        await Task.detached(priority: .userInitiated) {
            let text = textRequest()
            try? VNImageRequestHandler(cgImage: image).perform([text])
            return lines(from: text)
        }.value
    }

    private static func image(from data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    private static func textRequest() -> VNRecognizeTextRequest {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        let supported = (try? request.supportedRecognitionLanguages()) ?? []
        request.recognitionLanguages = ["vi-VT", "vi-VN", "en-US"].filter(supported.contains)
        return request
    }

    /// Vision's origin is bottom left, so a larger minY is higher on the card.
    private static func lines(from request: VNRecognizeTextRequest) -> [String] {
        (request.results ?? [])
            .sorted { $0.boundingBox.minY > $1.boundingBox.minY }
            .compactMap { $0.topCandidates(1).first?.string }
    }
}
