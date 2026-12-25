import CoreImage
import UIKit
import Vision

/// Turns a picture of a card into the card itself: found, straightened and
/// cut to its edges. All on the iPhone, with Apple's Vision and Core Image.
enum CardPhoto {
    /// Width by height of a standard ID or bank card (ISO/IEC 7810 ID-1).
    static let cardShape: CGFloat = 85.6 / 53.98

    /// The rounded corner of such a card at the size it is drawn.
    static func cornerRadius(for size: CGSize) -> CGFloat {
        max(size.width, size.height) * 3.18 / 85.6
    }

    /// The card's four corners as shares of the picture's width and height,
    /// measured from the top left: top left, top right, bottom right, bottom
    /// left.
    struct Corners: Equatable {
        var points: [CGPoint]

        /// The whole picture, for a scan the system camera already cut.
        static let full = Corners(points: [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0),
                                           CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 1)])
        /// A start for the holder to drag from when no card was found.
        static let inset = Corners(points: [CGPoint(x: 0.1, y: 0.1), CGPoint(x: 0.9, y: 0.1),
                                            CGPoint(x: 0.9, y: 0.9), CGPoint(x: 0.1, y: 0.9)])
    }

    /// The picture the right way up, no longer than 3000 pixels, with
    /// nothing left of the original file's data, such as where it was taken.
    static func upright(_ image: UIImage, quarterTurns: Int = 0) -> UIImage {
        let scale = min(1, 3000 / max(image.size.width, image.size.height))
        let size = CGSize(width: (image.size.width * scale).rounded(), height: (image.size.height * scale).rounded())
        let turned = quarterTurns % 2 == 0 ? size : CGSize(width: size.height, height: size.width)
        return draw(turned) { context in
            context.translateBy(x: turned.width / 2, y: turned.height / 2)
            context.rotate(by: CGFloat(quarterTurns) * .pi / 2)
            image.draw(in: CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height))
        }
    }

    /// Looks for one card-shaped rectangle in an upright picture.
    static func findCard(in image: UIImage) -> Corners? {
        guard let cgImage = image.cgImage else { return nil }
        let request = VNDetectRectanglesRequest()
        request.minimumAspectRatio = 0.5
        request.maximumAspectRatio = 0.8
        request.minimumSize = 0.3
        request.maximumObservations = 1
        try? VNImageRequestHandler(cgImage: cgImage).perform([request])
        return request.results?.first.map { found in
            // Vision measures from the bottom left, and takes in a thin edge
            // of the table around a card: draw the corners in a little.
            let trim: CGFloat = 0.02
            let (x, y) = (found.boundingBox.midX, found.boundingBox.midY)
            return Corners(points: [found.topLeft, found.topRight, found.bottomRight, found.bottomLeft].map {
                CGPoint(x: $0.x + (x - $0.x) * trim, y: 1 - ($0.y + (y - $0.y) * trim))
            })
        }
    }

    /// Straightens the card between the corners and returns it as a JPEG.
    static func cut(_ image: UIImage, to corners: Corners) -> Data? {
        guard let cgImage = image.cgImage else { return nil }
        let (width, height) = (CGFloat(cgImage.width), CGFloat(cgImage.height))
        let p = corners.points.map { CGPoint(x: $0.x * width, y: $0.y * height) }
        func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }
        let size = cardSize(width: (distance(p[0], p[1]) + distance(p[3], p[2])) / 2,
                            height: (distance(p[0], p[3]) + distance(p[1], p[2])) / 2)

        // Core Image measures from the bottom left.
        let names = ["inputTopLeft", "inputTopRight", "inputBottomRight", "inputBottomLeft"]
        let vectors = p.map { CIVector(x: $0.x, y: height - $0.y) }
        let flat = CIImage(cgImage: cgImage)
            .applyingFilter("CIPerspectiveCorrection", parameters: Dictionary(uniqueKeysWithValues: zip(names, vectors)))
        guard let card = CIContext().createCGImage(flat, from: flat.extent) else { return nil }
        return draw(size) { _ in UIImage(cgImage: card).draw(in: CGRect(origin: .zero, size: size)) }
            .jpegData(compressionQuality: 0.85)
    }

    /// 1600 pixels on the long side. A tilted picture measures a little off,
    /// so anything near a standard card, lying or standing, becomes one.
    static func cardSize(width: CGFloat, height: CGFloat) -> CGSize {
        let long: CGFloat = 1600
        var shape = max(width, height) / max(min(width, height), 1)
        if abs(shape - cardShape) < cardShape * 0.2 { shape = cardShape }
        let short = (long / min(shape, 4)).rounded()
        return width >= height ? CGSize(width: long, height: short) : CGSize(width: short, height: long)
    }

    /// The first barcode in a photo of a card that a pass can carry.
    static func barcode(in photo: Data) -> (message: String, kind: BarcodeKind)? {
        let kinds: [VNBarcodeSymbology: BarcodeKind] = [.qr: .qr, .pdf417: .pdf417, .code128: .code128, .aztec: .aztec]
        let request = VNDetectBarcodesRequest()
        request.symbologies = Array(kinds.keys)
        #if targetEnvironment(simulator)
        // A simulator on a virtual Mac, like the one that runs the tests, has only the processor for this.
        for (stage, devices) in (try? request.supportedComputeStageDevices) ?? [:] {
            let processor = devices.first { if case .cpu = $0 { true } else { false } }
            if let processor { request.setComputeDevice(processor, for: stage) }
        }
        #endif
        try? VNImageRequestHandler(data: photo).perform([request])
        for found in request.results ?? [] {
            if let message = found.payloadStringValue, !message.isEmpty, let kind = kinds[found.symbology] {
                return (message, kind)
            }
        }
        return nil
    }

    private static func draw(_ size: CGSize, _ actions: (CGContext) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { actions($0.cgContext) }
    }
}
