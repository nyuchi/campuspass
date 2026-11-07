import SwiftUI
import PassKit

struct ContentView: View {
    @StateObject private var model = AppModel()
    @State private var zoomPhoto: ZoomPhoto?

    struct ZoomPhoto: Identifiable {
        let id = UUID()
        let data: Data
    }

    var body: some View {
        TabView(selection: $model.selectedTab) {
            AppShell(title: "CampusPass") {
                scanSections
            }
            .tabItem { Label("Scan", systemImage: "barcode.viewfinder") }
            .tag(0)

            AppShell(title: "Card Details") {
                CardFormView(model: model)
            }
            .tabItem { Label("Save", systemImage: "square.and.arrow.down") }
            .tag(1)

            AppShell(title: "Wallet Pass") {
                passSections
            }
            .tabItem { Label("View Pass", systemImage: "wallet.pass") }
            .tag(2)
        }
        .tint(Brand.accentText)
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

    /// One enum-driven sheet for everything.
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

    // MARK: Scan tab

    private var scanSections: some View {
        Group {
            Section {
                // Brand moment inside native chrome: the Nyuchi mark on the
                // gold container — identity as content, shell stays Apple.
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 14) {
                        if let mark = NyuchiLogo.markImage(forDarkSurface: colorSchemeDark) {
                            Image(uiImage: mark)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 44, height: 44)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("CampusPass")
                                .font(.title3.weight(.semibold))
                            Text("by Nyuchi Tools · Workspace Tools")
                                .font(.caption)
                                .foregroundStyle(Brand.onContainer.opacity(0.85))
                        }
                    }
                    Text("Turn your physical student ID into an Apple Wallet pass. Scan the card's barcode, tap it with NFC, then add the signed pass to Wallet.")
                        .font(.footnote)
                        .foregroundStyle(Brand.onContainer.opacity(0.92))
                }
                .padding(16)
                .background(Brand.container)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }

            Section("Add your card") {
                ActionRow(title: "Scan barcode",
                          subtitle: "Point the camera at the printed barcode",
                          icon: "barcode.viewfinder") {
                    model.activeSheet = .scanner
                }
                ActionRow(title: "Tap NFC chip",
                          subtitle: "Read the card's chip type and ID",
                          icon: "wave.3.right") {
                    model.activeSheet = .nfc
                }
                ActionRow(title: "Enter details manually",
                          subtitle: "Type the card fields yourself",
                          icon: "square.and.pencil") {
                    model.selectedTab = 1
                }
                ActionRow(title: "Load sample card",
                          subtitle: "Demo data, handy in the Simulator",
                          icon: "wand.and.stars") {
                    model.loadSample()
                }
            }

            if let status = model.statusMessage {
                Section {
                    Label(status, systemImage: "info.circle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Section {
            } footer: {
                Label("Works anywhere a person or scanner reads your card's printed barcode or checks your ID visually — dining, library, events, printing. Contactless door taps can't be cloned into Wallet by any app: that credential is issued cryptographically by your school through Apple's official student ID program. This pass carries your barcode and ID — the most any app can legitimately do.",
                      systemImage: "scope")
                    .font(.footnote)
            }

            Section {
            } footer: {
                Label("Private by design — everything stays on this iPhone. No servers, no accounts, zero network requests. Your card details, photos and signing certificate live only in the app's sandbox and the keychain.",
                      systemImage: "lock.shield")
                    .font(.footnote)
                    .foregroundStyle(Brand.accentText)
            }
        }
    }

    private var colorSchemeDark: Bool {
        UITraitCollection.current.userInterfaceStyle == .dark
    }

    // MARK: View Pass tab

    private var passSections: some View {
        Group {
            if model.card.isComplete {
                Section {
                    PassPreviewView(card: model.card, theme: model.card.theme)
                        .listRowInsets(EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
                }

                cardPhotosSection

                if !model.card.prepaidBalance.isEmpty {
                    Section {
                        Label("Prepaid balance: \(model.card.prepaidBalance) — this card also works as a prepaid card",
                              systemImage: "banknote")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    if model.certs.isReady {
                        Button {
                            model.addToWallet()
                        } label: {
                            Label("Add to Apple Wallet", systemImage: "wallet.pass.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.black)
                        .controlSize(.large)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        .listRowBackground(Color.clear)
                    } else {
                        Button {
                            model.activeSheet = .settings
                        } label: {
                            VStack(spacing: 4) {
                                Label("Add to Apple Wallet", systemImage: "wallet.pass.fill")
                                    .font(.headline)
                                Text("Needs a one-time Pass Type ID certificate — tap to set up")
                                    .font(.caption2)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        .listRowBackground(Color.clear)
                    }

                    Button {
                        model.exportPkpass()
                    } label: {
                        Label("Save / share .pkpass file", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    .listRowBackground(Color.clear)
                }
            } else {
                Section {
                    Label("Fill in the name, school, ID number and barcode to unlock the Wallet pass.",
                          systemImage: "checklist")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } footer: {
                    Text("Switch to the Save tab to enter your card.")
                }
            }
        }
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

    /// Front/back photos of the physical card, tappable to zoom.
    @ViewBuilder
    private var cardPhotosSection: some View {
        if model.card.cardFrontPhoto != nil || model.card.cardBackPhoto != nil {
            Section("Physical card") {
                HStack(spacing: 12) {
                    if let front = model.card.cardFrontPhoto {
                        photoThumb("Front", front)
                    }
                    if let back = model.card.cardBackPhoto {
                        photoThumb("Back", back)
                    }
                }
                .padding(.vertical, 4)
                .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
            }
        }
    }

    private func photoThumb(_ label: String, _ data: Data) -> some View {
        Button {
            zoomPhoto = ZoomPhoto(data: data)
        } label: {
            VStack(spacing: 8) {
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
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.quaternary))
                Text(label)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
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
            VStack(spacing: 12) {
                Image(systemName: "exclamationmark.shield")
                    .font(.system(size: 40))
                    .foregroundStyle(Brand.errorText)
                Text("PassKit rejected this pass. Passes must be signed by an Apple-issued Pass Type ID certificate whose chain leads to Apple's WWDR — a test certificate won't be accepted.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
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
