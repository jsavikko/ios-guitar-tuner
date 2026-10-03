#if DEBUG
import PitchEngine
import SwiftUI

/// Milestone 1 test harness: raw live readout of the pitch engine. Replaced by the real tuner UI in milestone 2.
@MainActor @Observable
final class HarnessModel {
    var state: AudioCaptureService.State = .idle
    var pitch: TrackedPitch?
    var referenceA4 = 440.0

    private let capture = AudioCaptureService()

    init() {
        capture.onPitch = { [weak self] pitch in
            Task { @MainActor in self?.pitch = pitch }
        }
        capture.onStateChange = { [weak self] state in
            Task { @MainActor in self?.state = state }
        }
    }

    func start() { Task { await capture.start() } }
    func stop() { capture.stop(); pitch = nil }

    var note: Note? { pitch.map { Note.nearest(to: $0.frequency, referenceA4: referenceA4) } }
    var cents: Double? {
        guard let pitch, let note else { return nil }
        return Pitch.cents(frequency: pitch.frequency, target: note.frequency(referenceA4: referenceA4))
    }
}

struct HarnessView: View {
    @State private var model = HarnessModel()

    var body: some View {
        VStack(spacing: 16) {
            Text(model.note?.description ?? "—").font(.system(size: 96, weight: .bold))
            Text(model.cents.map { String(format: "%+.1f ¢", $0).replacingOccurrences(of: "-", with: "−") } ?? "—")
                .font(.system(size: 36, weight: .medium).monospacedDigit())
            Text(model.pitch.map { String(format: "%.2f Hz · clarity %.2f", $0.frequency, $0.clarity) } ?? "Play a string.")
                .font(.body.monospacedDigit()).foregroundStyle(.secondary)
            Text(String(describing: model.state)).font(.footnote).foregroundStyle(.secondary)
        }
        .padding()
        .onAppear { model.start() }
        .onDisappear { model.stop() }
    }
}
#endif
