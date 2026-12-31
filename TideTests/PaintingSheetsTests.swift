import XCTest
@testable import Tide

final class PaintingSheetsTests: XCTestCase {
    func testTheSheetsCoverThePageWithNoGaps() throws {
        for height in [1.0, 844, 900, 901, 2200, 2780.33, 5400] {
            let sheets = WatercolorPage.sheets(height: CGFloat(height))
            XCTAssertEqual(sheets.first?.lowerBound, 0)
            XCTAssertEqual(try XCTUnwrap(sheets.last).upperBound, CGFloat(height))
            for (above, below) in zip(sheets, sheets.dropFirst()) {
                XCTAssertGreaterThan(above.upperBound, below.lowerBound)
            }
            // short enough to be kept as a picture on every phone
            XCTAssertTrue(sheets.allSatisfy { $0.upperBound - $0.lowerBound <= WatercolorPage.sheetHeight + 2 })
        }
        XCTAssertTrue(WatercolorPage.sheets(height: 0).isEmpty)
    }
}
