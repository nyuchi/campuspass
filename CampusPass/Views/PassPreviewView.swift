import SwiftUI

/// A Wallet-style preview of the pass the app will create, in the chosen theme.
struct PassPreviewView: View {
    let card: StudentCard
    let theme: PassTheme

    // Deterministic barcode-looking stripes from the message content.
    private var stripeWidths: [CGFloat] {
        let chars = Array(card.barcodeMessage.isEmpty ? "CampusPass" : card.barcodeMessage)
        return chars.prefix(46).map { char in
            1 + CGFloat(Int(char.asciiValue ?? 65) % 4)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                if let mark = NyuchiLogo.markImage(forDarkSurface: theme.isDark) {
                    Image(uiImage: mark)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 28, height: 28)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(card.schoolName.isEmpty ? "School Name" : card.schoolName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.ink)
                    Text("STUDENT ID")
                        .font(.caption2)
                        .foregroundStyle(theme.label)
                }
                Spacer()
                Text(card.studentID.isEmpty ? "—" : card.studentID)
                    .font(.title3.weight(.bold).monospacedDigit())
                    .foregroundStyle(theme.ink)
            }

            Divider().overlay(theme.label.opacity(0.3))

            Text((card.fullName.isEmpty ? "Your Name" : card.fullName).uppercased())
                .font(.system(.largeTitle, design: .default).weight(.bold))
                .foregroundStyle(theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            HStack(spacing: 24) {
                caption("VALID", card.validThrough.isEmpty ? "—" : "Through \(card.validThrough)")
                if !card.prepaidBalance.isEmpty {
                    caption("PREPAID", card.prepaidBalance)
                }
                Spacer()
                Text("ACTIVE")
                    .font(.footnote.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(theme.container)
                    .foregroundStyle(theme.onContainer)
                    .clipShape(Capsule())
            }

            // The physical card's front photo becomes the Wallet strip image.
            if let front = card.cardFrontPhoto, let image = UIImage(data: front) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 92)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(theme.label.opacity(0.3)))
            }

            // Barcode representation
            VStack(spacing: 4) {
                HStack(spacing: 1.5) {
                    ForEach(Array(stripeWidths.enumerated()), id: \.offset) { _, width in
                        Rectangle()
                            .fill(theme.ink)
                            .frame(width: width, height: 34)
                    }
                }
                .frame(maxWidth: .infinity)
                Text(card.barcodeKind.displayName)
                    .font(.caption2)
                    .foregroundStyle(theme.label)
            }
            .padding(.top, 2)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(theme.background)
                .shadow(color: .black.opacity(0.10), radius: 10, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(theme.isDark ? theme.label.opacity(0.25) : Brand.lightStone, lineWidth: 1)
        )
    }

    private func caption(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(theme.label)
            Text(value)
                .font(.footnote.weight(.medium))
                .foregroundStyle(theme.ink)
        }
    }
}
