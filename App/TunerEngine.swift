import PitchEngine
import SwiftUI
import TunerCore
import UIKit

/// One microphone session shared by all tuner pages. Each page keeps its own tuning state, so tuned markers and
/// the selected string survive swiping away and back. Only the page being shown consumes pitch readings.
@MainActor @Observable
final class TunerEngine {
    private(set) var captureState: AudioCaptureService.State = .idle
    private var logics: [String: TunerLogic] = [:]
    private var displays: [String: TunerDisplay] = [:]
    /// VoiceOver text per page, refreshed at most once a second so it doesn't chatter (DESIGN.md §4).
    private var spoken: [String: String] = [:]
    @ObservationIgnored private var spokenAt: [String: ContinuousClock.Instant] = [:]
    @ObservationIgnored private var spokenState: [String: TuneState] = [:]
    private var activePageID: String?
    /// Page whose selected string is sounding as a reference tone, if any. Pitch detection pauses meanwhile.
    private(set) var tonePageID: String?

    @ObservationIgnored private let capture = AudioCaptureService()
    @ObservationIgnored private let tonePlayer = ReferenceTonePlayer()
    @ObservationIgnored private let haptic = UIImpactFeedbackGenerator(style: .light)
    @ObservationIgnored private var lastSignal: ContinuousClock.Instant?
    @ObservationIgnored private var lastPublish: ContinuousClock.Instant = .now - .seconds(1)

    /// Short dropouts (a decaying note dipping under the clarity gate) shouldn't flash "—".
    private static let holdTime: Duration = .milliseconds(350)
    private static let minPublishInterval: Duration = .milliseconds(33)

    init() {
        capture.onPitch = { [weak self] pitch in
            let frequency = pitch?.frequency
            Task { @MainActor in self?.receive(frequency: frequency) }
        }
        capture.onStateChange = { [weak self] state in
            Task { @MainActor in self?.captureState = state }
        }
    }

    // MARK: Pages

    /// Brings per-page state in line with the current pages. A page whose strings or A4 reference changed starts fresh.
    func sync(pages: [TunerPage], referenceA4: Double) {
        let ids = Set(pages.map(\.id))
        for id in logics.keys where !ids.contains(id) {
            logics[id] = nil
            displays[id] = nil
        }
        for page in pages {
            let existing = logics[page.id]
            if existing?.strings != page.tuning.strings || existing?.referenceA4 != referenceA4 {
                var logic = TunerLogic(strings: page.tuning.strings, referenceA4: referenceA4)
                if let mode = existing?.mode { logic.setMode(mode) }
                logics[page.id] = logic
                displays[page.id] = logic.idleDisplay
            }
        }
        if let tonePageID, logics[tonePageID] == nil { stopTone() }
        if let activePageID, logics[activePageID] == nil { setActive(pageID: nil) }
    }

    /// The page now on screen, or nil for the Add page (the microphone is released there).
    func setActive(pageID: String?) {
        if pageID != tonePageID { stopTone() }
        activePageID = pageID
        lastSignal = nil
        guard let pageID, let logic = logics[pageID] else {
            capture.stop()
            return
        }
        displays[pageID] = logic.idleDisplay
        capture.setSearchRange(logic.searchRange)
        startCapture()
    }

    func display(for pageID: String) -> TunerDisplay? { displays[pageID] }

    func spokenValue(for pageID: String) -> String {
        if let text = spoken[pageID] { return text }
        guard let d = displays[pageID] else { return "" }
        return TunerText.accessibilityValue(note: d.targetNote, cents: d.cents, state: d.state)
    }

    /// Updates the spoken value now if the state changed or a second has passed since the last update.
    private func refreshSpoken(_ id: String) {
        guard let d = displays[id] else { return }
        let now = ContinuousClock.now
        let changed = spokenState[id] != d.state
        if !changed, let last = spokenAt[id], now - last < .seconds(1) { return }
        spokenAt[id] = now
        spokenState[id] = d.state
        spoken[id] = TunerText.accessibilityValue(note: d.targetNote, cents: d.cents, state: d.state)
    }
    func mode(for pageID: String) -> StringMode { logics[pageID]?.mode ?? .auto }
    func tunedIndices(for pageID: String) -> Set<Int> { logics[pageID]?.tunedIndices ?? [] }

    func setMode(_ mode: StringMode, for pageID: String) {
        guard var logic = logics[pageID] else { return }
        logic.setMode(mode)
        displays[pageID] = logic.update(frequency: displays[pageID]?.frequency)
        logics[pageID] = logic
    }

    /// Tapping a string locks the page to it (Manual). A sounding reference tone follows the new string.
    func tapString(_ index: Int, for pageID: String) {
        guard var logic = logics[pageID] else { return }
        logic.setMode(.manual)
        logic.selectString(index)
        displays[pageID] = logic.update(frequency: nil)
        logics[pageID] = logic
        refreshSpoken(pageID)
        if tonePageID == pageID { tonePlayer.play(frequency: logic.frequency(ofString: index)) }
    }

    // MARK: Reference tone

    func isTonePlaying(for pageID: String) -> Bool { tonePageID == pageID }

    /// Starts or stops the reference tone for the page's selected string.
    func toggleTone(for pageID: String) {
        if tonePageID == pageID { return stopTone() }
        guard let logic = logics[pageID] else { return }
        tonePageID = pageID
        displays[pageID] = logic.idleDisplay
        tonePlayer.play(frequency: logic.frequency(ofString: logic.selectedIndex))
    }

    func stopTone() {
        guard tonePageID != nil else { return }
        tonePageID = nil
        tonePlayer.stop()
    }

    // MARK: Capture

    private func startCapture() {
        #if DEBUG
        // `-demoHz 84.5` feeds a fixed frequency instead of the microphone, for screenshots in the simulator.
        if let demo = UserDefaults.standard.string(forKey: "demoHz").flatMap(Double.init) {
            receive(frequency: demo)
            return
        }
        #endif
        haptic.prepare()
        Task { await capture.start() }
    }

    func stop() {
        stopTone()
        capture.stop()
    }

    private func receive(frequency: Double?) {
        guard let id = activePageID, tonePageID == nil, var logic = logics[id] else { return }
        let now = ContinuousClock.now
        if let frequency {
            lastSignal = now
            guard now - lastPublish >= Self.minPublishInterval else { return }
            lastPublish = now
            let next = logic.update(frequency: frequency)
            logics[id] = logic
            if next.enteredInTune { haptic.impactOccurred() }
            displays[id] = next
            refreshSpoken(id)
        } else if lastSignal.map({ now - $0 > Self.holdTime }) ?? true {
            guard displays[id]?.state != .noSignal else { return }
            displays[id] = logic.update(frequency: nil)
            logics[id] = logic
            refreshSpoken(id)
        }
    }
}
