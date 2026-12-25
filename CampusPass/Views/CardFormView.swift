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
                TextField("Full name", text: $model.card.fullName, prompt: Text("Tariro Moyo"))
                TextField("Campus or organisation", text: $model.card.schoolName, prompt: Text("Springfield University"))
                TextField("ID number", text: $model.card.userID, prompt: Text("88123456"))
                TextField("Valid through", text: $model.card.validThrough, prompt: Text("05/2027"))
                avatarRow
            }

            if !model.card.prepaidBalance.isEmpty {
                Section {
                    HStack {
                        Label("Prepaid balance", mzizi: .banknote)
                        Spacer()
                        Text(model.card.prepaidBalance)
                            .font(.body.weight(.semibold).monospacedDigit())
                            .foregroundStyle(Brand.accentText)
                    }
                } footer: {
                    Note("Read only. This is the balance saved with your card; Nyuchi Pass is offline and never guesses or edits it.")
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
                Note("Fill this by scanning the card, or type the printed code.")
            }

            Section {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: Floor.controlGap), GridItem(.flexible(), spacing: Floor.controlGap)],
                          spacing: Floor.controlGap) {
                    ForEach(PassTheme.allCases) { theme in
                        themePill(theme)
                    }
                }
                .padding(.vertical, Floor.gap)
                Note(model.card.theme.tagline)
            } header: {
                Text("Pass theme")
            }

            Section {
                HStack(spacing: Floor.itemGap) {
                    cardPhotoSlot(label: "Front", data: model.card.cardFrontPhoto, item: $frontItem) {
                        model.card.cardFrontPhoto = nil
                    }
                    cardPhotoSlot(label: "Back", data: model.card.cardBackPhoto, item: $backItem) {
                        model.card.cardBackPhoto = nil
                    }
                }
            } header: {
                Text("Card photos")
            } footer: {
                Note("Both photos are saved inside the signed pass file and shown in this app. They don't appear on the face of the Wallet pass.")
            }

            if !model.card.nfcUID.isEmpty {
                Section {
                    Label("Chip ID \(model.card.nfcUID)\(model.card.nfcTech.isEmpty ? "" : " · \(model.card.nfcTech)")",
                          mzizi: .smartphone)
                        .foregroundStyle(Brand.neutralText)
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
        HStack(spacing: Floor.inset) {
            if let data = model.card.photoData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: Floor.hitRegion, height: Floor.hitRegion)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(Brand.container)
                    .frame(width: Floor.hitRegion, height: Floor.hitRegion)
                    .overlay(Text(model.card.initials.isEmpty ? "ID" : model.card.initials)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Brand.onContainer))
            }
            let hasPhoto = model.card.photoData != nil
            PhotosPicker(selection: $photoItem, matching: .images) {
                Text(hasPhoto ? "Change photo" : "Add photo (optional)")
                    .frame(minHeight: Floor.hitRegion)
            }
            if model.card.photoData != nil {
                Button("Remove", role: .destructive) {
                    model.card.photoData = nil
                }
                .frame(minHeight: Floor.hitRegion)
            }
            Spacer(minLength: 0)
        }
        // Two controls in one row: without this a tap fires both.
        .buttonStyle(.borderless)
    }

    /// Theme pills — the whole button carries the theme: deep heritage fill,
    /// bright accent dot, white label, filling its grid cell. White on these
    /// deep fills is ≥7:1 by symmetry.
    private func themePill(_ theme: PassTheme) -> some View {
        let selected = model.card.theme == theme
        return Button {
            model.card.themeID = theme.rawValue
        } label: {
            HStack(spacing: Floor.controlGap) {
                Circle()
                    .fill(theme.accent2)
                    .frame(width: 12, height: 12)
                Text(theme.displayName)
                    .font(.subheadline.weight(selected ? .bold : .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.95)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: Floor.hitRegion)
            .padding(.horizontal, Floor.inset)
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
            VStack(spacing: Floor.gap) {
                ZStack(alignment: .bottomTrailing) {
                    ZStack {
                        if let data, let image = UIImage(data: data) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                        } else {
                            Rectangle()
                                .fill(Brand.quietFill)
                                .overlay(
                                    VStack(spacing: Floor.gap) {
                                        IconView(.creditCard)
                                        Text("Add \(label.lowercased())")
                                            .font(.subheadline)
                                    }
                                    .foregroundStyle(Brand.neutralText)
                                )
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 100)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: Floor.cardRadius))
                    .overlay(RoundedRectangle(cornerRadius: Floor.cardRadius)
                        .strokeBorder(Brand.controlBorder, style: StrokeStyle(lineWidth: 1, dash: data == nil ? [5] : [])))

                    if data != nil {
                        Button(role: .destructive, action: onRemove) {
                            IconView(.closeCircle)
                                .foregroundStyle(Brand.ink)
                                .background(Brand.card, in: Circle())
                                .frame(width: Floor.hitRegion, height: Floor.hitRegion)
                                .contentShape(Circle())
                        }
                        .accessibilityLabel("Remove \(label.lowercased()) photo")
                    }
                }
                Text(label)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Brand.neutralText)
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
