import SwiftUI
import UIKit

/// Nyuchi's colours, by the job they do. Every value comes from the generated
/// `MziziTokens.swift`; the Nyuchi brand pack maps the primary role to gold.
/// Text always uses a text role, never a raw accent (7:1 floor).
enum Brand {
    private typealias Light = MziziRoles.Light
    private typealias Dark = MziziRoles.Dark

    // Surfaces
    static let page = adaptive(Light.base, Dark.base)
    static let card = adaptive(Light.surface, Dark.surface)
    static let quietFill = adaptive(Light.container, Dark.container)
    static let hairline = adaptive(Light.border, Dark.border)
    static let controlBorder = adaptive(Light.borderControl, Dark.borderControl)

    // Text
    static let ink = adaptive(Light.textPrimary, Dark.textPrimary)
    static let neutralText = adaptive(Light.textSecondary, Dark.textSecondary)
    /// Examples inside empty fields: the faintest text that still reads.
    static let hint = adaptive(Light.textTertiary, Dark.textTertiary)
    static let accentText = adaptive(.mziziGoldLight, .mziziGoldDark)
    static let successText = adaptive(Light.statusSuccessText, Dark.statusSuccessText)
    static let warningText = adaptive(Light.statusWarningText, Dark.statusWarningText)
    static let errorText = adaptive(Light.destructiveText, Dark.destructiveText)

    /// Behind the system's white label on a swipe action, so one value.
    static let removeBackground = Light.destructiveText

    /// Gold container and the text on it. The export carries the pair under
    /// the warning role, which Mzizi maps to the gold family.
    static let container = adaptive(Light.statusWarningContainer, Dark.statusWarningContainer)
    static let onContainer = adaptive(Light.statusWarningOnContainer, Dark.statusWarningOnContainer)

    // Primary action: Nyuchi gold
    static let actionBackground = adaptive(.mziziGoldLight, .mziziGoldDark)
    static let actionLabel = adaptive(Light.primaryForeground, Dark.primaryForeground)

    private static func adaptive(_ light: Color, _ dark: Color) -> Color {
        let (light, dark) = (UIColor(light), UIColor(dark))
        return Color(UIColor { $0.userInterfaceStyle == .dark ? dark : light })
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

    /// "#RRGGBB", the form the generated Mzizi tokens use.
    init(hex: String) {
        self.init(hex: UInt32(hex.dropFirst(), radix: 16) ?? 0)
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
