import Foundation
import PitchEngine

/// What the user swipes to. Derived from the user's instruments, never stored.
public struct TunerPage: Identifiable, Hashable, Sendable {
    /// Stable across launches: the tuning's pitch list when grouped, the instrument id when not.
    public var id: String
    public var name: String
    public var tuning: Tuning
    public var instruments: [Instrument]
}

public enum TunerPages {
    /// Builds pages from the user's instruments.
    /// - Parameters:
    ///   - grouping: when true, instruments merge only if every string pitch matches; when false, one page per instrument.
    ///   - order: previously saved page ids. Known ids keep that order; new pages go last in instrument order; stale ids are dropped.
    public static func build(from instruments: [Instrument], grouping: Bool = true, order: [String] = []) -> [TunerPage] {
        var pages: [TunerPage] = []
        var indexByID: [String: Int] = [:]
        for instrument in instruments {
            let id = grouping ? groupID(for: instrument.tuning) : instrument.id
            if let i = indexByID[id] {
                pages[i].instruments.append(instrument)
            } else {
                indexByID[id] = pages.count
                pages.append(TunerPage(id: id, name: "", tuning: instrument.tuning, instruments: [instrument]))
            }
        }
        for i in pages.indices { pages[i].name = name(for: pages[i].instruments) }

        let rank = Dictionary(order.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        return pages.enumerated()
            .sorted { a, b in
                switch (rank[a.element.id], rank[b.element.id]) {
                case let (x?, y?): x < y
                case (_?, nil): true
                case (nil, _?): false
                case (nil, nil): a.offset < b.offset
                }
            }
            .map(\.element)
    }

    public static func groupID(for tuning: Tuning) -> String {
        tuning.key.map(\.description).joined(separator: " ")
    }

    /// A group of guitars is "Guitar"; a single instrument uses its short name.
    static func name(for instruments: [Instrument]) -> String {
        guard instruments.count > 1 else { return instruments[0].shortName }
        let names = instruments.map(\.groupName)
        return names.allSatisfy { $0 == names[0] } ? names[0] : names.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }.joined(separator: " / ")
    }
}

/// The library row's live hint about what adding or removing an instrument does to the pages.
public enum GroupingNote: Equatable, Sendable {
    case sharesPage(others: Int)
    case ownPage
    case wouldJoinExisting
    case wouldAddNewPage

    public var text: String {
        switch self {
        case .sharesPage(let n): n == 1 ? "Shares a tuner page with 1 other" : "Shares a tuner page with \(n) others"
        case .ownPage: "Has its own tuner page"
        case .wouldJoinExisting: "Would join an existing tuner page"
        case .wouldAddNewPage: "Would add a new tuner page"
        }
    }

    public static func forInstrument(_ instrument: Instrument, added: [Instrument], grouping: Bool) -> GroupingNote {
        let isAdded = added.contains { $0.id == instrument.id }
        let sameTuning = added.filter { $0.id != instrument.id && $0.tuning.key == instrument.tuning.key }.count
        switch (isAdded, grouping, sameTuning) {
        case (true, true, let n) where n > 0: return .sharesPage(others: n)
        case (true, _, _): return .ownPage
        case (false, true, let n) where n > 0: return .wouldJoinExisting
        case (false, _, _): return .wouldAddNewPage
        }
    }
}
