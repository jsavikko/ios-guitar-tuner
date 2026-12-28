import SwiftUI
import TunerCore

/// Searchable instrument library (DESIGN.md §2.3). Each row says what adding it does to the pages.
struct LibrarySheet: View {
    let store: InstrumentStore
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var matches: [Instrument] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return store.library.instruments }
        return store.library.instruments.filter {
            $0.name.lowercased().contains(q) || $0.family.lowercased().contains(q) || $0.tuning.letters.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.library.sections, id: \.self) { section in
                    let rows = matches.filter { $0.section == section }
                    if !rows.isEmpty {
                        Section {
                            ForEach(rows) { row($0) }
                        } header: {
                            Text(section).secondaryText()
                        }
                    }
                }
            }
            .overlay {
                if matches.isEmpty {
                    ContentUnavailableView("No instruments match “\(query)”.", systemImage: "magnifyingglass")
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Guitar, ukulele, bass…")
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .navigationTitle("Instrument library")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { DoneButton { dismiss() } }
            }
        }
        .tint(Color.tunerInk)
        .presentationDragIndicator(.visible)
    }

    private func row(_ instrument: Instrument) -> some View {
        let added = store.isAdded(instrument.id)
        let note = store.groupingNote(for: instrument)
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(instrument.name)
                Text(instrument.tuning.strings.map(\.description).joined(separator: " "))
                    .font(.footnote).foregroundStyle(Color.tunerTextSecondary)
                Text(note.text).font(.footnote)
                    .foregroundStyle(isShared(note) ? Color.tunerInTuneText : Color.tunerTextSecondary)
            }
            Spacer(minLength: 8)
            Button(added ? "Added" : "Add") {
                try? added ? store.remove(instrument.id) : store.add(instrument.id)
            }
            .buttonStyle(.bordered)
            .frame(minHeight: 44)
            .accessibilityLabel(added ? "Remove \(instrument.name)" : "Add \(instrument.name)")
            .accessibilityHint(note.text)
        }
    }

    private func isShared(_ note: GroupingNote) -> Bool {
        if case .sharesPage = note { true } else { false }
    }
}
