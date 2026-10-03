import Foundation
import PitchEngine

public enum TuneState: Equatable, Sendable {
    case noSignal, flat, inTune, sharp

    /// In tune = |cents| ≤ 3.
    public static let inTuneCents = 3.0

    public init(cents: Double) {
        self = cents < -Self.inTuneCents ? .flat : cents > Self.inTuneCents ? .sharp : .inTune
    }
}

public enum StringMode: Equatable, Sendable {
    case auto, manual
}

/// What the tuner screen shows for one frame.
public struct TunerDisplay: Equatable, Sendable {
    public var state: TuneState
    /// Index into the page's strings (0 = lowest) that is the current target.
    public var targetIndex: Int
    public var targetNote: Note
    public var targetFrequency: Double
    public var frequency: Double?
    /// Signed cents from the target; nil when there is no signal.
    public var cents: Double?
    /// True on the single frame where the target first enters the in-tune zone (fire one haptic).
    public var enteredInTune: Bool
}

/// Tuning state machine for one tuner page. Pure and synchronous so it can be tested without audio.
public struct TunerLogic: Sendable {
    public let strings: [Note]
    public var referenceA4: Double
    public var mode: StringMode = .auto
    /// Selected string index: the tapped string in Manual mode, the followed string in Auto.
    public private(set) var selectedIndex: Int
    /// Strings that have been in tune this session. Cleared by `resetSession()`.
    public private(set) var tunedIndices: Set<Int> = []

    /// The haptic re-arms only after the reading leaves the zone by this margin, so jitter on the ±3 edge doesn't buzz.
    static let hapticRearmCents = 6.0
    private var hapticArmed = true

    public init(strings: [Note], referenceA4: Double = Pitch.defaultReferenceA4) {
        precondition(!strings.isEmpty)
        self.strings = strings
        self.referenceA4 = referenceA4
        selectedIndex = 0
    }

    public func frequency(ofString index: Int) -> Double {
        strings[index].frequency(referenceA4: referenceA4)
    }

    /// Frequency range worth searching for this page, with a little headroom either side.
    public var searchRange: ClosedRange<Double> {
        let freqs = strings.indices.map(frequency(ofString:))
        return (freqs.min()! * 0.7)...(freqs.max()! * 1.5)
    }

    /// The user tapped a string. Whether detection may move the selection again is decided by `mode`.
    public mutating func selectString(_ index: Int) {
        guard strings.indices.contains(index) else { return }
        selectedIndex = index
        hapticArmed = true
    }

    public mutating func setMode(_ new: StringMode) {
        mode = new
        hapticArmed = true
    }

    public mutating func resetSession() {
        tunedIndices = []
        hapticArmed = true
    }

    /// Feed the latest tracked frequency (nil = nothing trustworthy).
    public mutating func update(frequency: Double?) -> TunerDisplay {
        guard let frequency else {
            hapticArmed = true
            return display(index: selectedIndex, frequency: nil, cents: nil, state: .noSignal, entered: false)
        }
        if mode == .auto {
            selectedIndex = nearestString(to: frequency)
        }
        let target = self.frequency(ofString: selectedIndex)
        let cents = Pitch.cents(frequency: frequency, target: target)
        let state = TuneState(cents: cents)

        var entered = false
        if state == .inTune {
            if hapticArmed { entered = true; hapticArmed = false }
            tunedIndices.insert(selectedIndex)
        } else if abs(cents) > Self.hapticRearmCents {
            hapticArmed = true
        }
        return display(index: selectedIndex, frequency: frequency, cents: cents, state: state, entered: entered)
    }

    /// The display for a page with no input yet.
    public var idleDisplay: TunerDisplay {
        display(index: selectedIndex, frequency: nil, cents: nil, state: .noSignal, entered: false)
    }

    private func nearestString(to frequency: Double) -> Int {
        strings.indices.min { abs(Pitch.cents(frequency: frequency, target: self.frequency(ofString: $0))) < abs(Pitch.cents(frequency: frequency, target: self.frequency(ofString: $1))) }!
    }

    private func display(index: Int, frequency: Double?, cents: Double?, state: TuneState, entered: Bool) -> TunerDisplay {
        TunerDisplay(state: state, targetIndex: index, targetNote: strings[index], targetFrequency: self.frequency(ofString: index),
                     frequency: frequency, cents: cents, enteredInTune: entered)
    }
}
