import SwiftUI

/// The app shell: the one global screen layout every tab renders inside.
///
/// Apple-native chrome (large-title navigation over an inset-grouped form)
/// on Mzizi surfaces, with the Nyuchi accent as the single tint. Pages
/// contribute *sections*; the shell owns navigation, background, the shared
/// screen edge and the row insets, so views never set their own.
///
///     AppShell(title: "Card Details") {
///         Section("Card details") { … }
///     }
struct AppShell<Content: View>: View {
    let title: String
    /// Set it to show one key button in the bar. It lives here, on the form,
    /// because a toolbar on a group of sections repeats once per section.
    var openSetup: (() -> Void)?
    @ViewBuilder var content: () -> Content

    var body: some View {
        NavigationStack {
            Form {
                content()
                    .mziziRows()
            }
            .mziziForm()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                if let openSetup {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(action: openSetup) { IconView(.key) }
                            .accessibilityLabel("Signing and setup")
                    }
                }
            }
        }
    }
}

extension View {
    /// The floor's insets and the card surface for every row in a form.
    func mziziRows() -> some View {
        listRowInsets(Floor.rowInsets)
            .listRowBackground(Brand.card)
            .listRowSeparatorTint(Brand.hairline)
    }

    /// One screen edge for every card, and room under the last line so the
    /// floating tab bar never covers it.
    func mziziForm() -> some View {
        contentMargins(.horizontal, Floor.page, for: .scrollContent)
            .contentMargins(.bottom, MziziRoles.spacingSection, for: .scrollContent)
            .scrollContentBackground(.hidden)
            .background(Brand.page)
    }
}

/// Supporting text under a section. System footers are 13 points, under the
/// 14-point minimum, so notes use subheadline (15) and scale from there.
struct Note: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(Brand.neutralText)
    }
}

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
                        .font(.body.weight(.medium))
                        .foregroundStyle(Brand.ink)
                    Text(subtitle)
                        .font(.subheadline)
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
                .font(.headline)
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
            .font(.headline)
            .padding(.horizontal, MziziRoles.spacingControlX)
            .frame(maxWidth: .infinity, minHeight: Floor.hitRegion)
            .foregroundStyle(prominent ? Brand.actionLabel : Brand.ink)
            .background(prominent ? Brand.actionBackground : Brand.quietFill, in: Capsule())
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
