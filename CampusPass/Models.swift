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

struct StudentCard: Codable, Equatable {
    var fullName: String = ""
    var schoolName: String = ""
    var studentID: String = ""
    var validThrough: String = ""
    var barcodeMessage: String = ""
    var barcodeKind: BarcodeKind = .pdf417
    var themeID: String = PassTheme.savanna.rawValue
    var nfcUID: String = ""
    var nfcTech: String = ""
    var photoData: Data?
    // Stable across edits so re-adding the pass updates it in Wallet
    // instead of creating a duplicate.
    var serialNumber: String = "NYU-" + UUID().uuidString

    var theme: PassTheme {
        PassTheme(rawValue: themeID) ?? .savanna
    }

    var isComplete: Bool {
        !fullName.isEmpty && !schoolName.isEmpty && !studentID.isEmpty && !barcodeMessage.isEmpty
    }

    var initials: String {
        let words = fullName.split(separator: " ").prefix(2)
        return words.compactMap { $0.first }.map { String($0).uppercased() }.joined()
    }

    static func sample() -> StudentCard {
        var c = StudentCard()
        c.fullName = "Bryan Fawcett"
        c.schoolName = "Springfield University"
        c.studentID = "88123456"
        c.validThrough = "05/2027"
        c.barcodeMessage = "SPU88123456|FAWCETT|BRYAN|2027"
        c.barcodeKind = .pdf417
        c.nfcUID = "04A21BC3"
        c.nfcTech = "MIFARE DESFire"
        return c
    }
}
