import UIKit

/// Renders the pass bundle images in the selected pass theme, carrying the
/// real Nyuchi icon mark. Sizes are Wallet's, in points, and every image
/// ships at @1x, @2x and @3x: icon 29, logo 50 (mark only; logoText
/// carries the organisation name), thumbnail 90.
enum PassImages {

    static let scales: [Int] = [1, 2, 3]

    /// Bundle file name for a scale: icon.png, icon@2x.png, icon@3x.png.
    static func fileName(_ base: String, scale: Int) -> String {
        scale == 1 ? "\(base).png" : "\(base)@\(scale)x.png"
    }

    private static func renderer(_ width: CGFloat, _ height: CGFloat, scale: Int = 1,
                                 opaque: Bool = false) -> UIGraphicsImageRenderer {
        let format = UIGraphicsImageRendererFormat()
        format.scale = CGFloat(scale)
        format.opaque = opaque
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format)
    }

    /// Downsizes a camera photo so the pass bundle stays small, then
    /// center-crops to the requested aspect (width / height) when given.
    static func downscaled(_ data: Data, maxDimension: CGFloat, aspect ratio: CGFloat? = nil) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let size = image.size
        let longest = max(size.width, size.height)
        let scale = min(1, maxDimension / longest)
        let target = CGSize(width: floor(size.width * scale), height: floor(size.height * scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        guard let ratio else {
            return resized.jpegData(compressionQuality: 0.85)
        }
        let cropH = target.width / ratio
        let cropRect = CGRect(x: 0,
                              y: max(0, (target.height - cropH) / 2),
                              width: target.width,
                              height: min(target.height, cropH))
        let cropped = resized.cgImage.map {
            UIImage(cgImage: $0.cropping(to: cropRect) ?? $0)
        } ?? resized
        return cropped.jpegData(compressionQuality: 0.85)
    }

    /// The app-icon style tile Wallet shows on the lock screen and in
    /// notifications: the mark on the theme's accent.
    static func iconPNG(theme: PassTheme, scale: Int = 2) -> Data {
        let bg = UIColor(hex: theme.accentHex)
        // Gold mark on deep accent fills; brown mark where the accent is light sand.
        let mark = NyuchiLogo.markImage(forDarkSurface: !theme.accentIsLight)
        return renderer(29, 29, scale: scale).pngData { ctx in
            let c = ctx.cgContext
            let path = UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: 29, height: 29), cornerRadius: 6.5)
            c.setFillColor(bg.cgColor)
            c.addPath(path.cgPath)
            c.fillPath()
            mark?.draw(in: CGRect(x: 6.5, y: 6.5, width: 16, height: 16))
        }
    }

    /// The mark alone on a transparent ground. Wallet draws logoText (the
    /// organisation) beside it, so the name is never baked in twice.
    static func logoPNG(theme: PassTheme, scale: Int = 2) -> Data {
        // Every pass face is a deep heritage colour: the gold mark reads on all.
        let mark = NyuchiLogo.markImage(forDarkSurface: true)
        return renderer(50, 50, scale: scale).pngData { _ in
            mark?.draw(in: CGRect(x: 5, y: 5, width: 40, height: 40))
        }
    }

    /// The holder's photo in a circle, or their initials in the face colour
    /// on a light wash (5.6:1 or better on every theme). Wallet's generic
    /// pass shows it beside the name.
    static func thumbnailPNG(photo: UIImage?, initials: String, theme: PassTheme, scale: Int = 2) -> Data {
        let rect = CGRect(x: 0, y: 0, width: 90, height: 90)
        return renderer(90, 90, scale: scale).pngData { ctx in
            let c = ctx.cgContext
            if let photo {
                c.saveGState()
                c.addEllipse(in: rect)
                c.clip()
                // Aspect-fill the photo.
                let size = photo.size
                let fill = max(rect.width / max(size.width, 1), rect.height / max(size.height, 1))
                let drawW = size.width * fill, drawH = size.height * fill
                photo.draw(in: CGRect(x: rect.midX - drawW / 2, y: rect.midY - drawH / 2,
                                      width: drawW, height: drawH))
                c.restoreGState()
            } else {
                c.setFillColor(UIColor(hex: theme.passLabelHex).cgColor)
                c.fillEllipse(in: rect)
                let monogram = initials.isEmpty ? "ID" : initials
                drawFittingText(monogram, in: rect.insetBy(dx: 14, dy: 14),
                                color: UIColor(hex: theme.passFaceHex), maxFontSize: 34,
                                bold: true, centered: true)
            }
        }
    }

    /// One image at every Wallet scale, keyed by bundle file name.
    static func allScales(_ base: String, _ render: (Int) -> Data) -> [String: Data] {
        Dictionary(uniqueKeysWithValues: scales.map { (fileName(base, scale: $0), render($0)) })
    }

    private static func drawFittingText(_ text: String, in rect: CGRect,
                                        color: UIColor, maxFontSize: CGFloat, bold: Bool,
                                        centered: Bool = false) {
        var size = maxFontSize
        while size > 8 {
            let font = bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size)
            let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
            let str = NSAttributedString(string: text, attributes: attrs)
            let bounds = str.size()
            if bounds.width <= rect.width && bounds.height <= rect.height {
                let drawRect = CGRect(x: centered ? rect.midX - bounds.width / 2 : rect.minX,
                                      y: rect.midY - bounds.height / 2,
                                      width: bounds.width, height: bounds.height)
                str.draw(in: drawRect)
                return
            }
            size -= 2
        }
    }
}
