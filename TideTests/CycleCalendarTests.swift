import XCTest
@testable import Tide

final class CycleCalendarTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: 9))!
    }

    private func make(cycle: Int = 28, period: Int = 5) -> CycleCalendar {
        CycleCalendar(lastPeriodStart: date(2026, 11, 1), cycleLength: cycle, periodLength: period, calendar: cal)
    }

    func testStartDateIsDayOne() {
        XCTAssertEqual(make().cycleDay(on: date(2026, 11, 1)), 1)
    }

    func testDaysCountAndWrap() {
        let c = make()
        XCTAssertEqual(c.cycleDay(on: date(2026, 11, 28)), 28)
        XCTAssertEqual(c.cycleDay(on: date(2026, 11, 29)), 1)
        XCTAssertEqual(c.cycleDay(on: date(2027, 1, 1)), 6) // 61 days later
    }

    func testDatesBeforeStartProjectBackward() {
        XCTAssertEqual(make().cycleDay(on: date(2026, 10, 31)), 28)
    }

    func testTypicalPhases() {
        let c = make()
        XCTAssertEqual(c.ovulationDay, 14)
        XCTAssertEqual((1...5).map(c.phase(forDay:)), Array(repeating: .menstrual, count: 5))
        XCTAssertEqual((6...12).map(c.phase(forDay:)), Array(repeating: .follicular, count: 7))
        XCTAssertEqual((13...15).map(c.phase(forDay:)), Array(repeating: .ovulatory, count: 3))
        XCTAssertEqual((16...28).map(c.phase(forDay:)), Array(repeating: .luteal, count: 13))
    }

    func testBoundsMatchPhaseForDay() {
        for cycle in 21...45 {
            for period in 2...10 {
                let c = make(cycle: cycle, period: period)
                for day in 1...cycle {
                    let b = c.bounds(of: c.phase(forDay: day))
                    XCTAssertTrue(b.start <= day && day <= b.end, "cycle \(cycle) period \(period) day \(day)")
                }
            }
        }
    }

    func testShortCycleSkipsFollicular() {
        let c = make(cycle: 21, period: 8)
        let b = c.bounds(of: .follicular)
        XCTAssertLessThan(b.end, b.start)
    }

    func testDaysUntilNextPeriod() {
        let c = make()
        XCTAssertEqual(c.daysUntilNextPeriod(from: date(2026, 11, 28)), 1)
        XCTAssertEqual(c.daysUntilNextPeriod(from: date(2026, 11, 1)), 28)
    }

    // MARK: moments

    func testMomentsForATypicalCycle() {
        let c = make() // 28-day cycle, 5-day period, ovulation day 14
        let expected: [(ClosedRange<Int>, Moment)] = [
            (1...1, .firstDay), (2...4, .menstrual), (5...5, .endOfBleed),
            (6...6, .intoFollicular), (7...9, .earlyFollicular), (10...12, .lateFollicular),
            (13...13, .intoOvulation), (14...15, .ovulation),
            (16...16, .intoLuteal), (17...19, .earlyLuteal), (20...23, .midLuteal),
            (24...27, .lateLuteal), (28...28, .beforeBleeding),
        ]
        for (days, moment) in expected {
            for day in days { XCTAssertEqual(c.moment(forDay: day), moment, "day \(day)") }
        }
    }

    func testEveryDayOfEveryCycleShapeHasAMoment() {
        for cycle in 21...45 {
            for period in 1...10 {
                let c = make(cycle: cycle, period: period)
                for day in 1...cycle {
                    XCTAssertEqual(c.moment(forDay: day).phase, c.phase(forDay: day),
                                   "cycle \(cycle) period \(period) day \(day)")
                }
                XCTAssertEqual(c.moment(forDay: 1), .firstDay)
                XCTAssertEqual(c.moment(forDay: cycle), .beforeBleeding)
            }
        }
    }

    func testRunningLateStaysBeforeBleeding() {
        let c = CycleCalendar(lastPeriodStart: date(2026, 11, 1), cycleLength: 28, periodLength: 5,
                              calendar: cal, lateGrace: 10)
        XCTAssertEqual(c.moment(on: date(2026, 12, 1)), .beforeBleeding) // day 31
    }

    func testEveryMomentHasCompleteContent() {
        for moment in Moment.allCases {
            let c = moment.content
            XCTAssertFalse(c.body.isEmpty)
            XCTAssertFalse(c.nourish.isEmpty || c.steep.isEmpty || c.move.isEmpty || c.tend.isEmpty, "\(moment)")
            XCTAssertFalse(c.words.isEmpty)
            XCTAssertEqual(c.art.palette.count, 4)
            XCTAssertTrue((0...1).contains(c.readings.energy) && (0...1).contains(c.readings.attention))
            for item in c.nourish + c.steep + c.move + c.tend {
                XCTAssertFalse(item.action.isEmpty || item.why.isEmpty, "\(moment): \(item.name)")
            }
        }
    }

    func testEveryPickGetsItsTurnWithinAFewCycles() {
        for length in [24, 28, 33] {
            let c = make(cycle: length)
            var shown: [Moment: Set<String>] = [:]
            for offset in 0..<(length * 14) {
                let page = DayPage.make(for: cal.date(byAdding: .day, value: offset, to: date(2026, 11, 1))!, calendar: c)
                for s in page.support { shown[page.moment, default: []].insert("\(s.kind) \(s.name)") }
            }
            for (moment, names) in shown {
                let k = moment.content
                for s in k.nourish + k.steep + k.move + k.tend {
                    XCTAssertTrue(names.contains("\(s.kind) \(s.name)"), "\(length)-day cycle, \(moment): \(s.name) never shows")
                }
            }
        }
    }

    func testPicksHoldStillAllThroughACycle() {
        let c = make()
        let turns = (0..<28).map { offset -> Int in
            let d = cal.date(byAdding: .day, value: offset, to: date(2026, 11, 1))!
            return DayPage.turn(for: d, cycleDay: c.cycleDay(on: d), calendar: c)
        }
        XCTAssertEqual(Set(turns).count, 1)
        let next = date(2026, 11, 29)
        XCTAssertEqual(DayPage.turn(for: next, cycleDay: c.cycleDay(on: next), calendar: c), turns[0] + 1)
    }

    func testPageHasOneOfEachKindAndOptionalSeeds() {
        let c = make()
        for offset in 0..<28 {
            let d = cal.date(byAdding: .day, value: offset, to: date(2026, 11, 1))!
            let page = DayPage.make(for: d, calendar: c)
            XCTAssertEqual(page.support.map(\.kind), [.nourish, .steep, .move, .tend])
            XCTAssertNotNil(page.seeds)
            XCTAssertNil(DayPage.make(for: d, calendar: c, includeSeeds: false).seeds)
        }
    }

    func testEveryDayIsPaintedDifferently() {
        for cycle in [24, 28, 33] {
            let c = make(cycle: cycle)
            let paintings = (1...cycle).map { PaintingState.make(day: $0, calendar: c) }
            let looks = Set(paintings.map { "\($0.hexes)|\($0.growth)|\($0.moonPhase)" })
            XCTAssertEqual(looks.count, cycle, "cycle \(cycle)")
        }
    }

    func testColorsShiftGraduallyFromDayToDay() {
        let c = make()
        func channels(_ h: UInt32) -> [Int] { [Int((h >> 16) & 0xFF), Int((h >> 8) & 0xFF), Int(h & 0xFF)] }
        for day in 1..<28 {
            let a = PaintingState.make(day: day, calendar: c).hexes[0]
            let b = PaintingState.make(day: day + 1, calendar: c).hexes[0]
            let jump = zip(channels(a), channels(b)).map { abs($0 - $1) }.max() ?? 0
            XCTAssertLessThan(jump, 140, "day \(day) → \(day + 1)")
        }
    }

    func testGestureGrowsThroughTheSeason() {
        let c = make()
        let early = PaintingState.make(day: 7, calendar: c).growth
        let late = PaintingState.make(day: 12, calendar: c).growth
        XCTAssertLessThan(early, late)
    }

    func testMoonFollowsTheCycle() {
        let c = make()
        XCTAssertEqual(DayPage.make(for: date(2026, 11, 1), calendar: c).moonPhase, 0, accuracy: 0.001)
        XCTAssertEqual(DayPage.make(for: date(2026, 11, 14), calendar: c).moonPhase, 0.46, accuracy: 0.02)
    }

    func testSeedCyclingSwitchesAfterOvulation() {
        let c = make() // ovulation on day 14
        XCTAssertEqual(Library.seeds(forDay: 1, ovulationDay: c.ovulationDay).name, "flax + pumpkin")
        XCTAssertEqual(Library.seeds(forDay: 14, ovulationDay: c.ovulationDay).name, "flax + pumpkin")
        XCTAssertEqual(Library.seeds(forDay: 15, ovulationDay: c.ovulationDay).name, "sunflower + sesame")
        XCTAssertEqual(Library.seeds(forDay: 28, ovulationDay: c.ovulationDay).name, "sunflower + sesame")
        // switch days get a nudge, but keep the same id so check-offs stay put
        let switchDay = Library.seeds(forDay: 15, ovulationDay: 14)
        XCTAssertTrue(switchDay.action.hasPrefix("time to switch"))
        XCTAssertEqual(switchDay.id, Library.seeds(forDay: 20, ovulationDay: 14).id)
        XCTAssertTrue(Library.seeds(forDay: 1, ovulationDay: 14).action.hasPrefix("new cycle"))
    }
}
