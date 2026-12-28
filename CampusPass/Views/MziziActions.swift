import SwiftUI

/// A full-row list action: icon, title, supporting line.
struct ActionRow: View {
    let title: String
    let subtitle: String
    let icon: MziziIcon
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Floor.inset) {
                IconView(icon)
                    .foregroundStyle(Brand.accentText)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title)
                        .font(.mzRow)
                        .foregroundStyle(Brand.ink)
                    Text(subtitle)
                        .font(.mzNote)
                        .foregroundStyle(Brand.neutralText)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                IconView(.chevronRight, size: 17)
                    .foregroundStyle(Brand.neutralText)
            }
            .frame(minHeight: Floor.hitRegion)
        }
    }
}

/// A square action beside another square action, both the same width. At
/// accessibility text sizes it grows with its label instead.
struct ActionTile: View {
    let title: String
    let icon: MziziIcon
    var prominent = false
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Floor.cardRadius)
        Button(action: action) {
            Group {
                if typeSize.isAccessibilitySize {
                    face.frame(maxWidth: .infinity)
                } else {
                    Color.clear
                        .aspectRatio(1, contentMode: .fit)
                        .overlay { face }
                }
            }
            .foregroundStyle(prominent ? Brand.actionLabel : Brand.ink)
            .background(prominent ? Brand.actionBackground : Brand.card, in: shape)
            .overlay { shape.strokeBorder(Brand.controlBorder, lineWidth: prominent ? 0 : 1) }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
    }

    private var face: some View {
        VStack(spacing: Floor.controlGap) {
            IconView(icon, size: 28)
            Text(title)
                .font(.mzHeading)
                .multilineTextAlignment(.center)
        }
        .padding(Floor.inset)
    }
}

/// Full-width pill, the one button shape outside rows and tiles.
struct PillButtonStyle: ButtonStyle {
    var prominent = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.mzHeading)
            .padding(.horizontal, MziziRoles.spacingControlX)
            .frame(maxWidth: .infinity, minHeight: Floor.hitRegion)
            .foregroundStyle(prominent ? Brand.actionLabel : Brand.ink)
            .background(prominent ? Brand.actionBackground : Brand.quietFill, in: Capsule())
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
