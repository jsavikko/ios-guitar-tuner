import PitchEngine
import Testing
@testable import TunerCore

struct TunerPageTests {
    let lib = try! InstrumentLibrary.bundled()

    func pages(_ ids: [String], grouping: Bool = true, order: [String] = []) -> [TunerPage] {
        TunerPages.build(from: ids.map { lib[$0]! }, grouping: grouping, order: order)
    }

    @Test func defaultInstrumentsMakeGuitarAndGuitalelePages() {
        let p = TunerPages.build(from: lib.defaultInstruments)
        #expect(p.map(\.name) == ["Guitar", "Guitalele"])
        #expect(p[0].instruments.map(\.shortName) == ["Classical (nylon)", "Steel-string", "Electric"])
    }

    // Milestone 3 gate: adding the guitalele creates a second page; adding electric does not.
    @Test func gateAddingGuitaleleCreatesPageButElectricDoesNot() {
        #expect(pages(["classical-guitar"]).count == 1)
        #expect(pages(["classical-guitar", "electric-guitar"]).count == 1)
        #expect(pages(["classical-guitar", "electric-guitar", "guitalele"]).count == 2)
    }

    @Test func singleInstrumentUsesShortName() {
        #expect(pages(["electric-guitar"])[0].name == "Electric")
        #expect(pages(["guitalele"])[0].name == "Guitalele")
    }

    @Test func retuningMovesInstrumentToItsOwnPage() {
        var instruments = ["classical-guitar", "electric-guitar"].map { lib[$0]! }
        instruments[1].tuning = Tuning(name: "Drop D", strings: ["D2", "A2", "D3", "G3", "B3", "E4"].map { Note($0)! })
        let p = TunerPages.build(from: instruments)
        #expect(p.map(\.name) == ["Classical (nylon)", "Electric"])
        // And back again: matching tuning merges automatically.
        instruments[1].tuning = lib["electric-guitar"]!.tuning
        #expect(TunerPages.build(from: instruments).count == 1)
    }

    @Test func oneStringDifferenceIsNotShared() {
        var a = lib["steel-acoustic"]!
        a.tuning.strings[5] = Note("D4")!
        #expect(TunerPages.build(from: [lib["electric-guitar"]!, a]).count == 2)
    }

    @Test func groupingOffGivesOnePagePerInstrument() {
        let p = pages(["classical-guitar", "steel-acoustic", "electric-guitar"], grouping: false)
        #expect(p.map(\.name) == ["Classical (nylon)", "Steel-string", "Electric"])
        #expect(Set(p.map(\.id)).count == 3)
    }

    @Test func savedOrderIsRespectedAndNewPagesGoLast() {
        let guitalele = TunerPages.groupID(for: lib["guitalele"]!.tuning)
        let p = pages(["classical-guitar", "guitalele", "bass-4"], order: [guitalele, "stale-id"])
        #expect(p.map(\.name) == ["Guitalele", "Classical (nylon)", "Bass"])
    }

    @Test func pageIDsAreStableAcrossMembershipChanges() {
        #expect(pages(["classical-guitar"])[0].id == pages(["classical-guitar", "electric-guitar"])[0].id)
    }

    @Test func mixedFamilyGroupNamesAreJoined() {
        var uke = lib["ukulele-soprano"]!
        uke.tuning = lib["classical-guitar"]!.tuning
        #expect(TunerPages.build(from: [lib["classical-guitar"]!, uke])[0].name == "Guitar / Ukulele")
    }

    // MARK: Library grouping notes

    @Test func groupingNotes() {
        let added = ["classical-guitar", "electric-guitar", "guitalele"].map { lib[$0]! }
        #expect(GroupingNote.forInstrument(lib["electric-guitar"]!, added: added, grouping: true) == .sharesPage(others: 1))
        #expect(GroupingNote.forInstrument(lib["guitalele"]!, added: added, grouping: true) == .ownPage)
        #expect(GroupingNote.forInstrument(lib["steel-acoustic"]!, added: added, grouping: true) == .wouldJoinExisting)
        #expect(GroupingNote.forInstrument(lib["bass-4"]!, added: added, grouping: true) == .wouldAddNewPage)
    }

    @Test func groupingNotesWhenGroupingIsOff() {
        let added = ["classical-guitar", "electric-guitar"].map { lib[$0]! }
        #expect(GroupingNote.forInstrument(lib["electric-guitar"]!, added: added, grouping: false) == .ownPage)
        #expect(GroupingNote.forInstrument(lib["steel-acoustic"]!, added: added, grouping: false) == .wouldAddNewPage)
    }

    @Test func groupingNoteText() {
        #expect(GroupingNote.sharesPage(others: 1).text == "Shares a tuner page with 1 other")
        #expect(GroupingNote.sharesPage(others: 2).text == "Shares a tuner page with 2 others")
    }
}
