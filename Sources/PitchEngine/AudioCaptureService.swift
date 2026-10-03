import AVFoundation
import Foundation

/// Microphone → ring buffer → `PitchTracker`. Audio is analysed on a private serial queue, never on the main thread.
public final class AudioCaptureService: @unchecked Sendable {
    public enum State: Equatable, Sendable {
        case idle
        case running(sampleRate: Double)
        case permissionDenied
        case interrupted
        case failed(String)
    }

    /// Called on the analysis queue, roughly every `hopSize` samples. nil = nothing to show.
    public var onPitch: (@Sendable (TrackedPitch?) -> Void)?
    /// Called on the analysis queue whenever state changes.
    public var onStateChange: (@Sendable (State) -> Void)?

    public let windowSize: Int
    public let hopSize: Int

    private let queue = DispatchQueue(label: "pitchengine.analysis", qos: .userInteractive)
    private let engine = AVAudioEngine()
    private var ring: RingBuffer
    private var tracker: PitchTracker?
    private var sinceLastAnalysis = 0
    private var searchRange: ClosedRange<Double> = 60...1400
    private var wantsRunning = false
    private var observers: [NSObjectProtocol] = []

    public private(set) var state: State = .idle

    public init(windowSize: Int = 4096, hopSize: Int = 1024) {
        self.windowSize = windowSize
        self.hopSize = hopSize
        ring = RingBuffer(capacity: windowSize * 2)
    }

    deinit { stop() }

    public func setSearchRange(_ range: ClosedRange<Double>) {
        queue.async {
            self.searchRange = range
            self.tracker?.setSearchRange(range)
            self.tracker?.reset()
        }
    }

    public func start() async {
        wantsRunning = true
        let granted = await Self.requestPermission()
        guard granted else { return setState(.permissionDenied) }
        queue.async { self.startEngine() }
        installObserversIfNeeded()
    }

    public func stop() {
        wantsRunning = false
        queue.async {
            self.stopEngine()
            self.setState(.idle)
        }
    }

    // MARK: - Engine (analysis queue)

    private func startEngine() {
        guard wantsRunning, !engine.isRunning else { return }
        do {
            #if os(iOS)
            let session = AVAudioSession.sharedInstance()
            // .measurement disables voice processing and automatic gain control.
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
            try session.setPreferredSampleRate(48_000)
            try session.setPreferredIOBufferDuration(Double(hopSize) / 48_000)
            try session.setActive(true)
            #endif

            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else {
                return setState(.failed("No audio input available"))
            }
            let newTracker = PitchTracker(sampleRate: format.sampleRate, windowSize: windowSize)
            newTracker.setSearchRange(searchRange)
            tracker = newTracker
            ring = RingBuffer(capacity: windowSize * 2)
            sinceLastAnalysis = 0

            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: AVAudioFrameCount(hopSize), format: format) { [weak self] buffer, _ in
                guard let self, let channel = buffer.floatChannelData?[0] else { return }
                // Copy: the buffer is only valid for the duration of this callback.
                let samples = Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
                self.queue.async { self.consume(samples) }
            }
            engine.prepare()
            try engine.start()
            setState(.running(sampleRate: format.sampleRate))
        } catch {
            setState(.failed(error.localizedDescription))
        }
    }

    private func stopEngine() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        tracker?.reset()
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        #endif
    }

    private func consume(_ samples: [Float]) {
        ring.append(samples)
        sinceLastAnalysis += samples.count
        guard sinceLastAnalysis >= hopSize, let window = ring.latest(windowSize), let tracker else { return }
        sinceLastAnalysis = 0
        onPitch?(tracker.process(window))
    }

    private func setState(_ new: State) {
        queue.async {
            guard self.state != new else { return }
            self.state = new
            self.onStateChange?(new)
        }
    }

    // MARK: - Permissions, interruptions, route changes

    private static func requestPermission() async -> Bool {
        if #available(iOS 17, macOS 14, *) {
            #if os(iOS)
            return await AVAudioApplication.requestRecordPermission()
            #else
            return await AVCaptureDevice.requestAccess(for: .audio)
            #endif
        }
        return false
    }

    private func installObserversIfNeeded() {
        guard observers.isEmpty else { return }
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil) { [weak self] _ in
            // Route or format changed (headphones, Bluetooth): the tap format is stale, so rebuild.
            guard let self else { return }
            self.queue.async {
                self.stopEngine()
                self.startEngine()
            }
        })
        #if os(iOS)
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: nil) { [weak self] note in
            guard let self,
                  let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            self.queue.async {
                switch type {
                case .began:
                    self.stopEngine()
                    self.setState(.interrupted)
                case .ended:
                    self.startEngine()
                @unknown default:
                    break
                }
            }
        })
        #endif
    }
}
