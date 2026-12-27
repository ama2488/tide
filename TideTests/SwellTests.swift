import XCTest
@testable import Tide

final class SwellTests: XCTestCase {
    /// However far they've drifted, the waves stay inside their strip, so none
    /// is cut off at the top and none reaches the words.
    func testWavesStayInTheirStrip() {
        for swell in [Swell.far, .near, .paper] {
            for step in 0..<400 {
                for i in 0...90 {
                    let y = swell.y(at: Double(i) / 90, drift: Double(step) * 0.1)
                    XCTAssertGreaterThan(y, 0.8)
                    XCTAssertLessThan(y, Swell.band)
                }
            }
        }
    }

    func testSwellsTakeTheDaysTwoDeepestColors() {
        let calendar = CycleCalendar(lastPeriodStart: Date(), cycleLength: 29, periodLength: 5)
        for day in 1...29 {
            let state = PaintingState.make(day: day, calendar: calendar)
            for night in [false, true] {
                let sea = state.swells(night: night)
                XCTAssertNotEqual(sea.far, sea.near)
            }
            XCTAssertEqual(state.swells(night: false).far, PaintingState.mix(state.hexes[0], 0xF6F1E7, 0.22))
        }
    }
}
