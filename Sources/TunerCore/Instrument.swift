import Foundation
import PitchEngine

/// Ordered string pitches as note + octave. Frequencies are always derived, never stored.
public struct Tuning: Codable, Hashable, Sendable {
    public var name: String
    public var strings: [Note]

    public init(name: String, strings: [Note]) {
        self.name = name
        self.strings = strings
    }

    /// Tuner pages merge on this: two tunings are the same page only if every string matches, in order.
    public var key: [Note] { strings }

    /// "E A D G B E": pitch letters without octaves, as shown under the page title.
    public var letters: String {
        strings.map { Note.names[$0.pitchClass] }.joined(separator: " ")
    }
}

/// What the user owns, or an entry in the bundled library.
public struct Instrument: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var name: String
    /// Name used on page titles and chips when the instrument stands alone.
    public var shortName: String
    public var family: String
    /// Library section header, e.g. "Guitars".
    public var section: String
    public var tuning: Tuning
    public var addedByDefault: Bool
    /// Label for the Add page's quick-add chips; nil = not offered there.
    public var quickAddLabel: String?
    /// Title of a shared page, e.g. "Guitar" for three guitars. Defaults to the capitalised family.
    public var groupName: String

    public init(id: String, name: String, shortName: String, family: String, section: String, tuning: Tuning,
                addedByDefault: Bool = false, quickAddLabel: String? = nil, groupName: String? = nil) {
        self.id = id
        self.name = name
        self.shortName = shortName
        self.family = family
        self.section = section
        self.tuning = tuning
        self.addedByDefault = addedByDefault
        self.quickAddLabel = quickAddLabel
        self.groupName = groupName ?? family.capitalized
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, shortName, family, section, tuning, addedByDefault, quickAddLabel, groupName
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try c.decode(String.self, forKey: .id),
            name: try c.decode(String.self, forKey: .name),
            shortName: try c.decode(String.self, forKey: .shortName),
            family: try c.decode(String.self, forKey: .family),
            section: try c.decode(String.self, forKey: .section),
            tuning: try c.decode(Tuning.self, forKey: .tuning),
            addedByDefault: try c.decodeIfPresent(Bool.self, forKey: .addedByDefault) ?? false,
            quickAddLabel: try c.decodeIfPresent(String.self, forKey: .quickAddLabel),
            groupName: try c.decodeIfPresent(String.self, forKey: .groupName)
        )
    }
}

/// The bundled instrument catalogue. New instruments are JSON-only.
public struct InstrumentLibrary: Sendable {
    public let instruments: [Instrument]

    public init(instruments: [Instrument]) {
        self.instruments = instruments
    }

    public init(jsonData: Data) throws {
        struct File: Decodable { var instruments: [Instrument] }
        self.init(instruments: try JSONDecoder().decode(File.self, from: jsonData).instruments)
    }

    public static func bundled() throws -> InstrumentLibrary {
        let url = Bundle.module.url(forResource: "library", withExtension: "json")!
        return try InstrumentLibrary(jsonData: Data(contentsOf: url))
    }

    public subscript(id: String) -> Instrument? { instruments.first { $0.id == id } }

    public var defaultInstruments: [Instrument] { instruments.filter(\.addedByDefault) }

    /// Section names in first-appearance order.
    public var sections: [String] {
        var seen = Set<String>()
        return instruments.map(\.section).filter { seen.insert($0).inserted }
    }
}
