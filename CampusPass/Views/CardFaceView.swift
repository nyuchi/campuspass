import SwiftUI

/// A pass that wears the card's own photos: the front, the back behind it,
/// and the real barcode under them, on the theme's colour.
struct CardFaceView: View {
    let card: StudentCard
    /// Opens a photo full screen.
    var zoom: (Data) -> Void = { _ in }
    @State private var showsBack = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Floor.itemGap) {
            VStack(spacing: Floor.itemGap) {
                ZStack {
                    side(.front, isUp: !showsBack)
                    if card.cardBackPhoto != nil { side(.back, isUp: showsBack) }
                }
                .rotation3DEffect(.degrees(showsBack ? 180 : 0), axis: (0, 1, 0), perspective: 0.4)
                if !card.barcodeMessage.isEmpty { BarcodePlate(card: card) }
            }
            .padding(Floor.inset)
            .frame(maxWidth: .infinity)
            .background(card.theme.background, in: RoundedRectangle(cornerRadius: Floor.cardRadius))

            if card.cardBackPhoto != nil {
                Button(showsBack ? "Show the front" : "Show the back") {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.35)) { showsBack.toggle() }
                }
                .buttonStyle(PillButtonStyle(prominent: false))
            }
        }
        // Another card, or a removed back, starts from the front.
        .onChange(of: card.id) { showsBack = false }
        .onChange(of: card.cardBackPhoto == nil) { showsBack = false }
    }

    @ViewBuilder
    private func side(_ side: CardSide, isUp: Bool) -> some View {
        if let data = card[keyPath: side.photo], let image = UIImage(data: data) {
            Button { zoom(data) } label: {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(CardEdge())
                    // A standing badge keeps to about the height of a lying card's pass.
                    .frame(maxHeight: 340)
            }
            .buttonStyle(.plain)
            // The back is turned the other way, so the flip shows it straight.
            .rotation3DEffect(.degrees(side == .back ? 180 : 0), axis: (0, 1, 0))
            .opacity(isUp ? 1 : 0)
            .accessibilityLabel("\(side.title) of your card")
            .accessibilityHint("Shows the photo full screen")
            // Last, or the label brings the hidden side back for VoiceOver.
            .accessibilityHidden(!isUp)
        }
    }
}

/// The round corners of a plastic card, at any size.
struct CardEdge: Shape {
    func path(in rect: CGRect) -> Path {
        Path(roundedRect: rect, cornerRadius: CardPhoto.cornerRadius(for: rect.size))
    }
}
