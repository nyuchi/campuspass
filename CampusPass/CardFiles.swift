import Foundation

/// The cards on disk: one file each in Documents/cards, so saving, losing or
/// removing one card never touches another. A file that can't be read is left
/// alone, never written over.
///
/// Photos of a card can show a name, a face and an ID number, so they sit in
/// a folder of their own that iCloud and computer backups leave out.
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
        return files.compactMap(readWithPhotos).sorted { $0.addedAt < $1.addedAt }
    }

    func save(_ card: StudentCard) -> Bool {
        do {
            try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
            try savePhotos(card)
            var record = card
            CardSide.allCases.forEach { record[keyPath: $0.photo] = nil }
            try JSONEncoder().encode(record)
                .write(to: file(card.id), options: [.atomic, .completeFileProtection])
            return true
        } catch {
            return false
        }
    }

    func delete(_ id: String) -> Bool {
        do {
            // Photos first: if one can't go, the card stays and can be
            // removed again, instead of leaving a photo behind unseen.
            try CardSide.allCases.forEach { try removePhoto(id, $0) }
            try fileManager.removeItem(at: file(id))
            return true
        } catch {
            return false
        }
    }

    /// Moves the one card of an older version into the folder. It keeps its
    /// serial number, so adding it again updates the pass already in Wallet.
    /// The old file goes only once the card is safely saved.
    private func importSingleCard() {
        guard let card = read(singleCardFile), card.isBlank || save(card) else { return }
        try? fileManager.removeItem(at: singleCardFile)
    }

    // MARK: photos

    private var photoFolder: URL { folder.appendingPathComponent("photos", isDirectory: true) }

    private func photoFile(_ id: String, _ side: CardSide) -> URL {
        photoFolder.appendingPathComponent("\(id)-\(side.rawValue).jpg")
    }

    private func savePhotos(_ card: StudentCard) throws {
        for side in CardSide.allCases {
            guard let photo = card[keyPath: side.photo] else {
                try removePhoto(card.id, side)
                continue
            }
            let file = photoFile(card.id, side)
            guard (try? Data(contentsOf: file)) != photo else { continue }
            try fileManager.createDirectory(at: photoFolder, withIntermediateDirectories: true)
            var excluded = photoFolder
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try excluded.setResourceValues(values)
            try photo.write(to: file, options: [.atomic, .completeFileProtection])
        }
    }

    private func removePhoto(_ id: String, _ side: CardSide) throws {
        let file = photoFile(id, side)
        if fileManager.fileExists(atPath: file.path) { try fileManager.removeItem(at: file) }
    }

    /// Versions up to 1.0 (9) kept the photos inside the card's own file.
    /// Saving such a card moves them out of it.
    private func readWithPhotos(_ url: URL) -> StudentCard? {
        guard var card = read(url) else { return nil }
        if card.cardFrontPhoto != nil || card.cardBackPhoto != nil {
            _ = save(card)
        } else {
            for side in CardSide.allCases {
                card[keyPath: side.photo] = try? Data(contentsOf: photoFile(card.id, side))
            }
        }
        return card
    }

    private func file(_ id: String) -> URL {
        folder.appendingPathComponent(id + ".json")
    }

    private func read(_ url: URL) -> StudentCard? {
        (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(StudentCard.self, from: $0) }
    }
}
