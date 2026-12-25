import CoreImage
import SwiftUI

/// The card's real barcode, drawn from its contents on a white plate, as
/// Wallet draws it. A scanner can read it from the app too.
struct BarcodePlate: View {
    let card: StudentCard

    var body: some View {
        let isSquare = card.barcodeKind == .qr || card.barcodeKind == .aztec
        VStack(spacing: Floor.gap) {
            if let image = Self.image(card.barcodeMessage, card.barcodeKind) {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .aspectRatio(isSquare ? 1 : 4, contentMode: .fit)
                    .frame(maxWidth: isSquare ? 160 : .infinity)
            } else {
                Text("These barcode contents don't fit \(card.barcodeKind.displayName).")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
            }
            Text(card.userID.isEmpty ? card.barcodeKind.displayName : card.userID)
                .font(.subheadline.monospacedDigit())
        }
        .foregroundStyle(Color.black)
        .frame(maxWidth: .infinity)
        .padding(Floor.inset)
        .background(Color.white, in: RoundedRectangle(cornerRadius: MziziRadius.xs))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(card.barcodeKind.displayName) barcode")
    }

    /// One pixel per module; the view scales it without smoothing.
    static func image(_ message: String, _ kind: BarcodeKind) -> UIImage? {
        let filter: String
        switch kind {
        case .qr: filter = "CIQRCodeGenerator"
        case .pdf417: filter = "CIPDF417BarcodeGenerator"
        case .code128: filter = "CICode128BarcodeGenerator"
        case .aztec: filter = "CIAztecCodeGenerator"
        }
        // The encoding pass.json declares, so both draw the same code.
        guard !message.isEmpty, let data = message.data(using: .isoLatin1),
              let code = CIFilter(name: filter, parameters: ["inputMessage": data])?.outputImage,
              let image = CIContext().createCGImage(code, from: code.extent) else { return nil }
        return UIImage(cgImage: image)
    }
}
