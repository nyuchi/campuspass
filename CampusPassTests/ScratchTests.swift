import XCTest
import SwiftUI
@testable import CampusPass

/// Scratch branch only: draws every main screen, page by page.
@MainActor
final class ScratchTests: XCTestCase {
    private var documents = URL(fileURLWithPath: "/")
    override func setUp() async throws {
        documents = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
    }

    private func model(_ names: [(String, PassTheme, String)]) -> AppModel {
        let m = AppModel(documents: documents)
        for (name, theme, person) in names {
            m.startCard()
            m.card.schoolName = name
            m.card.themeID = theme.rawValue
            if !person.isEmpty {
                m.card.fullName = person; m.card.userID = "1002003"; m.card.barcodeMessage = "SAMPLE-1002003"
                m.card.barcodeKind = .code128
            }
        }
        m.openSample()
        return m
    }

    private func scratch(_ name: String) throws -> UIImage {
        let dir = try XCTUnwrap(ProcessInfo.processInfo.environment["SCRATCH"])
        return try XCTUnwrap(UIImage(contentsOfFile: dir + "/" + name))
    }

    private func put(_ data: Data, _ name: String) throws {
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["PASS_RENDER_DIR"]!)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try data.write(to: dir.appendingPathComponent(name + ".png"))
    }

    func testDraw() throws {
        let m = model([("Hilltop Gym", .sunset, "Tariro Moyo")])
        for (side, file) in [(CardSide.front, "table-front.jpg"), (.back, "table-back.jpg")] {
            let picture = CardPhoto.upright(try scratch(file))
            let found = CardPhoto.findCard(in: picture)
            print("error-free note: corners", side, String(describing: found))
            let photo = try XCTUnwrap(CardPhoto.cut(picture, to: found ?? .inset))
            try put(UIImage(data: photo)!.pngData()!, "p0-cut-\(side)")
            m.setPhoto(photo, side, of: m.card.id)
        }
        m.selectedTab = 2
        try shoot(ContentView(model: m), "p1-pass", dark: true)
        m.selectedTab = 1
        try shoot(ContentView(model: m), "p2-details", dark: true)
        try shoot(ContentView(model: m).environment(\.dynamicTypeSize, .accessibility2), "p2-details-large", pages: 2)
        m.selectedTab = 0
        try shoot(ContentView(model: m), "p3-cards", pages: 1)
        for theme in [PassTheme.savanna, .indigoDusk] {
            var card = m.card; card.themeID = theme.rawValue
            let files = PassAssembler.bundleFiles(spec: PassAssembler.makeSpec(card: card, teamIdentifier: "T", passTypeIdentifier: "p"), card: card)
            try put(files["artwork@3x.png"]!, "p4-artwork-\(theme)")
            try put(files["thumbnail@3x.png"]!, "p4-thumb-\(theme)")
            print("error-free note: bundle bytes", files.values.map(\.count).reduce(0, +))
        }
        let blank = AppModel(documents: documents.appendingPathComponent("b")); blank.startCard()
        blank.setPhoto(m.card.cardFrontPhoto!, .front, of: blank.card.id); blank.selectedTab = 2
        try shoot(ContentView(model: blank), "p5-front-only", pages: 1)
        try shoot(CropScreen(image: CardPhoto.upright(try scratch("table-front.jpg")), side: .front) { _ in }, "p6-crop", dark: true, pages: 1)
        try shoot(PhotographScreen(model: m, side: nil), "p7-no-camera", pages: 1)
        m.selectedTab = 2; m.card.themeID = PassTheme.savanna.rawValue; m.card.wearsPhoto = false
        try shoot(ContentView(model: m), "p8-theme-instead", pages: 2)
    }

    private func shoot(_ view: some View, _ name: String, dark: Bool = false, pages: Int = 4, then act: (() -> Void)? = nil) throws {
        for style in dark ? [UIUserInterfaceStyle.light, .dark] : [.light] {
            let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
            let window = UIWindow(windowScene: scene)
            window.overrideUserInterfaceStyle = style
            window.rootViewController = UIHostingController(rootView: view)
            window.makeKeyAndVisible()
            wait(0.8)
            if let act { act(); wait(1.5) }
            for page in 1...(style == .dark ? 1 : pages) {
                let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
                    window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
                }
                let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["PASS_RENDER_DIR"] ?? NSTemporaryDirectory())
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                try image.pngData()?.write(to: dir.appendingPathComponent("\(name)-\(style == .dark ? "dark" : "p\(page)").png"))
                guard let scroll = scrollView(in: window), page < pages, style == .light else { break }
                let last = max(0, scroll.contentSize.height + scroll.adjustedContentInset.bottom - scroll.bounds.height)
                if scroll.contentOffset.y >= last - 2 { break }
                scroll.setContentOffset(CGPoint(x: 0, y: min(last, scroll.contentOffset.y + scroll.bounds.height * 0.72)), animated: false)
                wait(0.5)
            }
            window.isHidden = true
        }
    }

    private func wait(_ s: TimeInterval) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }

    /// The visible form: the tallest vertical scroll view that is on screen.
    private func scrollView(in root: UIView) -> UIScrollView? {
        var found: [UIScrollView] = []
        func walk(_ v: UIView) {
            if v.isHidden || v.alpha < 0.01 { return }
            if let s = v as? UICollectionView, s.window != nil, s.bounds.height > 300 { found.append(s) }
            v.subviews.forEach(walk)
        }
        walk(root)
        return found.last
    }
}
