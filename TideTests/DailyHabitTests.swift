import XCTest
@testable import Tide

final class DailyHabitTests: XCTestCase {
    private func freshDefaults() -> UserDefaults { UserDefaults(suiteName: "habits.\(UUID().uuidString)")! }

    func testOffUntilAddedThenKept() {
        let defaults = freshDefaults()
        let store = CycleStore(defaults: defaults)
        XCTAssertTrue(store.habits.isEmpty)
        store.keep([.bedtime, .morningLight])
        // always in the order a day goes, whatever order they were picked in
        XCTAssertEqual(CycleStore(defaults: defaults).habits, [.morningLight, .bedtime])
        store.keep([])
        XCTAssertTrue(CycleStore(defaults: defaults).habits.isEmpty)
    }

    func testTwoToALine() {
        XCTAssertEqual(DailyHabit.lines(DailyHabit.allCases),
                       ["morning light · three real meals", "walk after meals · same bedtime"])
        XCTAssertEqual(DailyHabit.lines([.walk]), ["walk after meals"])
        XCTAssertEqual(DailyHabit.lines([]), [])
    }

    func testBackupCarriesThemAndOlderOnesStillLoad() throws {
        let store = CycleStore(defaults: freshDefaults())
        store.keep([.walk])
        let other = CycleStore(defaults: freshDefaults())
        other.restore(try Backup.decode(try store.makeBackup().encoded()))
        XCTAssertEqual(other.habits, [.walk])
        XCTAssertEqual(try Backup.decode(Data(#"{"app":"tidaily","version":1}"#.utf8)).habits, [])
        other.reset()
        XCTAssertTrue(other.habits.isEmpty)
    }

    func testPicksDontRepeatAHabitYouKeep() {
        let names = Set(Moment.allCases.flatMap { m in
            (m.content.nourish + m.content.steep + m.content.move + m.content.tend).map(\.name)
        })
        for habit in DailyHabit.allCases {
            for name in habit.alreadySays { XCTAssertTrue(names.contains(name), "\(name) isn't a pick anymore") }
        }
        let said = Set(DailyHabit.allCases.flatMap(\.alreadySays))
        for moment in Moment.allCases {
            for i in 0..<30 {
                let picks = moment.content.support(pick: i, habits: DailyHabit.allCases)
                XCTAssertEqual(picks.count, 4)
                XCTAssertTrue(picks.allSatisfy { !said.contains($0.name) }, "\(moment) \(i)")
            }
        }
    }
}
