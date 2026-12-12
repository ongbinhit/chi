import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

/// Draws a QR code as an image for the clipboard (docs/pd/04-platform.md, 4.4). Never saved to Photos.
enum QRCodeImage {
    /// Wide enough for a bank app to read the code back from a pasted image.
    static let minimumSide: CGFloat = 600

    /// Error correction M, whole-pixel scaling (no blur), black on white with the standard four-module quiet zone.
    static func make(_ text: String) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let code = filter.outputImage else { return nil }
        let quietZone: CGFloat = 4
        let padded = code.transformed(by: CGAffineTransform(translationX: quietZone, y: quietZone))
            .composited(over: CIImage(color: .white).cropped(to: code.extent.insetBy(dx: -quietZone, dy: -quietZone).offsetBy(dx: quietZone, dy: quietZone)))
        let scale = (minimumSide / padded.extent.width).rounded(.up)
        let scaled = padded.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        guard let cgImage = CIContext().createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
