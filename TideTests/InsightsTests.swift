import XCTest
@testable import Tide

final class InsightsTests: XCTestCase {
    private let cal = Calendar.current
    private let base = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_700_000_000))

    private func day(_ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: base)! }

    /// Period starts every `length` days.
    private func periods(_ count: Int, length: Int = 28, lastsDays: Int = 5) -> [PeriodEntry] {
        (0..<count).map {
            let s = day($0 * length)
            return PeriodEntry(start: s, end: cal.date(byAdding: .day, value: lastsDays - 1, to: s))
        }
    }

    private let calendar28 = CycleCalendar(lastPeriodStart: Date(), cycleLength: 28, periodLength: 5)

    private func entry(cycle: Int, cycleDay: Int, _ feelings: [Feeling], flow: Flow? = nil, length: Int = 28) -> CheckIn {
        CheckIn(day: day(cycle * length + cycleDay - 1), feelings: feelings, cycleDay: cycleDay, flow: flow)
    }

    func testNothingWithoutHistory() {
        let r = CycleInsights.make(periods: [], checkIns: [], calendar: calendar28)
        XCTAssertTrue(r.isEmpty)
    }

    func testRepeatingFeelingBecomesAPattern() {
        let checks = (0..<4).map { entry(cycle: $0, cycleDay: 2, [.cramps]) }
        let r = CycleInsights.make(periods: periods(4), checkIns: checks, calendar: calendar28)
        XCTAssertEqual(r.patterns.map(\.feeling), [.cramps])
        XCTAssertEqual(r.patterns.first?.window, .menstrual)
        XCTAssertEqual(r.patterns.first?.cycles, 4)
        XCTAssertEqual(r.patterns.first?.outOf, 4)
    }

    func testTwoCyclesIsNotEnough() {
        let checks = (0..<2).map { entry(cycle: $0, cycleDay: 2, [.cramps]) }
        let r = CycleInsights.make(periods: periods(4), checkIns: checks, calendar: calendar28)
        XCTAssertTrue(r.patterns.isEmpty)
    }

    func testRareFeelingIsNotAPattern() {
        // said once in three cycles of checking in that window, then twice more among six
        var checks = (0..<6).map { entry(cycle: $0, cycleDay: 26, [.tired]) }
        checks += (0..<6).map { entry(cycle: $0, cycleDay: 27, [.good]) }
        let sparse = CycleInsights.make(periods: periods(6), checkIns: Array(checks.suffix(8)), calendar: calendar28)
        XCTAssertFalse(sparse.patterns.contains { $0.feeling == .tired })
    }

    func testGoodFeelingsAreNotHardPatternsButTheyAreYourBest() {
        let checks = (0..<4).map { entry(cycle: $0, cycleDay: 10, [.good, .energized]) }
        let r = CycleInsights.make(periods: periods(4), checkIns: checks, calendar: calendar28)
        XCTAssertTrue(r.patterns.isEmpty)
        XCTAssertEqual(Set(r.best.map(\.feeling)), [.good, .energized])
        XCTAssertTrue(r.best.allSatisfy { $0.window == .follicular })
    }

    func testBestIsCappedAtThree() {
        let all: [Feeling] = [.good, .energized, .calm, .rested, .clear]
        let checks = (0..<4).map { entry(cycle: $0, cycleDay: 10, all) }
        let r = CycleInsights.make(periods: periods(4), checkIns: checks, calendar: calendar28)
        XCTAssertEqual(r.best.count, 3)
    }

    func testTwoCyclesOfFeelingGoodIsNotYetYourBest() {
        let checks = (0..<2).map { entry(cycle: $0, cycleDay: 10, [.happy]) }
        let r = CycleInsights.make(periods: periods(4), checkIns: checks, calendar: calendar28)
        XCTAssertTrue(r.best.isEmpty)
    }

    func testCycleShapeReadsFromYourPeriods() {
        let r = CycleInsights.make(periods: periods(4), checkIns: [], calendar: calendar28)
        XCTAssertEqual(r.shape, "your cycles run 28 days. your periods last about 5 days.")
        XCTAssertTrue(r.flags.isEmpty)
    }

    func testRepeatedHeavyFlowIsFlaggedGently() {
        var checks: [CheckIn] = []
        for c in 0..<3 { for d in 1...3 { checks.append(entry(cycle: c, cycleDay: d, [], flow: .heavy)) } }
        let r = CycleInsights.make(periods: periods(3), checkIns: checks, calendar: calendar28)
        XCTAssertEqual(r.flags.count, 1)
        XCTAssertTrue(r.flags[0].contains("doctor"))
    }

    func testOneHeavyCycleIsNotFlagged() {
        let checks = (1...3).map { entry(cycle: 0, cycleDay: $0, [], flow: .heavy) }
        let r = CycleInsights.make(periods: periods(3), checkIns: checks, calendar: calendar28)
        XCTAssertTrue(r.flags.isEmpty)
    }

    func testEveryFeelingHasAdvice() {
        for f in Feeling.allCases where !f.isGood {
            XCTAssertFalse(f.insightAdvice.isEmpty, f.word)
        }
    }
}

final class InsightNoteTests: XCTestCase {
    func testNoteOnlyWhenAPatternMatchesTheSipAndTheMoment() {
        let cal = CycleCalendar(lastPeriodStart: Date(), cycleLength: 28, periodLength: 5)
        let pattern = InsightPattern(feeling: .cramps, window: .menstrual, cycles: 4, outOf: 4)
        let insights = CycleInsights(patterns: [pattern], shape: nil, flags: [], cyclesWithEntries: 4)
        let sip = Suggestion(kind: .steep, name: "ginger tea", action: "sip it", why: "warming", need: "cramps")
        XCTAssertNotNil(insights.note(for: sip, moment: .firstDay, calendar: cal))
        XCTAssertNil(insights.note(for: sip, moment: .midLuteal, calendar: cal))
    }
}
