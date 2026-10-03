import Accelerate
import Foundation

public struct PitchReading: Equatable, Sendable {
    public var frequency: Double
    /// MPM clarity (NSDF peak height), 0…1. Higher = more periodic.
    public var clarity: Double
}

/// McLeod Pitch Method. Autocorrelation is computed with an FFT (vDSP); the peak is refined with parabolic interpolation.
/// Not thread-safe: use one instance per analysis queue.
public final class PitchDetector {
    public let sampleRate: Double
    public let windowSize: Int
    /// Fraction of the highest NSDF peak a candidate must reach (MPM's "k"). Lower values favour the first peak over the tallest.
    public var peakThreshold: Double = 0.9
    /// Re-measure the fundamental partial with a narrowband DFT after MPM picks the period. Real strings are slightly
    /// inharmonic, which pulls the composite period (all partials together) sharp of the fundamental by 1 cent or more.
    public var refinesFundamental = true

    private let log2n: vDSP_Length
    private let fftSize: Int
    private let fft: FFTSetup
    private var real: [Float]
    private var imag: [Float]
    private var squaredPrefix: [Double]
    private let window: [Double]

    public init(sampleRate: Double, windowSize: Int = 4096) {
        precondition(windowSize > 0 && windowSize & (windowSize - 1) == 0, "windowSize must be a power of two")
        self.sampleRate = sampleRate
        self.windowSize = windowSize
        fftSize = windowSize * 2   // zero-padded so the circular correlation equals the linear one
        log2n = vDSP_Length(log2(Double(fftSize)))
        fft = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2))!
        real = [Float](repeating: 0, count: fftSize / 2)
        imag = [Float](repeating: 0, count: fftSize / 2)
        squaredPrefix = [Double](repeating: 0, count: windowSize + 1)
        // 4-term Blackman-Harris: sidelobes low enough that a loud 2nd harmonic doesn't bias a weak low-E fundamental.
        window = (0..<windowSize).map {
            let t = 2 * Double.pi * Double($0) / Double(windowSize)
            return 0.35875 - 0.48829 * cos(t) + 0.14128 * cos(2 * t) - 0.01168 * cos(3 * t)
        }
    }

    deinit { vDSP_destroy_fftsetup(fft) }

    /// Detects the fundamental in the last `windowSize` samples of `samples`, searching only `minFrequency…maxFrequency`.
    /// Returns nil if the input is too short, silent, or has no periodic peak.
    public func detect(_ samples: UnsafeBufferPointer<Float>, minFrequency: Double = 60, maxFrequency: Double = 1400) -> PitchReading? {
        let n = windowSize
        guard samples.count >= n else { return nil }
        let x = samples.baseAddress! + (samples.count - n)

        let minLag = max(2, Int(sampleRate / maxFrequency))
        let maxLag = min(n / 2, Int((sampleRate / minFrequency).rounded(.up)))
        guard minLag < maxLag else { return nil }

        // Prefix sums of x² give m'(τ) = Σ x[j]² + x[j+τ]² in O(1) per lag.
        squaredPrefix[0] = 0
        for i in 0..<n { squaredPrefix[i + 1] = squaredPrefix[i] + Double(x[i]) * Double(x[i]) }
        let energy = squaredPrefix[n]
        guard energy > 0 else { return nil }

        let r = autocorrelation(x)

        // NSDF: 2 r(τ) / m'(τ), for τ in 0…maxLag+1.
        var nsdf = [Double](repeating: 0, count: maxLag + 2)
        for tau in 0..<nsdf.count {
            let m = squaredPrefix[n - tau] + (squaredPrefix[n] - squaredPrefix[tau])
            nsdf[tau] = m > 0 ? 2 * r[tau] / m : 0
        }

        // Peak picking: the highest point of each positive lobe (after the first negative-going zero crossing).
        var peaks: [Int] = []
        var tau = 1
        while tau < maxLag && nsdf[tau] > 0 { tau += 1 }   // skip the lobe around τ = 0
        while tau < maxLag {
            while tau < maxLag && nsdf[tau] <= 0 { tau += 1 }
            var best = -1
            while tau < maxLag && nsdf[tau] > 0 {
                if tau >= minLag, best < 0 || nsdf[tau] > nsdf[best] { best = tau }
                tau += 1
            }
            if best >= 0 { peaks.append(best) }
        }
        guard let highest = peaks.map({ nsdf[$0] }).max(), highest > 0 else { return nil }
        let cutoff = peakThreshold * highest
        guard let pick = peaks.first(where: { nsdf[$0] >= cutoff }), pick > 0, pick + 1 < nsdf.count else { return nil }

        // Parabolic interpolation around the chosen peak.
        let a = nsdf[pick - 1], b = nsdf[pick], c = nsdf[pick + 1]
        let denom = a - 2 * b + c
        let shift = denom == 0 ? 0 : 0.5 * (a - c) / denom
        let lag = Double(pick) + shift
        var frequency = sampleRate / lag
        if refinesFundamental { frequency = refinedFrequency(near: frequency, in: x) }
        return PitchReading(frequency: frequency, clarity: min(1, b - 0.25 * (a - c) * shift))
    }

    /// Peak of the Blackman-Harris-windowed DFT magnitude within ±1.5 % of `estimate` (ternary search, unimodal inside the main lobe).
    private func refinedFrequency(near estimate: Double, in x: UnsafePointer<Float>) -> Double {
        var lo = estimate * 0.985, hi = estimate * 1.015
        for _ in 0..<24 {
            let m1 = lo + (hi - lo) / 3, m2 = hi - (hi - lo) / 3
            if dftMagnitude(x, frequency: m1) < dftMagnitude(x, frequency: m2) { lo = m1 } else { hi = m2 }
        }
        return (lo + hi) / 2
    }

    private func dftMagnitude(_ x: UnsafePointer<Float>, frequency: Double) -> Double {
        let w = 2 * Double.pi * frequency / sampleRate
        let (sw, cw) = (sin(w), cos(w))
        var (c, s) = (1.0, 0.0)   // rotating phasor e^{-iwn}
        var (re, im) = (0.0, 0.0)
        for n in 0..<windowSize {
            let v = Double(x[n]) * window[n]
            re += v * c
            im += v * s
            (c, s) = (c * cw + s * sw, s * cw - c * sw)
        }
        return re * re + im * im
    }

    public func detect(_ samples: [Float], minFrequency: Double = 60, maxFrequency: Double = 1400) -> PitchReading? {
        samples.withUnsafeBufferPointer { detect($0, minFrequency: minFrequency, maxFrequency: maxFrequency) }
    }

    /// Linear autocorrelation r[0…windowSize/2+1] via FFT, scaled so r[0] equals Σx².
    private func autocorrelation(_ x: UnsafePointer<Float>) -> [Double] {
        let n = windowSize
        let half = fftSize / 2
        var padded = [Float](repeating: 0, count: fftSize)
        for i in 0..<n { padded[i] = x[i] }

        padded.withUnsafeBufferPointer { src in
            src.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: half) { cplx in
                real.withUnsafeMutableBufferPointer { re in
                    imag.withUnsafeMutableBufferPointer { im in
                        var split = DSPSplitComplex(realp: re.baseAddress!, imagp: im.baseAddress!)
                        vDSP_ctoz(cplx, 2, &split, 1, vDSP_Length(half))
                    }
                }
            }
        }

        real.withUnsafeMutableBufferPointer { re in
            imag.withUnsafeMutableBufferPointer { im in
                var split = DSPSplitComplex(realp: re.baseAddress!, imagp: im.baseAddress!)
                vDSP_fft_zrip(fft, &split, 1, log2n, FFTDirection(kFFTDirection_Forward))
                // Power spectrum in packed format: DC in re[0], Nyquist in im[0].
                let dc = re[0] * re[0], nyquist = im[0] * im[0]
                for k in 1..<half {
                    re[k] = re[k] * re[k] + im[k] * im[k]
                    im[k] = 0
                }
                re[0] = dc
                im[0] = nyquist
                vDSP_fft_zrip(fft, &split, 1, log2n, FFTDirection(kFFTDirection_Inverse))
            }
        }

        // Unscaled output; calibrate against the known zero-lag value Σx² instead of deriving vDSP's constant.
        let zeroLag = Double(real[0])
        let scale = zeroLag > 0 ? squaredPrefix[n] / zeroLag : 0
        let count = n / 2 + 2
        var out = [Double](repeating: 0, count: count)
        // Inverse of a packed real spectrum: even-indexed samples are in re[], odd-indexed in im[].
        for tau in 0..<count {
            let v = (tau & 1 == 0) ? real[tau / 2] : imag[tau / 2]
            out[tau] = Double(v) * scale
        }
        return out
    }
}
