import SwiftUI
import TunerCore

/// Pager of tuner pages followed by the fixed Add page.
struct RootView: View {
    let store: InstrumentStore
    @State private var engine = TunerEngine()
    @State private var selection = 0
    @State private var showMyInstruments = false
    @State private var showLibrary = false
    @State private var showSettings = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let pages = store.pages
        NavigationStack {
            VStack(spacing: 0) {
                TabView(selection: $selection) {
                    ForEach(pages.indices, id: \.self) { index in
                        TunerView(page: pages[index], engine: engine).tag(index)
                    }
                    AddPage(store: store, onBrowse: { showLibrary = true }).tag(pages.count)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                PageControl(names: pages.map(\.name) + ["Add instrument"], selection: animatedSelection)
                    .frame(height: 44)
            }
            .background(Color.tunerBackground.ignoresSafeArea())
            .navigationTitle(current(pages)?.name ?? "New page",
                             subtitle: current(pages).map { "\($0.tuning.name) · \($0.tuning.letters)" } ?? "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("My instruments", systemImage: "list.bullet") { showMyInstruments = true }
                }
                if current(pages) != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Tuner settings", systemImage: "slider.horizontal.3") { showSettings = true }
                    }
                }
            }
        }
        .tint(Color.tunerInk)
        .sheet(isPresented: $showLibrary) { LibrarySheet(store: store) }
        .sheet(isPresented: $showSettings) { SettingsSheet(store: store) }
        .fullScreenCover(isPresented: $showMyInstruments) { MyInstrumentsView(store: store) }
        .onChange(of: scenePhase) { _, phase in
            // Release the microphone, speaker and screen-awake override whenever the app leaves the foreground.
            switch phase {
            case .background: engine.suspend()
            case .active: engine.resume()
            default: break
            }
        }
        .onChange(of: store.settings.keepScreenOn) { _, keep in engine.keepScreenOn = keep }
        .onAppear {
            engine.keepScreenOn = store.settings.keepScreenOn
            selection = store.launchPageIndex
            engine.sync(pages: pages, referenceA4: store.settings.referenceA4)
            activate(selection, pages: pages)
        }
        .onChange(of: pages) { _, newPages in
            engine.sync(pages: newPages, referenceA4: store.settings.referenceA4)
            selection = min(selection, newPages.count)
            activate(selection, pages: newPages)
        }
        .onChange(of: store.settings.referenceA4) { _, reference in
            engine.sync(pages: pages, referenceA4: reference)
            activate(selection, pages: pages)
        }
        .onChange(of: selection) { _, new in
            activate(new, pages: pages)
            if new < pages.count { try? store.setLastPage(pages[new].id) }
        }
    }

    private func current(_ pages: [TunerPage]) -> TunerPage? {
        pages.indices.contains(selection) ? pages[selection] : nil
    }

    private var animatedSelection: Binding<Int> {
        Binding(get: { selection }, set: { new in
            withAnimation(reduceMotion ? nil : .timingCurve(0.2, 0, 0, 1, duration: 0.2)) { selection = new }
        })
    }

    private func activate(_ index: Int, pages: [TunerPage]) {
        engine.setActive(pageID: index < pages.count ? pages[index].id : nil)
    }
}

