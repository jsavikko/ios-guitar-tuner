import SwiftUI
import TunerCore

/// Full-screen modal (DESIGN.md §2.4): reorder pages, see who shares a page, switching preferences.
struct MyInstrumentsView: View {
    let store: InstrumentStore
    @Environment(\.dismiss) private var dismiss
    @State private var showLibrary = false

    var body: some View {
        let pages = store.pages
        NavigationStack {
            List {
                Section {
                    if pages.isEmpty {
                        Text("No instruments yet. Add one to get a tuner page.").foregroundStyle(Color.tunerTextSecondary)
                    }
                    ForEach(pages) { page in row(page, in: pages) }
                        .onMove { from, to in
                            var ids = pages.map(\.id)
                            ids.move(fromOffsets: from, toOffset: to)
                            try? store.setPageOrder(ids)
                        }
                } header: {
                    Text("Tuner pages").secondaryText()
                } footer: {
                    if pages.count > 1 { Text("Tap Edit to reorder.").secondaryText() }
                }
                Section {
                    Button { showLibrary = true } label: {
                        Label("Add instrument", systemImage: "plus").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered).controlSize(.large)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
                Section {
                    toggleRow("Group identical tunings", help: "Instruments that tune the same share one page.",
                              isOn: binding(\.groupIdenticalTunings))
                    // "Follow what I play" returns in milestone 6; the setting is stored already, so it stays out of the UI until then.
                    toggleRow("Open last used page", help: "Start where you left off.", isOn: binding(\.openLastUsedPage))
                } header: {
                    Text("Switching").secondaryText()
                }
            }
            .navigationTitle("My instruments")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { CloseButton { dismiss() } }
                if pages.count > 1 {
                    ToolbarItem(placement: .primaryAction) { EditButton() }
                }
            }
        }
        .tint(Color.tunerInk)
        .sheet(isPresented: $showLibrary) { LibrarySheet(store: store) }
        .accessibilityAction(.escape) { dismiss() }   // two-finger scrub closes the modal
    }

    private func row(_ page: TunerPage, in pages: [TunerPage]) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline) {
                Text(page.name).font(.headline)
                Spacer()
                Text(page.tuning.letters).font(.caption).foregroundStyle(Color.tunerTextSecondary)
            }
            Text(page.instruments.map(\.shortName).joined(separator: ", "))
                .font(.subheadline).foregroundStyle(Color.tunerTextSecondary)
        }
        .accessibilityElement(children: .combine)
        // Alternatives to dragging (WCAG 2.5.7), usable without entering Edit mode.
        .accessibilityActions {
            if let i = pages.firstIndex(of: page) {
                if i > 0 { Button("Move up") { move(pages, from: i, to: i - 1) } }
                if i < pages.count - 1 { Button("Move down") { move(pages, from: i, to: i + 1) } }
            }
        }
    }

    private func move(_ pages: [TunerPage], from: Int, to: Int) {
        var ids = pages.map(\.id)
        ids.insert(ids.remove(at: from), at: to)
        try? store.setPageOrder(ids)
    }

    // MARK: Switching

    private func binding(_ keyPath: WritableKeyPath<TunerSettings, Bool>) -> Binding<Bool> {
        Binding(get: { store.settings[keyPath: keyPath] }, set: { value in try? store.update { $0[keyPath: keyPath] = value } })
    }

    private func toggleRow(_ title: String, help: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(title)
            Text(help).secondaryText()
        }
        .tint(Color.tunerInTune)
    }
}
