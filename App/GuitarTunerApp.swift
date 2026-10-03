import SwiftData
import SwiftUI
import TunerCore

@main
struct GuitarTunerApp: App {
    @State private var store = GuitarTunerApp.makeStore()

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            // `-harness` launch argument shows the raw pitch readout used for on-device recording checks.
            if CommandLine.arguments.contains("-harness") {
                HarnessView()
            } else {
                RootView(store: store)
            }
            #else
            RootView(store: store)
            #endif
        }
    }

    private static func makeStore() -> InstrumentStore {
        // `-inMemory` starts from a fresh library each launch (UI checks); otherwise fall back to memory if the store can't open.
        let library = try! InstrumentLibrary.bundled()
        #if DEBUG
        let inMemory = CommandLine.arguments.contains("-inMemory")
        #else
        let inMemory = false
        #endif
        if !inMemory, let container = try? InstrumentStore.makeContainer(), let store = try? InstrumentStore(container: container, library: library) {
            return store
        }
        return try! InstrumentStore(container: InstrumentStore.makeContainer(inMemory: true), library: library)
    }
}
