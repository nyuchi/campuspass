import XCTest
import SwiftUI
@testable import CampusPass

/// Renders the pass preview for every theme so the design can be seen
/// without a phone. CI sets PASS_RENDER_DIR and uploads the PNGs as the
/// `pass-renders` artifact; locally the test just checks each renders.
@MainActor
final class PassRenderTests: XCTestCase {

    func testEveryThemeRenders() throws {
        let outDir = ProcessInfo.processInfo.environment["PASS_RENDER_DIR"].map(URL.init(fileURLWithPath:))
        if let outDir {
            try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
        }
        for theme in PassTheme.allCases {
            var card = StudentCard.sample()
            card.themeID = theme.rawValue
            let view = PassPreviewView(card: card, theme: theme)
                .frame(width: 360)
                .padding(16)
                .background(Color(white: 0.95))
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            let image = try XCTUnwrap(renderer.uiImage, "\(theme) did not render")
            XCTAssertGreaterThan(image.size.height, 200, "\(theme) rendered empty")
            if let outDir, let png = image.pngData() {
                try png.write(to: outDir.appendingPathComponent("pass-\(theme.rawValue).png"))
            }
        }
    }
}
