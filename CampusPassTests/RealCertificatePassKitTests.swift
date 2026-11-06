import XCTest
import PassKit
@testable import CampusPass

/// Signs a pass with the REAL Apple-issued Pass Type ID certificate and asks
/// iOS PassKit to accept it — the exact gate Wallet applies. The certificate
/// is a local secret (gitignored), so this test drives its location through
/// TEST_RUNNER_ environment variables and skips when they are absent:
///
///   TEST_RUNNER_REAL_P12_PATH=…/campuspass.p12 \
///   TEST_RUNNER_REAL_P12_PASSWORD=… xcodebuild test
@MainActor
final class RealCertificatePassKitTests: XCTestCase {

    func testRealSignedPassIsAcceptedByPassKit() throws {
        let env = ProcessInfo.processInfo.environment
        guard let p12Path = env["REAL_P12_PATH"] else {
            throw XCTSkip("REAL_P12_PATH not set — no local Apple certificate available")
        }
        let password = env["REAL_P12_PASSWORD"] ?? ""

        let p12 = try Data(contentsOf: URL(fileURLWithPath: p12Path))
        let store = CertificateStore()
        store.importPKCS12(data: p12, password: password)
        XCTAssertTrue(store.isReady, "identity must import and parse (passTypeIdentifier + team)")

        var card = StudentCard.sample()
        // Exercise the card-photo path: front becomes strip.jpg, back rides in
        // the signed bundle — PassKit must accept the pass with both present.
        card.cardFrontPhoto = PassImages.logoPNG(schoolName: "Springfield University", theme: .savanna)
        card.cardBackPhoto = PassImages.iconPNG(theme: .savanna)

        let pkpass = try PassAssembler.buildSignedPkpass(card: card, certs: store)

        do {
            let pass = try PKPass(data: pkpass)
            XCTAssertEqual(pass.passTypeIdentifier, "pass.com.nyuchi.campuspass")
        } catch {
            XCTFail("PassKit rejected the real-signed pass: \(error)")
        }
    }
}
