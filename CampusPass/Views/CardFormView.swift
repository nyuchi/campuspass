import SwiftUI
import PhotosUI

/// Card Details sections, rendered inside the app shell's form.
/// System rows and insets; the theme pills are the one brand-content island.
struct CardFormView: View {
    @ObservedObject var model: AppModel
    @State private var photoItem: PhotosPickerItem?
    @State private var frontItem: PhotosPickerItem?
    @State private var backItem: PhotosPickerItem?

    var body: some View {
        Group {
            Section("Card details") {
                TextField("Full name", text: $model.card.fullName, prompt: Text("Bryan Fawcett"))
                TextField("School", text: $model.card.schoolName, prompt: Text("Springfield University"))
                TextField("Student ID number", text: $model.card.studentID, prompt: Text("88123456"))
                TextField("Valid through", text: $model.card.validThrough, prompt: Text("05/2027"))
                avatarRow
            }

            if !model.card.prepaidBalance.isEmpty {
                Section {
                    HStack {
                        Label("Prepaid balance", systemImage: "banknote")
                        Spacer()
                        Text(model.card.prepaidBalance)
                            .font(.body.weight(.semibold).monospacedDigit())
                            .foregroundStyle(Brand.accentText)
                    }
                } footer: {
                    Text("Read-only — this is the balance on your card records. CampusPass is offline and never guesses or edits it.")
                }
            }

            Section {
                TextField("Barcode contents", text: $model.card.barcodeMessage, axis: .vertical)
                    .font(.body.monospaced())
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .lineLimit(1...3)
                Picker("Barcode type", selection: $model.card.barcodeKind) {
                    ForEach(BarcodeKind.allCases) { kind in
                        Text(kind.shortName).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Barcode")
            } footer: {
                Text("Fill this by scanning the card, or type the printed code.")
            }

            Section {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                          spacing: 10) {
                    ForEach(PassTheme.allCases) { theme in
                        themePill(theme)
                    }
                }
                .padding(.vertical, 6)
                Text(model.card.theme.tagline)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Pass theme")
            }

            Section {
                HStack(spacing: 12) {
                    cardPhotoSlot(label: "Front", data: model.card.cardFrontPhoto, item: $frontItem) {
                        model.card.cardFrontPhoto = nil
                    }
                    cardPhotoSlot(label: "Back", data: model.card.cardBackPhoto, item: $backItem) {
                        model.card.cardBackPhoto = nil
                    }
                }
                .padding(.vertical, 4)
                .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
            } header: {
                Text("Card photos")
            } footer: {
                Text("The front photo is shown on the face of the Wallet pass; both photos are embedded in the signed pass file.")
            }

            if !model.card.nfcUID.isEmpty {
                Section {
                    Label("Chip ID \(model.card.nfcUID)\(model.card.nfcTech.isEmpty ? "" : " · \(model.card.nfcTech)")",
                          systemImage: "wave.3.right")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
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

    /// Optional ID photo for the pass thumbnail.
    private var avatarRow: some View {
        HStack(spacing: 14) {
            if let data = model.card.photoData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 40, height: 40)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(Brand.container)
                    .frame(width: 40, height: 40)
                    .overlay(Text(model.card.initials.isEmpty ? "ID" : model.card.initials)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Brand.onContainer))
            }
            let hasPhoto = model.card.photoData != nil
            PhotosPicker(selection: $photoItem, matching: .images) {
                Text(hasPhoto ? "Change photo" : "Add photo (optional)")
                    .font(.subheadline)
            }
            if model.card.photoData != nil {
                Button("Remove", role: .destructive) {
                    model.card.photoData = nil
                }
                .font(.subheadline)
            }
            Spacer()
        }
    }

    /// Theme pills — the whole button carries the theme: deep heritage fill,
    /// bright accent dot, white label, filling its grid cell. White on these
    /// deep fills is ≥7:1 by symmetry.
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
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, 12)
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

    /// A card-photo pick/replace slot with a remove control. The image lives
    /// in a fixed-size clipped container — scaledToFill alone overflows its
    /// frame and inflates the surrounding row.
    private func cardPhotoSlot(label: String, data: Data?, item: Binding<PhotosPickerItem?>, onRemove: @escaping () -> Void) -> some View {
        PhotosPicker(selection: item, matching: .images) {
            VStack(spacing: 8) {
                ZStack(alignment: .bottomTrailing) {
                    ZStack {
                        if let data, let image = UIImage(data: data) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                        } else {
                            Rectangle()
                                .fill(.quaternary.opacity(0.5))
                                .overlay(
                                    VStack(spacing: 6) {
                                        Image(systemName: "creditcard")
                                            .font(.title3)
                                        Text("Add \(label.lowercased())")
                                            .font(.caption2)
                                    }
                                    .foregroundStyle(.secondary)
                                )
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 100)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(.quaternary, style: StrokeStyle(lineWidth: 1, dash: data == nil ? [5] : [])))

                    if data != nil {
                        Button(role: .destructive, action: onRemove) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title3)
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(.white, .black.opacity(0.65))
                                .padding(6)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .offset(x: 6, y: 6)
                    }
                }
                Text(label)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.plain)
    }
}

extension BarcodeKind {
    /// Compact segmented-control label.
    var shortName: String {
        switch self {
        case .qr: return "QR"
        case .pdf417: return "PDF417"
        case .code128: return "Code 128"
        case .aztec: return "Aztec"
        }
    }
}
