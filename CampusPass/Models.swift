import Foundation

enum BarcodeKind: String, CaseIterable, Codable, Identifiable {
    case qr, pdf417, code128, aztec
    var id: String { rawValue }

    var passFormat: String {
        switch self {
        case .qr: return "PKBarcodeFormatQR"
        case .pdf417: return "PKBarcodeFormatPDF417"
        case .code128: return "PKBarcodeFormatCode128"
        case .aztec: return "PKBarcodeFormatAztec"
        }
    }

    var displayName: String {
        switch self {
        case .qr: return "QR Code"
        case .pdf417: return "PDF417 (wide barcode)"
        case .code128: return "Code 128"
        case .aztec: return "Aztec"
        }
    }
}

struct StudentCard: Codable, Equatable, Identifiable {
    /// What the holder calls this card in the app ("Gym"). Never on the pass.
    var nickname: String = ""
    var fullName: String = ""
    var schoolName: String = ""
    /// The card holder's ID number: a student, staff, member or resident number.
    var userID: String = ""
    var validThrough: String = ""
    var barcodeMessage: String = ""
    var barcodeKind: BarcodeKind = .pdf417
    var themeID: String = PassTheme.savanna.rawValue
    var nfcUID: String = ""
    var nfcTech: String = ""
    var photoData: Data?
    // Photos of the physical card: both ride inside the signed bundle and
    // show in the app, not on the face of the pass.
    var cardFrontPhoto: Data?
    var cardBackPhoto: Data?
    // The card doubles as a prepaid/stored-value card; balance is
    // user-maintained (Nyuchi Pass is offline by design).
    var prepaidBalance: String = ""
    // Stable across edits so re-adding the pass updates it in Wallet
    // instead of creating a duplicate.
    var serialNumber: String = "NYU-" + UUID().uuidString
    /// Keeps the list in the order the cards were added.
    var addedAt = Date()

    /// The serial number is what makes a pass its own pass in Wallet, so it
    /// is also what makes a card its own card here.
    var id: String { serialNumber }

    private enum CodingKeys: String, CodingKey {
        case fullName, schoolName, userID, validThrough
        case barcodeMessage, barcodeKind, themeID, nfcUID, nfcTech
        case photoData, cardFrontPhoto, cardBackPhoto, prepaidBalance, serialNumber
        case nickname, addedAt
    }

    /// Cards saved before the field was renamed stored it as "studentID".
    private enum LegacyKeys: String, CodingKey { case studentID }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        fullName = try c.decodeIfPresent(String.self, forKey: .fullName) ?? ""
        schoolName = try c.decodeIfPresent(String.self, forKey: .schoolName) ?? ""
        userID = try c.decodeIfPresent(String.self, forKey: .userID)
            ?? decoder.container(keyedBy: LegacyKeys.self).decodeIfPresent(String.self, forKey: .studentID)
            ?? ""
        validThrough = try c.decodeIfPresent(String.self, forKey: .validThrough) ?? ""
        barcodeMessage = try c.decodeIfPresent(String.self, forKey: .barcodeMessage) ?? ""
        barcodeKind = try c.decodeIfPresent(BarcodeKind.self, forKey: .barcodeKind) ?? .pdf417
        themeID = try c.decodeIfPresent(String.self, forKey: .themeID) ?? PassTheme.savanna.rawValue
        nfcUID = try c.decodeIfPresent(String.self, forKey: .nfcUID) ?? ""
        nfcTech = try c.decodeIfPresent(String.self, forKey: .nfcTech) ?? ""
        photoData = try c.decodeIfPresent(Data.self, forKey: .photoData)
        cardFrontPhoto = try c.decodeIfPresent(Data.self, forKey: .cardFrontPhoto)
        cardBackPhoto = try c.decodeIfPresent(Data.self, forKey: .cardBackPhoto)
        prepaidBalance = try c.decodeIfPresent(String.self, forKey: .prepaidBalance) ?? ""
        serialNumber = try c.decodeIfPresent(String.self, forKey: .serialNumber)
            ?? "NYU-" + UUID().uuidString
        nickname = try c.decodeIfPresent(String.self, forKey: .nickname) ?? ""
        addedAt = try c.decodeIfPresent(Date.self, forKey: .addedAt) ?? Date()
    }

    var theme: PassTheme {
        PassTheme(rawValue: themeID) ?? .savanna
    }

    var isComplete: Bool {
        !fullName.isEmpty && !schoolName.isEmpty && !userID.isEmpty && !barcodeMessage.isEmpty
    }

    /// Nothing entered yet, so there is nothing to save. The theme and barcode
    /// type have defaults and don't count.
    var isBlank: Bool {
        [nickname, fullName, schoolName, userID, validThrough, barcodeMessage, nfcUID, prepaidBalance]
            .allSatisfy(\.isEmpty)
            && photoData == nil && cardFrontPhoto == nil && cardBackPhoto == nil
    }

    /// The card's name in lists: the holder's own, or who issued it.
    var title: String {
        [nickname, schoolName].first { !$0.isEmpty } ?? "Untitled card"
    }

    var initials: String {
        let words = fullName.split(separator: " ").prefix(2)
        return words.compactMap { $0.first }.map { String($0).uppercased() }.joined()
    }

    static func sample() -> StudentCard {
        var c = StudentCard()
        c.fullName = "Tariro Moyo"
        c.schoolName = "Springfield University"
        c.userID = "88123456"
        c.validThrough = "05/2027"
        c.barcodeMessage = "SPU88123456|MOYO|TARIRO|2027"
        c.barcodeKind = .pdf417
        c.nfcUID = "04A21BC3"
        c.nfcTech = "MIFARE DESFire"
        c.prepaidBalance = "USD 42.50"
        return c
    }
}
