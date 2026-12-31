import SwiftUI
import UIKit

// Tokens from docs/DESIGN.md §1. Neutrals are Apple's semantic colours, so they follow dark mode, sheets and Increase
// Contrast by themselves. Green, orange and grey text are in Assets.xcassets: the plain system ones are too faint in light
// mode. Run tools/check_contrast.py after changing any of them.
extension Color {
    static let tunerBackground = Color(uiColor: .systemBackground)
    static let tunerInk = Color(uiColor: .label)
    static let tunerSurface = Color(uiColor: .systemGray5)
    static let tunerTickMinor = Color(uiColor: .systemGray)
    static let tunerInTune = Color("tunerInTune")
    /// Needle, head and status icon for flat/sharp.
    static let tunerOffPitchGraphic = Color("tunerOffPitchGraphic")
    static let tunerTextSecondary = Color("tunerTextSecondary")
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
