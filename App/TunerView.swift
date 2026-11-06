import PitchEngine
import SwiftUI
import TunerCore
import UIKit

struct TunerView: View {
    let page: TunerPage
    let engine: TunerEngine
    var onMyInstruments: () -> Void = {}
    var onSettings: () -> Void = {}

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    /// The note's line box carries air above and below the glyph; the trim scales with the note so it stays right at large sizes.
    @ScaledMetric(relativeTo: .largeTitle) private var noteTrim: CGFloat = 1

    private var tuningName: String { "\(page.tuning.name.uppercased()) · \(page.tuning.letters)" }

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
            topBar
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
            topBar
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

    // MARK: Top bar

    private var topBar: some View {
        HStack {
            iconButton("list.bullet", label: "My instruments", action: onMyInstruments)
            Spacer()
            VStack(spacing: 2) {
                Text(page.name).font(TunerFont.title).accessibilityAddTraits(.isHeader)
                // The tuning menu (chevron) arrives with alternate tunings in milestone 5; until then it's plain text.
                Text(tuningName).font(TunerFont.tuningMenu).tracking(0.72)
                    .foregroundStyle(Color.tunerTextSecondary)
            }
            Spacer()
            iconButton("slider.horizontal.3", label: "Tuner settings", action: onSettings)
        }
    }

    private func iconButton(_ symbol: String, label: String, action: @escaping () -> Void = {}) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 20, weight: .regular)).frame(width: 44, height: 44)
        }
        .accessibilityLabel(label)
    }

    private var chips: some View {
        FlowLayout(spacing: 8) {
            ForEach(page.instruments) { instrument in
                Text(instrument.shortName).font(TunerFont.chip)
                    .padding(.horizontal, 12).frame(height: 28)
                    .background(Capsule().fill(Color.tunerSurface))
            }
        }
    }

    // MARK: Reading area

    private func reading(_ d: TunerDisplay, stretching: Bool) -> some View {
        VStack(spacing: 14) {
            VStack(spacing: 14) {
                statusPill(d.state)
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
                        .font(TunerFont.button).tracking(0.3)
                        .padding(.horizontal, 20).frame(height: 44)
                        .foregroundStyle(Color.tunerBackground)
                        .background(RoundedRectangle(cornerRadius: Metrics.radiusSmall).fill(Color.tunerInk))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private func statusPill(_ state: TuneState) -> some View {
        let text = TunerText.status(state) ?? "In tune"
        // Differentiate Without Color: a glyph joins the label so the state also reads from shape.
        let glyph = state == .inTune ? "checkmark" : state == .flat ? "arrow.up" : "arrow.down"   // flat: tune up; sharp: tune down
        Label(text, systemImage: glyph).labelStyle(StatusLabelStyle(showGlyph: differentiateWithoutColor))
            .font(TunerFont.status).tracking(0.42)
            .foregroundStyle(state == .inTune ? Color.tunerOnInTune : Color.tunerOnOffPitch)
            .padding(.horizontal, 16).frame(height: 32)
            .background(Capsule().fill(state == .inTune ? Color.tunerInTune : Color.tunerOffPitch))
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
        HStack(spacing: 8) {
            HStack(spacing: 0) {
                segment("Auto", .auto)
                segment("Manual", .manual)
            }
            .overlay(RoundedRectangle(cornerRadius: Metrics.radiusSmall).stroke(Color.tunerInk, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: Metrics.radiusSmall))
            .accessibilityElement(children: .contain)
            .accessibilityLabel("String selection")
            toneButton
        }
        .frame(height: 44)
    }

    private var toneButton: some View {
        let playing = engine.isTonePlaying(for: page.id)
        return Button { engine.toggleTone(for: page.id) } label: {
            Label(playing ? "Stop" : "Ref. tone", systemImage: playing ? "stop.fill" : "play")
                .font(TunerFont.button).tracking(0.3)
                .padding(.horizontal, 16).frame(height: 44)
                .foregroundStyle(playing ? Color.tunerBackground : Color.tunerInk)
                .background(RoundedRectangle(cornerRadius: Metrics.radiusSmall).fill(playing ? Color.tunerInk : Color.clear))
                .overlay(RoundedRectangle(cornerRadius: Metrics.radiusSmall).stroke(Color.tunerInk, lineWidth: 1))
        }
        .buttonStyle(.plain)
        // The name contains the visible text ("Ref. tone" / "Stop"); Voice Control also accepts the spelled-out phrases.
        .accessibilityLabel(playing ? "Stop reference tone" : "Ref. tone")
        .accessibilityHint(playing ? "" : "Plays the note of the selected string.")
        .accessibilityInputLabels(playing ? ["Stop", "Stop reference tone"] : ["Ref. tone", "Reference tone", "Play reference tone"])
    }

    private func segment(_ title: String, _ mode: StringMode) -> some View {
        let selected = engine.mode(for: page.id) == mode
        return Button { engine.setMode(mode, for: page.id) } label: {
            Text(title).font(TunerFont.button).tracking(0.3)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .foregroundStyle(selected ? Color.tunerBackground : Color.tunerInk)
                .background(selected ? Color.tunerInk : Color.clear)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Status pill label: text alone normally, text plus a glyph when Differentiate Without Color is on.
private struct StatusLabelStyle: LabelStyle {
    let showGlyph: Bool
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            if showGlyph { configuration.icon.imageScale(.small) }
            configuration.title
        }
    }
}
