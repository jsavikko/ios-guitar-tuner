import Testing
@testable import PitchEngine

struct PitchTests {
    @Test func standardGuitarFrequencies() {
        let expected: [(String, Double)] = [
            ("E2", 82.41), ("A2", 110.00), ("D3", 146.83), ("G3", 196.00), ("B3", 246.94), ("E4", 329.63),
            ("C4", 261.63), ("A4", 440.00),
        ]
        for (name, hz) in expected {
            let f = Note(name)!.frequency()
            #expect(abs(f - hz) < 0.01, "\(name): \(f)")
        }
    }

    @Test func referenceA4ScalesAllNotes() {
        #expect(abs(Note("A4")!.frequency(referenceA4: 432) - 432) < 1e-9)
        #expect(abs(Note("A2")!.frequency(referenceA4: 432) - 108) < 1e-9)
    }

    @Test func parsingAndDescription() {
        #expect(Note("E2")?.description == "E2")
        #expect(Note("C#4") == Note("C♯4"))
        #expect(Note("Bb3") == Note("A#3"))
        #expect(Note("H2") == nil)
        #expect(Note("E") == nil)
    }

    @Test func nearestNote() {
        #expect(Note.nearest(to: 82.41) == Note("E2"))
        #expect(Note.nearest(to: 84) == Note("E2"))
        #expect(Note.nearest(to: 261.63) == Note("C4"))
    }

    @Test func centsMath() {
        #expect(abs(Pitch.cents(frequency: 440, target: 440)) < 1e-12)
        #expect(abs(Pitch.cents(frequency: 880, target: 440) - 1200) < 1e-9)
        #expect(Pitch.cents(frequency: 436, target: 440) < 0)
    }
}
