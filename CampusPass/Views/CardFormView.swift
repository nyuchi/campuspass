import SwiftUI
import PhotosUI

struct CardFormView: View {
    @ObservedObject var model: AppModel
    @State private var photoItem: PhotosPickerItem?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            field("Full name", text: $model.card.fullName, prompt: "Bryan Fawcett")
            field("School", text: $model.card.schoolName, prompt: "Springfield University")
            field("Student ID number", text: $model.card.studentID, prompt: "88123456")
            field("Valid through", text: $model.card.validThrough, prompt: "05/2027")

            VStack(alignment: .leading, spacing: 6) {
                Text("Barcode")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Brand.neutralText)
                TextField("Barcode contents (fill this by scanning)", text: $model.card.barcodeMessage, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.body.monospaced())
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .padding(14)
                    .frame(minHeight: 46, alignment: .topLeading)
                    .background(Brand.field)
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Brand.hairline))
                    .lineLimit(1...2)
                Picker("Barcode type", selection: $model.card.barcodeKind) {
                    ForEach(BarcodeKind.allCases) { kind in
                        Text(kind.displayName).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Pass theme")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Brand.neutralText)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                          spacing: 10) {
                    ForEach(PassTheme.allCases) { theme in
                        themePill(theme)
                    }
                }
                Text(model.card.theme.tagline)
                    .font(.caption2)
                    .foregroundStyle(Brand.neutralText)
            }

            HStack(spacing: 12) {
                if let data = model.card.photoData, let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 44, height: 44)
                        .clipShape(Circle())
                } else {
                    Circle()
                        .fill(Brand.container)
                        .frame(width: 44, height: 44)
                        .overlay(Text(model.card.initials.isEmpty ? "ID" : model.card.initials)
                            .font(.headline)
                            .foregroundStyle(Brand.onContainer))
                }
                // Hoisted: the PhotosPicker label closure is Sendable, so it
                // can't read MainActor state directly.
                let hasPhoto = model.card.photoData != nil
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Text(hasPhoto ? "Change photo" : "Add photo (optional)")
                        .font(.subheadline.weight(.medium))
                }
                .tint(Brand.accentText)
                if model.card.photoData != nil {
                    Button("Remove", role: .destructive) {
                        model.card.photoData = nil
                    }
                    .font(.subheadline)
                }
                Spacer()
            }

            if !model.card.nfcUID.isEmpty {
                Label("Chip ID \(model.card.nfcUID)\(model.card.nfcTech.isEmpty ? "" : " · \(model.card.nfcTech)")",
                      systemImage: "wave.3.right")
                    .font(.footnote)
                    .foregroundStyle(Brand.neutralText)
            }
        }
        .padding(16)
        .background(Brand.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Brand.hairline))
        .onChange(of: photoItem) { _, newItem in
            guard let newItem else { return }
            Task { @MainActor in
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    model.card.photoData = data
                }
            }
        }
    }

    /// Theme pills — the whole button carries the theme: deep heritage fill,
    /// bright accent dot, white label, filling its grid cell. White on these
    /// deep fills is ≥7:1 by symmetry (each is a text role that passes 7:1 on
    /// white).
    private func themePill(_ theme: PassTheme) -> some View {
        let selected = model.card.theme == theme
        return Button {
            model.card.themeID = theme.rawValue
        } label: {
            HStack(spacing: 8) {
                Circle()
                    .fill(theme.accent2)
                    .frame(width: 12, height: 12)
                Text(theme.displayName)
                    .font(.footnote.weight(selected ? .bold : .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, 12)
            .padding(.vertical, 13)
            .background(Color(hex: theme.textHex))
            .clipShape(Capsule())
            .overlay(
                Capsule().strokeBorder(selected ? theme.accent2 : .black.opacity(0.12),
                                       lineWidth: selected ? 2.5 : 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(theme.displayName) theme\(selected ? ", selected" : "")")
    }

    private func field(_ label: String, text: Binding<String>, prompt: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Brand.neutralText)
            TextField(prompt, text: text)
                .textFieldStyle(.plain)
                .padding(14)
                .frame(minHeight: 48, alignment: .leading)
                .background(Brand.field)
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Brand.hairline))
        }
    }
}

/// The app's single section heading — always leading-aligned with room to
/// breathe (Mzizi spacing floor: never cramped, never centred).
struct SectionHeader: View {
    let title: String
    let icon: String

    var body: some View {
        Label(title, systemImage: icon)
            .font(.headline)
            .foregroundStyle(Brand.accentText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, 6)
    }
}
