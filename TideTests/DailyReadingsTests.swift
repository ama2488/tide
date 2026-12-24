import XCTest
@testable import Tide

final class DailyReadingsTests: XCTestCase {
    private func cycle(_ length: Int, _ period: Int) -> CycleCalendar {
        CycleCalendar(lastPeriodStart: Date(timeIntervalSince1970: 0), cycleLength: length, periodLength: period, lateGrace: 10)
    }

    func testWordsChangeEveryDayInATypicalCycle() {
        for length in 25...30 {
            let c = cycle(length, 5)
            for day in 2...length {
                let a = DailyReadings.readings(day: day - 1, calendar: c), b = DailyReadings.readings(day: day, calendar: c)
                XCTAssertNotEqual(a.energyWhy, b.energyWhy, "\(length): day \(day)")
                XCTAssertNotEqual(a.attentionWhy, b.attentionWhy, "\(length): day \(day)")
            }
        }
    }

    func testAnyCycleRunsFromTheFirstWordsToTheLast() {
        for length in 20...45 {
            for period in 2...8 {
                let c = cycle(length, period)
                for moment in Moment.allCases {
                    let steps = DailyReadings.steps(for: moment)
                    guard let days = c.days(of: moment), days.count > 1, !steps.isEmpty else { continue }
                    XCTAssertEqual(DailyReadings.readings(day: days.lowerBound, calendar: c).energyLabel, steps.first?.energyLabel)
                    XCTAssertEqual(DailyReadings.readings(day: days.upperBound, calendar: c).energyLabel, steps.last?.energyLabel)
                }
                for day in 1...(length + 10) {
                    let r = DailyReadings.readings(day: day, calendar: c)
                    XCTAssertTrue((0...1).contains(r.energy) && (0...1).contains(r.attention), "\(length)/\(period): day \(day)")
                }
            }
        }
    }

    func testEnergyFallsAndAttentionTurnsInThroughLuteal() {
        let c = cycle(29, 5), days = (17...29).map { DailyReadings.readings(day: $0, calendar: c) }
        for (a, b) in zip(days, days.dropFirst()) {
            XCTAssertGreaterThan(a.energy, b.energy)
            XCTAssertLessThan(a.attention, b.attention)
        }
    }

    func testTheMomentsOwnLinesAreAllStillUsed() {
        for moment in Moment.allCases {
            let steps = DailyReadings.steps(for: moment), own = moment.content.readings
            guard !steps.isEmpty else { continue }
            XCTAssertTrue(steps.contains { $0.energyWhy == own.energyWhy }, "\(moment)")
            XCTAssertTrue(steps.contains { $0.attentionWhy == own.attentionWhy }, "\(moment)")
        }
    }
}
