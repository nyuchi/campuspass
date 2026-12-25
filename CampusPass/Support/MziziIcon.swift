import SwiftUI

/// Icons from Mzizi's own set (`site-icons`), as template images in
/// `Assets.xcassets/mzizi`: a 24-point grid, 1.75 stroke, round caps and
/// joins. Copy new glyphs from the registry; never draw one here.
enum MziziIcon: String, CaseIterable {
    case award, banknote, camera, clipboard, edit, key, save, scan, shield
    case smartphone, sparkles, trash, wallet, warning
    case badgeCheck = "badge-check"
    case checkCircle = "check-circle"
    case chevronRight = "chevron-right"
    case closeCircle = "close-circle"
    case creditCard = "credit-card"
    case shareUp = "share-up"
    case shieldCheck = "shield-check"

    var assetName: String { "mzizi/" + rawValue }
    var image: Image { Image(assetName).renderingMode(.template) }
}

/// One glyph, scaled with the reader's text size and hidden from VoiceOver:
/// the text beside it carries the meaning.
struct IconView: View {
    let icon: MziziIcon
    @ScaledMetric private var side: CGFloat

    init(_ icon: MziziIcon, size: CGFloat = 24) {
        self.icon = icon
        _side = ScaledMetric(wrappedValue: size)
    }

    var body: some View {
        icon.image
            .resizable()
            .scaledToFit()
            .frame(width: side, height: side)
            .accessibilityHidden(true)
    }
}

extension Label where Title == Text, Icon == IconView {
    /// `Label("Add photo", mzizi: .camera)`
    init(_ title: String, mzizi icon: MziziIcon) {
        self.init(title: { Text(title) }, icon: { IconView(icon) })
    }
}
