import XCTest
@testable import Tide

final class GroceryTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: 9))!
    }

    /// 28-day cycle starting Sunday Nov 1 2026: your period days 1–5, after
    /// your period 6–12, mid-cycle 13–15, after ovulation 16–23, the 5 days
    /// before 24–28. The nightly magnesium & omega-3s run from day 20.
    private func make(cycle: Int = 28, period: Int = 5) -> CycleCalendar {
        CycleCalendar(lastPeriodStart: date(2026, 11, 1), cycleLength: cycle, periodLength: period, calendar: cal)
    }

    private func day(_ y: Int, _ m: Int, _ d: Int) -> Date { cal.startOfDay(for: date(y, m, d)) }

    private func lines(_ plan: GroceryPlan) -> [String: GroceryPlan.Line] {
        Dictionary(uniqueKeysWithValues: plan.aisles.flatMap(\.lines).map { ($0.item.name, $0) })
    }

    // MARK: lists

    func testEveryWindowHasAShortRealList() {
        for w in CycleWindow.allCases {
            let items = GroceryLibrary.items(for: w)
            XCTAssertTrue((11...16).contains(items.count), "\(w) has \(items.count)")
            XCTAssertEqual(Set(items.map(\.name)).count, items.count, "duplicate in \(w)")
            XCTAssertFalse(items.contains { $0.why.isEmpty || $0.name != $0.name.lowercased() }, "\(w)")
            XCTAssertTrue(items.contains { $0.aisle == .teas }, "\(w) has no teas")
        }
    }

    func testSupplementsAreOnlyTheTwoTidailySuggests() {
        XCTAssertEqual(GroceryLibrary.supplements.map(\.name), ["magnesium", "omega-3s"])
        XCTAssertTrue(GroceryLibrary.supplements.allSatisfy { $0.aisle == .supplements })
    }

    // MARK: the week

    func testWeekInsideOnePart() {            // Nov 17–23, all after ovulation
        let w = GroceryPlan.make(from: date(2026, 11, 17), calendar: make(), seedCycling: false)
        XCTAssertEqual(w.spans.map(\.window), [.earlyLuteal])
        let foodAndTea = w.aisles.filter { $0.aisle != .supplements }.flatMap(\.lines)
        XCTAssertTrue(foodAndTea.allSatisfy { $0.from == nil })
    }

    func testWeekCrossingIntoTheFiveDaysBefore() {   // Fri Nov 20 – Thu Nov 26
        let w = GroceryPlan.make(from: date(2026, 11, 20), calendar: make(), seedCycling: false)
        XCTAssertEqual(w.spans.map(\.window), [.earlyLuteal, .lateLuteal])
        XCTAssertEqual(w.headerLine, "fri–mon after ovulation · tue–thu the 5 days before")
        let l = lines(w)
        XCTAssertEqual(l["dark chocolate"]?.from, day(2026, 11, 24))
        XCTAssertEqual(l["passionflower tea"]?.from, day(2026, 11, 24))
        XCTAssertNil(l["sweet potatoes & squash"]?.from)   // in both lists, so from today
        XCTAssertNil(l["chamomile tea"]?.from)
    }

    func testTodaysItemsComeFirstInEachAisle() {
        let w = GroceryPlan.make(from: date(2026, 11, 20), calendar: make(), seedCycling: false)
        for group in w.aisles {
            let firstLater = group.lines.firstIndex { $0.from != nil } ?? group.lines.count
            XCTAssertTrue(group.lines[firstLater...].allSatisfy { $0.from != nil })
        }
        let present = Aisle.allCases.filter { a in w.aisles.contains { $0.aisle == a } }
        XCTAssertEqual(w.aisles.map(\.aisle), present)
    }

    func testWeekIntoYourPeriod() {           // Thu Nov 26 – Wed Dec 2
        let w = GroceryPlan.make(from: date(2026, 11, 26), calendar: make(), seedCycling: false)
        XCTAssertEqual(w.spans.map(\.window), [.lateLuteal, .menstrual])
        XCTAssertEqual(w.headerLine, "thu–sat the 5 days before · sun–wed your period")
        XCTAssertEqual(lines(w)["red raspberry leaf tea"]?.from, day(2026, 11, 29))
    }

    func testLatePeriodStaysTheFiveDaysBefore() {
        var c = make()
        c.lateGrace = 7
        let w = GroceryPlan.make(from: date(2026, 11, 27), calendar: c, seedCycling: false)
        XCTAssertEqual(w.spans.map(\.window), [.lateLuteal])
    }

    func testShortCycleSkipsAPartWithNoDays() {   // 21/7: no "after your period" days
        let c = CycleCalendar(lastPeriodStart: date(2026, 11, 1), cycleLength: 21, periodLength: 7, calendar: cal)
        let w = GroceryPlan.make(from: date(2026, 11, 6), calendar: c, seedCycling: false)
        XCTAssertFalse(w.spans.contains { $0.window == .follicular })
    }

    // MARK: seeds and supplements

    func testSeedsFollowTheSwitchAndTheSetting() {   // Nov 12–18 crosses ovulation (day 14)
        let on = lines(GroceryPlan.make(from: date(2026, 11, 12), calendar: make(), seedCycling: true))
        XCTAssertNotNil(on["flax & pumpkin seeds"])
        XCTAssertNil(on["flax & pumpkin seeds"]?.from)
        XCTAssertEqual(on["sunflower & sesame seeds"]?.from, day(2026, 11, 15))

        let off = GroceryPlan.make(from: date(2026, 11, 12), calendar: make(), seedCycling: false)
        XCTAssertFalse(off.aisles.flatMap(\.lines).contains { $0.item.why == "seed cycling" })
    }

    func testSupplementsOnlyNearThePeriod() {
        let early = GroceryPlan.make(from: date(2026, 11, 10), calendar: make(), seedCycling: false)
        XCTAssertFalse(early.aisles.contains { $0.aisle == .supplements })

        let near = lines(GroceryPlan.make(from: date(2026, 11, 17), calendar: make(), seedCycling: false))
        XCTAssertEqual(near["magnesium"]?.from, day(2026, 11, 20))   // the nightly pair starts day 20
        XCTAssertEqual(near["omega-3s"]?.from, day(2026, 11, 20))

        // supplements don't depend on the seed-cycling setting
        let seedsOn = lines(GroceryPlan.make(from: date(2026, 11, 17), calendar: make(), seedCycling: true))
        XCTAssertNotNil(seedsOn["magnesium"])
    }

    // MARK: the month

    func testMonthCoversEveryPart() {
        let m = GroceryPlan.make(from: date(2026, 11, 1), calendar: make(), seedCycling: true, days: 28)
        XCTAssertEqual(m.spans.map(\.window), [.menstrual, .follicular, .ovulatory, .earlyLuteal, .lateLuteal])
        let l = lines(m)
        XCTAssertNotNil(l["flax & pumpkin seeds"])
        XCTAssertNotNil(l["sunflower & sesame seeds"])
        XCTAssertEqual(l["sunflower & sesame seeds"]?.from, day(2026, 11, 15))
        XCTAssertEqual(m.headerLines.count, 5)
        XCTAssertEqual(m.label(day(2026, 11, 24)), "nov 24")
    }

    func testWeekLabelsAreWeekdays() {
        let w = GroceryPlan.make(from: date(2026, 11, 20), calendar: make(), seedCycling: false)
        XCTAssertEqual(w.label(day(2026, 11, 24)), "tue")
    }

    // MARK: ticks

    func testTickLastsThreeDays() {
        var t = GroceryTicks(ticked: [:])
        let now = date(2026, 11, 20)
        t.toggle("bananas", now: now)
        XCTAssertTrue(t.isTicked("bananas", now: now.addingTimeInterval(2 * 86_400)))
        XCTAssertFalse(t.isTicked("bananas", now: now.addingTimeInterval(3 * 86_400 + 1)))
    }

    func testTickTwiceUnticks() {
        var t = GroceryTicks(ticked: [:])
        let now = date(2026, 11, 20)
        t.toggle("bananas", now: now)
        t.toggle("bananas", now: now)
        XCTAssertFalse(t.isTicked("bananas", now: now))
    }

    func testTicksSurviveReopeningButNotThreeDays() {
        let d = UserDefaults(suiteName: "GroceryTests")!
        d.removePersistentDomain(forName: "GroceryTests")
        let now = date(2026, 11, 20)
        var t = GroceryTicks(ticked: [:])
        t.toggle("bananas", now: now)
        t.save(d)
        XCTAssertTrue(GroceryTicks.load(d, now: now).isTicked("bananas", now: now))
        XCTAssertTrue(GroceryTicks.load(d, now: now.addingTimeInterval(86_400)).isTicked("bananas", now: now.addingTimeInterval(86_400)))
        XCTAssertTrue(GroceryTicks.load(d, now: now.addingTimeInterval(4 * 86_400)).ticked.isEmpty)
    }
}
