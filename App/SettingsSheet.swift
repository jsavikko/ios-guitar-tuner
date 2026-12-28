import PitchEngine
import SwiftUI
import TunerCore

/// Tuner settings. Today: the A4 reference pitch.
struct SettingsSheet: View {
    let store: InstrumentStore
    @Environment(\.dismiss) private var dismiss

    private var reference: Double { store.settings.referenceA4 }
    private var range: ClosedRange<Double> { TunerSettings.referenceA4Range }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Stepper(value: Binding(get: { reference }, set: set), in: range, step: 1) {
                        Text("\(Int(reference)) Hz").monospacedDigit()
                    }
                    .accessibilityLabel("A4 reference")
                    .accessibilityValue("\(Int(reference)) hertz")
                    if reference != Pitch.defaultReferenceA4 {
                        Button("Reset to 440 Hz") { set(Pitch.defaultReferenceA4) }
                            .buttonStyle(.bordered).controlSize(.large)
                    }
                } header: {
                    Text("A4 reference").secondaryText()
                } footer: {
                    Text("The pitch of the A above middle C. Every string target is computed from it. Standard is 440 Hz; range \(Int(range.lowerBound))–\(Int(range.upperBound)) Hz.").secondaryText()
                }
                Section {
                    Toggle(isOn: Binding(get: { store.settings.keepScreenOn },
                                         set: { value in try? store.update { $0.keepScreenOn = value } })) {
                        Text("Keep screen on while tuning")
                        Text("Stops the screen from locking while a tuner page is open. It locks as usual after 5 minutes without sound.").secondaryText()
                    }
                    .tint(Color.tunerInTune)
                } header: {
                    Text("Screen").secondaryText()
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { DoneButton { dismiss() } }
            }
        }
        .tint(Color.tunerInk)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        // Opaque: the see-through sheet material drops text below the contrast minimum.
        .presentationBackground(Color(.systemGroupedBackground))
    }

    private func set(_ value: Double) { try? store.update { $0.referenceA4 = value } }
}
