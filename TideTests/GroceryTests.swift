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

    private func names(_ plan: GroceryPlan) -> [String] {
        plan.aisles.flatMap(\.items).map(\.name)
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

    // MARK: this week (fresh)

    func testWeekIsOnlyFreshAisles() {
        let w = GroceryPlan.make(from: date(2026, 11, 17), calendar: make(), seedCycling: true, kind: .week)
        XCTAssertEqual(w.aisles.map(\.aisle), [.produce, .meatAndFish, .dairyAndEggs])
        XCTAssertFalse(names(w).contains("ginger tea"))
        XCTAssertFalse(names(w).contains("dark chocolate"))
        XCTAssertFalse(names(w).contains("magnesium"))
    }

    func testWeekCrossingIntoTheFiveDaysBuysForBoth() {   // Fri Nov 20 – Thu Nov 26
        let n = names(GroceryPlan.make(from: date(2026, 11, 20), calendar: make(), seedCycling: false, kind: .week))
        XCTAssertTrue(n.contains("turkey"))         // after ovulation only
        XCTAssertTrue(n.contains("pomegranate"))    // the 5 days before only
        XCTAssertEqual(n.filter { $0 == "sweet potatoes & squash" }.count, 1)   // in both, listed once
    }

    func testTodaysItemsComeFirstInEachAisle() {
        let w = GroceryPlan.make(from: date(2026, 11, 20), calendar: make(), seedCycling: false, kind: .week)
        let produce = w.aisles.first { $0.aisle == .produce }!.items.map(\.name)
        XCTAssertLessThan(produce.firstIndex(of: "bananas")!, produce.firstIndex(of: "pomegranate")!)
    }

    func testWeekIntoYourPeriod() {           // Thu Nov 26 – Wed Dec 2
        let n = names(GroceryPlan.make(from: date(2026, 11, 26), calendar: make(), seedCycling: false, kind: .week))
        XCTAssertTrue(n.contains("pomegranate"))
        XCTAssertTrue(n.contains("beef or lamb"))   // your period
    }

    func testLatePeriodStaysTheFiveDaysBefore() {
        var c = make()
        c.lateGrace = 7
        let n = names(GroceryPlan.make(from: date(2026, 11, 27), calendar: c, seedCycling: false, kind: .week))
        XCTAssertTrue(n.contains("pomegranate"))
        XCTAssertFalse(n.contains("beef or lamb"))
    }

    func testShortCycleSkipsAPartWithNoDays() {   // 21/7: no "after your period" days
        let c = CycleCalendar(lastPeriodStart: date(2026, 11, 1), cycleLength: 21, periodLength: 7, calendar: cal)
        let n = names(GroceryPlan.make(from: date(2026, 11, 6), calendar: c, seedCycling: false, kind: .week))
        XCTAssertFalse(n.contains("sprouts"))       // only on the follicular list
    }

    // MARK: stock up (shelf-stable, a whole cycle)

    func testStockUpIsOnlyShelfStableAisles() {
        let s = GroceryPlan.make(from: date(2026, 11, 10), calendar: make(), seedCycling: true, kind: .stockUp)
        XCTAssertEqual(s.aisles.map(\.aisle), [.pantry, .teas, .supplements])
        XCTAssertFalse(names(s).contains("spinach"))
    }

    func testStockUpCoversEveryPartOfTheCycle() {
        for start in [date(2026, 11, 1), date(2026, 11, 14), date(2026, 11, 27)] {
            let n = names(GroceryPlan.make(from: start, calendar: make(), seedCycling: false, kind: .stockUp))
            XCTAssertTrue(n.contains("red raspberry leaf tea"), "your period")
            XCTAssertTrue(n.contains("matcha"), "after your period")
            XCTAssertTrue(n.contains("rose tea"), "mid-cycle")
            XCTAssertTrue(n.contains("cinnamon tea"), "after ovulation")
            XCTAssertTrue(n.contains("passionflower tea"), "the 5 days before")
        }
    }

    func testStockUpHasBothSupplementsAndSeedsOnlyWhenOn() {
        let on = names(GroceryPlan.make(from: date(2026, 11, 10), calendar: make(), seedCycling: true, kind: .stockUp))
        XCTAssertTrue(on.contains("magnesium") && on.contains("omega-3s"))
        XCTAssertTrue(on.contains("flax & pumpkin seeds") && on.contains("sunflower & sesame seeds"))

        let off = names(GroceryPlan.make(from: date(2026, 11, 10), calendar: make(), seedCycling: false, kind: .stockUp))
        XCTAssertTrue(off.contains("magnesium"))     // supplements don't depend on the seed setting
        XCTAssertFalse(off.contains("flax & pumpkin seeds") || off.contains("sunflower & sesame seeds"))
    }

    func testNothingAppearsTwice() {
        for kind in [GroceryPlan.Kind.week, .stockUp] {
            let n = names(GroceryPlan.make(from: date(2026, 11, 1), calendar: make(), seedCycling: true, kind: kind))
            XCTAssertEqual(Set(n).count, n.count)
        }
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

    func testClearingOneListLeavesTheOther() {
        let now = Date()
        var t = GroceryTicks(ticked: [:])
        t.toggle("week|salmon", now: now)
        t.toggle("stockUp|salmon", now: now)
        t.clear(prefix: "week|")
        XCTAssertFalse(t.isTicked("week|salmon", now: now))
        XCTAssertTrue(t.isTicked("stockUp|salmon", now: now))
    }
}
