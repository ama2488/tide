import XCTest
@testable import Tide

final class SoftPaperTests: XCTestCase {
    /// Solid in the middle, half there at the edge, and gone before the
    /// picture ends, so no square corner ever shows.
    func testTheOvalFadesOutBeforeItsEdges() {
        let across = 64, down = 44, pad = 9.0
        let dots = SoftOval.dots(across: across, down: down, pad: pad)
        XCTAssertGreaterThan(dots[(down / 2) * across + across / 2], 0.99)
        XCTAssertEqual(dots[(down / 2) * across + Int(pad)], 0.5, accuracy: 0.15)
        for x in 0..<across {
            XCTAssertLessThan(dots[x], 0.01)
            XCTAssertLessThan(dots[(down - 1) * across + x], 0.01)
        }
        for y in 0..<down {
            XCTAssertLessThan(dots[y * across], 0.01)
            XCTAssertLessThan(dots[y * across + across - 1], 0.01)
        }
    }

    func testEverySizeMakesAPicture() {
        for size in [CGSize.zero, CGSize(width: 96, height: 96), CGSize(width: 413, height: 158)] {
            XCTAssertGreaterThan(SoftOval.picture(size: size, blur: 22).size.width, 1)
        }
    }
}
