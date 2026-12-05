import Foundation
import SwiftUI

/// One enum-driven sheet for everything — multiple `.sheet` modifiers on a
/// single view blank out under Liquid Glass, so all presentations route here.
enum ActiveSheet: Identifiable {
    case scanner, nfc, settings, addPass, share(URL)

    var id: String {
        switch self {
        case .scanner: return "scanner"
        case .nfc: return "nfc"
        case .settings: return "settings"
        case .addPass: return "addPass"
        case .share: return "share"
        }
    }
}

/// Holds the card and app navigation state; persists the card.
/// Private by design: everything stays on device — no servers, no accounts,
/// zero network requests.
@MainActor
final class AppModel: ObservableObject {
    @Published var card: StudentCard {
        didSet { save() }
    }
    @Published var activeSheet: ActiveSheet?
    @Published var walletPassData: Data?
    @Published var statusMessage: String?
    @Published var errorMessage: String?
    /// Tab selection lives on the model so sheets (scanner, NFC) can route
    /// the user straight to manual entry on the Save tab.
    @Published var selectedTab = 0

    let certs = CertificateStore()

    // Static so init can use it before stored properties are initialized.
    private static var cardFileURL: URL { AppFolders.documents.appendingPathComponent("card.json") }
    private var cardURL: URL { Self.cardFileURL }

    init() {
        if let data = try? Data(contentsOf: Self.cardFileURL),
           let saved = try? JSONDecoder().decode(StudentCard.self, from: data) {
            card = saved
        } else {
            card = StudentCard()
        }
        // Demo hooks for the Simulator: launch with -loadSample etc.
        if CommandLine.arguments.contains("-loadSample") {
            card = StudentCard.sample()
        }
        if let idx = CommandLine.arguments.firstIndex(of: "-theme"),
           idx + 1 < CommandLine.arguments.count,
           let theme = PassTheme(rawValue: CommandLine.arguments[idx + 1]) {
            card.themeID = theme.rawValue
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(card) {
            try? data.write(to: cardURL, options: [.atomic, .completeFileProtection])
        }
    }

    func loadSample() {
        card = StudentCard.sample()
        statusMessage = "Sample card loaded — edit the fields to match your real card."
    }

    // MARK: Wallet

    func addToWallet() {
        do {
            let data = try PassAssembler.buildSignedPkpass(card: card, certs: certs)
            try writePassData(data, name: "campuspass-card.pkpass")
            walletPassData = data
            activeSheet = .addPass
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func exportPkpass() {
        do {
            let data = try PassAssembler.buildSignedPkpass(card: card, certs: certs)
            try writePassData(data, name: "campuspass-card.pkpass")
            statusMessage = "campuspass-card.pkpass saved — share it and open it on your iPhone to add to Wallet."
            activeSheet = .share(FileManager.default.temporaryDirectory.appendingPathComponent("campuspass-card.pkpass"))
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func writePassData(_ data: Data, name: String) throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try? FileManager.default.removeItem(at: url)
        try data.write(to: url, options: .atomic)
    }
}
