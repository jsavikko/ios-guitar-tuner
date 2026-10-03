import PitchEngine
import Testing
@testable import TunerCore

struct TunerTextTests {
    @Test func centsUsesTrueMinusAndOneDecimal() {
        #expect(TunerText.cents(0.4) == "+0.4 cents")
        #expect(TunerText.cents(-14) == "−14.0 cents")
        #expect(TunerText.cents(-0.04) == "+0.0 cents")
        #expect(TunerText.cents(nil) == "—")
        #expect(!TunerText.cents(-3).contains("-"))
    }

    @Test func frequencyLine() {
        #expect(TunerText.frequencyLine(frequency: 82.43, target: 82.4069) == "82.43 Hz · target 82.41 Hz")
    }

    @Test func statusAndHints() {
        #expect(TunerText.status(.inTune) == "In tune")
        #expect(TunerText.status(.noSignal) == nil)
        #expect(TunerText.hint(.noSignal) == "Play a string.")
        #expect(TunerText.hint(.flat) == "Tighten the string to raise the pitch.")
    }

    @Test func accessibility() {
        #expect(TunerText.accessibilityValue(note: Note("E2")!, cents: 0.4, state: .inTune) == "E2, 0.4 cents sharp, in tune")
        #expect(TunerText.accessibilityValue(note: Note("E2")!, cents: -14, state: .flat) == "E2, 14.0 cents flat")
    }

    @Test func captureMessages() {
        #expect(TunerText.captureMessage(.running(sampleRate: 48_000)) == nil)
        #expect(TunerText.captureMessage(.idle) == nil)
        #expect(TunerText.captureMessage(.permissionDenied) == "Microphone access is off. Turn it on in Settings to tune.")
        #expect(TunerText.captureMessage(.interrupted)?.contains("interrupted") == true)
        #expect(TunerText.captureMessage(.failed("x")) == "Couldn't start the microphone. Try again.")
    }
}
