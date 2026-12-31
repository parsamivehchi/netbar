import XCTest

final class RateFormatTests: XCTestCase {
    func testBitsScaleThroughKilobitsMegabitsAndGigabits() {
        XCTAssertEqual(ScaledRate(mbps: 0.02, units: .bits).compact, "0Kb")
        XCTAssertEqual(ScaledRate(mbps: 0.12, units: .bits).compact, "100Kb")
        XCTAssertEqual(ScaledRate(mbps: 12.4, units: .bits).compact, "12.4Mb")
        XCTAssertEqual(ScaledRate(mbps: 120, units: .bits).compact, "120Mb")
        XCTAssertEqual(ScaledRate(mbps: 1200, units: .bits).compact, "1.20Gb")
    }

    func testBytesScaleDividesBitsByEight() {
        XCTAssertEqual(ScaledRate(mbps: 8, units: .bytes).compact, "1.0MB")
        XCTAssertEqual(ScaledRate(mbps: 80, units: .bytes).compact, "10.0MB")
    }

    func testPaddedWidthUsesFigureSpaces() {
        let padded = ScaledRate(mbps: 1.2, units: .bits).padded()
        XCTAssertEqual(padded.count, 4)
        XCTAssertTrue(padded.hasSuffix("1.2"))
        XCTAssertEqual(padded.first, "\u{2007}")
    }

    func testRingStatsEmptyAndPeakAverage() {
        let empty = RingStats(samples: [])
        XCTAssertEqual(empty.peakDown, 0)
        XCTAssertEqual(empty.avgUp, 0)

        let stats = RingStats(samples: [
            SpeedSample(downMbps: 10, upMbps: 2),
            SpeedSample(downMbps: 30, upMbps: 4),
        ])
        XCTAssertEqual(stats.peakDown, 30)
        XCTAssertEqual(stats.peakUp, 4)
        XCTAssertEqual(stats.avgDown, 20)
        XCTAssertEqual(stats.avgUp, 3)
    }
}
