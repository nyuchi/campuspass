import XCTest
import Vision
@testable import CampusPass
@MainActor final class ScratchBarcodeTests: XCTestCase {
    func testVariants() throws {
        let photo = MadeUpCard.photo(barcode: "SAMPLE-1002003")
        var said: [String] = []
        func print(_ parts: Any...) { said.append(parts.map { "\($0)" }.joined(separator: " ")) }
        for v in ["default", "r1", "r2", "r3", "cpu"] {
            let r = VNDetectBarcodesRequest(); r.symbologies = [.qr, .pdf417, .code128, .aztec]
            if v == "r1" { r.revision = 1 }; if v == "r2" { r.revision = 2 }; if v == "r3" { r.revision = 3 }
            if v == "cpu" {
                for (stage, devices) in (try? r.supportedComputeStageDevices) ?? [:] {
                    print("error-free stage", stage, devices)
                    if let cpu = devices.first(where: { if case .cpu = $0 { return true } else { return false } }) { r.setComputeDevice(cpu, for: stage) }
                }
            }
            do { try VNImageRequestHandler(data: photo).perform([r]) ; print("error-free", v, r.revision, r.results?.map { ($0.payloadStringValue ?? "nil", $0.symbology.rawValue) } ?? []) }
            catch { print("error thrown", v, error) }
        }
        XCTFail(said.joined(separator: " || "))
    }
}
