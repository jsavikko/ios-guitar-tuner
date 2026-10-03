import PitchEngine
import SwiftUI

@main
struct GuitarTunerApp: App {
    // Milestone 2: one hard-coded Guitar page in standard tuning. Replaced by the instrument model in milestone 3.
    private static let guitarStrings = ["E2", "A2", "D3", "G3", "B3", "E4"].compactMap(Note.init)

    var body: some Scene {
        WindowGroup {
            // `-harness` launch argument shows the raw pitch readout used for on-device recording checks.
            if CommandLine.arguments.contains("-harness") {
                HarnessView()
            } else {
                TunerView(strings: Self.guitarStrings)
            }
        }
    }
}
