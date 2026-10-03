import Foundation
import Testing
@testable import PitchEngine

struct ToneGeneratorTests {
    func render(_ gen: inout ToneGenerator, _ count: Int) -> [Float] {
        var out = [Float](repeating: 0, count: count)
        out.withUnsafeMutableBufferPointer { gen.render(into: $0) }
        return out
    }

    @Test(arguments: ["E2", "A2", "E4", "A4"])
    func generatesTheRequestedPitch(name: String) throws {
        let target = Note(name)!.frequency()
        var gen = ToneGenerator(frequency: target)
        gen.setOn(true)
        _ = render(&gen, 4800)   // past the fade-in
        let reading = try #require(PitchDetector(sampleRate: 48_000).detect(render(&gen, 4096)))
        #expect(abs(Pitch.cents(frequency: reading.frequency, target: target)) < 0.5)
    }

    @Test func startsAndStopsWithoutClicks() {
        var gen = ToneGenerator(frequency: 220)
        #expect(gen.isSilent)
        gen.setOn(true)
        let start = render(&gen, 2000)
        #expect(abs(start[0]) < 0.01)
        gen.setOn(false)
        let stop = render(&gen, 2000)
        #expect(abs(stop.last!) == 0)
        #expect(gen.isSilent)
        // No sample-to-sample jump anywhere close to a full-scale click.
        let maxJump = zip(start + stop, (start + stop).dropFirst()).map { abs($1 - $0) }.max()!
        #expect(maxJump < 0.1)
    }

    @Test func retuningKeepsPhaseContinuity() {
        var gen = ToneGenerator(frequency: 110)
        gen.setOn(true)
        _ = render(&gen, 4800)
        let before = render(&gen, 1000)
        gen.frequency = 146.83
        let after = render(&gen, 1000)
        let jump = abs(after[0] - before.last!)
        #expect(jump < 0.1, "retune jumped by \(jump)")
    }

    @Test func amplitudeIsBounded() {
        var gen = ToneGenerator(frequency: 440, amplitude: 0.3)
        gen.setOn(true)
        #expect(render(&gen, 9600).map(abs).max()! <= 0.3 + 1e-6)
    }
}
