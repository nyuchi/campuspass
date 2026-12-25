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

    func testDraw() throws {
        try shoot(ContentView(model: AppModel(documents: documents)), "a-first-launch", dark: true)
        let one = model([])
        for (tab, name) in ["cards", "save", "pass"].enumerated() {
            one.selectedTab = tab
            try shoot(ContentView(model: one), "b-one-\(name)", dark: tab != 1)
        }
        let many = model([("Riverside Library", .river, "Tariro Moyo"), ("Hilltop Gym", .sunset, "Tariro Moyo"), ("Sample Office", .hematite, "")])
        for (tab, name) in ["cards", "save", "pass"].enumerated() {
            many.selectedTab = tab
            try shoot(ContentView(model: many), "c-many-\(name)", dark: tab == 1)
            try shoot(ContentView(model: many).environment(\.dynamicTypeSize, .accessibility2), "d-large-\(name)", pages: 2)
        }
        many.startCard(); many.selectedTab = 1
        try shoot(ContentView(model: many), "e-new-card", pages: 1)
        many.open(many.cards[0].id); many.selectedTab = 0
        try shoot(ContentView(model: many), "f-remove", pages: 1) { many.cardToRemove = many.cards[1] }
        try shoot(SettingsView(certs: many.certs), "g-setup", dark: true)
        try shoot(NFCScreen(model: many, newCard: true), "h-chip", dark: true, pages: 1)
        try shoot(ScannerScreen(model: many, newCard: true), "i-scanner", pages: 1)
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
