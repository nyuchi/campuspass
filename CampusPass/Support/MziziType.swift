import CoreText
import SwiftUI
import UIKit

/// Mzizi's type: Noto Serif for screen titles, Noto Sans for everything else.
/// Every size scales with the reader's text size, and none starts under the
/// 14-point minimum. The fonts ship with the app, cut down to Latin letters;
/// any other script falls back to the iPhone's own font.
enum MziziType: String, CaseIterable {
    case regular = "NotoSans-Regular"
    case medium = "NotoSans-Medium"
    case semibold = "NotoSans-SemiBold"
    case serif = "NotoSerif-SemiBold"

    /// Makes the fonts available and gives the system bars Mzizi's titles.
    /// Call it once, before the first screen draws.
    @MainActor static func install() {
        for face in allCases {
            guard let url = Bundle.main.url(forResource: face.rawValue, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        let ink = UIColor(Brand.ink)
        let bar = UINavigationBar.appearance()
        bar.largeTitleTextAttributes = [.font: uiFont(.serif, 35, .largeTitle), .foregroundColor: ink]
        bar.titleTextAttributes = [.font: uiFont(.semibold, 17, .headline), .foregroundColor: ink]
    }

    private static func uiFont(_ face: MziziType, _ size: CGFloat, _ style: UIFont.TextStyle) -> UIFont {
        let font = UIFont(name: face.rawValue, size: size) ?? .preferredFont(forTextStyle: style)
        // Bars don't grow with their title, so titles stop where Apple's do.
        return UIFontMetrics(forTextStyle: style).scaledFont(for: font, maximumPointSize: size * 1.5)
    }

    fileprivate func font(_ size: CGFloat, _ style: Font.TextStyle) -> Font {
        .custom(rawValue, size: size, relativeTo: style)
    }
}

extension Font {
    /// Name of the app, a holder's name (21).
    static let mzTitle = MziziType.semibold.font(21, .title3)
    /// Section headers and buttons (17).
    static let mzHeading = MziziType.semibold.font(17, .headline)
    /// Body text and fields (17).
    static let mzBody = MziziType.regular.font(17, .body)
    /// The first line of a row (17).
    static let mzRow = MziziType.medium.font(17, .body)
    /// Supporting text (15).
    static let mzNote = MziziType.regular.font(15, .subheadline)
    /// A field's label and other short labels (15).
    static let mzLabel = MziziType.medium.font(15, .subheadline)
    /// A short label that stands out (15).
    static let mzStrong = MziziType.semibold.font(15, .subheadline)
}
