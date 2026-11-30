import XCTest
@testable import Tide

final class RitualTests: XCTestCase {
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: 9))!
    }

    /// 28-day cycle starting nov 1: menstrual 1–5, follicular 6–12,
    /// ovulatory 13–15, early luteal 16–23, late luteal 24–28.
    private let cycle: CycleCalendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return CycleCalendar(lastPeriodStart: c.date(from: DateComponents(year: 2026, month: 11, day: 1, hour: 9))!,
                             cycleLength: 28, periodLength: 5, calendar: c)
    }()

    func testWindows() {
        XCTAssertEqual(cycle.window(forDay: 3), .menstrual)
        XCTAssertEqual(cycle.window(forDay: 8), .follicular)
        XCTAssertEqual(cycle.window(forDay: 14), .ovulatory)
        XCTAssertEqual(cycle.window(forDay: 20), .earlyLuteal)
        XCTAssertEqual(cycle.window(forDay: 26), .lateLuteal)
    }

    func testRitualsShowOnlyInTheirWindows() {
        let tea = Ritual(name: "follicular tea", kind: .steep, windows: [.follicular])

        let follicularDay = DayPage.make(for: date(2026, 11, 8), calendar: cycle, rituals: [tea])
        XCTAssertEqual(follicularDay.rituals.map(\.id), [tea.id])
        XCTAssertEqual(follicularDay.support.map(\.kind), [.nourish, .steep, .move, .tend]) // curated picks stay

        let lutealDay = DayPage.make(for: date(2026, 11, 20), calendar: cycle, rituals: [tea])
        XCTAssertTrue(lutealDay.rituals.isEmpty)
    }

    func testSeveralRitualsForTheSameWindowAllShow() {
        let a = Ritual(name: "tea a", kind: .steep, windows: [.lateLuteal])
        let b = Ritual(name: "tea b", kind: .steep, windows: [.lateLuteal])
        let page = DayPage.make(for: date(2026, 11, 26), calendar: cycle, rituals: [a, b])
        XCTAssertEqual(page.rituals.map(\.name), ["tea a", "tea b"])
    }

    func testRitualIdsAreUniqueEvenWithSameName() {
        let a = Ritual(name: "same", windows: [.menstrual])
        let b = Ritual(name: "same", windows: [.menstrual])
        XCTAssertNotEqual(a.suggestion.id, b.suggestion.id)
    }

    func testDaysUntilAWindow() {
        let nov20 = date(2026, 11, 20) // day 20, early luteal
        XCTAssertEqual(cycle.daysUntil(.earlyLuteal, from: nov20), 0)
        XCTAssertEqual(cycle.daysUntil(.lateLuteal, from: nov20), 4)   // day 24
        XCTAssertEqual(cycle.daysUntil(.menstrual, from: nov20), 9)    // next day 1
        XCTAssertEqual(cycle.daysUntil(.follicular, from: nov20), 14)  // next day 6
    }

    func testDescribe() {
        XCTAssertEqual(CycleWindow.describe(Set(CycleWindow.allCases)), "every day")
        XCTAssertEqual(CycleWindow.describe([.earlyLuteal, .lateLuteal]), "luteal")
        XCTAssertEqual(CycleWindow.describe([.lateLuteal]), "late luteal")
        XCTAssertEqual(CycleWindow.describe([.follicular, .menstrual]), "menstrual, follicular")
    }

    func testProtocolCarriesItsItems() {
        let luteal = Ritual(name: "rich sol · luteal", kind: .steep, windows: [.earlyLuteal, .lateLuteal],
                            items: ["tea a", "tea b", "tea c"])
        let page = DayPage.make(for: date(2026, 11, 20), calendar: cycle, rituals: [luteal])
        XCTAssertEqual(page.rituals.first?.suggestion.details, ["tea a", "tea b", "tea c"])
        XCTAssertTrue(luteal.isProtocol)
        XCTAssertEqual(SuggestionKind.steep.itemNoun(3), "teas")
    }

    func testRitualsSavedBeforeProtocolsStillLoad() throws {
        let old = #"[{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","name":"moon tea","note":"","kind":"steep","windows":["menstrual"]}]"#
        let rituals = try JSONDecoder().decode([Ritual].self, from: Data(old.utf8))
        XCTAssertEqual(rituals.first?.name, "moon tea")
        XCTAssertEqual(rituals.first?.items, [])
        XCTAssertEqual(rituals.first?.windows, [.menstrual])
    }

    func testStoreDropsEmptyProtocolLines() {
        let store = CycleStore(defaults: UserDefaults(suiteName: "tide.tests.\(UUID().uuidString)")!)
        store.save(Ritual(name: "protocol", windows: [.follicular], items: [" tea a ", "", "  "]))
        XCTAssertEqual(store.rituals.first?.items, ["tea a"])
    }

    func testStorePersistsRituals() {
        let defaults = UserDefaults(suiteName: "tide.tests.\(UUID().uuidString)")!
        let store = CycleStore(defaults: defaults)
        store.save(Ritual(name: "  moon tea  ", windows: [.menstrual]))
        XCTAssertEqual(store.rituals.first?.name, "moon tea")
        XCTAssertEqual(CycleStore(defaults: defaults).rituals.count, 1)
        store.delete(store.rituals[0])
        XCTAssertTrue(store.rituals.isEmpty)
    }
}
