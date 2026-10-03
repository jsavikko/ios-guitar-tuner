/// Fixed-capacity sample history. `latest(_:)` returns the newest samples in chronological order.
public struct RingBuffer {
    private var storage: [Float]
    private var head = 0          // next write index
    public private(set) var totalWritten = 0

    public let capacity: Int

    public init(capacity: Int) {
        precondition(capacity > 0)
        self.capacity = capacity
        storage = [Float](repeating: 0, count: capacity)
    }

    /// Number of valid samples currently held (≤ capacity).
    public var count: Int { min(totalWritten, capacity) }

    public mutating func append(_ samples: UnsafeBufferPointer<Float>) {
        // Only the last `capacity` samples can survive.
        let src = samples.count > capacity ? UnsafeBufferPointer(rebasing: samples[(samples.count - capacity)...]) : samples
        let first = min(src.count, capacity - head)
        storage.withUnsafeMutableBufferPointer { dst in
            for i in 0..<first { dst[head + i] = src[i] }
            for i in 0..<(src.count - first) { dst[i] = src[first + i] }
        }
        head = (head + src.count) % capacity
        totalWritten += samples.count
    }

    public mutating func append(_ samples: [Float]) {
        samples.withUnsafeBufferPointer { append($0) }
    }

    /// The newest `n` samples, oldest first. Returns nil until `n` samples have been written.
    public func latest(_ n: Int) -> [Float]? {
        guard n <= count else { return nil }
        let start = (head - n + capacity) % capacity
        if start + n <= capacity { return Array(storage[start..<(start + n)]) }
        return Array(storage[start...]) + Array(storage[..<(start + n - capacity)])
    }
}
