import XCTest
@testable import Tide

final class CheckInTests: XCTestCase {
    private func sip(_ name: String, _ need: String?) -> Suggestion {
        var s = Suggestion(kind: .steep, name: name, action: name, why: "")
        s.need = need
        return s
    }

    private var options: [Suggestion] {
        [sip("chamomile", "tension"),
         sip("ginger", "bloating & nausea"),
         sip("passionflower", "sleep"),
         sip("turmeric", "aches & inflammation")]
    }

    // MARK: choosing a sip

    func testBloatedPicksTheBloatingSip() {
        XCTAssertEqual(CheckIn.bestSip(for: [.bloated], in: options, usual: options[0])?.name, "ginger")
    }

    func testSleptBadlyPicksTheSleepSip() {
        XCTAssertEqual(CheckIn.bestSip(for: [.sleptBadly], in: options, usual: options[0])?.name, "passionflower")
    }

    func testHeadacheAndAchyPointToAches() {
        XCTAssertEqual(CheckIn.bestSip(for: [.headache], in: options, usual: options[0])?.name, "turmeric")
        XCTAssertEqual(CheckIn.bestSip(for: [.cramps], in: options, usual: options[0])?.name, "turmeric")
    }

    func testTheSipMatchingTheMostFeelingsWins() {
        let two = [sip("a", "sleep"), sip("b", "aches & inflammation")]
        XCTAssertEqual(CheckIn.bestSip(for: [.sleptBadly, .achy, .headache], in: two, usual: two[0])?.name, "b")
    }

    func testTieKeepsTheUsualPick() {
        let tied = [sip("a", "sleep"), sip("b", "sleep")]
        XCTAssertEqual(CheckIn.bestSip(for: [.sleptBadly], in: tied, usual: tied[1])?.name, "b")
        XCTAssertEqual(CheckIn.bestSip(for: [.sleptBadly], in: tied, usual: tied[0])?.name, "a")
    }

    func testNoMatchOrFeelingGoodChangesNothing() {
        XCTAssertNil(CheckIn.bestSip(for: [.good], in: options, usual: options[0]))
        XCTAssertNil(CheckIn.bestSip(for: [.foggy], in: options, usual: options[0]))   // no focus sip here
        XCTAssertNil(CheckIn.bestSip(for: [], in: options, usual: options[0]))
    }

    func testEveryFeelingWithNeedsPointsAtARealNeedLabelInTheLibrary() {
        var needs = Set<String>()
        for m in Moment.allCases {
            let c = m.content
            for s in [c.nourish, c.steep, c.move, c.tend].joined() { if let n = s.need { needs.insert(n.lowercased()) } }
        }
        for f in Feeling.allCases where !f.isGood {
            XCTAssertTrue(needs.contains { n in f.needs.contains { n.contains($0) } }, "\(f.word) matches no sip")
        }
    }

    func testGoodWordsDontMoveTheSip() {
        let options = [sip("a", "sleep"), sip("b", "aches")]
        XCTAssertNil(CheckIn.bestSip(for: [.energized, .calm, .happy], in: options, usual: options[0]))
        XCTAssertEqual(CheckIn.bestSip(for: [.energized, .achy], in: options, usual: options[0])?.name, "b")
    }

    func testShortWordsFitACorner() {
        XCTAssertNil(CheckIn.short(for: []))
        XCTAssertEqual(CheckIn.short(for: [.bloated, .tired]), "tired, bloated")
        XCTAssertEqual(CheckIn.short(for: [.tired, .bloated, .cramps]), "tired +2")
    }

    // MARK: the line

    func testLine() {
        XCTAssertEqual(CheckIn.line(for: [.tired]), "tired today")
        XCTAssertEqual(CheckIn.line(for: [.bloated, .tired]), "tired and bloated today")
        XCTAssertEqual(CheckIn.line(for: [.cramps, .tired, .bloated]), "tired, bloated and cramps today")
        XCTAssertEqual(CheckIn.line(for: []), "")
    }

    // MARK: the store

    private func freshStore() -> (CycleStore, UserDefaults) {
        let d = UserDefaults(suiteName: "tide.tests.\(UUID().uuidString)")!
        return (CycleStore(defaults: d), d)
    }

    private let noon = Date(timeIntervalSince1970: 1_800_000_000)

    func testOneEntryPerDayAndItReplaces() {
        let (store, _) = freshStore()
        store.saveCheckIn([.tired], on: noon, cycleDay: 10)
        store.saveCheckIn([.bloated, .tired], on: noon.addingTimeInterval(60), cycleDay: 10)
        XCTAssertEqual(store.checkIns.count, 1)
        XCTAssertEqual(store.checkIn(on: noon)?.feelings, [.tired, .bloated])
    }

    func testNoFeelingsRemovesTheEntry() {
        let (store, _) = freshStore()
        store.saveCheckIn([.tired], on: noon, cycleDay: 10)
        store.saveCheckIn([], on: noon, cycleDay: 10)
        XCTAssertNil(store.checkIn(on: noon))
        XCTAssertTrue(store.checkIns.isEmpty)
    }

    func testEntriesSurviveReopening() {
        let (store, d) = freshStore()
        store.saveCheckIn([.sleptBadly], on: noon, cycleDay: 22)
        XCTAssertEqual(CycleStore(defaults: d).checkIn(on: noon)?.feelings, [.sleptBadly])
    }

    func testResetClearsEntries() {
        let (store, _) = freshStore()
        store.saveCheckIn([.tired], on: noon, cycleDay: 10)
        store.reset()
        XCTAssertTrue(store.checkIns.isEmpty)
    }

    // MARK: flow

    func testFlowIsSavedWithTheDay() {
        let (store, d) = freshStore()
        store.saveCheckIn([.cramps], flow: .heavy, on: noon, cycleDay: 2)
        XCTAssertEqual(store.checkIn(on: noon)?.flow, .heavy)
        XCTAssertEqual(CycleStore(defaults: d).checkIn(on: noon)?.flow, .heavy)
    }

    func testFlowAloneKeepsTheEntryAndNothingRemovesIt() {
        let (store, _) = freshStore()
        store.saveCheckIn([], flow: .light, on: noon, cycleDay: 3)
        XCTAssertEqual(store.checkIn(on: noon)?.flow, .light)
        store.saveCheckIn([], flow: nil, on: noon, cycleDay: 3)
        XCTAssertNil(store.checkIn(on: noon))
    }

    func testFlowSurvivesABackup() throws {
        let (store, _) = freshStore()
        store.saveCheckIn([.tired], flow: .medium, on: noon, cycleDay: 1)
        let back = try Backup.decode(try store.makeBackup().encoded())
        XCTAssertEqual(back.checkIns.first?.flow, .medium)
    }

    func testEntriesFromBeforeFlowStillLoad() throws {
        let json = #"{"day":0,"feelings":["tired"],"cycleDay":4}"#.data(using: .utf8)!
        let entry = try JSONDecoder().decode(CheckIn.self, from: json)
        XCTAssertNil(entry.flow)
    }

    // MARK: backups

    func testBackupCarriesEntries() throws {
        let (store, _) = freshStore()
        store.saveCheckIn([.cramps, .low], on: noon, cycleDay: 1)
        let back = try Backup.decode(try store.makeBackup().encoded())
        XCTAssertEqual(back.checkIns.map(\.feelings), [[.cramps, .low]])

        let (other, _) = freshStore()
        other.restore(back)
        XCTAssertEqual(other.checkIns.count, 1)
    }

    func testOlderBackupWithoutEntriesStillLoads() throws {
        let json = #"{"app":"tidaily","version":1}"#.data(using: .utf8)!
        XCTAssertEqual(try Backup.decode(json).checkIns, [])
    }
}
