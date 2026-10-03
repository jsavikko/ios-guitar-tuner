import Foundation
import PitchEngine

/// Copy and number formatting from DESIGN.md. Keep strings here so views never hard-code them.
public enum TunerText {
    /// "+0.4 cents", "−14.0 cents" (true minus sign), "—" without a reading.
    public static func cents(_ value: Double?) -> String {
        guard let value else { return "—" }
        return "\(signed(value)) cents"
    }

    /// "+0.4" / "−14.0" / "+0.0": one decimal, never "-0.0".
    public static func signed(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10
        let magnitude = String(format: "%.1f", abs(rounded))
        return (rounded < 0 ? "−" : "+") + magnitude
    }

    /// "82.43 Hz · target 82.41 Hz"
    public static func frequencyLine(frequency: Double?, target: Double) -> String {
        let t = String(format: "%.2f", target)
        guard let frequency else { return "— Hz · target \(t) Hz" }
        return "\(String(format: "%.2f", frequency)) Hz · target \(t) Hz"
    }

    public static func status(_ state: TuneState) -> String? {
        switch state {
        case .noSignal: nil
        case .flat: "Flat"
        case .inTune: "In tune"
        case .sharp: "Sharp"
        }
    }

    public static func hint(_ state: TuneState) -> String {
        switch state {
        case .noSignal: "Play a string."
        case .inTune: "Hold steady. You are within ±3 cents."
        case .flat: "Tighten the string to raise the pitch."
        case .sharp: "Loosen the string to lower the pitch."
        }
    }

    public static func modeHint(_ mode: StringMode) -> String {
        switch mode {
        case .auto: "Auto picks the string closest to what you play."
        case .manual: "Locked to the selected string. Tap another to switch."
        }
    }

    /// Message for a microphone problem, or nil when capture is fine (or not started).
    public static func captureMessage(_ state: AudioCaptureService.State) -> String? {
        switch state {
        case .idle, .running: nil
        case .permissionDenied: "Microphone access is off. Turn it on in Settings to tune."
        case .interrupted: "Audio was interrupted. Tuning resumes when it ends."
        case .failed: "Couldn't start the microphone. Try again."
        }
    }

    public static func tunedCount(_ tuned: Int, of total: Int) -> String { "\(tuned) of \(total) in tune" }

    /// Combined VoiceOver value, e.g. "E2, 0.4 cents sharp, in tune".
    public static func accessibilityValue(note: Note, cents: Double?, state: TuneState) -> String {
        guard let cents, state != .noSignal else { return "\(note), no signal" }
        let amount = String(format: "%.1f", abs(cents))
        switch state {
        case .inTune: return "\(note), \(amount) cents \(cents < 0 ? "flat" : "sharp"), in tune"
        case .flat: return "\(note), \(amount) cents flat"
        case .sharp: return "\(note), \(amount) cents sharp"
        case .noSignal: return "\(note), no signal"
        }
    }
}
