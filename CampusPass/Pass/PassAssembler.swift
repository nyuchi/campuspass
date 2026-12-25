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
            throw AssembleError.notConfigured("this build has no Nyuchi pass certificate. Import your own Pass Type ID certificate (.p12) in Signing & setup.")
        }
        let ids = certs.effectiveConfig
        guard !ids.teamIdentifier.isEmpty, !ids.passTypeIdentifier.isEmpty else {
            throw AssembleError.notConfigured("Team ID and Pass Type Identifier must be set in Signing & setup.")
        }

        let spec = makeSpec(card: card, teamIdentifier: ids.teamIdentifier,
                            passTypeIdentifier: ids.passTypeIdentifier)
        let files = bundleFiles(spec: spec, card: card)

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

    /// pass.json content for a card: sanitised, generic layout. Pure, so
    /// tests can check the layout without a certificate.
    static func makeSpec(card: StudentCard, teamIdentifier: String, passTypeIdentifier: String) -> PassSpec {
        let name = sanitized(card.fullName, cap: 120)
        let school = sanitized(card.schoolName, cap: 120)
        let userID = sanitized(card.userID, cap: 40)
        let validThrough = sanitized(card.validThrough, cap: 40)
        let barcodeMessage = sanitized(card.barcodeMessage, cap: 500)

        var backFields: [PassSpec.Field] = [
            .init("issued", "ISSUED VIA", "Nyuchi Pass"),
            .init("app", "ABOUT", "This pass carries the same barcode as the physical card. Readers that optically scan the card's barcode will accept it."),
        ]
        if !card.nfcUID.isEmpty {
            backFields.append(.init("nfc", "CARD CHIP ID", "\(sanitized(card.nfcUID, cap: 64))\(card.nfcTech.isEmpty ? "" : " (\(sanitized(card.nfcTech, cap: 64)))")"))
        }
        if card.hasPhotoFace, card.cardBackPhoto != nil {
            // Wallet shows text only on the back of a pass.
            backFields.append(.init("photos", "BACK OF THE CARD",
                                    "The photo of the back is in Nyuchi Pass, on the iPhone that made this pass."))
        }

        let prepaid = sanitized(card.prepaidBalance, cap: 40)
        if !prepaid.isEmpty {
            backFields.insert(.init("prepaid", "PREPAID BALANCE",
                                    "\(prepaid) — this card also works as a prepaid/stored-value card. Balance is maintained in Nyuchi Pass; ask card services to reload the physical card."),
                              at: 1)
        }

        // Generic layout: organisation once (logoText), ID top right, the
        // name beside the holder's photo, then only facts the card states.
        var secondary: [PassSpec.Field] = []
        if !validThrough.isEmpty {
            secondary.append(.init("valid", "VALID THROUGH", validThrough))
        }
        if !prepaid.isEmpty {
            secondary.append(.init("balance", "PREPAID", prepaid))
        }

        let theme = card.theme
        return PassSpec(
            teamIdentifier: teamIdentifier,
            passTypeIdentifier: passTypeIdentifier,
            organizationName: school,
            description: "\(school) card",
            serialNumber: sanitized(card.serialNumber, cap: 64),
            logoText: school,
            backgroundColor: theme.passBackground,
            foregroundColor: theme.passForeground,
            labelColor: theme.passLabel,
            headerFields: [.init("userid", "ID", userID)],
            primaryFields: [.init("name", "NAME", name)],
            secondaryFields: secondary,
            auxiliaryFields: [],
            backFields: backFields,
            barcode: barcodeMessage.isEmpty
                ? nil
                : .init(message: barcodeMessage, format: card.barcodeKind.passFormat, altText: userID),
            style: .generic,
            hasPoster: card.hasPhotoFace
        )
    }

    /// Every file in the pass bundle except the manifest and signature.
    /// Split out so tests can check the layout without a certificate.
    static func bundleFiles(spec: PassSpec, card: StudentCard) -> [String: Data] {
        let theme = card.theme
        let photo = card.photoData.flatMap(UIImage.init(data:))
        var files: [String: Data] = ["pass.json": PassJSONBuilder.passJSON(spec: spec)]
        files.merge(PassImages.allScales("icon") { PassImages.iconPNG(theme: theme, scale: $0) }) { $1 }
        files.merge(PassImages.allScales("logo") { PassImages.logoPNG(theme: theme, scale: $0) }) { $1 }
        let front = card.hasPhotoFace ? card.cardFrontPhoto.flatMap(UIImage.init(data:)) : nil
        files.merge(PassImages.allScales("thumbnail") {
            if photo == nil, let front {
                return PassImages.cardThumbnailPNG(front: front, scale: $0)
            }
            return PassImages.thumbnailPNG(photo: photo, initials: card.initials, theme: theme, scale: $0)
        }) { $1 }
        // The front of the card reaches the bundle only as the pass artwork,
        // and the back never does: whatever is in the file can leave the phone.
        if let front {
            files.merge(PassImages.allScales("primaryLogo") { PassImages.primaryLogoPNG(scale: $0) }) { $1 }
            files.merge(PassImages.allScales("artwork") {
                PassImages.artworkPNG(front: front, theme: theme, scale: $0)
            }) { $1 }
        }
        return files
    }
}
