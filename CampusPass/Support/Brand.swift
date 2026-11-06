import SwiftUI
import UIKit

/// Mzizi design tokens for Nyuchi (mineral: gold) — CampusPass by Nyuchi Tools.
/// Colours come from the Mzizi registry: gold family + semantic roles, each
/// with a light and dark variant. Text colours always come from text*/
/// onContainer* roles, never raw accent hexes (7:1 floor).
enum Brand {

    // Nyuchi gold mineral
    static let goldTextLight = Color(hex: 0x5D4037)     // textLight on base surface

    /// Ring for light "physical" pass cards sitting on dark app chrome.
    static let lightStone = Color(hex: 0xE7E5E0)

    // Semantic (Mzizi) — adaptive light/dark pairs
    static let hairline = adaptive(0xE7E5E0, 0x2A2927)   // border — warm stone
    static let neutralText = adaptive(0x55514B, 0xA09C93)
    static let ink = adaptive(0x1A1A17, 0xF5F2EA)        // primary text, warm in both modes
    static let successText = adaptive(0x004D40, 0x64FFDA)
    static let errorText = adaptive(0xB3261E, 0xF2B8B5)
    static let infoText = adaptive(0x0047AB, 0x00B0FF)
    static let warningText = adaptive(0x7A5C00, 0xFFD866)

    // Surfaces (Mzizi AAA refresh: white cards in light; warm stone cards in dark)
    static let surface = adaptive(0xFFFFFF, 0x1C1B18)    // cards / panels
    static let field = adaptive(0xFFFFFF, 0x100F0E)      // inputs — same as surface light

    /// Gold family, mode-aware: cream container in light, deep brown in dark.
    static let container = adaptive(0xFFF8E1, 0x332200)
    static let onContainer = adaptive(0x3E2723, 0xFFECB3)

    static var accentText: Color {
        Color(UIColor { $0.userInterfaceStyle == .dark
            ? UIColor(Brand.goldOnContainerDark)
            : UIColor(Brand.goldTextLight) })
    }

    /// Primary action — warm Nyuchi brown with white text (light) /
    /// deep brown with bright gold text (dark).
    static let actionBackground = adaptive(0x5D4037, 0x332200)
    static let actionLabel = adaptive(0xFFFFFF, 0xFFD740)

    private static let goldOnContainerDark = Color(hex: 0xFFECB3)

    private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: 1
        )
    }
}

/// The real Nyuchi icon mark. The file names name the theme they are FOR:
/// nyuchi-mark-dark.png is the GOLD mark (#FFD840) for dark surfaces, and
/// nyuchi-mark-light.png is the BROWN mark (#5D4037) for light surfaces.
enum NyuchiLogo {
    static func markImage(forDarkSurface: Bool) -> UIImage? {
        UIImage(named: forDarkSurface ? "nyuchi-mark-dark" : "nyuchi-mark-light")
    }
}
