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
        VStack(spacing: 0) {
            Capsule().fill(Color.tunerTickMinor).frame(width: 36, height: 5).padding(.top, 8).accessibilityHidden(true)
            HStack {
                Text("Settings").font(TunerFont.title).accessibilityAddTraits(.isHeader)
                Spacer()
                Button { dismiss() } label: {
                    Text("Done").font(TunerFont.manrope(16, .bold, relativeTo: .body)).underline(true).frame(minWidth: 44, minHeight: 44)
                }
            }
            .padding(.horizontal, Metrics.sideMargin).padding(.top, 8)

            ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("A4 REFERENCE").font(TunerFont.overline).tracking(0.96).accessibilityAddTraits(.isHeader)
                HStack(spacing: 12) {
                    stepButton("minus", label: "Lower A4 reference", enabled: reference > range.lowerBound) { set(reference - 1) }
                    Text("\(Int(reference)) Hz").font(TunerFont.manrope(32, .medium, relativeTo: .largeTitle)).monospacedDigit()
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel("A4 reference")
                        .accessibilityValue("\(Int(reference)) hertz")
                    stepButton("plus", label: "Raise A4 reference", enabled: reference < range.upperBound) { set(reference + 1) }
                }
                Text("The pitch of the A above middle C. Every string target is computed from it. Standard is 440 Hz; range \(Int(range.lowerBound))–\(Int(range.upperBound)) Hz.")
                    .font(TunerFont.manrope(13, .regular, relativeTo: .footnote)).lineSpacing(3).foregroundStyle(Color.tunerTextSecondary)
                if reference != Pitch.defaultReferenceA4 {
                    Button { set(Pitch.defaultReferenceA4) } label: {
                        Text("Reset to 440 Hz").font(TunerFont.button).tracking(0.3)
                            .padding(.horizontal, 16).frame(height: 44)
                            .overlay(RoundedRectangle(cornerRadius: Metrics.radiusSmall).stroke(Color.tunerInk, lineWidth: 1))
                    }
                }
                Text("SCREEN").font(TunerFont.overline).tracking(0.96).padding(.top, 12).accessibilityAddTraits(.isHeader)
                Toggle(isOn: Binding(get: { store.settings.keepScreenOn },
                                     set: { value in try? store.update { $0.keepScreenOn = value } })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Keep screen on while tuning").font(TunerFont.manrope(16, .bold, relativeTo: .body))
                        Text("Stops the screen from locking while a tuner page is open. It locks as usual after 5 minutes without sound.")
                            .font(TunerFont.manrope(13, .regular, relativeTo: .footnote)).lineSpacing(3)
                            .foregroundStyle(Color.tunerTextSecondary)
                    }
                }
                .tint(Color.tunerInTune)
            }
            .padding(Metrics.sideMargin)
            }
        }
        .foregroundStyle(Color.tunerInk)
        .background(Color.tunerBackground.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.hidden)
    }

    private func set(_ value: Double) { try? store.update { $0.referenceA4 = value } }

    private func stepButton(_ symbol: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 18, weight: .bold)).frame(width: 56, height: 56)
                .overlay(RoundedRectangle(cornerRadius: Metrics.radiusSmall).stroke(Color.tunerInk, lineWidth: 1))
        }
        .disabled(!enabled).opacity(enabled ? 1 : 0.35)
        .accessibilityLabel(label)
    }
}
