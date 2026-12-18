import XCTest
@testable import Tide

final class DailyProtocolTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func date(_ d: Int) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 11, day: d, hour: 9))!
    }

    /// 28-day cycle starting Nov 1: the 7 nights before the period are days 22–28.
    private func page(day: Int, calendar: CycleCalendar? = nil) -> DayPage {
        let c = calendar ?? CycleCalendar(lastPeriodStart: date(1), cycleLength: 28, periodLength: 5, calendar: cal)
        return DayPage.make(for: date(day), calendar: c)
    }

    func testNightlyPairStartsSevenNightsBeforeThePeriod() {
        XCTAssertNil(page(day: 21).daily)                 // 8 nights out
        XCTAssertNotNil(page(day: 22).daily)              // 7 nights out
        XCTAssertNotNil(page(day: 28).daily)              // the last night
    }

    func testNightlyPairContinuesWhileThePeriodIsLate() {
        var c = CycleCalendar(lastPeriodStart: date(1), cycleLength: 28, periodLength: 5, calendar: cal)
        c.lateGrace = 7
        let late = DayPage.make(for: cal.date(from: DateComponents(year: 2026, month: 12, day: 2, hour: 9))!, calendar: c)
        XCTAssertNotNil(late.daily)
    }

    func testNoNightlyPairEarlierInTheCycle() {
        for day in [1, 8, 14, 18, 20] { XCTAssertNil(page(day: day).daily, "day \(day)") }
    }
}
