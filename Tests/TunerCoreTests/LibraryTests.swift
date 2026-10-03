import Foundation
import PitchEngine
import Testing
@testable import TunerCore

struct LibraryTests {
    @Test func bundledLibraryLoadsWithAllInstruments() throws {
        let lib = try InstrumentLibrary.bundled()
        #expect(lib.instruments.count == 8)
        #expect(Set(lib.instruments.map(\.id)).count == 8)
        #expect(lib.sections == ["Guitars", "Other stringed"])
    }

    @Test func defaultsAreTheFourPlanInstruments() throws {
        let lib = try InstrumentLibrary.bundled()
        #expect(lib.defaultInstruments.map(\.id) == ["classical-guitar", "steel-acoustic", "electric-guitar", "guitalele"])
    }

    @Test func standardGuitarsShareATuningKeyAndGuitaleleDoesNot() throws {
        let lib = try InstrumentLibrary.bundled()
        #expect(lib["classical-guitar"]!.tuning.key == lib["electric-guitar"]!.tuning.key)
        #expect(lib["guitalele"]!.tuning.key != lib["electric-guitar"]!.tuning.key)
    }

    @Test func frequenciesMatchPlanTable() throws {
        let lib = try InstrumentLibrary.bundled()
        let hz = lib["guitalele"]!.tuning.strings.map { $0.frequency() }
        for (actual, expected) in zip(hz, [110.00, 146.83, 196.00, 261.63, 329.63, 440.00]) {
            #expect(abs(actual - expected) < 0.01)
        }
    }

    @Test func lettersLine() throws {
        let lib = try InstrumentLibrary.bundled()
        #expect(lib["electric-guitar"]!.tuning.letters == "E A D G B E")
        #expect(lib["guitalele"]!.tuning.letters == "A D G C E A")
    }

    @Test func newInstrumentIsPureData() throws {
        let json = #"{"instruments":[{"id":"x","name":"Banjo","shortName":"Banjo","family":"banjo","section":"Other stringed","tuning":{"name":"Open G","strings":["G4","D3","G3","B3","D4"]}}]}"#
        let lib = try InstrumentLibrary(jsonData: Data(json.utf8))
        #expect(lib.instruments[0].tuning.strings.count == 5)
        #expect(lib.instruments[0].addedByDefault == false)
    }

    @Test func invalidNoteIsRejected() {
        let json = #"{"instruments":[{"id":"x","name":"X","shortName":"X","family":"f","section":"s","tuning":{"name":"t","strings":["H9"]}}]}"#
        #expect(throws: (any Error).self) { try InstrumentLibrary(jsonData: Data(json.utf8)) }
    }

    @Test func noteRoundTripsThroughJSON() throws {
        let data = try JSONEncoder().encode([Note("C♯4")!, Note("E2")!])
        #expect(try JSONDecoder().decode([Note].self, from: data) == [Note("C#4")!, Note("E2")!])
    }
}
