import Foundation

enum Signal {
    static func sine(frequency: Double, sampleRate: Double = 48_000, count: Int = 4096, amplitude: Float = 0.5, phase: Double = 0) -> [Float] {
        (0..<count).map { Float(Double(amplitude) * sin(2 * .pi * frequency * Double($0) / sampleRate + phase)) }
    }
}

extension Signal {
    /// Deterministic noise so tests are reproducible.
    struct LCG: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state
        }
    }

    /// Plucked-string approximation: decaying harmonics with a configurable amplitude per partial,
    /// slight stretch (inharmonicity) and optional white noise. `start` offsets into the note, in seconds.
    static func pluck(
        frequency: Double,
        sampleRate: Double = 48_000,
        count: Int = 4096,
        start: Double = 0.05,
        partials: [Double] = [1, 0.8, 0.6, 0.4, 0.3, 0.2, 0.1],
        inharmonicity: Double = 0.0001,
        decay: Double = 3,
        noise: Float = 0,
        seed: UInt64 = 1
    ) -> [Float] {
        var rng = LCG(state: seed)
        var out = [Float](repeating: 0, count: count)
        for (i, amp) in partials.enumerated() {
            let k = Double(i + 1)
            let f = frequency * k * (1 + inharmonicity * k * k).squareRoot()
            let phase = Double.random(in: 0..<(2 * .pi), using: &rng)
            for s in 0..<count {
                let t = start + Double(s) / sampleRate
                out[s] += Float(amp * exp(-decay * t * (1 + 0.3 * k)) * sin(2 * .pi * f * t + phase))
            }
        }
        let peak = max(out.map { abs($0) }.max() ?? 1, 1e-6)
        for s in 0..<count {
            out[s] = out[s] / peak * 0.5 + noise * Float.random(in: -1...1, using: &rng)
        }
        return out
    }
}
