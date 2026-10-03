import SwiftData
import SwiftUI
import TunerCore

@main
struct GuitarTunerApp: App {
    @State private var store = GuitarTunerApp.makeStore()

    var body: some Scene {
        WindowGroup {
            // `-harness` launch argument shows the raw pitch readout used for on-device recording checks.
            if CommandLine.arguments.contains("-harness") {
                HarnessView()
            } else {
                RootView(store: store)
            }
        }
    }

    private static func makeStore() -> InstrumentStore {
        // `-inMemory` starts from a fresh library each launch (UI checks); otherwise fall back to memory if the store can't open.
        let library = try! InstrumentLibrary.bundled()
        let inMemory = CommandLine.arguments.contains("-inMemory")
        if !inMemory, let container = try? InstrumentStore.makeContainer(), let store = try? InstrumentStore(container: container, library: library) {
            return store
        }
        return try! InstrumentStore(container: InstrumentStore.makeContainer(inMemory: true), library: library)
    }
}
