import XCTest
import SwiftUI
@testable import Tide

final class SwellTests: XCTestCase {
    /// The torn edge is never cut off at the top of the pop-up, and it's all
    /// paper by the line where the solid part starts.
    func testEdgeStaysInItsStrip() {
        for day in 0...60 {
            for width in [320.0, 375, 393, 440] {
                let art = TidePainting(seed: day, width: width)
                XCTAssertEqual(art.edge.count, 16)
                for mark in art.edge {
                    XCTAssertGreaterThan(mark.path.boundingRect.minY, 0)
                }
                for point in art.top {
                    XCTAssertLessThan(Double(point.y) + 6, TidePainting.edgeDepth)
                }
            }
        }
    }

    func testThreeWavesReachPastBothSides() {
        for day in 1...35 {
            let art = TidePainting(seed: day, width: 393)
            XCTAssertEqual(art.washes.count, 3)
            for wash in art.washes {
                for mark in wash.body {
                    let box = mark.path.boundingRect
                    XCTAssertLessThan(box.minX, 0)
                    XCTAssertGreaterThan(box.maxX, 393)
                    XCTAssertLessThan(Double(box.maxY), TidePainting.depth)
                }
            }
        }
    }

    func testSameDayIsTheSamePaintingAndTheNextIsNot() {
        XCTAssertEqual(TidePainting(seed: 12, width: 393).top, TidePainting(seed: 12, width: 393).top)
        XCTAssertNotEqual(TidePainting(seed: 12, width: 393).top, TidePainting(seed: 13, width: 393).top)
    }

    func testWavesTakeTheDaysColors() {
        let calendar = CycleCalendar(lastPeriodStart: Date(), cycleLength: 29, periodLength: 5)
        for day in 1...29 {
            let state = PaintingState.make(day: day, calendar: calendar)
            for night in [false, true] {
                XCTAssertEqual(state.waves(night: night).count, 3)
            }
            XCTAssertEqual(state.waves(night: false)[0], PaintingState.mix(state.hexes[0], 0xF6F1E7, 0.12))
        }
    }
}
