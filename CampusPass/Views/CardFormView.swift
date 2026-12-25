import SwiftUI
import PhotosUI

/// Card details sections, rendered inside the app shell's form.
/// System rows and insets; the theme pills are the one brand-content island.
struct CardFormView: View {
    @ObservedObject var model: AppModel
    @State private var photoItem: PhotosPickerItem?
    @State private var cardItem: PhotosPickerItem?
    /// The side of the card a photo is being picked for.
    @State private var pickingSide: CardSide?
    @State private var showsPicker = false

    var body: some View {
        Group {
            Section {
                if model.cards.count > 1 {
                    CardPicker(model: model)
                }
                LabeledField("Card name (optional)", text: $model.card.nickname, example: "Library")
            } footer: {
                Note("A name for your list of cards. It isn't on the pass.")
            }

            Section {
                HStack(spacing: Floor.itemGap) {
                    ForEach(CardSide.allCases, content: cardPhotoSlot)
                }
                .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
                // On this row, not on the group, which would present it once per section.
                .photosPicker(isPresented: $showsPicker, selection: $cardItem, matching: .images)
                .onChange(of: cardItem) {
                    guard let side = pickingSide else { return }
                    load($cardItem) { data, id in crop(data, side, of: id, isCut: false) }
                }
                if model.card.cardFrontPhoto != nil {
                    Toggle("Use the photos as the pass", isOn: $model.card.wearsPhoto)
                        .frame(minHeight: Floor.hitRegion)
                }
            } header: {
                SectionTitle("Card photos")
            } footer: {
                Note("The front and back of your card become the pass. The photos stay on this iPhone and out of its backups, so take them again if you change phones.")
            }

            Section {
                LabeledField("Full name", text: $model.card.fullName, example: "Tariro Moyo")
                LabeledField("Campus or organisation", text: $model.card.schoolName, example: "Springfield University")
                LabeledField("ID number", text: $model.card.userID, example: "88123456")
                LabeledField("Valid through", text: $model.card.validThrough, example: "05/2027")
                avatarRow
            } header: {
                SectionTitle("Card details")
            }

            Section {
                LabeledField("Prepaid balance (optional)", text: $model.card.prepaidBalance, example: "USD 20")
            } footer: {
                Note("If your card also holds money, type its balance to show it on the pass. You keep it up to date: Nyuchi Pass is offline and never changes it.")
            }

            Section {
                LabeledField("Barcode contents", text: $model.card.barcodeMessage, axis: .vertical)
                    .font(.body.monospaced())
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .lineLimit(1...3)
                Picker("Barcode type", selection: $model.card.barcodeKind) {
                    ForEach(BarcodeKind.allCases) { kind in
                        Text(kind.displayName).tag(kind)
                    }
                }
                .pickerStyle(.menu)
                .frame(minHeight: Floor.hitRegion)
                Button {
                    model.activeSheet = .scanner(newCard: false)
                } label: {
                    Label("Scan this card's barcode", mzizi: .scan)
                }
            } header: {
                SectionTitle("Barcode")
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
                SectionTitle("Pass theme")
            } footer: {
                if model.card.hasPhotoFace {
                    Note("The theme colours the space around your photos.")
                }
            }

            Section {
                if !model.card.nfcUID.isEmpty {
                    Label("Chip ID \(model.card.nfcUID)\(model.card.nfcTech.isEmpty ? "" : " · \(model.card.nfcTech)")",
                          mzizi: .smartphone)
                        .foregroundStyle(Brand.neutralText)
                }
                Button {
                    model.activeSheet = .nfc(newCard: false)
                } label: {
                    Label("Read this card's chip", mzizi: .smartphone)
                }
            } header: {
                SectionTitle("Chip")
            }

            if model.cards.contains(where: { $0.id == model.card.id }) {
                Section {
                    Button(role: .destructive) {
                        model.cardToRemove = model.card
                    } label: {
                        Label("Remove this card", mzizi: .trash)
                            .foregroundStyle(Brand.errorText)
                    }
                }
            }
        }
        .onChange(of: photoItem) {
            load($photoItem) { data, id in model.update(id) { $0.photoData = data } }
        }
    }

    /// Loads a picked photo for the card that was open when it was picked,
    /// even if the holder opens another card while it loads. The picker is
    /// cleared, so the same photo can be picked again for the next card.
    private func load(_ item: Binding<PhotosPickerItem?>, then use: @escaping (Data, String) -> Void) {
        guard let picked = item.wrappedValue else { return }
        item.wrappedValue = nil
        let id = model.card.id
        Task { @MainActor in
            guard let data = try? await picked.loadTransferable(type: Data.self) else { return }
            use(data, id)
        }
    }

    private func crop(_ data: Data, _ side: CardSide, of id: String, isCut: Bool) {
        guard let image = UIImage(data: data) else { return }
        model.activeSheet = .crop(CardPhoto.upright(image), side, cardID: id, isCut: isCut)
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
                        .font(.mzStrong)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .padding(MziziSpacing.xs)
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
                    .font(selected ? .mzStrong : .mzLabel)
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

    /// One side of the card: its photo, or the place for one. Tapping it
    /// offers the camera, the photo library and, once there is a photo,
    /// straightening it again or removing it.
    private func cardPhotoSlot(_ side: CardSide) -> some View {
        let photo = model.card[keyPath: side.photo]
        return Menu {
            Button(photo == nil ? "Take a photo" : "Take it again") { model.activeSheet = .photograph(side) }
            Button("Choose a photo") {
                pickingSide = side
                showsPicker = true
            }
            if let photo {
                Button("Adjust the edges") { crop(photo, side, of: model.card.id, isCut: true) }
                Button("Remove photo", role: .destructive) { model.card.setPhoto(nil, side) }
            }
        } label: {
            VStack(spacing: Floor.gap) {
                // The fixed shape holds the row still; the photo fits inside.
                Rectangle()
                    .fill(Brand.quietFill)
                    .aspectRatio(CardPhoto.cardShape, contentMode: .fit)
                    .overlay {
                        if let image = photo.flatMap(UIImage.init(data:)) {
                            Image(uiImage: image).resizable().scaledToFit()
                        } else {
                            IconView(.camera).foregroundStyle(Brand.neutralText)
                        }
                    }
                    .clipShape(CardEdge())
                    .overlay {
                        CardEdge().stroke(Brand.controlBorder, style: StrokeStyle(lineWidth: 1, dash: photo == nil ? [5] : []))
                    }
                Text(photo == nil ? (side == .front ? "Add the front" : "Add the back") : side.title)
                    .font(.mzLabel)
                    .foregroundStyle(Brand.neutralText)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(photo == nil ? "Add a photo of the \(side.rawValue)" : "Photo of the \(side.rawValue), change or remove")
    }
}
