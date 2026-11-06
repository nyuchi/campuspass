import SwiftUI
import PassKit

struct ContentView: View {
    @StateObject private var model = AppModel()
    @Environment(\.colorScheme) private var colorScheme
    @State private var zoomPhoto: ZoomPhoto?

    struct ZoomPhoto: Identifiable {
        let id = UUID()
        let data: Data
    }

    var body: some View {
        TabView(selection: $model.selectedTab) {
            NavigationStack {
                ScrollView {
                    VStack(spacing: 20) {
                        header
                        scanSection
                        if let status = model.statusMessage {
                            statusBanner(status, icon: "info.circle", color: Brand.infoText)
                        }
                        howFarThisGoes
                        privacyFooter
                    }
                    .padding(16)
                }
                .background(Color(UIColor.systemGroupedBackground))
                .navigationTitle("CampusPass")
            }
            .tabItem { Label("Scan", systemImage: "barcode.viewfinder") }
            .tag(0)

            NavigationStack {
                ScrollView {
                    VStack(spacing: 20) {
                        CardFormView(model: model)
                        if !model.card.isComplete {
                            completenessHint
                        }
                    }
                    .padding(16)
                }
                .background(Color(UIColor.systemGroupedBackground))
                .navigationTitle("Card Details")
            }
            .tabItem { Label("Save", systemImage: "square.and.arrow.down") }
            .tag(1)

            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        SectionHeader(title: "Wallet Pass", icon: "wallet.pass")
                            .padding(.top, 4)
                            .padding(.bottom, 2)
                        if model.card.isComplete {
                            PassPreviewView(card: model.card, theme: model.card.theme)
                            cardPhotosRow
                            if !model.card.prepaidBalance.isEmpty {
                                Label("Prepaid balance: \(model.card.prepaidBalance) — also works as a prepaid card",
                                      systemImage: "banknote")
                                    .font(.footnote)
                                    .foregroundStyle(Brand.neutralText)
                                    .padding(14)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Brand.surface)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            if model.certs.isReady {
                                Button {
                                    model.addToWallet()
                                } label: {
                                    Label("Add to Apple Wallet", systemImage: "wallet.pass.fill")
                                        .font(.headline)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 15)
                                }
                                .buttonStyle(.plain)
                                .background(Color.black)
                                .foregroundStyle(.white)
                                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                            } else {
                                setupPrompt
                            }
                            Button {
                                model.exportPkpass()
                            } label: {
                                Label("Save / share .pkpass file", systemImage: "square.and.arrow.up")
                                    .font(.subheadline.weight(.medium))
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                        } else {
                            completenessHint
                        }
                    }
                    .padding(16)
                }
                .background(Color(UIColor.systemGroupedBackground))
                .navigationTitle("Wallet Pass")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            model.activeSheet = .settings
                        } label: {
                            Image(systemName: "key")
                        }
                        .accessibilityLabel("Signing and setup")
                    }
                }
            }
            .tabItem { Label("View Pass", systemImage: "wallet.pass") }
            .tag(2)
        }
        .sheet(item: $model.activeSheet) { sheet in
            sheetView(sheet)
        }
        .fullScreenCover(item: $zoomPhoto) { photo in
            ZoomablePhoto(data: photo.data)
        }
        .alert("Can't add to Wallet",
               isPresented: Binding(get: { model.errorMessage != nil },
                                    set: { if !$0 { model.errorMessage = nil } })) {
            Button("Signing & Setup", role: .cancel) { model.activeSheet = .settings }
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
        .onAppear(perform: handleDemoLaunchArguments)
    }

    /// One enum-driven sheet for everything — multiple .sheet modifiers on a
    /// single view conflict under Liquid Glass.
    @ViewBuilder
    private func sheetView(_ sheet: ActiveSheet) -> some View {
        switch sheet {
        case .scanner:
            ScannerScreen(model: model)
        case .nfc:
            NFCScreen(model: model)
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
        if args.contains("-openScanner") { model.activeSheet = .scanner }
        if args.contains("-openNFC") { model.activeSheet = .nfc }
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

    // MARK: Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 14) {
                if let mark = NyuchiLogo.markImage(forDarkSurface: colorScheme == .dark) {
                    Image(uiImage: mark)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 44, height: 44)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("CampusPass")
                        .font(.title.weight(.bold))
                        .foregroundStyle(Brand.onContainer)
                    Text("by Nyuchi Tools · Workspace Tools")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Brand.onContainer.opacity(0.8))
                }
                Spacer()
            }
            Text("Turn your physical student ID into an Apple Wallet pass. Scan the card's barcode, tap it with NFC, then add the signed pass to Wallet.")
                .font(.subheadline)
                .foregroundStyle(Brand.onContainer.opacity(0.9))
        }
        .padding(18)
        .background(Brand.container)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var scanSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Button {
                    model.activeSheet = .scanner
                } label: {
                    Label("Scan\nbarcode", systemImage: "barcode.viewfinder")
                        .labelStyle(.titleAndIcon)
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 72)
                }
                .buttonStyle(.plain)
                .background(Brand.surface)
                .foregroundStyle(Brand.accentText)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Brand.hairline))

                Button {
                    model.activeSheet = .nfc
                } label: {
                    Label("Tap\nNFC chip", systemImage: "wave.3.right")
                        .labelStyle(.titleAndIcon)
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 72)
                }
                .buttonStyle(.plain)
                .background(Brand.surface)
                .foregroundStyle(Brand.accentText)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Brand.hairline))
            }
            HStack(spacing: 16) {
                Button {
                    model.loadSample()
                } label: {
                    Label("Load sample card (for Simulator)", systemImage: "wand.and.stars")
                        .font(.footnote)
                }
                .buttonStyle(.borderless)
                .foregroundStyle(Brand.accentText)
                Button {
                    model.selectedTab = 1
                } label: {
                    Label("Enter manually", systemImage: "square.and.pencil")
                        .font(.footnote)
                }
                .buttonStyle(.borderless)
                .foregroundStyle(Brand.accentText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background(Brand.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Brand.hairline))
    }

    /// Front/back photos of the physical card, tappable to zoom.
    @ViewBuilder
    private var cardPhotosRow: some View {
        if model.card.cardFrontPhoto != nil || model.card.cardBackPhoto != nil {
            VStack(alignment: .leading, spacing: 10) {
                Text("Physical card")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Brand.neutralText)
                HStack(spacing: 10) {
                    if let front = model.card.cardFrontPhoto {
                        photoThumb("Front", front)
                    }
                    if let back = model.card.cardBackPhoto {
                        photoThumb("Back", back)
                    }
                }
            }
            .padding(16)
            .background(Brand.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Brand.hairline))
        }
    }

    private func photoThumb(_ label: String, _ data: Data) -> some View {
        Button {
            zoomPhoto = ZoomPhoto(data: data)
        } label: {
            VStack(spacing: 4) {
                if let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 92)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Brand.hairline))
                }
                Text(label)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(Brand.neutralText)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(label) of the physical card, tap to zoom")
    }

    private var setupPrompt: some View {        Button {
            model.activeSheet = .settings
        } label: {
            VStack(spacing: 6) {
                Label("Add to Apple Wallet", systemImage: "wallet.pass.fill")
                    .font(.headline)
                Text("Needs a one-time Pass Type ID certificate — tap to set up")
                    .font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
        }
        .buttonStyle(.plain)
        .background(Brand.container)
        .foregroundStyle(Brand.onContainer)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var completenessHint: some View {
        Label("Fill in the name, school, ID number and barcode to unlock the Wallet pass.", systemImage: "checklist")
            .font(.footnote)
            .foregroundStyle(Brand.neutralText)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Brand.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var howFarThisGoes: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("How far this pass goes")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Brand.accentText)
            Text("Works anywhere a person or scanner reads your card's printed barcode or checks your ID visually — dining, library, events, printing.")
                .font(.caption)
                .foregroundStyle(Brand.neutralText)
            Text("Contactless door/access taps can't be cloned into Wallet by any app: that hardware credential is issued cryptographically by your school through Apple's official student ID program (Transact, CBORD, etc.). This pass carries your barcode and ID instead — the most any app can legitimately do.")
                .font(.caption)
                .foregroundStyle(Brand.neutralText)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Brand.container.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var privacyFooter: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Private by design", systemImage: "lock.shield")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Brand.accentText)
            Text("Everything stays on this iPhone. CampusPass has no servers, no accounts, and makes zero network requests — your card details, photo and signing certificate live only in the app's sandbox and the keychain.")
                .font(.caption)
                .foregroundStyle(Brand.neutralText)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Brand.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Brand.hairline))
    }

    @ViewBuilder
    private var addPassSheet: some View {
        if let data = model.walletPassData, let pass = try? PKPass(data: data) {
            AddPassSheet(pass: pass)
        } else {
            VStack(spacing: 12) {
                Image(systemName: "exclamationmark.shield")
                    .font(.system(size: 40))
                    .foregroundStyle(Brand.errorText)
                Text("PassKit rejected this pass. Passes must be signed by an Apple-issued Pass Type ID certificate whose chain leads to Apple's WWDR — a test certificate won't be accepted.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Brand.neutralText)
            }
            .padding(24)
        }
    }

    private func statusBanner(_ text: String, icon: String, color: Color) -> some View {
        Label(text, systemImage: icon)
            .font(.footnote)
            .foregroundStyle(color)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Brand.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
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
                        Image(systemName: "xmark.circle.fill")
                            .font(.title)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .padding(20)
                }
                Spacer()
            }
        }
    }
}
