import Testing
@testable import PitchEngine

struct RingBufferTests {
    @Test func returnsNilUntilFilled() {
        var ring = RingBuffer(capacity: 8)
        ring.append([1, 2, 3])
        #expect(ring.latest(4) == nil)
        #expect(ring.latest(3) == [1, 2, 3])
        #expect(ring.count == 3)
    }

    @Test func wrapsAround() {
        var ring = RingBuffer(capacity: 4)
        ring.append([1, 2, 3])
        ring.append([4, 5, 6])
        #expect(ring.latest(4) == [3, 4, 5, 6])
        #expect(ring.latest(2) == [5, 6])
        #expect(ring.count == 4)
        #expect(ring.totalWritten == 6)
    }

    @Test func appendLargerThanCapacityKeepsNewest() {
        var ring = RingBuffer(capacity: 3)
        ring.append([1, 2, 3, 4, 5, 6, 7])
        #expect(ring.latest(3) == [5, 6, 7])
        ring.append([8])
        #expect(ring.latest(3) == [6, 7, 8])
    }

    @Test func manySmallAppendsStayChronological() {
        var ring = RingBuffer(capacity: 5)
        for i in 1...23 { ring.append([Float(i)]) }
        #expect(ring.latest(5) == [19, 20, 21, 22, 23])
    }
}
