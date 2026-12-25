import Foundation
import SwiftUI

/// One enum-driven sheet for everything — multiple `.sheet` modifiers on a
/// single view blank out under Liquid Glass, so all presentations route here.
enum ActiveSheet: Identifiable {
    /// The scanner and the chip reader fill a new card, or the open one.
    case scanner(newCard: Bool), nfc(newCard: Bool)
    /// The camera takes one side of the open card, or the front and then the
    /// back of a new one.
    case photograph(CardSide?)
    /// A picture from the photo library, to cut to the edges of the card.
    case crop(UIImage, CardSide, cardID: String, isCut: Bool)
    case settings, addPass, share(URL)

    var id: String {
        switch self {
        case .scanner: return "scanner"
        case .nfc: return "nfc"
        case .photograph: return "photograph"
        case .crop: return "crop"
        case .settings: return "settings"
        case .addPass: return "addPass"
        case .share: return "share"
        }
    }
}

/// Holds the cards and app navigation state; persists every card.
/// Private by design: everything stays on device — no servers, no accounts,
/// zero network requests.
@MainActor
final class AppModel: ObservableObject {
    /// Every saved card, oldest first.
    @Published private(set) var cards: [StudentCard]
    /// The card the Save and View pass tabs show. Nil while a new card is
    /// still blank: that one lives in `draft` and is not saved yet.
    @Published private var openID: String?
    @Published private var draft = StudentCard()
    /// The card waiting for the holder to confirm its removal.
    @Published var cardToRemove: StudentCard?

    @Published var activeSheet: ActiveSheet?
    @Published var walletPassData: Data?
    @Published var statusMessage: String?
    @Published var errorMessage: String?
    /// Tab selection lives on the model so sheets (scanner, NFC) can route
    /// the user straight to manual entry on the Save tab.
    @Published var selectedTab = 0

    let certs = CertificateStore()
    private let files: CardFiles

    init(documents: URL = AppFolders.documents) {
        files = CardFiles(documents: documents)
        cards = files.load()
        openID = cards.first?.id
        // Demo hooks for the Simulator: launch with -loadSample etc.
        if CommandLine.arguments.contains("-loadSample") {
            openSample()
        }
        if let idx = CommandLine.arguments.firstIndex(of: "-theme"),
           idx + 1 < CommandLine.arguments.count,
           let theme = PassTheme(rawValue: CommandLine.arguments[idx + 1]) {
            card.themeID = theme.rawValue
        }
    }

    // MARK: Cards

    /// The open card. Editing it changes this card only; the first thing
    /// typed into a blank one saves it as a new card.
    var card: StudentCard {
        get { cards.first { $0.id == openID } ?? draft }
        set { store(newValue) }
    }

    /// Changes one card by id. For work that finishes later, like loading a
    /// photo, when another card may be open by then.
    func update(_ id: String, _ change: (inout StudentCard) -> Void) {
        guard var edited = (cards + [draft]).first(where: { $0.id == id }) else { return }
        change(&edited)
        store(edited)
    }

    func open(_ id: String) {
        openID = id
    }

    /// Puts a cut photo on one side of a card. A barcode in the picture fills
    /// the card's barcode when that is still empty.
    func setPhoto(_ photo: Data, _ side: CardSide, of id: String) {
        update(id) {
            $0.setPhoto(photo, side)
            if $0.barcodeMessage.isEmpty, let code = CardPhoto.barcode(in: photo) {
                $0.barcodeMessage = code.message
                $0.barcodeKind = code.kind
            }
        }
    }

    /// Opens a blank card. It takes a theme no other card uses, while there
    /// is one, so passes are easy to tell apart in Wallet.
    func startCard() {
        draft = StudentCard()
        let used = Set(cards.map(\.theme))
        draft.themeID = (PassTheme.allCases.first { !used.contains($0) } ?? .savanna).rawValue
        openID = nil
    }

    /// Deletes a card from this iPhone. Wallet keeps any pass already added.
    func remove(_ id: String) {
        guard files.delete(id) else {
            statusMessage = "This card couldn't be removed. Please try again."
            return
        }
        cards.removeAll { $0.id == id }
        if openID == id {
            startCard()
            openID = cards.first?.id
        }
    }

    private func store(_ card: StudentCard) {
        if let index = cards.firstIndex(where: { $0.id == card.id }) {
            cards[index] = card
        } else if card.isBlank {
            draft = card
            return
        } else {
            cards.append(card)
            // A draft that another card replaced on screen stays behind it.
            if openID == nil { openID = card.id }
        }
        if !files.save(card) {
            statusMessage = "This card couldn't be saved. Check that this iPhone has free space."
        }
    }

    /// Opens the sample as a card of its own, so it never replaces a real one.
    func openSample() {
        let sample = StudentCard.sample()
        if let existing = cards.first(where: { $0.barcodeMessage == sample.barcodeMessage }) {
            openID = existing.id
        } else {
            startCard()
            store(sample)
        }
    }

    // MARK: Wallet

    /// `withPhoto` puts the front photo on the pass. The holder is asked
    /// first, because Wallet can sync a pass through iCloud.
    func addToWallet(withPhoto: Bool = false) {
        var card = card
        card.wearsPhoto = card.wearsPhoto && withPhoto
        do {
            walletPassData = try PassAssembler.buildSignedPkpass(card: card, certs: certs)
            activeSheet = .addPass
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// The shared file never holds a photo of the card: it can go to anyone.
    func exportPkpass() {
        var card = card
        card.wearsPhoto = false
        do {
            let data = try PassAssembler.buildSignedPkpass(card: card, certs: certs)
            let url = try writePassData(data, name: Self.passFileName(for: card))
            statusMessage = "\(url.lastPathComponent) saved — share it and open it on your iPhone to add to Wallet."
            activeSheet = .share(url)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Named after the card, so two shared passes are not the same file.
    static func passFileName(for card: StudentCard) -> String {
        let words = card.title.lowercased().split { !$0.isLetter && !$0.isNumber }
        return "nyuchi-pass-\(words.joined(separator: "-").prefix(40)).pkpass"
    }

    private func writePassData(_ data: Data, name: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try? FileManager.default.removeItem(at: url)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        return url
    }
}
