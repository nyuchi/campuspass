import SwiftUI

/// The app shell — the one global screen layout every tab renders inside.
///
/// Apple-native chrome (large-title navigation over an inset-grouped form,
/// system rows and insets so spacing is the OS's, not ours) with the Nyuchi
/// accent as the single tint. Pages contribute *sections*; the shell owns
/// navigation, background, and rhythm.
///
///     AppShell(title: "Card Details") {
///         Section("Card details") { … }
///     }
struct AppShell<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        NavigationStack {
            Form {
                content()
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

/// A full-row list action: icon, title, supporting line — the Settings.app
/// pattern for navigations and actions.
struct ActionRow: View {
    let title: String
    let subtitle: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title3)
                    .frame(width: 28)
                    .foregroundStyle(.tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 2)
        }
    }
}
