import PitchEngine
import SwiftUI
import TunerCore
import UIKit

struct TunerView: View {
    let page: TunerPage
    let engine: TunerEngine
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    /// The note's line box carries air above and below the glyph; the trim scales with the note so it stays right at large sizes.
    @ScaledMetric(relativeTo: .largeTitle) private var noteTrim: CGFloat = 1

    var body: some View {
        let d = engine.display(for: page.id) ?? TunerLogic(strings: page.tuning.strings).idleDisplay
        // Normal sizes: the reading area stretches to fill the screen. When large text no longer fits, scroll instead of clipping.
        ViewThatFits(in: .vertical) {
            content(d, stretching: true)
            ScrollView { content(d, stretching: false) }.scrollBounceBehavior(.basedOnSize)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility5)   // every size the system offers; the layout reflows below
        .foregroundStyle(Color.tunerInk)
    }

    @ViewBuilder
    private func content(_ d: TunerDisplay, stretching: Bool) -> some View {
        if verticalSizeClass == .compact { landscapeContent(d) } else { portraitContent(d, stretching: stretching) }
    }

    /// Landscape (height is scarce): reading area on the left, strings and controls on the right.
    private func landscapeContent(_ d: TunerDisplay) -> some View {
        VStack(spacing: 10) {
            HStack(alignment: .top, spacing: 24) {
                reading(d, stretching: false)
                VStack(spacing: 14) {
                    chips
                    stringsSection(d)
                    controls
                    Text(TunerText.modeHint(engine.mode(for: page.id)))
                        .font(TunerFont.chip).foregroundStyle(Color.tunerTextSecondary).multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.horizontal, Metrics.sideMargin)
        .padding(.bottom, 12)
    }

    private func portraitContent(_ d: TunerDisplay, stretching: Bool) -> some View {
        VStack(spacing: 14) {
            chips
            reading(d, stretching: stretching)
            stringsSection(d)
            controls
            Text(TunerText.modeHint(engine.mode(for: page.id)))
                .font(TunerFont.chip).foregroundStyle(Color.tunerTextSecondary).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, Metrics.sideMargin)
        .padding(.bottom, 12)
    }

    private var chips: some View {
        FlowLayout(spacing: 8) {
            ForEach(page.instruments) { instrument in
                Text(instrument.shortName).font(TunerFont.chip)
                    .padding(.horizontal, 12).padding(.vertical, 4).frame(minHeight: 28)
                    .background(Capsule().fill(Color.tunerSurface))
            }
        }
    }

    // MARK: Reading area

    private func reading(_ d: TunerDisplay, stretching: Bool) -> some View {
        VStack(spacing: 14) {
            VStack(spacing: 14) {
                statusLabel(d.state)
                HStack(alignment: .top, spacing: 2) {
                    Text(Note.names[d.targetNote.pitchClass])
                        .font(TunerFont.noteDisplay).tracking(-2.4)
                        .lineLimit(1).minimumScaleFactor(0.5)
                    Text(String(d.targetNote.octave))
                        .font(TunerFont.octave).foregroundStyle(Color.tunerTextSecondary).padding(.top, 14 * noteTrim)
                }
                // Manrope's 120 pt line box carries ~20 pt of air above and below the glyph; trim it to match the design's gaps.
                .padding(.top, -24 * noteTrim).padding(.bottom, -20 * noteTrim)
                .opacity(d.state == .noSignal ? 0.35 : 1)
                // With no microphone there is nothing to measure; leave room for the explanation instead.
                if engine.captureIssue == nil {
                    Text(TunerText.frequencyLine(frequency: d.frequency, target: d.targetFrequency))
                        .font(TunerFont.freqLine).monospacedDigit().foregroundStyle(Color.tunerTextSecondary)
                        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    MeterView(cents: d.cents, state: d.state)
                    Text(TunerText.cents(d.cents)).font(TunerFont.centsValue).monospacedDigit()
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Tuner")
            .accessibilityValue(engine.spokenValue(for: page.id))
            .accessibilityAddTraits(.updatesFrequently)

            if let issue = engine.captureIssue {
                captureIssue(issue)
            } else {
                Text(TunerText.hint(d.state))
                    .font(TunerFont.hint).foregroundStyle(Color.tunerTextSecondary).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxHeight: stretching ? .infinity : nil)
        .padding(.vertical, stretching ? 0 : 8)
    }

    /// Replaces the hint when the microphone isn't available: what happened, and what to do.
    private func captureIssue(_ message: String) -> some View {
        VStack(spacing: 10) {
            Text(message)
                .font(TunerFont.hint).foregroundStyle(Color.tunerInk).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if engine.needsSettings || engine.canRetry {
                Button {
                    if engine.needsSettings {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    } else {
                        engine.retryCapture()
                    }
                } label: {
                    Text(engine.needsSettings ? "Open Settings" : "Try again")
                }
                .prominentButton()
            }
        }
        .padding(.horizontal, 12)
        .accessibilityElement(children: .contain)
    }

    /// Status label. The icon always accompanies the text, so the state never relies on color.
    private func statusLabel(_ state: TuneState) -> some View {
        let inTune = state == .inTune
        return Label {
            Text(TunerText.status(state) ?? "In tune")
                .foregroundStyle(inTune ? Color.tunerInTuneText : Color.tunerInk)
        } icon: {
            // Flat: tune up; sharp: tune down.
            Image(systemName: inTune ? "checkmark.circle.fill" : state == .flat ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                .foregroundStyle(inTune ? Color.tunerInTune : Color.tunerOffPitchGraphic)
        }
        .font(.headline)
        .frame(minHeight: 32)
        .opacity(state == .noSignal ? 0 : 1)
        .accessibilityHidden(true)
    }

    // MARK: Strings

    private func stringsSection(_ d: TunerDisplay) -> some View {
        let strings = page.tuning.strings
        return VStack(spacing: 8) {
            let tunedText = TunerText.tunedCount(engine.tunedIndices(for: page.id).count, of: strings.count)
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text("STRINGS").font(TunerFont.overline).tracking(0.96).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Text(tunedText).font(TunerFont.chip).foregroundStyle(Color.tunerTextSecondary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("STRINGS").font(TunerFont.overline).tracking(0.96).accessibilityAddTraits(.isHeader)
                    Text(tunedText).font(TunerFont.chip).foregroundStyle(Color.tunerTextSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            // Six across at normal sizes; three per row once text is in the accessibility range, so labels keep their full size.
            let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: typeSize.isAccessibilitySize ? 3 : strings.count)
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(strings.indices, id: \.self) { i in
                    stringButton(i, note: strings[i], selected: d.targetIndex == i, tuned: engine.tunedIndices(for: page.id).contains(i), total: strings.count)
                }
            }
        }
    }

    private func stringButton(_ index: Int, note: Note, selected: Bool, tuned: Bool, total: Int) -> some View {
        let number = total - index   // lowest string = highest number
        return Button { engine.tapString(index, for: page.id) } label: {
            VStack(spacing: 4) {
                Text(note.description).font(TunerFont.stringNote)
                Text("\(number)").font(TunerFont.stringNumber).tracking(0.33)
                RoundedRectangle(cornerRadius: 2).fill(tuned ? Color.tunerInTuneText : .clear).frame(width: 16, height: 3)
            }
            .frame(maxWidth: .infinity).frame(minHeight: 64)
            .foregroundStyle(selected ? Color.tunerBackground : Color.tunerInk)
            .background(RoundedRectangle(cornerRadius: Metrics.radiusSmall).fill(selected ? Color.tunerInk : Color.tunerBackground))
            .overlay(RoundedRectangle(cornerRadius: Metrics.radiusSmall).stroke(Color.tunerInk, lineWidth: 1))
        }
        .buttonStyle(.plain)
        // Name starts with the visible text (note, then number) so Voice Control and VoiceOver agree (WCAG 2.5.3).
        .accessibilityLabel("\(note.description), string \(number)\(tuned ? ", in tune" : "")")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Controls

    private var controls: some View {
        // Side by side; stacked when large text leaves no room.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { modePicker; toneButton }
            VStack(spacing: 8) { modePicker; toneButton }
        }
    }

    private var modePicker: some View {
        Picker("String selection", selection: Binding(get: { engine.mode(for: page.id) },
                                                      set: { engine.setMode($0, for: page.id) })) {
            Text("Auto").tag(StringMode.auto)
            Text("Manual").tag(StringMode.manual)
        }
        .pickerStyle(.segmented)
    }

    @ViewBuilder
    private var toneButton: some View {
        let playing = engine.isTonePlaying(for: page.id)
        let button = Button { engine.toggleTone(for: page.id) } label: {
            Label(playing ? "Stop" : "Ref. tone", systemImage: playing ? "stop.fill" : "play.fill")
        }
        // The name contains the visible text ("Ref. tone" / "Stop"); Voice Control also accepts the spelled-out phrases.
        .accessibilityLabel(playing ? "Stop reference tone" : "Ref. tone")
        .accessibilityHint(playing ? "" : "Plays the note of the selected string.")
        .accessibilityInputLabels(playing ? ["Stop", "Stop reference tone"] : ["Ref. tone", "Reference tone", "Play reference tone"])
        if playing {
            button.prominentButton()
        } else {
            button.buttonStyle(.bordered).controlSize(.large)
        }
    }
}
