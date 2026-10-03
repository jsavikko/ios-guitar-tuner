import Foundation

/// Phase-continuous sine with click-free start, stop and retune. Pure so it can be tested without audio hardware.
public struct ToneGenerator: Sendable {
    public var frequency: Double
    public let sampleRate: Double
    public var amplitude: Float
    /// Fade time for starting and stopping, in seconds.
    public var fadeTime: Double = 0.02

    public private(set) var isOn = false
    private var phase = 0.0
    private var level: Float = 0

    public init(frequency: Double = 440, sampleRate: Double = 48_000, amplitude: Float = 0.3) {
        self.frequency = frequency
        self.sampleRate = sampleRate
        self.amplitude = amplitude
    }

    public mutating func setOn(_ on: Bool) { isOn = on }

    /// True once a stop has finished fading out.
    public var isSilent: Bool { !isOn && level == 0 }

    public mutating func render(into out: UnsafeMutableBufferPointer<Float>) {
        let step = 2 * Double.pi * frequency / sampleRate
        let ramp = amplitude / Float(max(fadeTime * sampleRate, 1))
        for i in out.indices {
            if isOn { level = min(level + ramp, amplitude) } else { level = max(level - ramp, 0) }
            out[i] = level * Float(sin(phase))
            phase += step
            if phase > 2 * Double.pi { phase -= 2 * Double.pi }
        }
    }
}
