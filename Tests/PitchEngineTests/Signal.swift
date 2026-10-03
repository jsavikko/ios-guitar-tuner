import Foundation

enum Signal {
    static func sine(frequency: Double, sampleRate: Double = 48_000, count: Int = 4096, amplitude: Float = 0.5, phase: Double = 0) -> [Float] {
        (0..<count).map { Float(Double(amplitude) * sin(2 * .pi * frequency * Double($0) / sampleRate + phase)) }
    }
}
