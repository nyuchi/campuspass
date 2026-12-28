import SwiftUI

/// The heading over a section. The system's grey is too faint on Mzizi's
/// page colour, so this uses the text role.
struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.mzHeading)
            .foregroundStyle(Brand.neutralText)
            .textCase(nil)
    }
}

/// Supporting text under a section: 15 points on 1.5 lines, scaling from
/// there. System footers are 13, under the 14-point minimum.
struct Note: View {
    let text: String
    /// What takes Noto's own line height (1.362) up to 1.5.
    @ScaledMetric(relativeTo: .subheadline) private var leading: CGFloat = 2.1
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.mzNote)
            .lineSpacing(leading)
            .foregroundStyle(Brand.neutralText)
    }
}

/// A text field under its label, which stays when the field is filled. The
/// example inside an empty field is never the only thing that names it.
struct LabeledField: View {
    let label: String
    @Binding var text: String
    var example: String?
    var axis = Axis.horizontal

    init(_ label: String, text: Binding<String>, example: String? = nil, axis: Axis = .horizontal) {
        self.label = label
        _text = text
        self.example = example
        self.axis = axis
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Floor.gap) {
            Text(label)
                .font(.mzLabel)
                .foregroundStyle(Brand.neutralText)
                .accessibilityHidden(true)
            TextField(label, text: $text,
                      prompt: Text(example.map { "For example \($0)" } ?? "").foregroundStyle(Brand.hint),
                      axis: axis)
                .foregroundStyle(Brand.ink)
                .accessibilityLabel(label)
        }
        .frame(minHeight: Floor.hitRegion)
    }
}
