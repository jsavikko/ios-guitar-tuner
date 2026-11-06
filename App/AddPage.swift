import SwiftUI
import TunerCore

/// Last pager page (DESIGN.md §2.2).
struct AddPage: View {
    let store: InstrumentStore
    var onMyInstruments: () -> Void
    var onBrowse: () -> Void

    private var quickAdd: [Instrument] {
        store.library.instruments.filter { $0.quickAddLabel != nil && !store.isAdded($0.id) }
    }

    var body: some View {
        // Scrolls instead of clipping when large text or landscape leaves too little height.
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
        .foregroundStyle(Color.tunerInk)
    }

    private var content: some View {
        VStack(spacing: 14) {
            topBar
            Spacer(minLength: 0)
            card
            Spacer(minLength: 0)
            if !quickAdd.isEmpty { quickAddSection }
        }
        .padding(.horizontal, Metrics.sideMargin)
        .padding(.bottom, 12)
    }

    private var topBar: some View {
        HStack {
            Button(action: onMyInstruments) {
                Image(systemName: "list.bullet").font(.system(size: 20)).frame(width: 44, height: 44)
            }
            .accessibilityLabel("My instruments")
            Spacer()
            Text("New page").font(TunerFont.title).accessibilityAddTraits(.isHeader)
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
    }

    private var card: some View {
        VStack(spacing: 16) {
            Image(systemName: "plus").font(.system(size: 32, weight: .regular))
                .frame(width: 72, height: 72)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.tunerSurface))
                .accessibilityHidden(true)
            Text("Add an instrument").font(TunerFont.title).accessibilityAddTraits(.isHeader)
            Text("Pick one from the library. Instruments with the same tuning share a tuner page, so your swipe stays short.")
                .font(TunerFont.manrope(16, .regular, relativeTo: .body)).lineSpacing(5)
                .foregroundStyle(Color.tunerTextSecondary).multilineTextAlignment(.center).frame(maxWidth: 280)
            Button(action: onBrowse) {
                Text("Browse instruments").font(TunerFont.manrope(16, .bold, relativeTo: .body))
                    .padding(.horizontal, 24).frame(height: 44)
                    .foregroundStyle(Color.tunerBackground)
                    .background(RoundedRectangle(cornerRadius: Metrics.radiusSmall).fill(Color.tunerInk))
            }
        }
        .padding(.vertical, 40).padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.tunerInactive, style: StrokeStyle(lineWidth: 2, dash: [6, 5])))
    }

    private var quickAddSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("QUICK ADD").font(TunerFont.overline).tracking(0.96).accessibilityAddTraits(.isHeader)
            FlowLayout(spacing: 8, alignment: .leading) {
                ForEach(quickAdd) { instrument in
                    Button { try? store.add(instrument.id) } label: {
                        Text(instrument.quickAddLabel ?? instrument.name).font(TunerFont.manrope(15, .regular, relativeTo: .subheadline))
                            .padding(.horizontal, 16).frame(height: 44)
                            .overlay(Capsule().stroke(Color.tunerInk, lineWidth: 1))
                    }
                    .accessibilityLabel("Add \(instrument.name)")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 8)
    }
}
