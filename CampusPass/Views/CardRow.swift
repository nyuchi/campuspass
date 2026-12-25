import SwiftUI

/// One saved card in the list: its pass colours, its name and its ID.
struct CardRow: View {
    let card: StudentCard
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Floor.inset) {
                swatch
                VStack(alignment: .leading, spacing: 0) {
                    Text(card.title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(Brand.ink)
                    Text(card.isComplete ? "ID \(card.userID)" : "Add the missing details")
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
        .accessibilityHint(card.isComplete ? "Opens its pass" : "Opens its details")
    }

    /// The pass in small: its face colour with the theme's accent. A light
    /// edge keeps the deep colours visible on the dark card surface.
    private var swatch: some View {
        let shape = RoundedRectangle(cornerRadius: MziziRadius.xs)
        return shape
            .fill(card.theme.background)
            .frame(width: Floor.hitRegion, height: 28)
            .overlay(alignment: .leading) {
                Circle()
                    .fill(card.theme.accent2)
                    .frame(width: 12, height: 12)
                    .padding(.leading, Floor.gap)
            }
            .overlay { shape.strokeBorder(Brand.controlBorder) }
            .accessibilityHidden(true)
    }
}

/// Switches the open card on the Save and View Pass tabs.
struct CardPicker: View {
    @ObservedObject var model: AppModel

    var body: some View {
        Picker("Card", selection: Binding(get: { model.card.id }, set: { model.open($0) })) {
            ForEach(model.cards) { card in
                Text(name(card)).tag(card.id)
            }
            if !model.cards.contains(where: { $0.id == model.card.id }) {
                Text("New card").tag(model.card.id)
            }
        }
        .pickerStyle(.menu)
    }

    /// Two cards from one organisation share a title, so add the ID.
    private func name(_ card: StudentCard) -> String {
        let twins = model.cards.filter { $0.title == card.title }.count
        return twins > 1 && !card.userID.isEmpty ? "\(card.title), \(card.userID)" : card.title
    }
}
