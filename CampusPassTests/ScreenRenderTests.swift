import XCTest
import SwiftUI
@testable import CampusPass

/// Draws the real screens in the simulator, so a layout change can be seen
/// from CI: with PASS_RENDER_DIR set, the PNGs join the `pass-renders`
/// artifact.
@MainActor
final class ScreenRenderTests: XCTestCase {

    private var documents = URL(fileURLWithPath: "/")

    override func setUp() async throws {
        documents = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: documents)
    }

    /// Three cards: the finished sample, open, and two still missing details.
    private func modelWithCards() -> AppModel {
        let model = AppModel(documents: documents)
        for (name, theme) in [("Library", PassTheme.river), ("Gym", .sunset)] {
            model.startCard()
            model.card.nickname = name
            model.card.themeID = theme.rawValue
        }
        model.openSample()
        return model
    }

    func testEveryTabDraws() throws {
        let model = modelWithCards()
        for (tab, name) in ["cards", "save", "pass"].enumerated() {
            model.selectedTab = tab
            for style in [UIUserInterfaceStyle.light, .dark] {
                let image = try draw(ContentView(model: model), style)
                try save(image, "screen-\(name)-\(style == .dark ? "dark" : "light")")
            }
            let large = ContentView(model: model).environment(\.dynamicTypeSize, .accessibility2)
            try save(try draw(large, .light), "screen-\(name)-large-text")
        }
        try save(try draw(SettingsView(certs: model.certs), .light), "screen-setup-light")
        try save(try draw(NFCScreen(model: model, newCard: true), .light), "screen-nfc-light")
    }

    /// A font that failed to load would quietly fall back to the system's.
    func testMzizisTypeIsInTheApp() {
        for face in MziziType.allCases {
            XCTAssertNotNil(UIFont(name: face.rawValue, size: 17), face.rawValue)
        }
    }

    func testTheFirstLaunchDraws() throws {
        try save(try draw(ContentView(model: AppModel(documents: documents)), .light), "screen-first-launch")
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
