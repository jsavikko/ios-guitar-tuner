import Foundation
import PitchEngine
import Testing
@testable import TunerCore

struct TunerLogicTests {
    static let guitar = ["E2", "A2", "D3", "G3", "B3", "E4"].map { Note($0)! }
    func logic() -> TunerLogic { TunerLogic(strings: Self.guitar) }
    func hz(_ name: String, cents: Double = 0) -> Double { Note(name)!.frequency() * pow(2, cents / 1200) }

    @Test func stateBoundaries() {
        #expect(TuneState(cents: -3) == .inTune)
        #expect(TuneState(cents: 3) == .inTune)
        #expect(TuneState(cents: -3.01) == .flat)
        #expect(TuneState(cents: 3.01) == .sharp)
    }

    @Test func autoFollowsNearestString() {
        var l = logic()
        let d = l.update(frequency: hz("D3", cents: -14))
        #expect(d.targetIndex == 2)
        #expect(l.selectedIndex == 2)
        #expect(d.state == .flat)
        #expect(abs(d.cents! + 14) < 1e-6)
        #expect(l.update(frequency: hz("B3", cents: 20)).targetIndex == 4)
    }

    @Test func manualNeverChangesSelection() {
        var l = logic()
        l.setMode(.manual)
        l.selectString(0)
        let d = l.update(frequency: hz("A2"))
        #expect(d.targetIndex == 0)
        #expect(l.selectedIndex == 0)
        #expect(d.state == .sharp)   // A2 against E2 is +500 cents
    }

    @Test func noSignalHasNoCents() {
        var l = logic()
        let d = l.update(frequency: nil)
        #expect(d.state == .noSignal)
        #expect(d.cents == nil)
        #expect(d.frequency == nil)
    }

    @Test func tunedMarkerPersistsUntilReset() {
        var l = logic()
        _ = l.update(frequency: hz("G3", cents: 1))
        _ = l.update(frequency: nil)
        _ = l.update(frequency: hz("E2", cents: 30))
        #expect(l.tunedIndices == [3])
        l.resetSession()
        #expect(l.tunedIndices.isEmpty)
    }

    @Test func hapticFiresOnceUntilReading_leavesZone() {
        var l = logic()
        #expect(l.update(frequency: hz("E2", cents: 10)).enteredInTune == false)
        #expect(l.update(frequency: hz("E2", cents: 2)).enteredInTune == true)
        #expect(l.update(frequency: hz("E2", cents: 0)).enteredInTune == false)
        // Jitter across the ±3 edge does not re-fire.
        #expect(l.update(frequency: hz("E2", cents: 4)).enteredInTune == false)
        #expect(l.update(frequency: hz("E2", cents: 2.5)).enteredInTune == false)
        // Clearly leaving re-arms it.
        _ = l.update(frequency: hz("E2", cents: 12))
        #expect(l.update(frequency: hz("E2", cents: 1)).enteredInTune == true)
    }

    @Test func hapticRearmsAfterSignalLoss() {
        var l = logic()
        #expect(l.update(frequency: hz("A2")).enteredInTune)
        _ = l.update(frequency: nil)
        #expect(l.update(frequency: hz("A2")).enteredInTune)
    }

    @Test func referenceA4Changes() {
        var l = TunerLogic(strings: Self.guitar, referenceA4: 432)
        let d = l.update(frequency: Note("A2")!.frequency(referenceA4: 432))
        #expect(d.targetIndex == 1)
        #expect(abs(d.cents!) < 1e-6)
        #expect(abs(d.targetFrequency - 108) < 1e-9)
    }

    @Test func searchRangeCoversStrings() {
        let r = logic().searchRange
        #expect(r.lowerBound < 82.41 && r.upperBound > 329.63)
    }
}
