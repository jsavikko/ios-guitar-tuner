import PitchEngine
import SwiftUI
import TunerCore
import UIKit

@MainActor @Observable
final class TunerViewModel {
    private(set) var display: TunerDisplay
    private(set) var logic: TunerLogic
    private(set) var captureState: AudioCaptureService.State = .idle

    private let capture = AudioCaptureService()
    private let haptic = UIImpactFeedbackGenerator(style: .light)
    private var lastSignal: ContinuousClock.Instant?
    private var lastPublish: ContinuousClock.Instant = .now - .seconds(1)

    /// Short dropouts (a decaying note dipping under the clarity gate) shouldn't flash "—".
    private static let holdTime: Duration = .milliseconds(350)
    private static let minPublishInterval: Duration = .milliseconds(33)

    init(strings: [Note]) {
        let logic = TunerLogic(strings: strings)
        display = logic.idleDisplay
        self.logic = logic
        capture.setSearchRange(logic.searchRange)
        capture.onPitch = { [weak self] pitch in
            let frequency = pitch?.frequency
            Task { @MainActor in self?.receive(frequency: frequency) }
        }
        capture.onStateChange = { [weak self] state in
            Task { @MainActor in self?.captureState = state }
        }
    }

    func start() {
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

    func stop() { capture.stop() }

    var mode: StringMode { logic.mode }
    var tunedIndices: Set<Int> { logic.tunedIndices }

    func setMode(_ mode: StringMode) {
        logic.setMode(mode)
        display = logic.update(frequency: display.frequency)
    }

    /// Tapping a string locks the tuner to it (Manual).
    func tapString(_ index: Int) {
        logic.setMode(.manual)
        logic.selectString(index)
        display = logic.update(frequency: nil)
    }

    private func receive(frequency: Double?) {
        let now = ContinuousClock.now
        if let frequency {
            lastSignal = now
            guard now - lastPublish >= Self.minPublishInterval else { return }
            lastPublish = now
            let next = logic.update(frequency: frequency)
            if next.enteredInTune { haptic.impactOccurred() }
            withAnimation(.timingCurve(0.2, 0, 0, 1, duration: 0.12)) { display = next }
        } else if lastSignal.map({ now - $0 > Self.holdTime }) ?? true {
            guard display.state != .noSignal else { return }
            display = logic.update(frequency: nil)
        }
    }
}
