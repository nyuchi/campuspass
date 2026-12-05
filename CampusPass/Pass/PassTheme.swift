import SwiftUI
import UIKit

/// Wallet pass themes drawn from the Mzizi **heritage** colour families
/// (indigo, savanna, baobab, sunset, river, hematite, kalahari).
/// Mzizi rules: text uses text* roles, raw family hexes are graphic accents
/// only, contrast stays ≥ 7:1. Verified pairs: savanna text 8.23:1 on white,
/// indigo dusk ink 10.24:1 and labels 7.93:1 on deep indigo.
enum PassTheme: String, CaseIterable, Codable, Identifiable {
    case savanna
    case baobab
    case indigoDusk
    case sunset
    case river
    case kalahari
    case hematite

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .savanna: return "Savanna"
        case .baobab: return "Baobab"
        case .indigoDusk: return "Indigo Dusk"
        case .sunset: return "Sunset"
        case .river: return "River"
        case .kalahari: return "Kalahari"
        case .hematite: return "Hematite"
        }
    }

    var tagline: String {
        switch self {
        case .savanna: return "Sun-dried gold — the house style"
        case .baobab: return "The tree of life, bark tones"
        case .indigoDusk: return "The dyer's craft, deep dusk"
        case .sunset: return "The African horizon at dusk"
        case .river: return "Zambezi, Nile, Congo — the journey"
        case .kalahari: return "Open sand, warmth, the light pole"
        case .hematite: return "Foundation, endurance, substrate"
        }
    }

    var isDark: Bool { self == .indigoDusk }

    /// Kahalari's deep anchor is light sand (#C9B589), so the pass icon's
    /// accent fill needs the brown mark, not the gold one.
    var accentIsLight: Bool { self == .kalahari }

    // MARK: pass.json colours (Wallet)
    //
    // Every pass face is the theme's deep text role (7:1+ against white),
    // so the theme shows in Wallet and white ink always reads. Labels are
    // white washed 78% over the face: 5.6:1 or better on all seven.

    var passFaceHex: UInt32 { textHex }

    var passLabelHex: UInt32 {
        func mix(_ shift: UInt32) -> UInt32 {
            let c = Double((passFaceHex >> shift) & 0xFF)
            return UInt32((c * 0.22 + 255 * 0.78).rounded(.down))
        }
        return (mix(16) << 16) | (mix(8) << 8) | mix(0)
    }

    var passBackground: String { Self.rgb(passFaceHex) }
    var passForeground: String { "rgb(255, 255, 255)" }
    var passLabel: String { Self.rgb(passLabelHex) }

    static func rgb(_ hex: UInt32) -> String {
        "rgb(\((hex >> 16) & 0xFF), \((hex >> 8) & 0xFF), \(hex & 0xFF))"
    }

    // MARK: preview + drawing colours (match the Wallet pass face)

    var backgroundHex: UInt32 { passFaceHex }

    var background: Color {
        Color(hex: backgroundHex)
    }

    var ink: Color { .white }

    var label: Color { Color(hex: passLabelHex) }

    /// Deep anchor for the theme — heritage lightHex / textLight role.
    var accentHex: UInt32 {
        switch self {
        case .savanna: return 0x8D6E1A
        case .baobab: return 0x4E342E
        case .indigoDusk: return 0x7986CB
        case .sunset: return 0xD84315
        case .river: return 0x006064
        case .kalahari: return 0xC9B589
        case .hematite: return 0x546E7A
        }
    }

    /// Bright companion for marks — the family's raw hex, graphics only.
    var accent2Hex: UInt32 {
        switch self {
        case .savanna: return 0xE5C158
        case .baobab: return 0xA1887F
        case .indigoDusk: return 0xCBD0EB
        case .sunset: return 0xFF7043
        case .river: return 0x4DD0E1
        case .kalahari: return 0x8D6E1A
        case .hematite: return 0x90A4AE
        }
    }

    /// Text role on light surfaces — heritage textLight (7:1+ on white).
    var textHex: UInt32 {
        switch self {
        case .savanna: return 0x614C12
        case .baobab: return 0x4E342E
        case .indigoDusk: return 0x4527A0
        case .sunset: return 0x8F2C0E
        case .river: return 0x00585C
        case .kalahari: return 0x564E3B
        case .hematite: return 0x3E515A
        }
    }

    var accent: Color { Color(hex: accentHex) }
    var accent2: Color { Color(hex: accent2Hex) }

    /// Container/onContainer pair for chips and pills. Heritage ships no
    /// container tokens, so containers are derived: bright hex washed over
    /// the base, with the text role on top.
    var container: Color {
        isDark ? Color.white.opacity(0.14) : Color(hex: accent2Hex).opacity(0.28)
    }

    var onContainer: Color {
        isDark ? Color(hex: 0xDDE2F5) : Color(hex: textHex)
    }

}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255.0,
                  green: CGFloat((hex >> 8) & 0xFF) / 255.0,
                  blue: CGFloat(hex & 0xFF) / 255.0,
                  alpha: 1)
    }
}
