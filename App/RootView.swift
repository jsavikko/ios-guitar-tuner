import SwiftUI
import TunerCore

/// Pager of tuner pages followed by the fixed Add page.
struct RootView: View {
    let store: InstrumentStore
    @State private var engine = TunerEngine()
    @State private var selection = 0
    @State private var showMyInstruments = false
    @State private var showLibrary = false

    var body: some View {
        let pages = store.pages
        VStack(spacing: 0) {
            TabView(selection: $selection) {
                ForEach(pages.indices, id: \.self) { index in
                    TunerView(page: pages[index], engine: engine) { showMyInstruments = true }
                        .tag(index)
                }
                AddPage(store: store, onMyInstruments: { showMyInstruments = true }, onBrowse: { showLibrary = true })
                    .tag(pages.count)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            PageIndicator(pages: pages, selection: $selection)
        }
        .background(Color.tunerBackground.ignoresSafeArea())
        .sheet(isPresented: $showLibrary) { LibrarySheet(store: store) }
        .fullScreenCover(isPresented: $showMyInstruments) { MyInstrumentsView(store: store) }
        .onAppear {
            selection = store.launchPageIndex
            engine.sync(pages: pages, referenceA4: store.settings.referenceA4)
            activate(selection, pages: pages)
        }
        .onChange(of: pages) { _, newPages in
            engine.sync(pages: newPages, referenceA4: store.settings.referenceA4)
            selection = min(selection, newPages.count)
            activate(selection, pages: newPages)
        }
        .onChange(of: selection) { _, new in
            activate(new, pages: pages)
            if new < pages.count { try? store.setLastPage(pages[new].id) }
        }
    }

    private func activate(_ index: Int, pages: [TunerPage]) {
        engine.setActive(pageID: index < pages.count ? pages[index].id : nil)
    }
}

