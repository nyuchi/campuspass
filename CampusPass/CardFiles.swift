import Foundation

/// The cards on disk: one file each in Documents/cards, so saving, losing or
/// removing one card never touches another. A file that can't be read is left
/// alone, never written over.
struct CardFiles {
    private let folder: URL
    /// Where versions up to 1.0 (9) kept their only card.
    private let singleCardFile: URL
    private let fileManager = FileManager.default

    init(documents: URL) {
        folder = documents.appendingPathComponent("cards", isDirectory: true)
        singleCardFile = documents.appendingPathComponent("card.json")
    }

    func load() -> [StudentCard] {
        importSingleCard()
        let files = (try? fileManager.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files.compactMap(read).sorted { $0.addedAt < $1.addedAt }
    }

    func save(_ card: StudentCard) -> Bool {
        do {
            try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
            try JSONEncoder().encode(card)
                .write(to: file(card.id), options: [.atomic, .completeFileProtection])
            return true
        } catch {
            return false
        }
    }

    func delete(_ id: String) -> Bool {
        (try? fileManager.removeItem(at: file(id))) != nil
    }

    /// Moves the one card of an older version into the folder. It keeps its
    /// serial number, so adding it again updates the pass already in Wallet.
    /// The old file goes only once the card is safely saved.
    private func importSingleCard() {
        guard let card = read(singleCardFile), card.isBlank || save(card) else { return }
        try? fileManager.removeItem(at: singleCardFile)
    }

    private func file(_ id: String) -> URL {
        folder.appendingPathComponent(id + ".json")
    }

    private func read(_ url: URL) -> StudentCard? {
        (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(StudentCard.self, from: $0) }
    }
}
