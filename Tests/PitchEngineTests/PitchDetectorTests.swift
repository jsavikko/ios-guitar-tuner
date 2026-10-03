import Foundation
import Testing
@testable import PitchEngine

struct PitchDetectorTests {
    static let guitar = ["E2", "A2", "D3", "G3", "B3", "E4"]
    static let guitalele = ["A2", "D3", "G3", "C4", "E4", "A4"]

    @Test(arguments: guitar + guitalele)
    func sineIsDetectedWithinOneCent(name: String) throws {
        let target = Note(name)!.frequency()
        let detector = PitchDetector(sampleRate: 48_000)
        let reading = try #require(detector.detect(Signal.sine(frequency: target)))
        #expect(abs(Pitch.cents(frequency: reading.frequency, target: target)) < 1, "\(name): \(reading.frequency) Hz vs \(target)")
        #expect(reading.clarity > 0.95)
    }

    @Test func detunedSinesTrackWithinOneCent() throws {
        let detector = PitchDetector(sampleRate: 48_000)
        let base = Note("E2")!.frequency()
        for offset in stride(from: -50.0, through: 50.0, by: 5.0) {
            let f = base * pow(2, offset / 1200)
            let reading = try #require(detector.detect(Signal.sine(frequency: f, phase: offset)))
            #expect(abs(Pitch.cents(frequency: reading.frequency, target: f)) < 1, "offset \(offset)")
        }
    }

    @Test func lowEHasNoOctaveError() throws {
        let detector = PitchDetector(sampleRate: 48_000)
        for phase in stride(from: 0.0, to: 6.0, by: 0.5) {
            let reading = try #require(detector.detect(Signal.sine(frequency: 82.41, phase: phase)))
            #expect(abs(reading.frequency - 82.41) < 0.2, "phase \(phase): \(reading.frequency)")
        }
    }

    @Test func worksAt44100() throws {
        let detector = PitchDetector(sampleRate: 44_100)
        let reading = try #require(detector.detect(Signal.sine(frequency: 110, sampleRate: 44_100)))
        #expect(abs(Pitch.cents(frequency: reading.frequency, target: 110)) < 1)
    }

    @Test func usesLatestWindowOfLongerInput() throws {
        let detector = PitchDetector(sampleRate: 48_000)
        let input = Signal.sine(frequency: 220, count: 2048) + Signal.sine(frequency: 110, count: 4096)
        let reading = try #require(detector.detect(input))
        #expect(abs(reading.frequency - 110) < 0.2)
    }

    @Test func silenceAndShortInputGiveNil() {
        let detector = PitchDetector(sampleRate: 48_000)
        #expect(detector.detect([Float](repeating: 0, count: 4096)) == nil)
        #expect(detector.detect(Signal.sine(frequency: 110, count: 1000)) == nil)
    }

    @Test func searchRangeExcludesOutOfRangePitch() {
        let detector = PitchDetector(sampleRate: 48_000)
        // 2 kHz is above the search range; nothing in range should look periodic enough at high clarity.
        let reading = detector.detect(Signal.sine(frequency: 2000), minFrequency: 60, maxFrequency: 1400)
        #expect(reading == nil || reading!.clarity < 0.9 || reading!.frequency <= 1400)
    }
}
