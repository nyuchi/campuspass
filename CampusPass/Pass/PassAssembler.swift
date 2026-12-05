import Foundation
import UIKit
import PassKit

/// Glue: StudentCard + CertificateStore -> signed .pkpass Data.
@MainActor
enum PassAssembler {

    enum AssembleError: LocalizedError {
        case notConfigured(String)
        case signing(String)

        var errorDescription: String? {
            switch self {
            case .notConfigured(let why):
                return "Signing not ready — \(why)"
            case .signing(let why):
                return "Pass signing failed — \(why)"
            }
        }
    }

    /// N4 safety rail: everything that goes into pass.json is trimmed,
    /// stripped of line breaks and length-capped so the built pass is always
    /// well-formed regardless of what was typed or scanned.
    private static func sanitized(_ raw: String, cap: Int) -> String {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        value = value.replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
        return String(value.prefix(cap))
    }

    static func buildSignedPkpass(card: StudentCard, certs: CertificateStore) throws -> Data {
        guard let (identity, _) = certs.loadIdentity() else {
            throw AssembleError.notConfigured("this build has no Nyuchi pass certificate. Import your own Pass Type ID certificate (.p12) in Signing & Setup.")
        }
        let ids = certs.effectiveConfig
        guard !ids.teamIdentifier.isEmpty, !ids.passTypeIdentifier.isEmpty else {
            throw AssembleError.notConfigured("Team ID and Pass Type Identifier must be set in Signing & Setup.")
        }

        let name = sanitized(card.fullName, cap: 120)
        let school = sanitized(card.schoolName, cap: 120)
        let studentID = sanitized(card.studentID, cap: 40)
        let validThrough = sanitized(card.validThrough, cap: 40)
        let barcodeMessage = sanitized(card.barcodeMessage, cap: 500)

        var backFields: [PassSpec.Field] = [
            .init("issued", "ISSUED VIA", "CampusPass by Nyuchi Tools"),
            .init("app", "ABOUT", "This pass carries the same barcode as the physical card. Readers that optically scan the card's barcode will accept it."),
        ]
        if !card.nfcUID.isEmpty {
            backFields.append(.init("nfc", "CARD CHIP ID", "\(sanitized(card.nfcUID, cap: 64))\(card.nfcTech.isEmpty ? "" : " (\(sanitized(card.nfcTech, cap: 64)))")"))
        }
        if card.cardFrontPhoto != nil || card.cardBackPhoto != nil {
            backFields.append(.init("photos", "PHYSICAL CARD",
                                    "Photos of the front and back of the card are embedded in this pass file and shown in CampusPass."))
        }

        let prepaid = sanitized(card.prepaidBalance, cap: 40)
        if !prepaid.isEmpty {
            backFields.insert(.init("prepaid", "PREPAID BALANCE",
                                    "\(prepaid) — this card also works as a prepaid/stored-value card. Balance is maintained in CampusPass; ask card services to reload the physical card."),
                              at: 1)
        }

        var aux: [PassSpec.Field] = [
            .init("valid", "VALID", validThrough.isEmpty ? "—" : "Through \(validThrough)"),
            .init("status", "STATUS", "Active"),
        ]
        if !prepaid.isEmpty {
            aux.append(.init("balance", "PREPAID", prepaid))
        }

        let theme = card.theme
        let spec = PassSpec(
            teamIdentifier: ids.teamIdentifier,
            passTypeIdentifier: ids.passTypeIdentifier,
            organizationName: school,
            description: "\(school) card",
            serialNumber: sanitized(card.serialNumber, cap: 64),
            logoText: school,
            backgroundColor: theme.passBackground,
            foregroundColor: theme.passForeground,
            labelColor: theme.passLabel,
            headerFields: [.init("studentid", "ID", studentID)],
            primaryFields: [.init("name", "NAME", name.uppercased())],
            secondaryFields: [.init("school", "ISSUED BY", school)],
            auxiliaryFields: aux,
            backFields: backFields,
            barcode: barcodeMessage.isEmpty
                ? nil
                : .init(message: barcodeMessage, format: card.barcodeKind.passFormat, altText: studentID)
        )

        var files: [String: Data] = [:]
        files["pass.json"] = PassJSONBuilder.passJSON(spec: spec)
        files["icon.png"] = PassImages.iconPNG(theme: theme)
        files["logo.png"] = PassImages.logoPNG(schoolName: school, theme: theme)
        files["thumbnail.png"] = PassImages.thumbnailPNG(
            photo: card.photoData.flatMap(UIImage.init(data:)),
            initials: card.initials,
            theme: theme
        )
        // The physical card's face becomes the pass strip (Wallet renders it
        // on the front); the back photo rides inside the signed bundle.
        if let front = card.cardFrontPhoto,
           let strip = PassImages.downscaled(front, maxDimension: 1125, aspect: 375.0 / 123.0) {
            files["strip.jpg"] = strip
        }
        if let back = card.cardBackPhoto,
           let embedded = PassImages.downscaled(back, maxDimension: 1400) {
            files["cardBack.jpg"] = embedded
        }

        do {
            // Manifest formats: classic base64 SHA-1 first, then the hex
            // SHA-1 form iOS 26's PassKit demands. Whichever the local
            // PassKit accepts wins; if neither validates (older OS quirk),
            // fall back to the documented classic form.
            let chain = certs.wwdrCerts()
            let classic = try PassSigner.build(files: files, identity: identity, chain: chain)
            if (try? PKPass(data: classic)) != nil { return classic }
            let hex = try PassSigner.build(files: files, identity: identity, chain: chain, encoding: .hexSHA1)
            if (try? PKPass(data: hex)) != nil { return hex }
            return classic
        } catch let e as PassSigner.BuildError {
            throw AssembleError.signing("\(e)")
        } catch {
            throw AssembleError.signing(error.localizedDescription)
        }
    }
}
