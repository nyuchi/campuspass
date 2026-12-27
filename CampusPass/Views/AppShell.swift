import SwiftUI

/// The app shell: the one global screen layout every tab renders inside.
///
/// Apple-native chrome (large-title navigation over an inset-grouped form)
/// on Mzizi surfaces, with the Nyuchi accent as the single tint. Pages
/// contribute *sections*; the shell owns navigation, background, the shared
/// screen edge and the row insets, so views never set their own.
///
///     AppShell(title: "Card details") {
///         Section { … } header: { SectionTitle("Card details") }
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
            .font(.mzBody)
            .tint(Brand.accentText)
    }
}
