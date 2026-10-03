import Foundation
import Observation
import PitchEngine
import SwiftData

@Model
public final class StoredInstrument {
    @Attribute(.unique) public var libraryID: String
    public var sortIndex: Int
    /// Note names (e.g. "D2") when the user retuned this instrument away from the library tuning.
    public var tuningOverride: [String]?
    public var tuningOverrideName: String?

    public init(libraryID: String, sortIndex: Int) {
        self.libraryID = libraryID
        self.sortIndex = sortIndex
    }
}

@Model
public final class StoredSettings {
    public var groupIdenticalTunings = true
    public var followWhatIPlay = false
    public var openLastUsedPage = true
    public var lastPageID: String?
    public var pageOrder: [String] = []
    public var referenceA4 = 440.0
    public var keepScreenOn = true

    public init() {}
}

public struct TunerSettings: Equatable, Sendable {
    public var groupIdenticalTunings = true
    /// Persisted only: jumping to the matching page is post-v1.
    public var followWhatIPlay = false
    public var openLastUsedPage = true
    public var lastPageID: String?
    public var pageOrder: [String] = []
    public var referenceA4 = Pitch.defaultReferenceA4
    /// Keep the screen from locking while a tuner page is listening.
    public var keepScreenOn = true

    /// Allowed A4 reference, in Hz.
    public static let referenceA4Range = 432.0...446.0
}

/// The user's instruments and settings (SwiftData) on top of the bundled library (JSON).
/// Holds in-memory copies so SwiftUI observes plain values; every mutation saves and refreshes them.
@MainActor @Observable
public final class InstrumentStore {
    public static let schema = Schema([StoredInstrument.self, StoredSettings.self])

    public let library: InstrumentLibrary
    public private(set) var instruments: [Instrument] = []
    public private(set) var settings = TunerSettings()

    @ObservationIgnored private let context: ModelContext
    /// A ModelContext does not keep its container alive, so the store does.
    @ObservationIgnored private let container: ModelContainer

    public static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        // Unique name per in-memory container: containers sharing the default name collide when tests run in parallel.
        let configuration = inMemory ? ModelConfiguration(UUID().uuidString, schema: schema, isStoredInMemoryOnly: true) : ModelConfiguration(schema: schema)
        return try ModelContainer(for: schema, configurations: configuration)
    }

    /// Seeds the default instruments on first launch only: removing everything later does not bring them back.
    public init(container: ModelContainer, library: InstrumentLibrary) throws {
        self.container = container
        let context = container.mainContext
        self.context = context
        self.library = library
        if try context.fetch(FetchDescriptor<StoredSettings>()).isEmpty {
            context.insert(StoredSettings())
            for (i, instrument) in library.defaultInstruments.enumerated() {
                context.insert(StoredInstrument(libraryID: instrument.id, sortIndex: i))
            }
            try context.save()
        }
        try refresh()
    }

    // MARK: Derived

    /// Tuner pages in the user's order.
    public var pages: [TunerPage] {
        TunerPages.build(from: instruments, grouping: settings.groupIdenticalTunings, order: settings.pageOrder)
    }

    public func isAdded(_ id: String) -> Bool { instruments.contains { $0.id == id } }

    public func groupingNote(for instrument: Instrument) -> GroupingNote {
        GroupingNote.forInstrument(instrument, added: instruments, grouping: settings.groupIdenticalTunings)
    }

    // MARK: Instruments

    public func add(_ libraryID: String) throws {
        guard library[libraryID] != nil, !isAdded(libraryID) else { return }
        context.insert(StoredInstrument(libraryID: libraryID, sortIndex: (instruments.count)))
        try save()
    }

    public func remove(_ libraryID: String) throws {
        for stored in try storedInstruments() where stored.libraryID == libraryID { context.delete(stored) }
        try save()
    }

    /// Retunes one instrument. Passing nil restores the library tuning. Its page changes automatically.
    public func setTuning(_ tuning: Tuning?, for libraryID: String) throws {
        guard let stored = try storedInstruments().first(where: { $0.libraryID == libraryID }) else { return }
        stored.tuningOverride = tuning?.strings.map(\.description)
        stored.tuningOverrideName = tuning?.name
        try save()
    }

    // MARK: Settings

    public func update(_ change: (inout TunerSettings) -> Void) throws {
        var next = settings
        change(&next)
        let stored = try storedSettings()
        stored.groupIdenticalTunings = next.groupIdenticalTunings
        stored.followWhatIPlay = next.followWhatIPlay
        stored.openLastUsedPage = next.openLastUsedPage
        stored.lastPageID = next.lastPageID
        stored.keepScreenOn = next.keepScreenOn
        stored.pageOrder = next.pageOrder
        stored.referenceA4 = min(max(next.referenceA4, TunerSettings.referenceA4Range.lowerBound), TunerSettings.referenceA4Range.upperBound)
        try save()
    }

    /// Persists a drag-reorder of pages.
    public func setPageOrder(_ ids: [String]) throws { try update { $0.pageOrder = ids } }

    public func setLastPage(_ id: String?) throws { try update { $0.lastPageID = id } }

    /// The page to show on launch: the last used one if the setting is on and it still exists, else the first.
    public var launchPageIndex: Int {
        guard settings.openLastUsedPage, let id = settings.lastPageID else { return 0 }
        return pages.firstIndex { $0.id == id } ?? 0
    }

    // MARK: Plumbing

    private func storedInstruments() throws -> [StoredInstrument] {
        try context.fetch(FetchDescriptor<StoredInstrument>(sortBy: [SortDescriptor(\.sortIndex)]))
    }

    private func storedSettings() throws -> StoredSettings {
        try context.fetch(FetchDescriptor<StoredSettings>()).first ?? { let s = StoredSettings(); context.insert(s); return s }()
    }

    private func save() throws {
        try context.save()
        try refresh()
    }

    private func refresh() throws {
        instruments = try storedInstruments().compactMap { stored in
            guard var instrument = library[stored.libraryID] else { return nil }   // dropped from the library: ignore
            if let names = stored.tuningOverride {
                let notes = names.compactMap(Note.init)
                if notes.count == names.count, !notes.isEmpty {
                    instrument.tuning = Tuning(name: stored.tuningOverrideName ?? "Custom", strings: notes)
                }
            }
            return instrument
        }
        let s = try storedSettings()
        settings = TunerSettings(groupIdenticalTunings: s.groupIdenticalTunings, followWhatIPlay: s.followWhatIPlay,
                                 openLastUsedPage: s.openLastUsedPage, lastPageID: s.lastPageID, pageOrder: s.pageOrder,
                                 referenceA4: s.referenceA4, keepScreenOn: s.keepScreenOn)
    }
}
