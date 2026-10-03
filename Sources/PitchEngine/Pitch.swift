import Foundation

/// Equal-temperament maths. Frequencies are always computed from a note and an A4 reference, never hard-coded.
public enum Pitch {
    public static let defaultReferenceA4 = 440.0

    /// Frequency of a note given as semitones relative to A4 (A4 = 0, C4 = −9, E2 = −29).
    public static func frequency(semitonesFromA4 n: Double, referenceA4: Double = defaultReferenceA4) -> Double {
        referenceA4 * pow(2, n / 12)
    }

    /// Signed distance from `target` to `frequency` in cents. Positive = sharp.
    public static func cents(frequency: Double, target: Double) -> Double {
        1200 * log2(frequency / target)
    }
}

/// A note name plus octave, e.g. E2.
public struct Note: Hashable, Sendable, CustomStringConvertible {
    public static let names = ["C", "C♯", "D", "D♯", "E", "F", "F♯", "G", "G♯", "A", "A♯", "B"]

    /// Pitch class 0 (C) … 11 (B).
    public let pitchClass: Int
    public let octave: Int

    public init(pitchClass: Int, octave: Int) {
        self.pitchClass = pitchClass
        self.octave = octave
    }

    /// Parses "E2", "C#4", "C♯4", "Bb3".
    public init?(_ string: String) {
        var chars = Array(string)
        guard let letter = chars.first, let base = ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11][String(letter)] else { return nil }
        chars.removeFirst()
        var pc = base
        while let c = chars.first, "#♯b♭".contains(c) {
            pc += (c == "#" || c == "♯") ? 1 : -1
            chars.removeFirst()
        }
        guard let octave = Int(String(chars)) else { return nil }
        self.init(pitchClass: ((pc % 12) + 12) % 12, octave: octave + (pc < 0 ? -1 : 0) + (pc > 11 ? 1 : 0))
    }

    /// Semitones relative to A4.
    public var semitonesFromA4: Int { (octave - 4) * 12 + pitchClass - 9 }

    public func frequency(referenceA4: Double = Pitch.defaultReferenceA4) -> Double {
        Pitch.frequency(semitonesFromA4: Double(semitonesFromA4), referenceA4: referenceA4)
    }

    public var description: String { "\(Note.names[pitchClass])\(octave)" }

    /// Nearest equal-tempered note to a frequency.
    public static func nearest(to frequency: Double, referenceA4: Double = Pitch.defaultReferenceA4) -> Note {
        let n = Int((12 * log2(frequency / referenceA4)).rounded())
        let fromC0 = n + 9 + 4 * 12
        return Note(pitchClass: ((fromC0 % 12) + 12) % 12, octave: Int((Double(fromC0) / 12).rounded(.down)))
    }
}

extension Note: Codable {
    public init(from decoder: Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        guard let note = Note(text) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Invalid note name: \(text)"))
        }
        self = note
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}
