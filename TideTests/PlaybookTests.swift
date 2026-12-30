import XCTest
@testable import Tide

final class PlaybookTests: XCTestCase {
    private let start = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 21))!
    private func day(_ n: Int) -> Date { Calendar.current.date(byAdding: .day, value: n, to: start)! }

    func testOneQuestionEveryFewDays() {
        var p = Playbook()
        XCTAssertEqual(p.question(on: day(0)), .upset)
        XCTAssertEqual(p.question(on: day(0)), .upset)
        XCTAssertNil(p.question(on: day(1)))
        XCTAssertNil(p.question(on: day(2)))
        XCTAssertEqual(p.question(on: day(3)), .energy)
        p.set("just start dinner", for: .energy)
        XCTAssertNil(p.question(on: day(3)))
        XCTAssertEqual(p.question(on: day(9)), .dont)
        p.skip(.dont)
        XCTAssertNil(p.question(on: day(9)))
        XCTAssertEqual(p.question(on: day(12)), .food)
        // the one that was ignored comes around again, the skipped one doesn't
        XCTAssertEqual(p.question(on: day(15)), .upset)
        p.set("a hug", for: .upset)
        XCTAssertEqual(p.question(on: day(18)), .food)
        XCTAssertEqual(p.question(on: day(21)), .food)
        p.set("soup", for: .food)
        XCTAssertNil(p.question(on: day(40)))
    }

    func testAClockSetBackDoesntStopTheQuestions() {
        var p = Playbook()
        XCTAssertEqual(p.question(on: day(300)), .upset)
        XCTAssertEqual(p.question(on: day(0)), .energy)
    }

    func testAnswersAreOnePlainShortLine() {
        var p = Playbook()
        p.set("  a hug first.\n\nthen “maybe” talk, don’t fix it  ", for: .upset)
        XCTAssertEqual(p.answer(to: .upset), "a hug first. then \"maybe\" talk, don't fix it")
        p.set(String(repeating: "a", count: 300), for: .food)
        XCTAssertEqual(p.answer(to: .food).count, 100)
        p.set(" \n ", for: .upset)
        XCTAssertEqual(p.answer(to: .upset), "")
        XCTAssertTrue(p.isOpen(.upset))
        p.set("👩‍❤️‍👩 soup", for: .food)
        XCTAssertEqual(p.answer(to: .food), "👩‍❤️‍👩 soup")
    }

    func testOnlyWhatIsAnsweredIsShared() {
        var p = Playbook()
        XCTAssertNil(p.shared(includeFeelings: true))
        p.set("a hug", for: .upset)
        p.skip(.dont)
        XCTAssertEqual(p.shared(includeFeelings: true), ["upset": "a hug"])
        XCTAssertNil(p.shared(includeFeelings: false))
    }

    func testTappingIdeasAddsAndTakesOut() {
        var text = Playbook.toggling("hug me", in: "")
        XCTAssertEqual(text, "hug me")
        text = Playbook.toggling("just listen", in: text)
        XCTAssertEqual(text, "hug me, just listen")
        XCTAssertTrue(Playbook.has("hug me", in: text))
        XCTAssertEqual(Playbook.toggling("hug me", in: text), "just listen")
        // it follows on from your own words
        XCTAssertEqual(Playbook.toggling("flowers", in: "good bread. "), "good bread, flowers")
        // and one there's no room for changes nothing
        let long = String(repeating: "a", count: 98)
        XCTAssertEqual(Playbook.toggling("flowers", in: long), long)
    }

    func testEveryIdeaFitsAndTogglesBackOff() {
        for q in PlaybookQuestion.allCases {
            for idea in q.ideas {
                let on = Playbook.toggling(idea, in: "")
                XCTAssertTrue(Playbook.has(idea, in: on), idea)
                XCTAssertEqual(Playbook.clean(on), on)
                XCTAssertEqual(Playbook.toggling(idea, in: on), "")
            }
        }
    }

    func testWhatAPartnerSeesMakesSenseOnItsOwn() {
        XCTAssertEqual(PlaybookQuestion.energy.seen("dinner", from: "june").words, "“when i'm wiped out, take over: dinner”")
        XCTAssertEqual(PlaybookQuestion.dont.seen("\"calm down\"", from: "june").words, "\"calm down\"")
    }
}
