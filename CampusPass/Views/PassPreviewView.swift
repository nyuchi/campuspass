import SwiftUI

/// A Wallet-style preview of the pass the app will create, in the chosen theme.
/// Its text stays in the system font, because that is what Wallet draws.
struct PassPreviewView: View {
    let card: StudentCard
    let theme: PassTheme
    @Environment(\.dynamicTypeSize) private var typeSize

    // Deterministic barcode-looking stripes from the message content.
    private var stripeWidths: [CGFloat] {
        let chars = Array(card.barcodeMessage.isEmpty ? "Nyuchi Pass" : card.barcodeMessage)
        return chars.prefix(46).map { char in
            1 + CGFloat(Int(char.asciiValue ?? 65) % 4)
        }
    }

    /// The same thumbnail Wallet shows: the holder's photo, or initials.
    private var thumbnail: UIImage? {
        UIImage(data: PassImages.thumbnailPNG(
            photo: card.photoData.flatMap(UIImage.init(data:)),
            initials: card.initials, theme: theme, scale: 3))
    }

    var body: some View {
        // Mirrors the generic Wallet layout PassAssembler builds: mark and
        // organisation, ID top right, name beside the photo, then only the
        // facts the card states, then the barcode.
        VStack(alignment: .leading, spacing: Floor.itemGap) {
            // Side by side; at accessibility text sizes the ID goes below, so
            // a long organisation name isn't broken inside a word.
            let isLarge = typeSize.isAccessibilitySize
            let header = isLarge
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: Floor.itemGap))
                : AnyLayout(HStackLayout(spacing: Floor.controlGap))
            header {
                HStack(spacing: Floor.controlGap) {
                    if let mark = NyuchiLogo.markImage(forDarkSurface: true) {
                        Image(uiImage: mark)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 26, height: 26)
                            .accessibilityHidden(true)
                    }
                    Text(card.schoolName.isEmpty ? "Organisation" : card.schoolName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.ink)
                        .lineLimit(isLarge ? 3 : 1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                caption("ID", card.userID.isEmpty ? "—" : card.userID,
                        alignment: isLarge ? .leading : .trailing)
                    .layoutPriority(1)
            }

            HStack(alignment: .center, spacing: Floor.itemGap) {
                caption("NAME", card.fullName.isEmpty ? "Your Name" : card.fullName, large: true)
                Spacer(minLength: 0)
                if let thumbnail {
                    Image(uiImage: thumbnail)
                        .resizable()
                        .frame(width: 64, height: 64)
                        .accessibilityHidden(true)
                }
            }

            if !card.validThrough.isEmpty || !card.prepaidBalance.isEmpty {
                HStack(spacing: MziziSpacing.lg) {
                    if !card.validThrough.isEmpty {
                        caption("VALID THROUGH", card.validThrough)
                    }
                    if !card.prepaidBalance.isEmpty {
                        caption("PREPAID", card.prepaidBalance)
                    }
                }
            }

            // Wallet draws the barcode on a white plate; so does the preview.
            VStack(spacing: Floor.gap) {
                HStack(spacing: 1.5) {
                    ForEach(Array(stripeWidths.enumerated()), id: \.offset) { _, width in
                        Rectangle()
                            .fill(Color.black)
                            .frame(width: width, height: 34)
                    }
                }
                Text(card.userID.isEmpty ? card.barcodeKind.displayName : card.userID)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Color.black)
            }
            .padding(Floor.inset)
            .background(Color.white, in: RoundedRectangle(cornerRadius: MziziRadius.xs))
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(card.barcodeKind.displayName) barcode")
        }
        .padding(MziziRoles.spacingCardDense)
        .background(theme.background, in: RoundedRectangle(cornerRadius: Floor.cardRadius))
        // Full height always: squeezed, the text would shrink instead.
        .fixedSize(horizontal: false, vertical: true)
    }

    private func caption(_ label: String, _ value: String,
                         alignment: HorizontalAlignment = .leading,
                         large: Bool = false) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(theme.label)
            Text(value)
                .font(large ? .title2.weight(.semibold) : .body.weight(.medium))
                .foregroundStyle(theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .accessibilityElement(children: .combine)
    }
}
