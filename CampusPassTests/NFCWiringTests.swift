import XCTest

/// Guards the NFC wiring end to end: the entitlements file, the target
/// setting that embeds it, and the usage description. The capability sat
/// unwired in the repo for two releases because nothing checked it — this
/// fails the build if any leg is removed.
///
/// Reads the checkout directly (tests run from the repo in CI and local
/// development alike), not the app bundle: the entitlement is a build
/// input, and that is exactly what it must guard.
final class NFCWiringTests: XCTestCase {

    private var repoRoot: URL {
        // .../CampusPassTests/NFCWiringTests.swift → repo root
        URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private func read(_ relativePath: String) throws -> String {
        try String(contentsOf: repoRoot.appendingPathComponent(relativePath), encoding: .utf8)
    }

    func testEntitlementsFileCarriesTheReaderFormats() throws {
        let plist = try PropertyListSerialization.propertyList(
            from: Data(try read("CampusPass-NFC.entitlements").utf8),
            options: [], format: nil
        ) as? [String: Any]
        let formats = try XCTUnwrap(plist?["com.apple.developer.nfc.readersession.formats"] as? [String])
        XCTAssertTrue(formats.contains("NDEF"), "NDEF format missing: \(formats)")
        XCTAssertTrue(formats.contains("TAG"), "TAG format missing: \(formats)")
    }

    func testTargetEmbedsTheEntitlements() throws {
        let project = try read("CampusPass.xcodeproj/project.pbxproj")
        let wired = project.components(separatedBy: .newlines)
            .filter { $0.contains("CODE_SIGN_ENTITLEMENTS = CampusPass-NFC.entitlements;") }
        XCTAssertEqual(wired.count, 4, "expected the entitlement on every configuration")
    }

    func testUsageDescriptionExists() throws {
        let project = try read("CampusPass.xcodeproj/project.pbxproj")
        XCTAssertTrue(
            project.contains("INFOPLIST_KEY_NFCReaderUsageDescription"),
            "CoreNFC shows no prompt without the usage description"
        )
    }
}
