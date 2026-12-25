import SwiftUI
import PassKit

struct ContentView: View {
    @StateObject private var model: AppModel
    @State private var zoomPhoto: ZoomPhoto?
    @State private var asksAboutPhoto = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var typeSize

    @MainActor
    init(model: AppModel? = nil) {
        _model = StateObject(wrappedValue: model ?? AppModel())
    }

    struct ZoomPhoto: Identifiable {
        let id = UUID()
        let data: Data
    }

    var body: some View {
        TabView(selection: $model.selectedTab) {
            AppShell(title: "Cards") {
                cardsSections
            }
            .tabItem { tabLabel("Cards", .creditCard) }
            .tag(0)

            AppShell(title: "Card details") {
                CardFormView(model: model)
            }
            .tabItem { tabLabel("Save", .save) }
            .tag(1)

            AppShell(title: "Wallet pass", openSetup: { model.activeSheet = .settings }) {
                passSections
            }
            .tabItem { tabLabel("View pass", .wallet) }
            .tag(2)
        }
        .tint(Brand.accentText)
        .sheet(item: $model.activeSheet) { sheet in
            sheetView(sheet)
                .font(.mzBody)
                .tint(Brand.accentText)
        }
        .fullScreenCover(item: $zoomPhoto) { photo in
            ZoomablePhoto(data: photo.data)
        }
        .alert("Can't add to Wallet",
               isPresented: Binding(get: { model.errorMessage != nil },
                                    set: { if !$0 { model.errorMessage = nil } })) {
            Button("Signing & setup") { model.activeSheet = .settings }
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
        .alert("Remove this card?",
               isPresented: Binding(get: { model.cardToRemove != nil },
                                    set: { if !$0 { model.cardToRemove = nil } }),
               presenting: model.cardToRemove) { card in
            Button("Remove", role: .destructive) { model.remove(card.id) }
            Button("Cancel", role: .cancel) {}
        } message: { card in
            Text("\(card.title) and its photos are deleted from this iPhone. If you added its pass to Apple Wallet, the pass stays there until you remove it in Wallet.")
        }
        .alert("Put the photo in Wallet?", isPresented: $asksAboutPhoto) {
            Button("Add with photo") { model.addToWallet(withPhoto: true) }
            Button("Add with theme only") { model.addToWallet() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Wallet can sync your passes through iCloud, so a photo in Wallet may leave this iPhone. In Nyuchi Pass, your photos stay here either way.")
        }
        .onAppear(perform: handleDemoLaunchArguments)
    }

    /// Tab bars draw an image at its own size, so this skips `IconView`.
    private func tabLabel(_ title: String, _ icon: MziziIcon) -> some View {
        Label { Text(title) } icon: { icon.image }
    }

    /// One enum-driven sheet for everything.
    @ViewBuilder
    private func sheetView(_ sheet: ActiveSheet) -> some View {
        switch sheet {
        case .scanner(let newCard):
            ScannerScreen(model: model, newCard: newCard)
        case .nfc(let newCard):
            NFCScreen(model: model, newCard: newCard)
        case .photograph(let side):
            PhotographScreen(model: model, side: side)
        case .crop(let image, let side, let cardID, let isCut):
            CropScreen(image: image, side: side, isCut: isCut) { model.setPhoto($0, side, of: cardID) }
        case .settings:
            SettingsView(certs: model.certs)
        case .addPass:
            addPassSheet
        case .share(let url):
            ActivityView(url: url)
        }
    }

    private func handleDemoLaunchArguments() {
        let args = CommandLine.arguments
        if args.contains("-openSettings") { model.activeSheet = .settings }
        if args.contains("-openScanner") { model.activeSheet = .scanner(newCard: true) }
        if args.contains("-openNFC") { model.activeSheet = .nfc(newCard: true) }
        if let i = args.firstIndex(of: "-openTab"), i + 1 < args.count {
            switch args[i + 1] {
            case "save": model.selectedTab = 1
            case "pass": model.selectedTab = 2
            default: model.selectedTab = 0
            }
        }
        #if DEBUG
        // Test scaffolding: verify the real signing flow in the Simulator.
        // -importP12 [password] imports the .p12 pushed into Documents via
        // `simctl push`; -openAddPass signs + opens the Wallet preview.
        if let i = args.firstIndex(of: "-importP12") {
            let password = i + 1 < args.count && !args[i + 1].hasPrefix("-") ? args[i + 1] : ""
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            if let p12 = try? FileManager.default.contentsOfDirectory(
                at: docs, includingPropertiesForKeys: nil)
                .first(where: { $0.pathExtension == "p12" }),
               let data = try? Data(contentsOf: p12) {
                model.certs.importPKCS12(data: data, password: password)
                model.statusMessage = model.certs.isReady
                    ? "Signing identity imported (test hook)."
                    : "Import failed (test hook)."
            }
        }
        if args.contains("-openAddPass") {
            model.addToWallet()
        }
        #endif
    }

    // MARK: Cards tab

    private var cardsSections: some View {
        Group {
            Section {
                // Same row pattern as the actions below: mark in the icon
                // column, title and subtitle on the same leading axis.
                HStack(spacing: Floor.inset) {
                    if let mark = NyuchiLogo.markImage(forDarkSurface: colorScheme == .dark) {
                        Image(uiImage: mark)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 28, height: 28)
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Nyuchi Pass")
                            .font(.mzTitle)
                            .foregroundStyle(Brand.ink)
                        Text("by Nyuchi")
                            .font(.mzNote)
                            .foregroundStyle(Brand.neutralText)
                    }
                    Spacer()
                }
                .frame(minHeight: Floor.hitRegion)
                .listRowBackground(Color.clear)
            }

            if !model.cards.isEmpty {
                Section {
                    ForEach(model.cards) { card in
                        CardRow(card: card) {
                            model.open(card.id)
                            model.selectedTab = card.hasPass ? 2 : 1
                        }
                        .swipeActions {
                            Button("Remove") { model.cardToRemove = card }
                                .tint(Brand.removeBackground)
                        }
                    }
                } header: {
                    SectionTitle("Your cards")
                }
            }

            Section {
                ActionRow(title: "Photograph your card",
                          subtitle: "Take the front, then the back, and save",
                          icon: .camera) {
                    model.activeSheet = .photograph(nil)
                }
                ActionRow(title: "Scan barcode",
                          subtitle: "Point the camera at the printed barcode",
                          icon: .scan) {
                    model.activeSheet = .scanner(newCard: true)
                }
                ActionRow(title: "Tap NFC chip",
                          subtitle: "Read the card's chip type and ID",
                          icon: .smartphone) {
                    model.activeSheet = .nfc(newCard: true)
                }
                ActionRow(title: "Enter details manually",
                          subtitle: "Type the card fields yourself",
                          icon: .edit) {
                    model.startCard()
                    model.selectedTab = 1
                }
                ActionRow(title: "Load sample card",
                          subtitle: "See a finished pass as a card of its own",
                          icon: .sparkles) {
                    model.openSample()
                    model.selectedTab = 2
                }
            } header: {
                SectionTitle(model.cards.isEmpty ? "Add your card" : "Add another card")
            } footer: {
                Note("Turn each campus, office, building or club card into its own Apple Wallet pass. Its photos can be the front and back of the pass, or you can choose a theme.")
            }

            if let status = model.statusMessage {
                Section {
                } footer: {
                    Note(status)
                }
            }

            Section {
            } footer: {
                Note("Works anywhere a person or scanner reads your card's printed barcode or checks your ID by eye: front desks, dining, libraries, gyms, events. No app can copy a contactless door tap into Wallet. Only whoever issued your card can do that, through Apple's official program. This pass carries your barcode and your ID.")
            }

            Section {
            } footer: {
                Note("Private by design. Everything stays on this iPhone: no servers, no accounts, no network requests.")
            }
        }
    }

    // MARK: View pass tab

    private var passSections: some View {
        Group {
            if model.cards.count > 1 {
                Section { CardPicker(model: model) }
            }

            if model.card.hasPass {
                Section {
                    // One row, set in from its ends: a form rounds a section's
                    // corners more than a card's, and would cut into these.
                    VStack(spacing: MziziRoles.spacingContainerGap) {
                        if model.card.hasPhotoFace {
                            CardFaceView(card: model.card) { zoomPhoto = ZoomPhoto(data: $0) }
                        } else {
                            PassPreviewView(card: model.card, theme: model.card.theme)
                        }
                        if model.card.isComplete {
                            passActions
                        } else {
                            Button("Add the missing details") { model.selectedTab = 1 }
                                .buttonStyle(PillButtonStyle())
                        }
                    }
                    .padding(.vertical, Floor.inset)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                } footer: {
                    if !model.card.isComplete {
                        Note("Apple Wallet needs the name, organisation, ID number and barcode as text too.")
                    } else if model.card.hasPhotoFace {
                        Note("In Apple Wallet, the front photo shows on iOS 27 and later, with the barcode under it. Older versions show your theme with a small picture. The back stays in this app, because the back of a Wallet pass holds only text. A shared pass file leaves both photos out.")
                    } else if model.certs.isReady {
                        Note("Changed a detail? Add the pass again, and Wallet updates this card's pass only.")
                    } else {
                        Note("This build has no Nyuchi certificate. Add your own Pass Type ID certificate once to make passes.")
                    }
                }

                if !model.card.hasPhotoFace { cardPhotosSection }

                if !model.card.prepaidBalance.isEmpty {
                    Section {
                        Label("Prepaid balance: \(model.card.prepaidBalance)", mzizi: .banknote)
                            .foregroundStyle(Brand.ink)
                    }
                }
            } else {
                Section {
                    Label("Fill in the name, organisation, ID number and barcode to unlock the Wallet pass.",
                          mzizi: .clipboard)
                        .foregroundStyle(Brand.ink)
                } footer: {
                    Note("Switch to the Save tab to enter your card.")
                }
            }
        }
    }

    /// Two equal squares side by side; stacked at accessibility text sizes.
    private var passActions: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Floor.controlGap))
            : AnyLayout(HStackLayout(spacing: Floor.controlGap))
        return layout {
            if model.certs.isReady {
                ActionTile(title: "Add to Apple Wallet", icon: .wallet, prominent: true) {
                    if model.card.hasPhotoFace { asksAboutPhoto = true } else { model.addToWallet() }
                }
            } else {
                ActionTile(title: "Set up signing", icon: .key, prominent: true) {
                    model.activeSheet = .settings
                }
            }
            ActionTile(title: "Save or share pass", icon: .shareUp) {
                model.exportPkpass()
            }
        }
    }

    /// Front/back photos of the physical card, tappable to zoom.
    @ViewBuilder
    private var cardPhotosSection: some View {
        if model.card.cardFrontPhoto != nil || model.card.cardBackPhoto != nil {
            Section {
                HStack(spacing: Floor.itemGap) {
                    if let front = model.card.cardFrontPhoto {
                        photoThumb("Front", front)
                    }
                    if let back = model.card.cardBackPhoto {
                        photoThumb("Back", back)
                    }
                }
            } header: {
                SectionTitle("Physical card")
            }
        }
    }

    private func photoThumb(_ label: String, _ data: Data) -> some View {
        Button {
            zoomPhoto = ZoomPhoto(data: data)
        } label: {
            VStack(spacing: Floor.gap) {
                // Fixed-size clipped container: scaledToFill alone overflows
                // and inflates the row.
                ZStack {
                    if let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 96)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: Floor.cardRadius))
                .overlay(RoundedRectangle(cornerRadius: Floor.cardRadius).strokeBorder(Brand.hairline))
                Text(label)
                    .font(.mzLabel)
                    .foregroundStyle(Brand.neutralText)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(label) of the physical card, tap to zoom")
    }

    @ViewBuilder
    private var addPassSheet: some View {
        if let data = model.walletPassData, let pass = try? PKPass(data: data) {
            AddPassSheet(pass: pass)
        } else {
            VStack(spacing: Floor.inset) {
                IconView(.shield, size: 42)
                    .foregroundStyle(Brand.errorText)
                Note("Apple Wallet rejected this pass. Passes must be signed with a Pass Type ID certificate issued by Apple; a test certificate isn't accepted.")
                    .multilineTextAlignment(.center)
            }
            .padding(Floor.inset)
        }
    }
}

/// Fullscreen, pinch-to-zoom card photo with a tap-to-dismiss background.
struct ZoomablePhoto: View {
    let data: Data
    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea().onTapGesture { dismiss() }
            if let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(scale)
                    .gesture(
                        MagnificationGesture()
                            .onChanged { scale = max(1, min($0, 5)) }
                            .onEnded { _ in withAnimation { scale = max(1, min(scale, 5)) } }
                    )
                    .onTapGesture { if scale == 1 { dismiss() } }
            }
            VStack {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        IconView(.closeCircle, size: 28)
                            .foregroundStyle(.white)
                            .frame(width: Floor.hitRegion, height: Floor.hitRegion)
                            .contentShape(Circle())
                    }
                    .accessibilityLabel("Close photo")
                    .padding(Floor.page)
                }
                Spacer()
            }
        }
    }
}
