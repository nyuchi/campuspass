import XCTest
@testable import CampusPass

/// The Bundu floor is a contract with the Mzizi registry: these minimums
/// are what every surface keeps. If the registry ever revises them, this
/// test fails first and the change is deliberate, not drift.
final class BunduFloorTests: XCTestCase {

    func testFloorMinimumsMatchTheRegistry() {
        XCTAssertEqual(Floor.inset, 14, "content-to-container-edge minimum")
        XCTAssertEqual(Floor.gap, 7, "control, label and item gap minimum")
        XCTAssertEqual(Floor.hitRegion, 49, "interactive target minimum")
    }

    func testRowInsetsKeepTheFloorEdges() {
        XCTAssertEqual(Floor.rowInsets.leading, Floor.inset)
        XCTAssertEqual(Floor.rowInsets.trailing, Floor.inset)
        XCTAssertGreaterThanOrEqual(Floor.rowInsets.top, Floor.gap)
        XCTAssertGreaterThanOrEqual(Floor.rowInsets.bottom, Floor.gap)
    }
}
