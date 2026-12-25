import UIKit

/// Renders the pass bundle images in the selected pass theme, carrying the
/// real Nyuchi icon mark. Sizes are Wallet's, in points, and every image
/// ships at @1x, @2x and @3x: icon 29, logo 50 (mark only; logoText
/// carries the organisation name), thumbnail 90. A pass that wears a photo
/// of the card adds artwork 358 by 448 and a primary logo of 30.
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

    // MARK: a pass that wears a photo of the card

    /// The front of the card as the thumbnail of older versions of iOS,
    /// trimmed to the 3:2 (or 2:3) that Wallet allows.
    static func cardThumbnailPNG(front: UIImage, scale: Int) -> Data {
        let wide = front.size.width >= front.size.height
        let rect = CGRect(x: 0, y: 0, width: wide ? 90 : 60, height: wide ? 60 : 90)
        return renderer(rect.width, rect.height, scale: scale).pngData { _ in
            UIBezierPath(roundedRect: rect, cornerRadius: 5).addClip()
            front.draw(in: scaled(front.size, toFill: rect))
        }
    }

    /// Where the card sits on the poster: under Wallet's header, above the
    /// space Wallet needs for the fields, the barcode and the footer strip.
    static let posterCardArea = CGRect(x: 14, y: 58, width: 330, height: 208)

    /// The poster behind an iOS 27 pass: the whole front of the card on the
    /// theme's colour. The card is wide and the poster is tall, so filling
    /// the poster with it would cut off half of the card.
    static func artworkPNG(front: UIImage, theme: PassTheme, scale: Int) -> Data {
        renderer(358, 448, scale: scale, opaque: true).pngData { ctx in
            UIColor(hex: theme.passFaceHex).setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 358, height: 448))
            let card = scaled(front.size, toFit: posterCardArea)
            UIBezierPath(roundedRect: card, cornerRadius: CardPhoto.cornerRadius(for: card.size)).addClip()
            front.draw(in: card)
        }
    }

    static func primaryLogoPNG(scale: Int) -> Data {
        renderer(30, 30, scale: scale).pngData { _ in
            NyuchiLogo.markImage(forDarkSurface: true)?.draw(in: CGRect(x: 0, y: 0, width: 30, height: 30))
        }
    }

    private static func scaled(_ size: CGSize, toFit rect: CGRect) -> CGRect {
        centred(size, scale: min(rect.width / size.width, rect.height / size.height), in: rect)
    }

    private static func scaled(_ size: CGSize, toFill rect: CGRect) -> CGRect {
        centred(size, scale: max(rect.width / size.width, rect.height / size.height), in: rect)
    }

    private static func centred(_ size: CGSize, scale: CGFloat, in rect: CGRect) -> CGRect {
        let (width, height) = (size.width * scale, size.height * scale)
        return CGRect(x: rect.midX - width / 2, y: rect.midY - height / 2, width: width, height: height)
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
