import XCTest
@testable import Tide

final class DetailTests: XCTestCase {
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func cycle(_ length: Int = 28) -> CycleCalendar {
        CycleCalendar(lastPeriodStart: cal.date(from: DateComponents(year: 2026, month: 11, day: 1, hour: 9))!,
                      cycleLength: length, periodLength: 5, calendar: cal)
    }

    func testEveryMomentHasAFullDetail() {
        for moment in Moment.allCases {
            let d = moment.detail
            XCTAssertEqual(d.forecast.count, BodySignal.allCases.count, "\(moment)")
            XCTAssertTrue(d.forecast.allSatisfy { (0...1).contains($0) })
            XCTAssertFalse(d.nutrients.isEmpty || d.bestFor.isEmpty || d.expect.isEmpty, "\(moment)")
            XCTAssertTrue(d.nutrients.allSatisfy { !$0.foods.isEmpty }, "\(moment)")
            XCTAssertFalse(d.fuelNote.isEmpty)
            XCTAssertTrue((0...1).contains(d.intensity))
        }
    }

    func testForecastChangesGraduallyDayToDay() {
        let c = cycle()
        for day in 1..<28 {
            let a = CycleBlend.values(day: day, calendar: c) { $0.detail.forecast }
            let b = CycleBlend.values(day: day + 1, calendar: c) { $0.detail.forecast }
            let jump = zip(a, b).map { abs($0 - $1) }.max() ?? 0
            XCTAssertLessThan(jump, 0.35, "day \(day)")
        }
    }

    // muscle works the same all month, so the chart mustn't say otherwise
    func testStrengthRecoveryAndFocusStayNearlyFlat() {
        for (i, signal) in BodySignal.allCases.enumerated() where [.strength, .recovery, .focus].contains(signal) {
            let all = Moment.allCases.map { $0.detail.forecast[i] }
            XCTAssertLessThan(all.max()! - all.min()!, 0.2, signal.rawValue)
        }
    }

    func testMetabolismAndTemperatureRiseLate() {
        let c = cycle()
        func value(_ s: BodySignal, _ day: Int) -> Double {
            DayPage.make(for: cal.date(byAdding: .day, value: day - 1, to: c.lastPeriodStart)!, calendar: c).value(s)
        }
        XCTAssertGreaterThan(value(.metabolism, 25), value(.metabolism, 8))
        XCTAssertGreaterThan(value(.temperature, 22), value(.temperature, 8))
    }

    func testFuelShiftsFollowTheCycle() {
        XCTAssertEqual(Moment.lateFollicular.detail.carbs, .more)
        XCTAssertEqual(Moment.earlyLuteal.detail.protein, .more)
        XCTAssertEqual(Moment.lateLuteal.detail.calories, .more)
        XCTAssertEqual(Moment.earlyFollicular.detail.calories, .usual)
    }

    func testEachDayOfAMomentGetsItsOwnPickInOrder() {
        let c = cycle() // late luteal = days 24–27
        let late = Moment.lateLuteal.content
        for (offset, day) in (24...27).enumerated() {
            let page = DayPage.make(for: cal.date(byAdding: .day, value: day - 1, to: c.lastPeriodStart)!, calendar: c)
            XCTAssertEqual(page.moment, .lateLuteal)
            XCTAssertEqual(page.support[0], late.nourish[page.pick % late.nourish.count], "day \(day)")
            XCTAssertEqual(page.dayInMoment, offset)
        }
    }

    func testHormoneModelShapes() {
        let m = HormoneModel(calendar: cycle())
        // LH surges just before ovulation (day 14 in a 28-day cycle)
        XCTAssertGreaterThan(m.level(.lh, day: 13), 0.6)
        XCTAssertLessThan(m.level(.lh, day: 5), 0.15)
        // progesterone peaks in mid-luteal and is low in the follicular phase
        XCTAssertGreaterThan(m.level(.progesterone, day: 21), m.level(.progesterone, day: 8) + 0.5)
        // estrogen's pre-ovulation peak is higher than its luteal hump
        XCTAssertGreaterThan(m.level(.estrogen, day: 13), m.level(.estrogen, day: 21))
        // directions
        XCTAssertEqual(m.trend(.estrogen, day: 10), .rising)
        XCTAssertEqual(m.trend(.progesterone, day: 26), .falling)
    }

    // warm by default, as awakening fertility has it
    func testNoMealIsIcedOrBlended() {
        for moment in Moment.allCases {
            let plan = moment.meals
            for meal in plan.breakfast + plan.lunch + plan.dinner + plan.snack {
                for word in ["smoothie", "overnight", "iced", "frozen"] {
                    XCTAssertFalse(meal.name.split(separator: " ").contains { $0 == word }, "\(moment): \(meal.name)")
                }
            }
        }
    }
}
