import SwiftUI

// Tokens from docs/DESIGN.md §1 and §6. Move to the asset catalog once dark mode is designed.
extension Color {
    static let tunerBackground = Color(hex: 0xFDFCFD)
    static let tunerInk = Color(hex: 0x0F0F0F)
    static let tunerInTune = Color(hex: 0x007A5E)
    static let tunerOffPitch = Color(hex: 0xFF8064)
    static let tunerSurface = Color(hex: 0xE1DCD7)
    static let tunerTickMinor = Color(hex: 0xC4B8AB)
    static let tunerTextSecondary = Color(hex: 0x505A5F)
    static let tunerTextTertiary = Color(hex: 0x3F474B)
    static let tunerInactive = Color(hex: 0x767676)
    static let tunerInTuneBand = Color(hex: 0x007A5E).opacity(0.14)

    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

enum TunerFont {
    /// Manrope when bundled and registered; SwiftUI falls back to the system font if the TTFs are missing.
    static func manrope(_ size: CGFloat, _ weight: Font.Weight = .regular, relativeTo style: Font.TextStyle? = .body) -> Font {
        let name: String
        switch weight {
        case .bold: name = "Manrope-Bold"
        case .medium: name = "Manrope-Medium"
        default: name = "Manrope-Regular"
        }
        if let style { return .custom(name, size: size, relativeTo: style) }
        return .custom(name, fixedSize: size)
    }

    static let noteDisplay = manrope(120, .medium, relativeTo: nil)
    static let octave = manrope(32, .medium, relativeTo: nil)
    static let title = manrope(24, .medium, relativeTo: .title2)
    static let centsValue = manrope(20, .bold, relativeTo: .title3)
    static let freqLine = manrope(15, .regular, relativeTo: .subheadline)
    static let status = manrope(14, .bold, relativeTo: .footnote)
    static let hint = manrope(14, .regular, relativeTo: .footnote)
    static let overline = manrope(12, .bold, relativeTo: .caption)
    static let tuningMenu = manrope(12, .bold, relativeTo: .caption)
    static let meterLabel = manrope(12, .bold, relativeTo: nil)
    static let stringNote = manrope(18, .bold, relativeTo: .headline)
    static let stringNumber = manrope(11, .bold, relativeTo: .caption2)
    static let button = manrope(15, .bold, relativeTo: .subheadline)
    static let chip = manrope(13, .regular, relativeTo: .footnote)
}

enum Metrics {
    static let sideMargin: CGFloat = 20
    static let radiusSmall: CGFloat = 4
}
