import Foundation
import Testing
@testable import PitchEngine

/// Synthetic stand-ins for recorded plucks. Real recordings should be added alongside these once captured on a device.
struct PluckFixtureTests {
    static let allStrings = Array(Set(PitchDetectorTests.guitar + PitchDetectorTests.guitalele)).sorted()

    private func assertWithinOneCent(_ samples: [Float], target: Double, _ label: String, sourceLocation: SourceLocation = #_sourceLocation) throws {
        let reading = try #require(PitchDetector(sampleRate: 48_000).detect(samples), Comment(rawValue: label), sourceLocation: sourceLocation)
        let cents = Pitch.cents(frequency: reading.frequency, target: target)
        #expect(abs(cents) < 1, "\(label): \(cents) cents (\(reading.frequency) Hz)", sourceLocation: sourceLocation)
    }

    @Test(arguments: allStrings)
    func richPluckWithinOneCent(name: String) throws {
        let f = Note(name)!.frequency()
        for start in [0.02, 0.1, 0.3, 0.8] {
            try assertWithinOneCent(Signal.pluck(frequency: f, start: start), target: f, "\(name) @\(start)s")
        }
    }

    /// Phone mics roll off the bass: the 2nd/3rd harmonics dominate the fundamental on low strings.
    @Test(arguments: ["E2", "A2", "D3"])
    func weakFundamentalHasNoOctaveError(name: String) throws {
        let f = Note(name)!.frequency()
        let partials = [0.15, 1, 0.9, 0.5, 0.4, 0.2, 0.1]
        for start in [0.02, 0.1, 0.5] {
            try assertWithinOneCent(Signal.pluck(frequency: f, start: start, partials: partials), target: f, "\(name) weak fundamental @\(start)s")
        }
    }

    @Test(arguments: allStrings)
    func noisyPluckWithinOneCent(name: String) throws {
        let f = Note(name)!.frequency()
        // ~ 20 dB SNR-ish against a 0.5 peak.
        try assertWithinOneCent(Signal.pluck(frequency: f, noise: 0.05, seed: 7), target: f, "\(name) noisy")
    }

    @Test func lowEDetunedByFiftyCentsEachWayHasNoOctaveError() throws {
        for cents in stride(from: -50.0, through: 50.0, by: 10.0) {
            let f = 82.41 * pow(2, cents / 1200)
            try assertWithinOneCent(Signal.pluck(frequency: f, partials: [0.2, 1, 0.8, 0.4]), target: f, "E2 \(cents)c")
        }
    }

    @Test func clarityIsLowForNoise() {
        var rng = Signal.LCG(state: 42)
        let noise = (0..<4096).map { _ in Float.random(in: -0.5...0.5, using: &rng) }
        let reading = PitchDetector(sampleRate: 48_000).detect(noise)
        #expect(reading == nil || reading!.clarity < 0.5, "clarity \(reading?.clarity ?? -1)")
    }
}
