import XCTest
@testable import CampusPass

/// Several cards on one phone: each is its own pass in Wallet, a change to
/// one never reaches another, and the one card of an older version survives
/// the update.
@MainActor
final class SeveralCardsTests: XCTestCase {

    private var documents = URL(fileURLWithPath: "/")

    override func setUp() async throws {
        documents = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: documents)
    }

    /// A launch of the app over the same storage.
    private func launch() -> AppModel { AppModel(documents: documents) }

    private func add(_ name: String, to model: AppModel) -> String {
        model.startCard()
        model.card.nickname = name
        model.card.fullName = "Tariro Moyo"
        model.card.schoolName = name
        model.card.userID = "ID-\(name)"
        model.card.barcodeMessage = "CODE-\(name)"
        return model.card.id
    }

    private func pass(_ model: AppModel, _ id: String) throws -> PassSpec {
        let card = try XCTUnwrap(model.cards.first { $0.id == id })
        return PassAssembler.makeSpec(card: card, teamIdentifier: "TEAM123456",
                                      passTypeIdentifier: "pass.com.test.campusid")
    }

    private var singleCardFile: URL { documents.appendingPathComponent("card.json") }

    // MARK: adding, editing, removing

    func testEachCardIsItsOwnPassAndSurvivesARelaunch() throws {
        let model = launch()
        let ids = ["Library", "Gym", "Office"].map { add($0, to: model) }

        let after = launch()
        XCTAssertEqual(after.cards.map(\.nickname), ["Library", "Gym", "Office"], "kept, in order")
        XCTAssertEqual(after.cards.map(\.id), ids)
        XCTAssertEqual(Set(try ids.map { try pass(after, $0).serialNumber }).count, 3,
                       "Wallet tells passes apart by serial number")
        XCTAssertEqual(Set(after.cards.map(\.theme)).count, 3, "new cards take a theme not in use")
    }

    func testEditingOneCardChangesOnlyItsPass() throws {
        let model = launch()
        let library = add("Library", to: model)
        let gym = add("Gym", to: model)
        let (libraryBefore, gymBefore) = (try pass(model, library), try pass(model, gym))

        model.open(library)
        model.card.userID = "NEW-ID"

        let after = launch()
        let edited = try pass(after, library)
        XCTAssertEqual(edited.headerFields.first?.value, "NEW-ID")
        XCTAssertEqual(edited.serialNumber, libraryBefore.serialNumber, "the same pass, updated")
        XCTAssertEqual(PassJSONBuilder.passJSON(spec: try pass(after, gym)),
                       PassJSONBuilder.passJSON(spec: gymBefore), "the other pass is untouched")
    }

    func testRemovingOneCardKeepsTheOthers() {
        let model = launch()
        let library = add("Library", to: model)
        let gym = add("Gym", to: model)

        model.remove(gym)
        XCTAssertEqual(model.cards.map(\.id), [library])
        XCTAssertEqual(model.card.id, library, "a card that still exists is open")
        XCTAssertEqual(launch().cards.map(\.id), [library])

        model.remove(library)
        XCTAssertTrue(model.cards.isEmpty)
        XCTAssertTrue(model.card.isBlank)
        XCTAssertTrue(launch().cards.isEmpty)
    }

    func testABlankCardIsNotSavedUntilSomethingIsEntered() {
        let model = launch()
        model.startCard()
        model.card.themeID = PassTheme.river.rawValue
        XCTAssertTrue(model.cards.isEmpty)
        XCTAssertTrue(launch().cards.isEmpty)

        model.card.barcodeMessage = "123"
        XCTAssertEqual(model.cards.count, 1)
        XCTAssertEqual(model.card.theme, .river, "the theme picked while blank is kept")
        XCTAssertEqual(launch().cards.count, 1)
    }

    func testTheSampleNeverReplacesARealCard() throws {
        let model = launch()
        let gym = add("Gym", to: model)
        model.openSample()
        model.openSample()
        XCTAssertEqual(model.cards.count, 2, "one sample, however often it is loaded")
        XCTAssertEqual(try pass(model, gym).logoText, "Gym")
    }

    func testAPhotoThatLoadsLateLandsOnTheRightCard() {
        let model = launch()
        let library = add("Library", to: model)
        let gym = add("Gym", to: model)
        model.update(library) { $0.photoData = Data([1]) }
        XCTAssertEqual(model.cards.map(\.photoData), [Data([1]), nil])
        XCTAssertEqual(model.card.id, gym, "the open card stays open")
    }

    func testTheNameInTheAppIsNotOnThePass() throws {
        let model = launch()
        let id = add("Library", to: model)
        model.card.nickname = "Secret nickname"
        let json = String(decoding: PassJSONBuilder.passJSON(spec: try pass(model, id)), as: UTF8.self)
        XCTAssertFalse(json.contains("Secret nickname"))
    }

    func testSharedPassesAreNamedAfterTheirCard() {
        var card = StudentCard()
        card.nickname = "Moyo's Gym / 24h"
        XCTAssertEqual(AppModel.passFileName(for: card), "nyuchi-pass-moyo-s-gym-24h.pkpass")
    }

    // MARK: updating from the one-card version

    /// What TestFlight build 1.0 (9) wrote to Documents/card.json: the ID
    /// under its old name, no card name and no date.
    private let build9Card = """
    {"fullName":"Rudo Ncube","schoolName":"Springfield University","studentID":"77001122",\
    "validThrough":"05/2027","barcodeMessage":"SPU77001122","barcodeKind":"code128",\
    "themeID":"river","nfcUID":"04A21BC3","nfcTech":"MIFARE family","prepaidBalance":"USD 5",\
    "photoData":"AQID","serialNumber":"NYU-6F9619FF-8B86-D011-B42D-00C04FC964FF"}
    """

    func testTheOneCardOfAnOlderVersionIsKept() throws {
        try Data(build9Card.utf8).write(to: singleCardFile)

        let model = launch()
        XCTAssertEqual(model.cards.count, 1)
        XCTAssertEqual(model.card.fullName, "Rudo Ncube")
        XCTAssertEqual(model.card.userID, "77001122")
        XCTAssertEqual(model.card.barcodeKind, .code128)
        XCTAssertEqual(model.card.theme, .river)
        XCTAssertEqual(model.card.prepaidBalance, "USD 5")
        XCTAssertEqual(model.card.photoData, Data([1, 2, 3]))
        XCTAssertEqual(try pass(model, model.card.id).serialNumber,
                       "NYU-6F9619FF-8B86-D011-B42D-00C04FC964FF",
                       "the pass already in Wallet is updated, not duplicated")
        XCTAssertFalse(FileManager.default.fileExists(atPath: singleCardFile.path),
                       "no copy is left behind for a removed card to live on in")

        _ = add("Gym", to: model)
        XCTAssertEqual(launch().cards.map(\.title), ["Springfield University", "Gym"])
    }

    func testAnUnreadableOldCardIsLeftAlone() throws {
        try Data("not json".utf8).write(to: singleCardFile)
        let model = launch()
        XCTAssertTrue(model.cards.isEmpty)
        _ = add("Gym", to: model)
        XCTAssertEqual(try Data(contentsOf: singleCardFile), Data("not json".utf8))
    }
}
