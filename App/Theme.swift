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

/// System text styles for the tuner's own content, so Dynamic Type and Bold Text work as in the standard controls.
/// The 120 pt note has no text style; it scales through `@ScaledMetric` in `TunerView`.
enum TunerFont {
    static let octave = Font.largeTitle.weight(.medium)
    static let centsValue = Font.title3.bold()
    static let freqLine = Font.subheadline
    static let hint = Font.subheadline
    static let meterLabel = Font.caption.bold()
    static let stringNote = Font.headline.weight(.bold)
    static let stringNumber = Font.caption2.bold()
    static let chip = Font.footnote
}

enum Metrics {
    static let sideMargin: CGFloat = 20
    static let radiusSmall: CGFloat = 4
}
