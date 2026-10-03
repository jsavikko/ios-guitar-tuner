import PitchEngine
import SwiftUI
import TunerCore

struct TunerView: View {
    @State private var model: TunerViewModel
    private let pageName = "Guitar"
    private let tuningName = "STANDARD · E A D G B E"
    private let instruments = ["Classical (nylon)", "Steel-string", "Electric"]

    init(strings: [Note]) {
        _model = State(initialValue: TunerViewModel(strings: strings))
    }

    var body: some View {
        let d = model.display
        VStack(spacing: 14) {
            topBar
            chips
            reading(d)
            stringsSection(d)
            controls
            Text(TunerText.modeHint(model.mode))
                .font(TunerFont.chip).foregroundStyle(Color.tunerTextSecondary).multilineTextAlignment(.center)
        }
        .padding(.horizontal, Metrics.sideMargin)
        .padding(.bottom, 12)
        .background(Color.tunerBackground.ignoresSafeArea())
        .foregroundStyle(Color.tunerInk)
        .onAppear { model.start() }
        .onDisappear { model.stop() }
    }

    // MARK: Top bar

    private var topBar: some View {
        HStack {
            iconButton("list.bullet", label: "My instruments")
            Spacer()
            VStack(spacing: 2) {
                Text(pageName).font(TunerFont.title)
                HStack(spacing: 4) {
                    Text(tuningName).font(TunerFont.tuningMenu).tracking(0.72)
                    Image(systemName: "chevron.down").font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(Color.tunerTextSecondary)
            }
            Spacer()
            iconButton("slider.horizontal.3", label: "Tuner settings")
        }
    }

    private func iconButton(_ symbol: String, label: String) -> some View {
        // Wired up in milestone 3 (My instruments) and 4 (settings).
        Button {} label: {
            Image(systemName: symbol).font(.system(size: 20, weight: .regular)).frame(width: 44, height: 44)
        }
        .accessibilityLabel(label)
    }

    private var chips: some View {
        HStack(spacing: 8) {
            ForEach(instruments, id: \.self) { name in
                Text(name).font(TunerFont.chip)
                    .padding(.horizontal, 12).frame(height: 28)
                    .background(Capsule().fill(Color.tunerSurface))
            }
        }
    }

    // MARK: Reading area

    private func reading(_ d: TunerDisplay) -> some View {
        VStack(spacing: 14) {
            statusPill(d.state)
            HStack(alignment: .top, spacing: 2) {
                Text(Note.names[d.targetNote.pitchClass])
                    .font(TunerFont.noteDisplay).tracking(-2.4)
                Text(String(d.targetNote.octave))
                    .font(TunerFont.octave).foregroundStyle(Color.tunerTextSecondary).padding(.top, 14)
            }
            // Manrope's 120 pt line box carries ~20 pt of air above and below the glyph; trim it to match the design's gaps.
            .padding(.top, -24).padding(.bottom, -20)
            .opacity(d.state == .noSignal ? 0.35 : 1)
            Text(TunerText.frequencyLine(frequency: d.frequency, target: d.targetFrequency))
                .font(TunerFont.freqLine).monospacedDigit().foregroundStyle(Color.tunerTextSecondary)
            MeterView(cents: d.cents, state: d.state)
            Text(TunerText.cents(d.cents)).font(TunerFont.centsValue).monospacedDigit()
            Text(TunerText.hint(d.state))
                .font(TunerFont.hint).foregroundStyle(Color.tunerTextSecondary).multilineTextAlignment(.center)
        }
        .frame(maxHeight: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tuner")
        .accessibilityValue(TunerText.accessibilityValue(note: d.targetNote, cents: d.cents, state: d.state))
    }

    @ViewBuilder
    private func statusPill(_ state: TuneState) -> some View {
        let text = TunerText.status(state) ?? "In tune"
        Text(text)
            .font(TunerFont.status).tracking(0.42)
            .foregroundStyle(state == .inTune ? Color.tunerBackground : Color.tunerInk)
            .padding(.horizontal, 16).frame(height: 32)
            .background(Capsule().fill(state == .inTune ? Color.tunerInTune : Color.tunerOffPitch))
            .opacity(state == .noSignal ? 0 : 1)
            .accessibilityHidden(true)
    }

    // MARK: Strings

    private func stringsSection(_ d: TunerDisplay) -> some View {
        let strings = model.logic.strings
        return VStack(spacing: 8) {
            HStack {
                Text("STRINGS").font(TunerFont.overline).tracking(0.96)
                Spacer()
                Text(TunerText.tunedCount(model.tunedIndices.count, of: strings.count))
                    .font(TunerFont.chip).foregroundStyle(Color.tunerTextSecondary)
            }
            HStack(spacing: 8) {
                ForEach(strings.indices, id: \.self) { i in
                    stringButton(i, note: strings[i], selected: d.targetIndex == i, tuned: model.tunedIndices.contains(i), total: strings.count)
                }
            }
        }
    }

    private func stringButton(_ index: Int, note: Note, selected: Bool, tuned: Bool, total: Int) -> some View {
        let number = total - index   // lowest string = highest number
        return Button { model.tapString(index) } label: {
            VStack(spacing: 4) {
                Text(note.description).font(TunerFont.stringNote)
                Text("\(number)").font(TunerFont.stringNumber).tracking(0.33)
                RoundedRectangle(cornerRadius: 2).fill(tuned ? Color.tunerInTune : .clear).frame(width: 16, height: 3)
            }
            .frame(maxWidth: .infinity).frame(height: 64)
            .foregroundStyle(selected ? Color.tunerBackground : Color.tunerInk)
            .background(RoundedRectangle(cornerRadius: Metrics.radiusSmall).fill(selected ? Color.tunerInk : Color.tunerBackground))
            .overlay(RoundedRectangle(cornerRadius: Metrics.radiusSmall).stroke(Color.tunerInk, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("String \(number), \(note.description)")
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
            // Reference tone lands in milestone 4.
            Label("Ref. tone", systemImage: "play").font(TunerFont.button).tracking(0.3)
                .padding(.horizontal, 16).frame(height: 44)
                .overlay(RoundedRectangle(cornerRadius: Metrics.radiusSmall).stroke(Color.tunerInk, lineWidth: 1))
                .opacity(0.35)
                .accessibilityLabel("Play reference tone")
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Not available yet")
        }
        .frame(height: 44)
    }

    private func segment(_ title: String, _ mode: StringMode) -> some View {
        let selected = model.mode == mode
        return Button { model.setMode(mode) } label: {
            Text(title).font(TunerFont.button).tracking(0.3)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .foregroundStyle(selected ? Color.tunerBackground : Color.tunerInk)
                .background(selected ? Color.tunerInk : Color.clear)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
