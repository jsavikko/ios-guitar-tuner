import SwiftUI

// Tokens from docs/DESIGN.md §1, with light and dark variants in Assets.xcassets (dark mapping: DESIGN.md §5, adjusted
// where a contrast check failed). `tunerInTuneText` is the green to use for text, lighter than the fill in dark mode.
extension Color {
    static let tunerBackground = Color("tunerBackground")
    static let tunerInk = Color("tunerInk")
    static let tunerInTune = Color("tunerInTune")
    /// Needle, head and status icon for flat/sharp; reaches 3:1 on the light background.
    static let tunerOffPitchGraphic = Color("tunerOffPitchGraphic")
    static let tunerInTuneText = Color("tunerInTuneText")
    static let tunerSurface = Color("tunerSurface")
    static let tunerTickMinor = Color("tunerTickMinor")
    static let tunerTextSecondary = Color("tunerTextSecondary")
    static let tunerTextTertiary = Color("tunerTextTertiary")
    static let tunerInactive = Color("tunerInactive")
    static let tunerInTuneBand = Color("tunerInTuneBand")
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

    static let noteDisplay = manrope(120, .medium, relativeTo: .largeTitle)
    static let title = manrope(24, .medium, relativeTo: .title2)
    static let button = manrope(15, .bold, relativeTo: .subheadline)
    static let octave = manrope(32, .medium, relativeTo: .title)
    static let centsValue = manrope(20, .bold, relativeTo: .title3)
    static let freqLine = manrope(15, .regular, relativeTo: .subheadline)
    static let hint = manrope(14, .regular, relativeTo: .footnote)
    static let overline = manrope(12, .bold, relativeTo: .caption)
    static let meterLabel = manrope(12, .bold, relativeTo: .caption2)
    static let stringNote = manrope(18, .bold, relativeTo: .headline)
    static let stringNumber = manrope(11, .bold, relativeTo: .caption2)
    static let chip = manrope(13, .regular, relativeTo: .footnote)
}

enum Metrics {
    static let sideMargin: CGFloat = 20
    static let radiusSmall: CGFloat = 4
}
