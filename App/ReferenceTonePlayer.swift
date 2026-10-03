import AVFoundation
import os
import PitchEngine

/// Plays a steady reference pitch. Separate from the capture engine; both share the app's audio session.
final class ReferenceTonePlayer: @unchecked Sendable {
    private let engine = AVAudioEngine()
    private var generator: OSAllocatedUnfairLock<ToneGenerator>?
    private(set) var isPlaying = false

    func play(frequency: Double) {
        if isPlaying {
            generator?.withLock { $0.frequency = frequency }
            return
        }
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
        try? session.setActive(true)
        #endif
        let sampleRate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        guard sampleRate > 0, let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }
        let gen = OSAllocatedUnfairLock(initialState: ToneGenerator(frequency: frequency, sampleRate: sampleRate))
        gen.withLock { $0.setOn(true) }
        generator = gen

        let node = AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList in
            let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
            for buffer in buffers {
                guard let data = buffer.mData?.assumingMemoryBound(to: Float.self) else { continue }
                let samples = UnsafeMutableBufferPointer(start: data, count: Int(frameCount))
                // One lock per render quantum: short, uncontended.
                gen.withLock { $0.render(into: samples) }
            }
            return noErr
        }
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        do {
            try engine.start()
            isPlaying = true
        } catch {
            engine.detach(node)
            generator = nil
        }
    }

    func stop() {
        guard isPlaying else { return }
        isPlaying = false
        generator?.withLock { $0.setOn(false) }
        // Let the 20 ms fade-out finish before tearing the engine down.
        let engine = self.engine
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.08) {
            guard !self.isPlaying else { return }
            engine.stop()
            for node in engine.attachedNodes where node is AVAudioSourceNode { engine.detach(node) }
        }
    }
}
