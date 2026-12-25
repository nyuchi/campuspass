import XCTest
import SwiftUI
@testable import CampusPass

/// Draws the real screens in the simulator, so a layout change can be seen
/// from CI: with PASS_RENDER_DIR set, the PNGs join the `pass-renders`
/// artifact.
@MainActor
final class ScreenRenderTests: XCTestCase {

    func testEveryTabDraws() throws {
        for (tab, name) in ["scan", "save", "pass"].enumerated() {
            for style in [UIUserInterfaceStyle.light, .dark] {
                let model = AppModel()
                model.card = .sample()
                model.selectedTab = tab
                let image = try draw(ContentView(model: model), style)
                try save(image, "screen-\(name)-\(style == .dark ? "dark" : "light")")
            }
        }
        try save(try draw(SettingsView(certs: AppModel().certs), .light), "screen-setup-light")
        try save(try draw(NFCScreen(model: AppModel()), .light), "screen-nfc-light")
    }

    private func draw(_ view: some View, _ style: UIUserInterfaceStyle) throws -> UIImage {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.overrideUserInterfaceStyle = style
        window.rootViewController = UIHostingController(rootView: view)
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        RunLoop.main.run(until: Date().addingTimeInterval(1))
        return UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
    }

    private func save(_ image: UIImage, _ name: String) throws {
        XCTAssertGreaterThan(image.size.height, 0, "\(name) is empty")
        guard let path = ProcessInfo.processInfo.environment["PASS_RENDER_DIR"] else { return }
        let dir = URL(fileURLWithPath: path)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try image.pngData()?.write(to: dir.appendingPathComponent(name + ".png"))
    }
}
