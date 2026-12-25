import XCTest
import UIKit
@testable import CampusPass

/// The Wallet pass layout (issue #30): the organisation appears once, the
/// name sits beside the holder's photo, no filler fields, every image at
/// every Wallet scale, and colours that read on every theme.
@MainActor
final class PassLayoutTests: XCTestCase {

    private func spec(_ card: StudentCard = .sample()) -> PassSpec {
        PassAssembler.makeSpec(card: card, teamIdentifier: "TEAM123456",
                               passTypeIdentifier: "pass.com.test.campusid")
    }

    private func allFields(_ s: PassSpec) -> [PassSpec.Field] {
        s.headerFields + s.primaryFields + s.secondaryFields + s.auxiliaryFields
    }

    func testGenericLayoutWithNameBesideThePhoto() {
        let s = spec()
        XCTAssertEqual(s.style, .generic)
        XCTAssertEqual(s.headerFields.map(\.key), ["userid"])
        XCTAssertEqual(s.primaryFields.map(\.key), ["name"])
        XCTAssertEqual(s.primaryFields.first?.value, "Tariro Moyo", "name as typed, not shouted")
        XCTAssertTrue(s.auxiliaryFields.isEmpty)
    }

    func testOrganisationAppearsOnceOnTheFront() {
        let s = spec()
        XCTAssertEqual(s.logoText, "Springfield University")
        XCTAssertFalse(allFields(s).contains { $0.value.contains("Springfield") },
                       "logoText carries the organisation; no ISSUED BY field repeats it")
    }

    func testNoFillerFields() {
        let keys = allFields(spec()).map(\.key)
        XCTAssertFalse(keys.contains("status"), "the app cannot know a card is active")
        XCTAssertFalse(keys.contains("school"))
    }

    func testSecondaryFieldsOnlyStateWhatTheCardSays() {
        var card = StudentCard.sample()
        card.validThrough = ""
        card.prepaidBalance = ""
        XCTAssertTrue(spec(card).secondaryFields.isEmpty, "no em-dash placeholders")

        card.validThrough = "05/2027"
        card.prepaidBalance = "$12.50"
        let s = spec(card)
        XCTAssertEqual(s.secondaryFields.map(\.key), ["valid", "balance"])
        XCTAssertEqual(s.secondaryFields.first?.value, "05/2027")
    }

    func testBarcodeAltTextIsTheID() {
        XCTAssertEqual(spec().barcode?.altText, "88123456")
    }

    func testBundleShipsEveryImageAtEveryScale() {
        let files = PassAssembler.bundleFiles(spec: spec(), card: .sample())
        for base in ["icon", "logo", "thumbnail"] {
            for name in [base + ".png", base + "@2x.png", base + "@3x.png"] {
                XCTAssertNotNil(files[name], "\(name) missing")
            }
        }
        XCTAssertNil(files["strip.jpg"], "a strip would cover the name")
    }

    func testImagePixelSizesMatchWallet() throws {
        let points: [(String, CGFloat)] = [("icon", 29), ("logo", 50), ("thumbnail", 90)]
        let files = PassAssembler.bundleFiles(spec: spec(), card: .sample())
        for (base, pt) in points {
            for scale in PassImages.scales {
                let data = try XCTUnwrap(files[PassImages.fileName(base, scale: scale)])
                let image = try XCTUnwrap(UIImage(data: data)?.cgImage)
                XCTAssertEqual(CGFloat(image.width), pt * CGFloat(scale), "\(base) @\(scale)x width")
                XCTAssertEqual(CGFloat(image.height), pt * CGFloat(scale), "\(base) @\(scale)x height")
            }
        }
    }

    // MARK: a pass that wears the card's photo

    private func photographed(wearsPhoto: Bool = true) -> StudentCard {
        var card = StudentCard.sample()
        card.setPhoto(MadeUpCard.photo(), .front)
        card.setPhoto(MadeUpCard.photo(), .back)
        card.wearsPhoto = wearsPhoto
        return card
    }

    private func json(_ card: StudentCard) throws -> [String: Any] {
        try XCTUnwrap(JSONSerialization.jsonObject(with: PassJSONBuilder.passJSON(spec: spec(card))) as? [String: Any])
    }

    func testAPhotoPassAddsAPosterAndKeepsTheOlderLayoutAndTheBarcode() throws {
        let pass = try json(photographed())
        let poster = try XCTUnwrap(pass["posterGeneric"] as? [String: [[String: String]]])
        XCTAssertEqual(poster["primaryFields"]?.map { $0["key"] }, ["name", "valid", "balance"], "a poster takes four at most")
        XCTAssertNotNil(pass["generic"], "iOS 26 and older")
        XCTAssertEqual((pass["barcodes"] as? [[String: String]])?.first?["message"], "SPU88123456|MOYO|TARIRO|2027")
        XCTAssertEqual(pass["sharingProhibited"] as? Bool, true)
    }

    func testAPhotoPassCarriesTheFrontAsArtworkAndNeverTheBack() throws {
        let card = photographed()
        let files = PassAssembler.bundleFiles(spec: spec(card), card: card)
        for scale in PassImages.scales {
            let artwork = try XCTUnwrap(files[PassImages.fileName("artwork", scale: scale)].flatMap(UIImage.init(data:))?.cgImage)
            XCTAssertEqual([artwork.width, artwork.height], [358 * scale, 448 * scale])
        }
        XCTAssertNotNil(files["primaryLogo@3x.png"])
        XCTAssertTrue(files.keys.allSatisfy { !$0.lowercased().contains("back") && !$0.hasSuffix(".jpg") })
        XCTAssertFalse(files.values.contains(try XCTUnwrap(card.cardBackPhoto)))
    }

    func testAThemePassHoldsNoPhotoOfTheCard() throws {
        let card = photographed(wearsPhoto: false)
        XCTAssertNil(try json(card)["posterGeneric"])
        XCTAssertEqual(Set(PassAssembler.bundleFiles(spec: spec(card), card: card).keys),
                       Set(PassAssembler.bundleFiles(spec: spec(), card: .sample()).keys))
        XCTAssertFalse(spec(card).backFields.contains { $0.key == "photos" })
    }

    // MARK: colour

    private func luminance(_ hex: UInt32) -> Double {
        func channel(_ shift: UInt32) -> Double {
            let c = Double((hex >> shift) & 0xFF) / 255
            return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
    }

    private func contrast(_ a: UInt32, _ b: UInt32) -> Double {
        let (la, lb) = (luminance(a), luminance(b))
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    func testEveryThemeColoursThePassAndReads() {
        for theme in PassTheme.allCases {
            XCTAssertNotEqual(theme.passBackground, "rgb(255, 255, 255)", "\(theme) pass is plain white")
            XCTAssertGreaterThanOrEqual(contrast(0xFFFFFF, theme.passFaceHex), 7, "\(theme) values")
            XCTAssertGreaterThanOrEqual(contrast(theme.passLabelHex, theme.passFaceHex), 4.5, "\(theme) labels")
        }
    }
}
