import UIKit

/// Renders the pass bundle images in the selected pass theme, carrying the
/// real Nyuchi icon mark: icon (58×58), logo (320×96), thumbnail (180×180).
enum PassImages {

    private static func renderer(_ width: CGFloat, _ height: CGFloat) -> UIGraphicsImageRenderer {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format)
    }

    /// Downsizes a camera photo so the pass bundle stays small, then
    /// center-crops to the requested aspect (width / height). Wallet store
    /// card strips are 375×123 pt; @3x ≈ 1125×369.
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

    static func iconPNG(theme: PassTheme) -> Data {
        let bg = UIColor(hex: theme.accentHex)
        // Gold mark on deep accent fills; brown mark where the accent is light sand.
        let mark = NyuchiLogo.markImage(forDarkSurface: !theme.accentIsLight)
        return renderer(58, 58).pngData { ctx in
            let c = ctx.cgContext
            let path = UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: 58, height: 58), cornerRadius: 13)
            c.setFillColor(bg.cgColor)
            c.addPath(path.cgPath)
            c.fillPath()
            if let mark {
                mark.draw(in: CGRect(x: 13, y: 13, width: 32, height: 32))
            }
        }
    }

    static func logoPNG(schoolName: String, theme: PassTheme) -> Data {
        let textColor = theme.isDark ? UIColor.white : UIColor(hex: theme.textHex)
        let bg = UIColor(hex: theme.backgroundHex)
        let mark = NyuchiLogo.markImage(forDarkSurface: theme.isDark)
        return renderer(320, 96).pngData { ctx in
            let c = ctx.cgContext
            c.setFillColor(bg.cgColor)
            c.fill(CGRect(x: 0, y: 0, width: 320, height: 96))

            if let mark {
                mark.draw(in: CGRect(x: 10, y: 24, width: 48, height: 48))
            }

            let name = schoolName.isEmpty ? "ACCESS CARD" : schoolName.uppercased()
            drawFittingText(name, in: CGRect(x: 70, y: 0, width: 244, height: 96),
                            color: textColor, maxFontSize: 26, bold: true)
        }
    }

    static func thumbnailPNG(photo: UIImage?, initials: String, theme: PassTheme) -> Data {
        // Deep heritage anchor behind a white monogram — 7:1+ by construction.
        let container = UIColor(hex: theme.backgroundHex == 0x4527A0 ? theme.backgroundHex : theme.textHex)
        return renderer(180, 180).pngData { ctx in
            let c = ctx.cgContext
            let rect = CGRect(x: 0, y: 0, width: 180, height: 180)
            if let photo = photo {
                c.saveGState()
                c.addEllipse(in: rect)
                c.clip()
                // Aspect-fill the photo.
                let img = photo.cgImage
                let imgW = CGFloat(img?.width ?? 1), imgH = CGFloat(img?.height ?? 1)
                let scale = max(rect.width / imgW, rect.height / imgH)
                let drawW = imgW * scale, drawH = imgH * scale
                let drawRect = CGRect(x: rect.midX - drawW / 2, y: rect.midY - drawH / 2,
                                      width: drawW, height: drawH)
                c.translateBy(x: 0, y: rect.height)
                c.scaleBy(x: 1, y: -1)
                if let img { c.draw(img, in: drawRect) }
                c.restoreGState()
            } else {
                c.setFillColor(container.cgColor)
                c.fillEllipse(in: rect)
                let monogram = initials.isEmpty ? "ID" : initials
                drawFittingText(monogram, in: rect.insetBy(dx: 20, dy: 20),
                                color: .white, maxFontSize: 64, bold: true)
            }
        }
    }

    private static func drawFittingText(_ text: String, in rect: CGRect,
                                        color: UIColor, maxFontSize: CGFloat, bold: Bool) {
        var size = maxFontSize
        while size > 8 {
            let font = bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size)
            let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
            let str = NSAttributedString(string: text, attributes: attrs)
            let bounds = str.size()
            if bounds.width <= rect.width && bounds.height <= rect.height {
                let drawRect = CGRect(x: rect.minX,
                                      y: rect.midY - bounds.height / 2,
                                      width: bounds.width, height: bounds.height)
                str.draw(in: drawRect)
                return
            }
            size -= 2
        }
    }
}
