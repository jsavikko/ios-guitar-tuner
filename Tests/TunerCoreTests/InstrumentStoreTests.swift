import PitchEngine
import SwiftData
import Testing
@testable import TunerCore

@MainActor
struct InstrumentStoreTests {
    func makeStore(container: ModelContainer? = nil) throws -> (InstrumentStore, ModelContainer) {
        let container = try container ?? InstrumentStore.makeContainer(inMemory: true)
        return (try InstrumentStore(container: container, library: .bundled()), container)
    }

    @Test func firstLaunchSeedsTheFourDefaultInstruments() throws {
        let (store, _) = try makeStore()
        #expect(store.instruments.map(\.id) == ["classical-guitar", "steel-acoustic", "electric-guitar", "guitalele"])
        #expect(store.pages.map(\.name) == ["Guitar", "Guitalele"])
    }

    @Test func dataSurvivesRelaunchAndDoesNotReseed() throws {
        let (first, container) = try makeStore()
        try first.remove("guitalele")
        try first.add("bass-4")
        let (second, _) = try makeStore(container: container)
        #expect(second.instruments.map(\.id) == ["classical-guitar", "steel-acoustic", "electric-guitar", "bass-4"])
    }

    @Test func removingEverythingStaysEmpty() throws {
        let (store, container) = try makeStore()
        for i in store.instruments { try store.remove(i.id) }
        #expect(store.pages.isEmpty)
        #expect(try makeStore(container: container).0.instruments.isEmpty)
    }

    // M3 gate, through the store.
    @Test func gateGuitaleleAddsAPageElectricDoesNot() throws {
        let (store, _) = try makeStore()
        for i in store.instruments { try store.remove(i.id) }
        try store.add("classical-guitar")
        try store.add("electric-guitar")
        #expect(store.pages.count == 1)
        try store.add("guitalele")
        #expect(store.pages.count == 2)
    }

    @Test func retuningMovesInstrumentAndRestoreMergesBack() throws {
        let (store, _) = try makeStore()
        let dropD = Tuning(name: "Drop D", strings: ["D2", "A2", "D3", "G3", "B3", "E4"].map { Note($0)! })
        try store.setTuning(dropD, for: "electric-guitar")
        #expect(store.pages.map(\.name) == ["Guitar", "Electric", "Guitalele"])
        #expect(store.pages[1].tuning.name == "Drop D")
        try store.setTuning(nil, for: "electric-guitar")
        #expect(store.pages.map(\.name) == ["Guitar", "Guitalele"])
    }

    @Test func addIsIdempotentAndIgnoresUnknownIDs() throws {
        let (store, _) = try makeStore()
        try store.add("guitalele")
        try store.add("nope")
        #expect(store.instruments.count == 4)
    }

    @Test func groupingToggleSplitsPages() throws {
        let (store, _) = try makeStore()
        try store.update { $0.groupIdenticalTunings = false }
        #expect(store.pages.count == 4)
        try store.update { $0.groupIdenticalTunings = true }
        #expect(store.pages.count == 2)
    }

    @Test func pageOrderPersists() throws {
        let (store, container) = try makeStore()
        let ids = store.pages.map(\.id)
        try store.setPageOrder(ids.reversed())
        #expect(store.pages.map(\.name) == ["Guitalele", "Guitar"])
        #expect(try makeStore(container: container).0.pages.map(\.name) == ["Guitalele", "Guitar"])
    }

    @Test func launchPageFollowsLastUsedSetting() throws {
        let (store, _) = try makeStore()
        let guitalele = store.pages[1].id
        try store.setLastPage(guitalele)
        #expect(store.launchPageIndex == 1)
        try store.update { $0.openLastUsedPage = false }
        #expect(store.launchPageIndex == 0)
        try store.update { $0.openLastUsedPage = true; $0.lastPageID = "gone" }
        #expect(store.launchPageIndex == 0)
    }

    @Test func settingsDefaults() throws {
        let (store, _) = try makeStore()
        #expect(store.settings.groupIdenticalTunings)
        #expect(!store.settings.followWhatIPlay)
        #expect(store.settings.openLastUsedPage)
        #expect(store.settings.referenceA4 == 440)
    }

    @Test func groupingNoteReflectsStore() throws {
        let (store, _) = try makeStore()
        #expect(store.groupingNote(for: store.library["electric-guitar"]!) == .sharesPage(others: 2))
        #expect(store.groupingNote(for: store.library["mandolin"]!) == .wouldAddNewPage)
    }

    @Test func referenceA4IsClampedAndPersisted() throws {
        let (store, container) = try makeStore()
        try store.update { $0.referenceA4 = 432 }
        #expect(store.settings.referenceA4 == 432)
        try store.update { $0.referenceA4 = 400 }
        #expect(store.settings.referenceA4 == 432)
        try store.update { $0.referenceA4 = 500 }
        #expect(store.settings.referenceA4 == 446)
        #expect(try makeStore(container: container).0.settings.referenceA4 == 446)
    }

    @Test func keepScreenOnDefaultsOnAndPersists() throws {
        let (store, container) = try makeStore()
        #expect(store.settings.keepScreenOn)
        try store.update { $0.keepScreenOn = false }
        #expect(try makeStore(container: container).0.settings.keepScreenOn == false)
    }
}
