import SwiftUI
import PhotosUI

struct CardFormView: View {
    @ObservedObject var model: AppModel
    @State private var photoItem: PhotosPickerItem?
    @State private var frontItem: PhotosPickerItem?
    @State private var backItem: PhotosPickerItem?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            field("Full name", text: $model.card.fullName, prompt: "Bryan Fawcett")
            field("School", text: $model.card.schoolName, prompt: "Springfield University")
            field("Student ID number", text: $model.card.studentID, prompt: "88123456")
            field("Valid through", text: $model.card.validThrough, prompt: "05/2027")
            field("Prepaid balance", text: $model.card.prepaidBalance, prompt: "USD 42.50 (if your card is also prepaid)")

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

            cardPhotosSection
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
        .onChange(of: frontItem) { _, newItem in
            guard let newItem else { return }
            Task { @MainActor in
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let small = PassImages.downscaled(data, maxDimension: 1600) {
                    model.card.cardFrontPhoto = small
                }
            }
        }
        .onChange(of: backItem) { _, newItem in
            guard let newItem else { return }
            Task { @MainActor in
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let small = PassImages.downscaled(data, maxDimension: 1600) {
                    model.card.cardBackPhoto = small
                }
            }
        }
    }

    /// Photos of the physical card — the front becomes the image strip on
    /// the Wallet pass, the back is embedded in the signed pass file.
    private var cardPhotosSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Card photos")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Brand.neutralText)
            HStack(spacing: 10) {
                cardPhotoSlot(label: "Front", data: model.card.cardFrontPhoto, item: $frontItem) {
                    model.card.cardFrontPhoto = nil
                }
                cardPhotoSlot(label: "Back", data: model.card.cardBackPhoto, item: $backItem) {
                    model.card.cardBackPhoto = nil
                }
            }
            Text("The front photo is shown on the face of the Wallet pass; both photos are embedded in the signed pass file.")
                .font(.caption2)
                .foregroundStyle(Brand.neutralText)
        }
    }

    private func cardPhotoSlot(label: String, data: Data?, item: Binding<PhotosPickerItem?>, onRemove: @escaping () -> Void) -> some View {
        VStack(spacing: 6) {
            PhotosPicker(selection: item, matching: .images) {
                ZStack(alignment: .bottomTrailing) {
                    if let data, let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 96)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Brand.hairline))
                    } else {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Brand.field)
                            .frame(height: 96)
                            .overlay(
                                VStack(spacing: 4) {
                                    Image(systemName: "creditcard")
                                        .font(.title3)
                                    Text("Add \(label.lowercased())")
                                        .font(.caption2)
                                }
                                .foregroundStyle(Brand.neutralText)
                            )
                            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Brand.hairline, style: StrokeStyle(lineWidth: 1, dash: [5])))
                    }
                    if data != nil {
                        Button(role: .destructive, action: onRemove) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title3)
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(.white, .black.opacity(0.65))
                        }
                        .offset(x: 6, y: 6)
                    }
                }
            }
            .buttonStyle(.plain)
            Text(label)
                .font(.caption2.weight(.medium))
                .foregroundStyle(Brand.neutralText)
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
