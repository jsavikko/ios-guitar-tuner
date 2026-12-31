import SwiftUI
import TunerCore

/// Full-screen modal (DESIGN.md §2.4): reorder pages, see who shares a page, switching preferences.
struct MyInstrumentsView: View {
    let store: InstrumentStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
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
                    if pages.count > 1 { Text("Use a row's menu or Edit to reorder.").secondaryText() }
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
        let index = pages.firstIndex(of: page) ?? 0
        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                // At accessibility sizes the letters go under the name, so neither breaks mid-word.
                let title = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
                title {
                    Text(page.name).font(.headline)
                    if !typeSize.isAccessibilitySize { Spacer() }
                    Text(page.tuning.letters).font(.caption).foregroundStyle(Color.tunerTextSecondary)
                }
                Text(page.instruments.map(\.shortName).joined(separator: ", "))
                    .font(.subheadline).foregroundStyle(Color.tunerTextSecondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityActions { moveButtons(pages, index: index) }
            // Single-tap alternative to dragging (WCAG 2.5.7).
            if pages.count > 1 {
                Menu { moveButtons(pages, index: index) } label: {
                    Image(systemName: "ellipsis.circle").frame(width: 44, height: 44)
                }
                .accessibilityLabel("Reorder \(page.name)")
            }
        }
    }

    @ViewBuilder
    private func moveButtons(_ pages: [TunerPage], index: Int) -> some View {
        if index > 0 { Button("Move up", systemImage: "arrow.up") { move(pages, from: index, to: index - 1) } }
        if index < pages.count - 1 { Button("Move down", systemImage: "arrow.down") { move(pages, from: index, to: index + 1) } }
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
