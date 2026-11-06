import SwiftUI
import TunerCore

/// ±50 cent meter (DESIGN.md §2.1.3): 21 ticks, ±3 cent band, needle with head.
struct MeterView: View {
    var cents: Double?
    var state: TuneState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let height: CGFloat = 72

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                let width = geo.size.width
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.tunerInTuneBand)
                        .frame(width: width * 0.06, height: height)
                        .offset(x: width * 0.47)
                    Canvas { context, size in
                        for i in 0...20 {
                            let cents = -50 + i * 5
                            let h: CGFloat = cents == 0 ? 56 : (abs(cents) == 25 || abs(cents) == 50) ? 36 : 20
                            let x = size.width * CGFloat(i) / 20
                            let rect = CGRect(x: x - 1, y: size.height - h, width: 2, height: h)
                            context.fill(Path(roundedRect: rect, cornerRadius: 1), with: .color(cents == 0 ? .tunerInk : .tunerTickMinor))
                        }
                    }
                    needle(width: width)
                }
            }
            .frame(height: height)
            .accessibilityHidden(true)

            HStack {
                ForEach(["−50", "−25", "0", "+25", "+50"], id: \.self) { label in
                    Text(label).frame(maxWidth: .infinity, alignment: label == "−50" ? .leading : label == "+50" ? .trailing : .center)
                }
            }
            .font(TunerFont.meterLabel)
            .tracking(0.36)
            .foregroundStyle(Color.tunerTextSecondary)
            .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private func needle(width: CGFloat) -> some View {
        // No signal hides the whole needle: a bar left at the last position would read as a stale value.
        if let cents, state != .noSignal {
            let x = CGFloat((min(max(cents, -50), 50) + 50) / 100) * width
            let color: Color = state == .inTune ? .tunerInTuneText : .tunerOffPitchGraphic
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 4, height: height - 4).offset(y: 4)
                Circle().fill(color).frame(width: 16, height: 16)
            }
            .frame(width: 16, height: height, alignment: .top)
            .offset(x: x - 8)
            // Eased, never springy; none at all with Reduce Motion.
            .animation(reduceMotion ? nil : .timingCurve(0.2, 0, 0, 1, duration: 0.12), value: x)
        }
    }
}
