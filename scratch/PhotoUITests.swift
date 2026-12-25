import XCTest

final class PhotoUITests: XCTestCase {
    let app = XCUIApplication()
    func pic(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
        print("STEP \(name)")
    }
    func testPhotos() {
        continueAfterFailure = true
        app.launch(); sleep(2); pic("u01-cards")
        app.buttons.containing(NSPredicate(format: "label CONTAINS 'Photograph your card'")).firstMatch.tap(); sleep(2); pic("u02-photograph")
        app.buttons["Choose photos instead"].tap(); sleep(2); pic("u03-new-card")
        choose("Add a photo of the front", 0, "u04-front")
        choose("Add a photo of the back", 1, "u05-back")
        sleep(1); pic("u06-slots")
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Photo of the front'")).firstMatch.tap(); sleep(1); pic("u07-menu")
        app.buttons["Adjust the edges"].tap(); sleep(3); pic("u08-adjust"); app.buttons["Cancel"].firstMatch.tap(); sleep(1)
        app.tabBars.buttons["View pass"].tap(); sleep(2); pic("u09-pass-front")
        app.buttons["Show the back"].tap(); sleep(2); pic("u10-pass-back")
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'of your card'")).firstMatch.tap(); sleep(2); pic("u11-zoom")
        app.buttons["Close photo"].tap(); sleep(1)
        print("STEP sides \(app.buttons.matching(NSPredicate(format: "label CONTAINS 'of your card'")).allElementsBoundByIndex.map(\.label))")
        app.tabBars.buttons["Cards"].tap(); sleep(1); pic("u12-cards")
        app.terminate(); app.launch(); sleep(2)
        app.tabBars.buttons["View pass"].tap(); sleep(2); pic("u13-relaunched")
    }
    func choose(_ slot: String, _ index: Int, _ name: String) {
        app.buttons[slot].firstMatch.tap(); sleep(1); pic(name + "-a-menu")
        app.buttons["Choose a photo"].tap()
        for _ in 0..<12 where app.staticTexts["Loading…"].exists || app.images.matching(NSPredicate(format: "label CONTAINS 'Photo, December 25'")).count == 0 { sleep(3) }
        sleep(12); pic(name + "-b-library")
        let photos = app.images.matching(NSPredicate(format: "label CONTAINS 'Photo, December 25'"))
        print("STEP photos \(photos.count)")
        let frame = photos.element(boundBy: index).frame
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.midX, dy: frame.midY)).tap()
        sleep(5); pic(name + "-c-crop")
        app.buttons["Use photo"].tap(); sleep(2); pic(name + "-d-used")
    }
}
