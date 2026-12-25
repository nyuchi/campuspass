import XCTest
import SwiftUI
@testable import CampusPass

/// The app's contract with the Mzizi registry: the floor's minimums, the
/// theme colours that `pass.json` needs as numbers, and the icon set. When a
/// new `MziziTokens.swift` moves a value, this fails first, so the change is
/// deliberate.
@MainActor
final class BunduFloorTests: XCTestCase {

    func testFloorMinimumsMatchTheRegistry() {
        XCTAssertEqual(Floor.inset, 14, "content to its container edge")
        XCTAssertEqual(Floor.gap, 7, "label to field")
        XCTAssertEqual(Floor.controlGap, 9, "between controls")
        XCTAssertEqual(Floor.itemGap, 14, "between items")
        XCTAssertEqual(Floor.hitRegion, 45, "touch target")
        XCTAssertEqual(Floor.page, 17, "screen edge")
    }

    func testRowInsetsKeepTheFloorEdges() {
        XCTAssertEqual(Floor.rowInsets.leading, Floor.inset)
        XCTAssertEqual(Floor.rowInsets.trailing, Floor.inset)
        XCTAssertGreaterThanOrEqual(Floor.rowInsets.top, Floor.gap)
        XCTAssertGreaterThanOrEqual(Floor.rowInsets.bottom, Floor.gap)
    }

    /// Bright accents are the family's dark-mode token. Indigo Dusk is the
    /// exception: that token is under 3:1 on its own face, so it stays lighter.
    func testThemeAccentsAreTheHeritageTokens() {
        let tokens: [PassTheme: Color] = [
            .savanna: .mziziSavannaDark, .baobab: .mziziBaobabDark, .sunset: .mziziSunsetDark,
            .river: .mziziRiverDark, .kalahari: .mziziKalahariDark, .hematite: .mziziHematiteDark,
        ]
        for (theme, token) in tokens {
            XCTAssertEqual(rgb(theme.accent2), rgb(token), "\(theme) accent")
        }
    }

    func testEveryIconIsInTheAssetCatalog() {
        for icon in MziziIcon.allCases {
            XCTAssertNotNil(UIImage(named: icon.assetName), "\(icon.assetName) missing")
        }
    }

    private func rgb(_ color: Color) -> [Int] {
        var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        return [r, g, b].map { Int(($0 * 255).rounded()) }
    }
}
