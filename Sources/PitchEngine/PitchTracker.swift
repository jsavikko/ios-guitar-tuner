import Accelerate
import Foundation

public struct TrackedPitch: Equatable, Sendable {
    /// Median-filtered then exponentially smoothed frequency, for the needle.
    public var frequency: Double
    /// Latest unsmoothed detector output.
    public var rawFrequency: Double
    public var clarity: Double
}

/// Turns per-frame detector output into a stable reading: RMS gate → clarity gate → median of N → exponential smoothing.
/// Not thread-safe; feed it from one queue, one analysis window per call (~every 1024 samples).
public final class PitchTracker {
    public struct Configuration: Sendable {
        /// Frames quieter than this (linear RMS, full scale = 1) are ignored. ≈ −46 dBFS.
        public var rmsGate: Float = 0.005
        /// MPM clarity below this is not shown.
        public var minClarity: Double = 0.8
        public var medianLength = 5
        /// Weight of the newest median in the exponential filter (1 = no smoothing).
        public var smoothing = 0.4
        /// A median further than this from the smoothed value snaps instead of gliding (a new note was played).
        public var snapCents = 40.0
        /// Consecutive rejected frames before history is dropped, so the next note starts clean.
        public var resetAfterMisses = 4
        public var minFrequency = 60.0
        public var maxFrequency = 1400.0
        public init() {}
    }

    public var configuration: Configuration
    private let detector: PitchDetector
    private var history: [Double] = []   // log2(frequency)
    private var smoothed: Double?
    private var misses = 0

    public init(sampleRate: Double, windowSize: Int = 4096, configuration: Configuration = .init()) {
        self.configuration = configuration
        detector = PitchDetector(sampleRate: sampleRate, windowSize: windowSize)
    }

    /// Restricts the search range, e.g. to the strings of the current page.
    public func setSearchRange(_ range: ClosedRange<Double>) {
        configuration.minFrequency = range.lowerBound
        configuration.maxFrequency = range.upperBound
    }

    public func reset() {
        history.removeAll()
        smoothed = nil
        misses = 0
    }

    /// Returns nil when there is nothing trustworthy to show (silence, noise, no clear pitch).
    public func process(_ window: UnsafeBufferPointer<Float>) -> TrackedPitch? {
        let c = configuration
        guard window.count >= detector.windowSize else { return miss() }

        var rms: Float = 0
        vDSP_rmsqv(window.baseAddress!, 1, &rms, vDSP_Length(window.count))
        guard rms >= c.rmsGate else { return miss() }

        guard let reading = detector.detect(window, minFrequency: c.minFrequency, maxFrequency: c.maxFrequency),
              reading.clarity >= c.minClarity else { return miss() }
        misses = 0

        let logF = log2(reading.frequency)
        history.append(logF)
        if history.count > c.medianLength { history.removeFirst(history.count - c.medianLength) }
        let median = history.sorted()[history.count / 2]

        if let previous = smoothed, abs(median - previous) * 1200 < c.snapCents {
            smoothed = previous + c.smoothing * (median - previous)
        } else {
            smoothed = median
        }
        return TrackedPitch(frequency: pow(2, smoothed!), rawFrequency: reading.frequency, clarity: reading.clarity)
    }

    public func process(_ window: [Float]) -> TrackedPitch? {
        window.withUnsafeBufferPointer { process($0) }
    }

    private func miss() -> TrackedPitch? {
        misses += 1
        if misses >= configuration.resetAfterMisses { reset() }
        return nil
    }
}
