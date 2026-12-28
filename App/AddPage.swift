import SwiftUI
import TunerCore

/// Last pager page (DESIGN.md §2.2).
struct AddPage: View {
    let store: InstrumentStore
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
            Spacer(minLength: 0)
            card
            Spacer(minLength: 0)
            if !quickAdd.isEmpty { quickAddSection }
        }
        .padding(.horizontal, Metrics.sideMargin)
        .padding(.bottom, 12)
    }

    private var card: some View {
        ContentUnavailableView {
            Label("Add an instrument", systemImage: "plus")
        } description: {
            Text("Pick one from the library. Instruments with the same tuning share a tuner page, so your swipe stays short.")
        } actions: {
            Button("Browse instruments", action: onBrowse).prominentButton()
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var quickAddSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("QUICK ADD").font(TunerFont.overline).tracking(0.96).accessibilityAddTraits(.isHeader)
            FlowLayout(spacing: 8, alignment: .leading) {
                ForEach(quickAdd) { instrument in
                    Button(instrument.quickAddLabel ?? instrument.name, systemImage: "plus") { try? store.add(instrument.id) }
                    .buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.large)
                    .accessibilityLabel("Add \(instrument.name)")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 8)
    }
}
