import SwiftUI
import TunerCore

/// Full-screen modal (DESIGN.md §2.4): reorder pages, see who shares a page, switching preferences.
struct MyInstrumentsView: View {
    let store: InstrumentStore
    @Environment(\.dismiss) private var dismiss
    @State private var showLibrary = false
    @State private var draggedID: String?
    @State private var reordering = false

    var body: some View {
        let pages = store.pages
        VStack(spacing: 0) {
            topBar
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("TUNER PAGES · DRAG TO REORDER").font(TunerFont.overline).tracking(0.96).accessibilityAddTraits(.isHeader)
                    if pages.isEmpty {
                        Text("No instruments yet. Add one to get a tuner page.")
                            .font(TunerFont.hint).foregroundStyle(Color.tunerTextSecondary)
                    }
                    ForEach(pages) { page in card(page, in: pages) }
                    addButton
                    Text("SWITCHING").font(TunerFont.overline).tracking(0.96).padding(.top, 8).accessibilityAddTraits(.isHeader)
                    toggleRow("Group identical tunings", help: "Instruments that tune the same share one page.",
                              isOn: binding(\.groupIdenticalTunings))
                    // "Follow what I play" returns in milestone 6; the setting is stored already, so it stays out of the UI until then.
                    toggleRow("Open last used page", help: "Start where you left off.", isOn: binding(\.openLastUsedPage))
                }
                .padding(.horizontal, Metrics.sideMargin).padding(.bottom, 24)
            }
        }
        .foregroundStyle(Color.tunerInk)
        .background(Color.tunerBackground.ignoresSafeArea())
        .sheet(isPresented: $showLibrary) { LibrarySheet(store: store) }
        .accessibilityAction(.escape) { dismiss() }   // two-finger scrub closes the modal
    }

    private var topBar: some View {
        ZStack {
            Text("My instruments").font(TunerFont.title).accessibilityAddTraits(.isHeader)
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 20)).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Close")
                Spacer()
                // Button alternative to dragging (WCAG 2.5.7): shows Up/Down buttons on each card.
                if store.pages.count > 1 {
                    Button { reordering.toggle() } label: {
                        Text(reordering ? "Done" : "Reorder").font(TunerFont.manrope(16, .bold, relativeTo: .body)).underline(true)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                }
            }
        }
        .padding(.horizontal, Metrics.sideMargin - 10)
    }

    // MARK: Page cards

    private func card(_ page: TunerPage, in pages: [TunerPage]) -> some View {
        HStack(alignment: .top, spacing: 0) {
            if reordering, let i = pages.firstIndex(of: page) {
                VStack(spacing: 0) {
                    moveButton("chevron.up", label: "Move \(page.name) up", enabled: i > 0) { reorder(pages, from: i, to: i - 1) }
                    moveButton("chevron.down", label: "Move \(page.name) down", enabled: i < pages.count - 1) { reorder(pages, from: i, to: i + 1) }
                }
                .padding(.leading, -6).padding(.trailing, 4)
            } else {
                Image(systemName: "line.3.horizontal").font(.system(size: 20))
                    .foregroundStyle(Color.tunerTextSecondary).frame(width: 28, height: 24, alignment: .center)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(page.name).font(TunerFont.manrope(18, .bold, relativeTo: .headline))
                    Spacer()
                    Text(page.tuning.letters).font(TunerFont.overline).tracking(0.48).foregroundStyle(Color.tunerTextTertiary)
                }
                FlowLayout(spacing: 6, alignment: .leading) {
                    ForEach(page.instruments) { instrument in
                        Text(instrument.shortName).font(TunerFont.chip)
                            .padding(.horizontal, 10).frame(height: 26)
                            .background(Capsule().fill(Color.tunerBackground))
                    }
                }
            }
        }
        .padding(.top, 12).padding(.trailing, 16).padding(.bottom, 12).padding(.leading, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.tunerSurface))
        .opacity(draggedID == page.id ? 0.5 : 1)
        .draggable(page.id) {
            Text(page.name).font(TunerFont.manrope(16, .bold)).padding(12)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.tunerSurface))
                .onAppear { draggedID = page.id }
        }
        .dropDestination(for: String.self) { items, _ in
            defer { draggedID = nil }
            guard let moved = items.first else { return false }
            move(moved, onto: page.id, in: pages)
            return true
        }
        // In reorder mode the Up/Down buttons must stay individually reachable.
        .accessibilityElement(children: reordering ? .contain : .combine)
        .accessibilityLabel("\(page.name), \(page.instruments.map(\.shortName).joined(separator: ", "))")
        .accessibilityActions {
            if let i = pages.firstIndex(of: page) {
                if i > 0 { Button("Move up") { reorder(pages, from: i, to: i - 1) } }
                if i < pages.count - 1 { Button("Move down") { reorder(pages, from: i, to: i + 1) } }
            }
        }
    }

    private func moveButton(_ symbol: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 16, weight: .bold)).frame(width: 44, height: 44)
        }
        .disabled(!enabled).opacity(enabled ? 1 : 0.35)
        .accessibilityLabel(label)
    }

    private func move(_ id: String, onto targetID: String, in pages: [TunerPage]) {
        guard let from = pages.firstIndex(where: { $0.id == id }), let to = pages.firstIndex(where: { $0.id == targetID }), from != to else { return }
        reorder(pages, from: from, to: to)
    }

    private func reorder(_ pages: [TunerPage], from: Int, to: Int) {
        var ids = pages.map(\.id)
        ids.insert(ids.remove(at: from), at: to)
        try? store.setPageOrder(ids)
    }

    private var addButton: some View {
        Button { showLibrary = true } label: {
            Label("Add instrument", systemImage: "plus").font(TunerFont.manrope(16, .bold, relativeTo: .body))
                .frame(maxWidth: .infinity).frame(height: 44)
                .overlay(RoundedRectangle(cornerRadius: Metrics.radiusSmall).stroke(Color.tunerInk, lineWidth: 1))
        }
    }

    // MARK: Switching

    private func binding(_ keyPath: WritableKeyPath<TunerSettings, Bool>) -> Binding<Bool> {
        Binding(get: { store.settings[keyPath: keyPath] }, set: { value in try? store.update { $0[keyPath: keyPath] = value } })
    }

    private func toggleRow(_ title: String, help: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(TunerFont.manrope(16, .bold, relativeTo: .body))
                Text(help).font(TunerFont.manrope(13, .regular, relativeTo: .footnote)).lineSpacing(3)
                    .foregroundStyle(Color.tunerTextSecondary)
            }
        }
        .tint(Color.tunerInTune)
        .padding(.vertical, 8)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.tunerSurface).frame(height: 1) }
    }
}
