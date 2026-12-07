import XCTest
@testable import Tide

final class RitualIdeaTests: XCTestCase {
    func testIdeasAreTheFiveFromTheSpec() {
        let ideas = RitualIdeas.all
        XCTAssertEqual(ideas.map(\.name), [
            "cozy socks & a favorite movie",
            "try a new recipe",
            "a date night",
            "a walk at golden hour",
            "a face mask & an early night"
        ])
        XCTAssertEqual(ideas.map(\.window), [.menstrual, .follicular, .ovulatory, .earlyLuteal, .lateLuteal])
        XCTAssertEqual(ideas.map(\.kind), [.tend, .nourish, .tend, .move, .tend])
    }

    func testNoIdeaDuplicatesABuiltInSuggestion() {
        for idea in RitualIdeas.all {
            XCTAssertFalse(RitualIdeas.builtInNames.contains(idea.name.lowercased()),
                           "\(idea.name) is already one of tidaily's own suggestions")
        }
    }

    func testAddedIdeaDropsOff() {
        let mine = [Ritual(name: "  A Date Night ", kind: .tend, windows: [.ovulatory])]
        let left = RitualIdeas.available(excluding: mine)
        XCTAssertEqual(left.count, 4)
        XCTAssertFalse(left.contains { $0.name == "a date night" })
    }

    func testAllAddedLeavesNone() {
        let mine = RitualIdeas.all.map { Ritual(name: $0.name, kind: $0.kind, windows: [$0.window]) }
        XCTAssertTrue(RitualIdeas.available(excluding: mine).isEmpty)
    }
}
