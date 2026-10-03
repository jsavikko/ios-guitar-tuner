import Foundation
import Testing
@testable import PitchEngine

struct PitchTrackerTests {
    private let silence = [Float](repeating: 0, count: 4096)

    @Test func silenceIsRejected() {
        let tracker = PitchTracker(sampleRate: 48_000)
        #expect(tracker.process(silence) == nil)
        let quiet = Signal.sine(frequency: 110, amplitude: 0.001)
        #expect(tracker.process(quiet) == nil)
    }

    @Test func steadyNoteConvergesWithinOneCent() throws {
        let tracker = PitchTracker(sampleRate: 48_000)
        let target = Note("A2")!.frequency()
        var last: TrackedPitch?
        for i in 0..<10 {
            last = tracker.process(Signal.pluck(frequency: target, start: 0.05 + Double(i) * 0.021))
        }
        let result = try #require(last)
        #expect(abs(Pitch.cents(frequency: result.frequency, target: target)) < 1)
    }

    @Test func singleOctaveGlitchIsRejectedByMedian() throws {
        let tracker = PitchTracker(sampleRate: 48_000)
        let f = 110.0
        for _ in 0..<4 { _ = tracker.process(Signal.sine(frequency: f)) }
        // One bad frame reading an octave up.
        let glitched = try #require(tracker.process(Signal.sine(frequency: 2 * f)))
        #expect(abs(Pitch.cents(frequency: glitched.frequency, target: f)) < 5)
    }

    @Test func newNoteSnapsInsteadOfGliding() throws {
        let tracker = PitchTracker(sampleRate: 48_000)
        for _ in 0..<6 { _ = tracker.process(Signal.sine(frequency: 110)) }
        var last: TrackedPitch?
        for _ in 0..<6 { last = tracker.process(Signal.sine(frequency: 146.83)) }
        let result = try #require(last)
        #expect(abs(Pitch.cents(frequency: result.frequency, target: 146.83)) < 1)
    }

    @Test func smoothingReducesJitter() throws {
        let tracker = PitchTracker(sampleRate: 48_000)
        var rng = Signal.LCG(state: 3)
        var rawDev = 0.0, smoothedDev = 0.0
        let f = 196.0
        for i in 0..<30 {
            let jitter = Double.random(in: -4...4, using: &rng)
            let input = Signal.sine(frequency: f * pow(2, jitter / 1200))
            guard let out = tracker.process(input), i >= 8 else { continue }
            rawDev = max(rawDev, abs(Pitch.cents(frequency: out.rawFrequency, target: f)))
            smoothedDev = max(smoothedDev, abs(Pitch.cents(frequency: out.frequency, target: f)))
        }
        #expect(smoothedDev < rawDev)
    }

    @Test func historyResetsAfterSilence() throws {
        let tracker = PitchTracker(sampleRate: 48_000)
        for _ in 0..<6 { _ = tracker.process(Signal.sine(frequency: 110)) }
        for _ in 0..<4 { #expect(tracker.process(silence) == nil) }
        // The first frame of a new note must not be dragged by the old one.
        let first = try #require(tracker.process(Signal.sine(frequency: 164.81)))
        #expect(abs(Pitch.cents(frequency: first.frequency, target: 164.81)) < 1)
    }

    @Test func noiseIsRejected() {
        let tracker = PitchTracker(sampleRate: 48_000)
        var rng = Signal.LCG(state: 9)
        let noise = (0..<4096).map { _ in Float.random(in: -0.5...0.5, using: &rng) }
        #expect(tracker.process(noise) == nil)
    }
}
