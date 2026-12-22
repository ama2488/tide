import XCTest
import CryptoKit
@testable import Tide

/// The partner's page works the cycle out again in the browser. The fixture is
/// what it got (web/tools/golden.mjs), so these fail if the two ever disagree.
final class PartnerGoldenTests: XCTestCase {
    private struct Golden: Decodable {
        struct Day: Decodable {
            let cycle, period, grace: Int
            let day: String
            let cycleDay: Int
            let moment, window: String
            let until, dayInMoment: Int
            let line, dinner, energy: String
            let hexes: [UInt32]
            let hormones, signals: [Double]
            let trends, hormoneWords, signalWords: [String]
        }
        struct Example: Decodable { let id, key, blob: String; let record: PartnerRecord }
        let start: String
        let days: [Day]
        let random: [Double]
        let example: Example
    }

    private func golden() throws -> Golden {
        let bundle = Bundle(for: Self.self)
        let url = bundle.url(forResource: "partner-golden", withExtension: "json")
            ?? bundle.url(forResource: "partner-golden", withExtension: "json", subdirectory: "Fixtures")
        return try JSONDecoder().decode(Golden.self, from: Data(contentsOf: XCTUnwrap(url)))
    }

    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    private func date(_ day: String) -> Date {
        let p = day.split(separator: "-").compactMap { Int($0) }
        return cal.date(from: DateComponents(year: p[0], month: p[1], day: p[2], hour: 9))!
    }

    func testTheAppMatchesThePage() throws {
        let g = try golden()
        XCTAssertGreaterThan(g.days.count, 400)
        for d in g.days {
            let c = CycleCalendar(lastPeriodStart: date(g.start), cycleLength: d.cycle, periodLength: d.period,
                                  calendar: cal, lateGrace: d.grace)
            let page = DayPage.make(for: date(d.day), calendar: c)
            let what = "\(d.cycle)/\(d.period)+\(d.grace) \(d.day)"
            XCTAssertEqual(page.cycleDay, d.cycleDay, what)
            XCTAssertEqual(page.moment.rawValue, d.moment, what)
            XCTAssertEqual(c.window(forDay: page.cycleDay), window(d.window), what)
            XCTAssertEqual(page.daysUntilPeriod, d.until, what)
            XCTAssertEqual(page.dayInMoment, d.dayInMoment, what)
            XCTAssertEqual(page.periodLine, d.line, what)
            XCTAssertEqual(page.meals[2].meals[0].name, d.dinner, what)
            XCTAssertEqual(page.content.readings.energyLabel, d.energy, what)
            XCTAssertEqual(page.painting.hexes, d.hexes, what)

            let hormones = HormoneModel(calendar: c)
            for (i, h) in HormoneModel.Hormone.allCases.enumerated() {
                let level = hormones.level(h, day: d.cycleDay)
                XCTAssertEqual(level, d.hormones[i], accuracy: 1e-6, what)
                XCTAssertEqual(hormones.trend(h, day: d.cycleDay).word, d.trends[i], what)
                XCTAssertEqual(HormoneModel.word(level), d.hormoneWords[i], what)
            }
            for (i, signal) in BodySignal.allCases.filter({ $0 != .libido }).enumerated() {
                let value = page.value(signal)
                XCTAssertEqual(value, d.signals[i], accuracy: 1e-6, what)
                XCTAssertEqual(signal.word(for: value), d.signalWords[i], what)
            }
        }
    }

    private func window(_ name: String) -> CycleWindow? {
        switch name {
        case "menstrual": .menstrual
        case "follicular": .follicular
        case "ovulatory": .ovulatory
        case "earlyLuteal": .earlyLuteal
        case "lateLuteal": .lateLuteal
        default: nil
        }
    }

    func testBothPaintWithTheSameRandomNumbers() throws {
        var rng = SeededRandom(seed: 13)
        for value in try golden().random { XCTAssertEqual(rng.unit(), value) }
    }

    func testBothOpenTheSameRecord() throws {
        let e = try golden().example
        let share = PartnerShare(id: e.id, key: e.key, token: "")
        XCTAssertEqual(try PartnerCipher.open(e.blob, with: share), e.record)
    }
}
