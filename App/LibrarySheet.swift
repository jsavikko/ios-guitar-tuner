import SwiftUI
import TunerCore

/// Searchable instrument library (DESIGN.md §2.3). Each row says what adding it does to the pages.
struct LibrarySheet: View {
    let store: InstrumentStore
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @FocusState private var searchFocused: Bool

    private var matches: [Instrument] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return store.library.instruments }
        return store.library.instruments.filter {
            $0.name.lowercased().contains(q) || $0.family.lowercased().contains(q) || $0.tuning.letters.lowercased().contains(q)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(Color.tunerTickMinor).frame(width: 36, height: 5).padding(.top, 8).accessibilityHidden(true)
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    search
                    ForEach(store.library.sections, id: \.self) { section in
                        let rows = matches.filter { $0.section == section }
                        if !rows.isEmpty {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(section.uppercased()).font(TunerFont.overline).tracking(0.96).padding(.bottom, 4)
                                ForEach(rows) { row($0) }
                            }
                        }
                    }
                    if matches.isEmpty {
                        Text("No instruments match “\(query)”.").font(TunerFont.hint).foregroundStyle(Color.tunerTextSecondary)
                    }
                }
                .padding(.horizontal, Metrics.sideMargin).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .foregroundStyle(Color.tunerInk)
        .background(Color.tunerBackground.ignoresSafeArea())
        .presentationDragIndicator(.hidden)
    }

    private var header: some View {
        HStack {
            Text("Instrument library").font(TunerFont.title)
            Spacer()
            Button { dismiss() } label: {
                Text("Done").font(TunerFont.manrope(16, .bold, relativeTo: .body)).underline(true).frame(minWidth: 44, minHeight: 44)
            }
        }
        .padding(.horizontal, Metrics.sideMargin).padding(.top, 8)
    }

    private var search: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Search").font(TunerFont.manrope(14, .bold, relativeTo: .footnote)).tracking(0.56)
            TextField("", text: $query, prompt: Text("Guitar, ukulele, bass…").foregroundColor(Color.tunerTextSecondary))
                .font(TunerFont.manrope(16, .regular, relativeTo: .body))
                .focused($searchFocused)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .padding(.horizontal, 16).frame(height: 48)
                .overlay(RoundedRectangle(cornerRadius: Metrics.radiusSmall).stroke(Color.tunerInk, lineWidth: searchFocused ? 3 : 1))
        }
    }

    private func row(_ instrument: Instrument) -> some View {
        let added = store.isAdded(instrument.id)
        let note = store.groupingNote(for: instrument)
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(instrument.name).font(TunerFont.manrope(16, .bold, relativeTo: .body))
                Text(instrument.tuning.strings.map(\.description).joined(separator: " "))
                    .font(TunerFont.chip).tracking(0.39).foregroundStyle(Color.tunerTextSecondary)
                Text(note.text).font(TunerFont.chip)
                    .foregroundStyle(isShared(note) ? Color.tunerInTuneText : Color.tunerTextSecondary)
            }
            Spacer(minLength: 8)
            Button {
                try? added ? store.remove(instrument.id) : store.add(instrument.id)
            } label: {
                Text(added ? "Added" : "Add").font(TunerFont.button).tracking(0.3)
                    .frame(width: 92, height: 44)
                    .foregroundStyle(added ? Color.tunerInk : Color.tunerBackground)
                    .background(RoundedRectangle(cornerRadius: Metrics.radiusSmall).fill(added ? Color.tunerSurface : Color.tunerInk))
                    .overlay(RoundedRectangle(cornerRadius: Metrics.radiusSmall).stroke(Color.tunerInk, lineWidth: 1))
            }
            .accessibilityLabel(added ? "Remove \(instrument.name)" : "Add \(instrument.name)")
            .accessibilityHint(note.text)
        }
        .padding(.vertical, 8)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.tunerSurface).frame(height: 1) }
    }

    private func isShared(_ note: GroupingNote) -> Bool {
        if case .sharesPage = note { true } else { false }
    }
}
