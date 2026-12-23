import XCTest
@testable import Tide

final class PartnerRecordTests: XCTestCase {
    private let now = Date()
    private var day: String { CycleStore.dayKey(now) }

    private func makeStore() -> CycleStore {
        let store = CycleStore(defaults: UserDefaults(suiteName: "partner.\(UUID().uuidString)")!)
        store.hasOnboarded = true
        store.logPeriodStart(on: Calendar.current.date(byAdding: .day, value: -20, to: now)!)
        return store
    }

    func testCarriesOnlyWhatItShould() throws {
        let store = makeStore()
        store.saveCheckIn([.tired, .irritable], flow: .heavy, on: now, cycleDay: 21)
        let r = store.partnerRecord(name: " june\n", includeFeelings: true, on: now)
        XCTAssertEqual(r.name, "june")
        XCTAssertEqual(r.start, CycleStore.dayKey(store.latestPeriod!.start))
        XCTAssertEqual([r.cycle, r.period, r.grace], [28, 5, 10])
        XCTAssertEqual(r.feelings, ["tired", "irritable"])
        XCTAssertEqual(r.feltOn, day)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(r)) as? [String: Any])
        XCTAssertEqual(Set(json.keys), ["v", "name", "pronouns", "start", "cycle", "period", "grace", "feelings", "feltOn", "updated"])
    }

    func testPronounsGoAlongAndOldRecordsStillRead() throws {
        let r = makeStore().partnerRecord(name: "june", pronouns: .they, includeFeelings: true, on: now)
        XCTAssertEqual(r.pronouns, "they")
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(r)) as? [String: Any])
        json["pronouns"] = nil
        let old = try JSONDecoder().decode(PartnerRecord.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(old.pronouns)
    }

    func testAnAskGoesWithoutTheFeelingsAndOnlyThatDay() throws {
        let store = makeStore()
        store.saveCheckIn([.low], on: now, cycleDay: 21)
        store.saveAsk(.hold, on: now)
        let r = store.partnerRecord(name: "june", includeFeelings: false, on: now)
        XCTAssertEqual([r.ask, r.askedOn], ["hold", day])
        XCTAssertEqual(r.feelings, [])
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: now)!
        XCTAssertNil(store.ask(on: tomorrow))
        XCTAssertNil(store.partnerRecord(name: "june", includeFeelings: true, on: tomorrow).ask)
        store.saveAsk(nil, on: now)
        XCTAssertNil(store.partnerRecord(name: "june", includeFeelings: true, on: now).askedOn)
    }

    func testAnAskIsKeptButNeverACheckInOrInABackup() throws {
        let defaults = UserDefaults(suiteName: "partner.\(UUID().uuidString)")!
        let store = CycleStore(defaults: defaults)
        store.saveAsk(.load, on: now)
        XCTAssertEqual(CycleStore(defaults: defaults).ask(on: now), .load)
        XCTAssertTrue(store.checkIns.isEmpty)
        XCTAssertFalse(String(decoding: try store.makeBackup().encoded(), as: UTF8.self).contains("load"))
        store.reset()
        XCTAssertNil(CycleStore(defaults: defaults).ask(on: now))
    }

    func testFeelingsStayHomeWhenOffOrFromAnotherDay() {
        let store = makeStore()
        store.saveCheckIn([.low], on: now, cycleDay: 21)
        let off = store.partnerRecord(name: "june", includeFeelings: false, on: now)
        XCTAssertEqual(off.feelings, [])
        XCTAssertNil(off.feltOn)
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: now)!
        let later = store.partnerRecord(name: "june", includeFeelings: true, on: tomorrow)
        XCTAssertEqual(later.feelings, [])
        XCTAssertNil(later.feltOn)
    }

    func testSizeSaysNothing() throws {
        let share = PartnerShare.make(), store = makeStore()
        let small = store.partnerRecord(name: "j", includeFeelings: true, on: now)
        store.saveCheckIn(Feeling.allCases, on: now, cycleDay: 21)
        store.saveAsk(.nothing, on: now)
        var playbook = Playbook()
        for (q, c) in zip(PlaybookQuestion.allCases, ["\"", "/", "👩‍❤️‍👩", "m"]) { playbook.set(String(repeating: c, count: 500), for: q) }
        for name in [String(repeating: "👩‍❤️‍👩", count: 24), String(repeating: "\"", count: 24), String(repeating: "\\/", count: 12)] {
            let big = store.partnerRecord(name: name, pronouns: .they, playbook: playbook, includeFeelings: true, on: now)
            XCTAssertEqual(try PartnerCipher.seal(small, with: share).count, try PartnerCipher.seal(big, with: share).count)
            // the relay takes exactly this length
            XCTAssertEqual(try PartnerCipher.seal(big, with: share).count, 1403)
        }
    }

    func testOpensOnlyWithItsOwnKeyAndId() throws {
        let share = PartnerShare.make(), other = PartnerShare.make()
        let record = makeStore().partnerRecord(name: "june", includeFeelings: true, on: now)
        let blob = try PartnerCipher.seal(record, with: share)
        XCTAssertEqual(try PartnerCipher.open(blob, with: share), record)
        XCTAssertThrowsError(try PartnerCipher.open(blob, with: PartnerShare(id: share.id, key: other.key, token: "")))
        XCTAssertThrowsError(try PartnerCipher.open(blob, with: PartnerShare(id: other.id, key: share.key, token: "")))
        XCTAssertNotEqual(blob, try PartnerCipher.seal(record, with: share))
    }

    func testTheLink() {
        let share = PartnerShare.make()
        XCTAssertEqual([share.id.count, share.key.count, share.token.count], [22, 43, 43])
        XCTAssertEqual(share.link.absoluteString, "https://tidaily.netlify.app/partner/#\(share.id).\(share.key)")
        XCTAssertFalse(share.link.absoluteString.contains(share.token))
        XCTAssertNotEqual(share, PartnerShare.make())
    }

    func testNames() {
        XCTAssertEqual(PartnerRecord.clean("   "), "")
        XCTAssertEqual(PartnerRecord.clean("my\nlove"), "mylove")
        XCTAssertEqual(PartnerRecord.clean(String(repeating: "a", count: 40)).count, 24)
        XCTAssertEqual(PartnerRecord.clean("👩‍❤️‍👩"), "👩‍❤️‍👩")
        XCTAssertLessThanOrEqual(PartnerRecord.clean("a" + String(repeating: "\u{0301}", count: 500)).utf8.count, 300)
    }
}
