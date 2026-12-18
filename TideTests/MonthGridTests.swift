import XCTest
@testable import Tide

final class MonthGridTests: XCTestCase {
    private func cal(firstWeekday: Int) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.firstWeekday = firstWeekday
        return c
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ c: Calendar) -> Date {
        c.date(from: DateComponents(year: y, month: m, day: d))!
    }

    func testNovember2026StartsOnSunday() {
        let c = cal(firstWeekday: 1)
        let days = MonthGrid.days(inMonthOf: date(2026, 11, 15, c), calendar: c)
        XCTAssertNotNil(days.first ?? nil)                       // Nov 1 2026 is a Sunday
        XCTAssertEqual(days.compactMap { $0 }.count, 30)
    }

    func testDecember2026LeadsWithTwoBlanksOnSundayWeeks() {
        let c = cal(firstWeekday: 1)
        let days = MonthGrid.days(inMonthOf: date(2026, 12, 4, c), calendar: c)
        XCTAssertNil(days[0] ?? nil)
        XCTAssertNil(days[1] ?? nil)
        XCTAssertEqual(c.component(.day, from: days[2]!!), 1)    // Dec 1 2026 is a Tuesday
        XCTAssertEqual(days.compactMap { $0 }.count, 31)
    }

    func testMondayWeeksShiftTheBlanks() {
        let c = cal(firstWeekday: 2)
        let days = MonthGrid.days(inMonthOf: date(2026, 12, 4, c), calendar: c)
        XCTAssertEqual(days.prefix { $0 == nil }.count, 1)
        XCTAssertEqual(MonthGrid.weekdays(calendar: c).count, 7)
    }
}
