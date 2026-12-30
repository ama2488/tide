import XCTest
@testable import Tide

final class LookAheadTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        return c
    }()

    /// Day `day` of a cycle that started on october 20, across the clock change.
    private func ahead(day: Int, length: Int = 29, period: Int = 5, grace: Int = 10) -> LookAhead {
        let start = cal.date(from: DateComponents(year: 2026, month: 10, day: 20, hour: 9))!
        return LookAhead(calendar: CycleCalendar(lastPeriodStart: start, cycleLength: length, periodLength: period, calendar: cal, lateGrace: grace),
                         today: cal.date(byAdding: .day, value: day - 1, to: start)!)
    }

    func testOneLapCoversEveryDayOnce() {
        for length in [20, 28, 29, 45] {
            for day in 1...length {
                let a = ahead(day: day, length: length)
                XCTAssertEqual(Set((0..<length).map(a.wheelDay)), Set(1...length))
                for offset in 0..<length {
                    let d = a.wheelDay(offset: offset)
                    XCTAssertEqual(a.offset(forDay: d), offset)
                    // the page for that date agrees with the spot on the wheel
                    XCTAssertEqual(a.page(offset: offset).cycleDay, d)
                    XCTAssertEqual(a.isEstimate(offset: offset), day + offset > length)
                }
            }
        }
    }

    func testColorFillsThePhaseUpToTheDay() throws {
        for length in [20, 28, 29, 45] {
            let a = ahead(day: 1, length: length)
            var last: (phase: Phase, to: Double)?
            for day in 1...length {
                let phase = a.calendar.phase(forDay: day)
                let arc = try XCTUnwrap(a.arc(of: phase)), fill = try XCTUnwrap(a.filled(upTo: day))
                XCTAssertEqual(fill.from, arc.from)
                XCTAssertLessThanOrEqual(fill.to, arc.to)
                if let last, last.phase == phase { XCTAssertGreaterThan(fill.to, last.to, "day \(day) of \(length)") }
                last = (phase, fill.to)
            }
            // the last day fills the phase to its end
            XCTAssertEqual(a.filled(upTo: length)?.to, a.arc(of: .luteal)?.to)
        }
    }

    func testAPointOnTheRingIsTheDayDrawnThere() {
        let a = ahead(day: 20)
        for day in 1...29 { XCTAssertEqual(a.day(at: (Double(day) - 0.5) / 29), day) }
        XCTAssertEqual(a.day(at: 0), 1)
        XCTAssertEqual(a.day(at: -0.001), 29)
        XCTAssertEqual(a.day(at: 1), 1)
    }

    func testTheDaysAheadMatchWhatHomeWillShow() {
        let a = ahead(day: 20)
        for offset in 0...9 {
            let later = DayPage.make(for: a.date(offset: offset), calendar: a.calendar, includeSeeds: false)
            XCTAssertEqual(a.page(offset: offset).support.map(\.id), later.support.map(\.id))
            XCTAssertEqual(a.page(offset: offset).readings.energyLabel, later.readings.energyLabel)
        }
    }

    func testALatePeriodWaits() {
        let a = ahead(day: 31)
        XCTAssertTrue(a.isWaiting)
        for day in 1...29 { XCTAssertEqual(a.offset(forDay: day), 0) }
        XCTAssertEqual(a.wheelDay(offset: 0), 29)
        XCTAssertEqual(a.page(offset: 0).moment, .beforeBleeding)
        XCTAssertEqual(a.distance(offset: 0), "today")
        XCTAssertEqual(a.comingUp, "your period, any day now")
    }

    func testWords() {
        let a = ahead(day: 20)
        XCTAssertEqual(a.comingUp, "mid luteal, tomorrow")
        XCTAssertEqual(a.distance(offset: 0), "today")
        XCTAssertEqual(a.distance(offset: 1), "tomorrow")
        XCTAssertEqual(a.distance(offset: 3), "in 3 days")
        XCTAssertEqual(a.distance(offset: 24), "in about 24 days")
        XCTAssertEqual(a.page(offset: 24).moment, .ovulation)
        XCTAssertEqual(ahead(day: 21).comingUp, "late luteal, in 4 days")
        XCTAssertEqual(ahead(day: 29).comingUp, "your period, maybe tomorrow")
        XCTAssertEqual(ahead(day: 29).distance(offset: 1), "maybe tomorrow")
    }

    /// The home page's moon stays between the words above it and below it, all
    /// cycle long, on the narrowest and widest phones.
    func testTheMoonHasRoomOnEveryDay() {
        let widths: [CGFloat] = [375, 393, 440]
        for width in widths {
            for step in 0..<100 {
                let c = MoonSpot.home(width: width, sky: 476, phase: Double(step) / 100)
                XCTAssertGreaterThan(c.y - MoonDial.reach, 244)          // under a two-line quote
                XCTAssertLessThan(c.y + MoonDial.reach + 13, 456)        // "look ahead" clears the page's words
                XCTAssertGreaterThan(c.x - MoonDial.reach, 16)
                XCTAssertLessThan(c.x + MoonDial.reach, width - 16)
            }
        }
    }
}
