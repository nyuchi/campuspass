import XCTest
import UIKit
@testable import CampusPass

/// A drawn card with made-up details, never a photo of a real one.
enum MadeUpCard {
    static func image(_ text: String = "SAMPLE CARD", barcode: String? = nil) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 1600, height: 1009), format: format).image { context in
            UIColor(hex: 0x00585C).setFill()
            context.fill(CGRect(x: 0, y: 0, width: 1600, height: 1009))
            (text as NSString).draw(at: CGPoint(x: 90, y: 90), withAttributes: [
                .font: UIFont.boldSystemFont(ofSize: 90), .foregroundColor: UIColor.white,
            ])
            guard let barcode, let code = BarcodePlate.image(barcode, .qr) else { return }
            UIColor.white.setFill()
            context.fill(CGRect(x: 1000, y: 400, width: 520, height: 520))
            context.cgContext.interpolationQuality = .none
            code.draw(in: CGRect(x: 1040, y: 440, width: 440, height: 440))
        }
    }

    static func photo(_ text: String = "SAMPLE CARD", barcode: String? = nil) -> Data {
        image(text, barcode: barcode).jpegData(compressionQuality: 0.85)!
    }

    /// The card lying on a table, turned a little.
    static func onATable() -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 2400, height: 1800), format: format).image { context in
            UIColor(white: 0.93, alpha: 1).setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2400, height: 1800))
            context.cgContext.translateBy(x: 1200, y: 900)
            context.cgContext.rotate(by: 0.12)
            image().draw(in: CGRect(x: -800, y: -504.5, width: 1600, height: 1009))
        }
    }
}

/// Photos of a card: cut to its edges, kept on the phone, out of backups.
@MainActor
final class CardPhotoTests: XCTestCase {

    private var documents = URL(fileURLWithPath: "/")
    private var photos: URL { documents.appendingPathComponent("cards/photos") }

    override func setUp() async throws {
        documents = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: documents)
    }

    private func launch() -> AppModel { AppModel(documents: documents) }

    /// A card with both photos, saved.
    private func photographedCard(in model: AppModel) -> String {
        model.startCard()
        let id = model.card.id
        model.setPhoto(MadeUpCard.photo("FRONT"), .front, of: id)
        model.setPhoto(MadeUpCard.photo("BACK"), .back, of: id)
        return id
    }

    private func files() -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: photos.path)) ?? []).sorted()
    }

    // MARK: cutting

    func testATurnedCardIsFoundAndStraightened() throws {
        let picture = MadeUpCard.onATable()
        let corners = try XCTUnwrap(CardPhoto.findCard(in: picture), "no card found")
        // The top left corner of a card turned by 0.12 radians about the middle.
        XCTAssertEqual(corners.points[0].x, 0.194, accuracy: 0.03)
        XCTAssertEqual(corners.points[0].y, 0.169, accuracy: 0.03)

        let cut = try XCTUnwrap(CardPhoto.cut(picture, to: corners).flatMap(UIImage.init(data:))?.cgImage)
        XCTAssertEqual([cut.width, cut.height], [1600, 1009], "a standard card")
        XCTAssertLessThan(brightness(cut, x: 20, y: 500), 0.5, "the table is cut away")
    }

    func testAStandingBadgeStaysStanding() {
        XCTAssertEqual(CardPhoto.cardSize(width: 540, height: 856), CGSize(width: 1009, height: 1600))
        XCTAssertEqual(CardPhoto.cardSize(width: 800, height: 800), CGSize(width: 1600, height: 1600), "not every badge is card-shaped")
    }

    func testRotatingAPicture() {
        let turned = CardPhoto.upright(MadeUpCard.image(), quarterTurns: 1)
        XCTAssertEqual(turned.size, CGSize(width: 1009, height: 1600))
    }

    private func brightness(_ image: CGImage, x: Int, y: Int) -> CGFloat {
        let pixel = image.cropping(to: CGRect(x: x, y: y, width: 1, height: 1))!
        var bytes = [UInt8](repeating: 0, count: 4)
        CGContext(data: &bytes, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            .draw(pixel, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return CGFloat(Int(bytes[0]) + Int(bytes[1]) + Int(bytes[2])) / 765
    }

    // MARK: the barcode

    func testABarcodeInThePhotoFillsAnEmptyBarcodeOnly() {
        let model = launch()
        model.startCard()
        let id = model.card.id
        model.setPhoto(MadeUpCard.photo(barcode: "SAMPLE-1002003"), .front, of: id)
        XCTAssertEqual(model.card.barcodeMessage, "SAMPLE-1002003")
        XCTAssertEqual(model.card.barcodeKind, .qr)

        model.setPhoto(MadeUpCard.photo(barcode: "ANOTHER"), .back, of: id)
        XCTAssertEqual(model.card.barcodeMessage, "SAMPLE-1002003", "never over what is there")
    }

    func testTheAppDrawsABarcodeOfEveryKind() {
        for kind in BarcodeKind.allCases {
            XCTAssertNotNil(BarcodePlate.image("SPU88123456|MOYO|TARIRO|2027", kind), "\(kind)")
        }
        XCTAssertNil(BarcodePlate.image("", .qr))
    }

    // MARK: keeping and removing

    func testPhotosBecomeThePassAndSurviveARelaunch() {
        let id = photographedCard(in: launch())
        let card = launch().card
        XCTAssertEqual(card.id, id)
        XCTAssertTrue(card.hasPhotoFace)
        XCTAssertNotNil(card.cardBackPhoto)
        XCTAssertNotEqual(card.cardFrontPhoto, card.cardBackPhoto)
    }

    func testPhotosAreOutOfTheCardFileAndOutOfBackups() throws {
        let id = photographedCard(in: launch())
        let record = try Data(contentsOf: documents.appendingPathComponent("cards/\(id).json"))
        XCTAssertLessThan(record.count, 2000, "no photo inside the file that is backed up")
        XCTAssertEqual(files(), ["\(id)-back.jpg", "\(id)-front.jpg"])
        let values = try URL(fileURLWithPath: photos.path).resourceValues(forKeys: [.isExcludedFromBackupKey])
        XCTAssertEqual(values.isExcludedFromBackup, true)
    }

    func testRemovingAPhotoOrTheCardDeletesTheFiles() {
        let model = launch()
        let id = photographedCard(in: model)
        model.card.setPhoto(nil, .back)
        XCTAssertEqual(files(), ["\(id)-front.jpg"])
        model.card.setPhoto(nil, .front)
        XCTAssertEqual(files(), [])
        XCTAssertFalse(model.card.hasPhotoFace, "back to the theme")

        model.setPhoto(MadeUpCard.photo(), .front, of: photographedCard(in: model))
        model.remove(model.card.id)
        XCTAssertEqual(files(), [])
    }

    func testTheThemeCanBeChosenOverThePhotos() {
        let model = launch()
        _ = photographedCard(in: model)
        model.card.wearsPhoto = false
        let card = launch().card
        XCTAssertFalse(card.hasPhotoFace)
        XCTAssertNotNil(card.cardFrontPhoto, "the photo is kept")
    }

    /// A phone restored from a backup has the card and not its photos.
    func testACardWithoutItsPhotosShowsItsTheme() throws {
        _ = photographedCard(in: launch())
        try FileManager.default.removeItem(at: photos)
        let card = launch().card
        XCTAssertNil(card.cardFrontPhoto)
        XCTAssertFalse(card.hasPhotoFace)
    }

    /// TestFlight 1.0 (9) kept photos inside card.json, and said that they
    /// were not on the face of the pass.
    func testAnOlderCardKeepsItsPhotosAndItsTheme() throws {
        let old = """
        {"fullName":"Rudo Ncube","schoolName":"Springfield University","studentID":"77001122",\
        "barcodeMessage":"SPU77001122","themeID":"river","cardFrontPhoto":"AQID","cardBackPhoto":"BAUG",\
        "serialNumber":"NYU-OLD"}
        """
        try Data(old.utf8).write(to: documents.appendingPathComponent("card.json"))
        for _ in 1...2 {
            let card = launch().card
            XCTAssertEqual(card.cardFrontPhoto, Data([1, 2, 3]))
            XCTAssertEqual(card.cardBackPhoto, Data([4, 5, 6]))
            XCTAssertFalse(card.hasPhotoFace)
            XCTAssertEqual(card.theme, .river)
        }
        let record = try String(contentsOf: documents.appendingPathComponent("cards/NYU-OLD.json"), encoding: .utf8)
        XCTAssertFalse(record.contains("AQID"), "moved out of the file that is backed up")
    }
}
