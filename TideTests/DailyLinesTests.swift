import XCTest
@testable import Tide

final class DailyLinesTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }
    private func calendar28(late: Int = 0) -> CycleCalendar {
        CycleCalendar(lastPeriodStart: date(2026, 11, 1, 0), cycleLength: 28, periodLength: 5, calendar: cal, lateGrace: late)
    }

    // MARK: the lines

    func testCountsAreTheApprovedOnes() {
        let counts = CycleWindow.allCases.map { DailyLines.lines(for: $0).count }
        XCTAssertEqual(counts, [23, 28, 14, 30, 20])
        XCTAssertEqual(LineMood.allCases.map { DailyLines.lines(for: $0).count }, [5, 5, 5, 5, 4])
        XCTAssertEqual(counts.reduce(0, +) + 24, 139)
    }

    func testNoDuplicatesAndAllLowercase() {
        let all = CycleWindow.allCases.flatMap { DailyLines.lines(for: $0) }
            + LineMood.allCases.flatMap { DailyLines.lines(for: $0) }
        XCTAssertEqual(Set(all).count, all.count)
        XCTAssertTrue(all.allSatisfy { $0 == $0.lowercased() })
    }

    // MARK: rotation

    func testNoRepeatAcrossThreeCycles() {
        let c = calendar28()
        for window in CycleWindow.allCases {
            var seen: [String] = []
            for cycle in 0..<3 {
                for day in 1...28 where c.window(forDay: day) == window {
                    let d = cal.date(byAdding: .day, value: day - 1, to: date(2026, 11, 1))!
                    seen.append(DailyLines.line(on: d, calendar: c, cycleNumber: cycle, checkIns: [], cal: cal))
                }
            }
            XCTAssertEqual(Set(seen).count, seen.count, "\(window) repeats within three cycles")
        }
    }

    func testLatePeriodStaysOnTheLateLutealList() {
        let c = calendar28(late: 10)
        let d = cal.date(byAdding: .day, value: 29, to: date(2026, 11, 1))!   // cycle day 30
        let line = DailyLines.line(on: d, calendar: c, cycleNumber: 1, checkIns: [], cal: cal)
        XCTAssertTrue(DailyLines.lines(for: .lateLuteal).contains(line))
    }

    func testNoPeriodsYetStillGivesALine() {
        let line = DailyLines.line(on: date(2026, 11, 3), calendar: calendar28(), cycleNumber: 0, checkIns: [], cal: cal)
        XCTAssertTrue(DailyLines.lines(for: .menstrual).contains(line))
    }

    // MARK: moods

    private func checkIn(_ feelings: [Feeling], daysAgo: Int, from now: Date) -> CheckIn {
        let day = cal.date(byAdding: .day, value: -daysAgo, to: cal.startOfDay(for: now))!
        return CheckIn(day: day, feelings: feelings, cycleDay: 1)
    }

    func testMoodOrder() {
        let now = date(2026, 11, 10)
        XCTAssertEqual(DailyLines.mood(from: [checkIn([.tired, .low], daysAgo: 0, from: now)], on: now, cal: cal), .low)
        XCTAssertEqual(DailyLines.mood(from: [checkIn([.irritable, .tired], daysAgo: 0, from: now)], on: now, cal: cal), .anxious)
        XCTAssertEqual(DailyLines.mood(from: [checkIn([.sleptBadly, .cramps], daysAgo: 0, from: now)], on: now, cal: cal), .tired)
        XCTAssertEqual(DailyLines.mood(from: [checkIn([.bloated, .happy], daysAgo: 0, from: now)], on: now, cal: cal), .achy)
        XCTAssertEqual(DailyLines.mood(from: [checkIn([.calm], daysAgo: 0, from: now)], on: now, cal: cal), .good)
    }

    func testFoggyAloneStaysWithTheCycle() {
        let now = date(2026, 11, 10)
        XCTAssertNil(DailyLines.mood(from: [checkIn([.foggy], daysAgo: 0, from: now)], on: now, cal: cal))
    }

    func testOnlyTodaysCheckInCounts() {
        let now = date(2026, 11, 10)
        XCTAssertNil(DailyLines.mood(from: [checkIn([.low], daysAgo: 1, from: now)], on: now, cal: cal))
        XCTAssertNil(DailyLines.mood(from: [checkIn([.low], daysAgo: 2, from: now)], on: now, cal: cal))
        XCTAssertEqual(DailyLines.mood(from: [checkIn([.low], daysAgo: 0, from: now)], on: now, cal: cal), .low)
    }

    func testYesterdayDoesNotOverrideToday() {
        let now = date(2026, 11, 10)
        let ins = [checkIn([.low], daysAgo: 1, from: now), checkIn([.happy], daysAgo: 0, from: now)]
        XCTAssertEqual(DailyLines.mood(from: ins, on: now, cal: cal), .good)
    }

    func testACheckInTodayPicksFromThatList() {
        let now = date(2026, 11, 10)
        let line = DailyLines.line(on: now, calendar: calendar28(), cycleNumber: 0,
                                   checkIns: [checkIn([.tired], daysAgo: 0, from: now)], cal: cal)
        XCTAssertTrue(DailyLines.lines(for: .tired).contains(line))
    }

    // MARK: the morning notification

    func testAfterTheTimeItStartsTomorrow() {
        let plan = LineNotifier.plan(from: date(2026, 11, 10, 9), minutes: 480, calendar: calendar28(),
                                     cycleNumber: 1, checkIns: [], cal: cal)
        XCTAssertEqual(plan.first?.id, "tide.line.2026-11-11")
        XCTAssertEqual(plan.first?.fire.hour, 8)
        XCTAssertEqual(plan.first?.fire.minute, 0)
    }

    func testBeforeTheTimeTodayIsIncluded() {
        let plan = LineNotifier.plan(from: date(2026, 11, 10, 7), minutes: 510, calendar: calendar28(),
                                     cycleNumber: 1, checkIns: [], cal: cal)
        XCTAssertEqual(plan.first?.id, "tide.line.2026-11-10")
        XCTAssertEqual(plan.first?.fire.hour, 8)
        XCTAssertEqual(plan.first?.fire.minute, 30)
    }

    func testTwoWeeksOfLinesEachMatchingItsDay() {
        let plan = LineNotifier.plan(from: date(2026, 11, 10, 7), minutes: 480, calendar: calendar28(),
                                     cycleNumber: 1, checkIns: [], cal: cal)
        XCTAssertEqual(plan.count, 14)
        XCTAssertEqual(Set(plan.map(\.id)).count, 14)
        XCTAssertEqual(plan.last?.id, "tide.line.2026-11-23")
        XCTAssertTrue(plan.allSatisfy { $0.id.hasPrefix(LineNotifier.prefix) })
        let day = date(2026, 11, 15, 0)
        XCTAssertEqual(plan[5].body, DailyLines.line(on: day, calendar: calendar28(), cycleNumber: 1, checkIns: [], cal: cal))
    }

    func testTiredOnlyFitsMidToLateLuteal() {
        XCTAssertFalse(DailyLines.tiredFits(window: .ovulatory, dayInWindow: 2, windowLength: 3))
        XCTAssertFalse(DailyLines.tiredFits(window: .earlyLuteal, dayInWindow: 0, windowLength: 8))
        XCTAssertFalse(DailyLines.tiredFits(window: .earlyLuteal, dayInWindow: 3, windowLength: 8))
        XCTAssertTrue(DailyLines.tiredFits(window: .earlyLuteal, dayInWindow: 4, windowLength: 8))
        XCTAssertTrue(DailyLines.tiredFits(window: .lateLuteal, dayInWindow: 0, windowLength: 5))
        XCTAssertFalse(DailyLines.tiredFits(window: .menstrual, dayInWindow: 1, windowLength: 5))
    }

    func testTiredCheckInEarlyLutealStaysWithTheCycle() {
        let cal28 = calendar28()
        let day = date(2026, 11, 17, 12) // cycle day 17, first days of early luteal
        let tired = CheckIn(day: cal.startOfDay(for: day), feelings: [.tired], cycleDay: 17)
        let line = DailyLines.line(on: day, calendar: cal28, cycleNumber: 1, checkIns: [tired], cal: cal)
        XCTAssertFalse(DailyLines.lines(for: .tired).contains(line))
    }
}
