import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

/// Semantic colour tokens. Use these, never raw hex values, in views.
enum AppColor {
    static let background = Color(hex: 0x070A09)
    static let backgroundGlow = Color(hex: 0x0F2B20)
    static let surface = Color(hex: 0x131A17)
    static let surfaceRaised = Color(hex: 0x1B2420)
    static let border = Color(hex: 0x26312C)

    static let accentPrimary = Color(hex: 0xD2F25A)
    static let accentSecondary = Color(hex: 0x3B8CFF)
    static let accentEnergy = Color(hex: 0xFF6B3D)
    static let accentFat = Color(hex: 0xB58CFF)
    static let danger = Color(hex: 0xFF4D5E)

    static let textPrimary = Color(hex: 0xF3F6F4)
    static let textSecondary = Color(hex: 0x9AA7A1)
    static let textTertiary = Color(hex: 0x5C6964)

    static let paper = Color(hex: 0xF4F4EF)
    static let ink = Color(hex: 0x101311)
    /// Text colour on top of accentPrimary.
    static let onAccent = Color(hex: 0x0B1008)
}

enum Spacing {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
}

enum Radius {
    static let input: CGFloat = 12
    static let card: CGFloat = 20
    static let bar: CGFloat = 28
}

enum AppFont {
    static let title = Font.system(size: 28, weight: .bold)
    static let heading = Font.system(size: 20, weight: .bold)
    static let body = Font.system(size: 15)
    static let caption = Font.system(size: 12)
    static func number(_ size: CGFloat) -> Font { .system(size: size, weight: .bold, design: .rounded) }
}
