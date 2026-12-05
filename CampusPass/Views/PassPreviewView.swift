import SwiftUI

/// A Wallet-style preview of the pass the app will create, in the chosen theme.
struct PassPreviewView: View {
    let card: StudentCard
    let theme: PassTheme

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
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 8) {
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
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 8)
                caption("ID", card.userID.isEmpty ? "—" : card.userID, alignment: .trailing)
            }

            HStack(alignment: .center, spacing: 12) {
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
                HStack(spacing: 24) {
                    if !card.validThrough.isEmpty {
                        caption("VALID THROUGH", card.validThrough)
                    }
                    if !card.prepaidBalance.isEmpty {
                        caption("PREPAID", card.prepaidBalance)
                    }
                }
            }

            // Wallet draws the barcode on a white plate; so does the preview.
            VStack(spacing: 4) {
                HStack(spacing: 1.5) {
                    ForEach(Array(stripeWidths.enumerated()), id: \.offset) { _, width in
                        Rectangle()
                            .fill(Color.black)
                            .frame(width: width, height: 34)
                    }
                }
                Text(card.userID.isEmpty ? card.barcodeKind.displayName : card.userID)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(Color.black)
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 14)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 6))
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(card.barcodeKind.displayName) barcode")
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(theme.background)
                .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
        )
    }

    private func caption(_ label: String, _ value: String,
                         alignment: HorizontalAlignment = .leading,
                         large: Bool = false) -> some View {
        VStack(alignment: alignment, spacing: 1) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(theme.label)
            Text(value)
                .font(large ? .title2.weight(.semibold) : .footnote.weight(.medium))
                .foregroundStyle(theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .accessibilityElement(children: .combine)
    }
}
