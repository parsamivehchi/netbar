import XCTest

final class RingBufferTests: XCTestCase {
    func testAppendKeepsOldestToNewestOrder() {
        var ring = RingBuffer(capacity: 3)
        ring.append(SpeedSample(downMbps: 1, upMbps: 0))
        ring.append(SpeedSample(downMbps: 2, upMbps: 0))
        XCTAssertEqual(ring.ordered.map(\.downMbps), [1, 2])
    }

    func testWrapDropsTheOldestSample() {
        var ring = RingBuffer(capacity: 3)
        for value in 1...4 {
            ring.append(SpeedSample(downMbps: Double(value), upMbps: 0))
        }
        XCTAssertEqual(ring.count, 3)
        XCTAssertEqual(ring.ordered.map(\.downMbps), [2, 3, 4])
    }

    func testRemoveAllClearsTheRing() {
        var ring = RingBuffer(capacity: 2)
        ring.append(SpeedSample(downMbps: 9, upMbps: 1))
        ring.removeAll()
        XCTAssertEqual(ring.count, 0)
        XCTAssertTrue(ring.ordered.isEmpty)
    }
}
