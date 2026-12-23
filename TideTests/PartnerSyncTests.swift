import XCTest
@testable import Tide

@MainActor
final class PartnerSyncTests: XCTestCase {
    private final class FakeRelay: PartnerTransport {
        var records: [String: String] = [:]
        var puts = 0
        var offline = false
        var refuses = false
        /// Runs while a put is on its way.
        var during: (() async -> Void)?

        func put(id: String, token: String, blob: String) async throws {
            if offline { throw PartnerTransportError.unavailable }
            puts += 1
            if let during { self.during = nil; await during() }
            records[id] = blob
        }
        func delete(id: String, token: String) async throws {
            if offline { throw PartnerTransportError.unavailable }
            if refuses { throw PartnerTransportError.refused }
            records[id] = nil
        }
    }

    private final class FakeKeychain: PartnerSecretStore {
        var saved = PartnerSecrets()
        var broken = false
        func load() -> PartnerSecrets { saved }
        func save(_ secrets: PartnerSecrets) throws {
            if broken { throw PartnerTransportError.unavailable }
            saved = secrets
        }
    }

    private var defaults: UserDefaults!
    private var relay: FakeRelay!
    private var keychain: FakeKeychain!
    private var store: CycleStore!
    private var now = Date()

    private func begin() -> PartnerSync {
        defaults = UserDefaults(suiteName: "partner.\(UUID().uuidString)")!
        relay = FakeRelay()
        keychain = FakeKeychain()
        store = CycleStore(defaults: defaults)
        store.hasOnboarded = true
        now = Date()
        store.logPeriodStart(on: Calendar.current.date(byAdding: .day, value: -10, to: now)!)
        return reopen()
    }
    private func reopen() -> PartnerSync { PartnerSync(defaults: defaults, transport: relay, keychain: keychain) }

    private func beginSharing() async throws -> PartnerSync {
        let sync = begin()
        sync.name = "june"
        try sync.start()
        await sync.sync(store: store, now: now)
        return sync
    }
    /// What the partner's page would open right now.
    private func seen() throws -> PartnerRecord? {
        guard let share = keychain.saved.share, let blob = relay.records[share.id] else { return nil }
        return try PartnerCipher.open(blob, with: share)
    }

    func testNothingIsSentUntilItIsOnAndNamed() async throws {
        let sync = begin()
        await sync.sync(store: store, now: now)
        XCTAssertFalse(sync.isSharing)
        try sync.start()
        sync.name = "  "
        await sync.sync(store: store, now: now)
        XCTAssertEqual(relay.puts, 0)
        XCTAssertNil(sync.link)
        sync.name = "june"
        await sync.sync(store: store, now: now)
        XCTAssertEqual(relay.puts, 1)
        XCTAssertNotNil(sync.link)
        XCTAssertEqual(sync.status, .sent(now))
    }

    func testSendsOnlyWhenSomethingChanged() async throws {
        let sync = try await beginSharing()
        await sync.sync(store: store, now: now)
        XCTAssertEqual(relay.puts, 1)
        store.saveCheckIn([.low], on: now, cycleDay: 11)
        await sync.sync(store: store, now: now)
        XCTAssertEqual(try seen()?.feelings, ["low"])
        sync.sharesFeelings = false
        await sync.sync(store: store, now: now)
        XCTAssertEqual(try seen()?.feelings, [])
        store.logPeriodStart(on: now)
        await sync.sync(store: store, now: now)
        XCTAssertEqual(try seen()?.start, CycleStore.dayKey(now))
        store.cycleLength = 31
        await sync.sync(store: store, now: now)
        XCTAssertEqual(try seen()?.cycle, 31)
        sync.name = "juniper"
        await sync.sync(store: store, now: now)
        XCTAssertEqual(try seen()?.name, "juniper")
        XCTAssertEqual(relay.puts, 6)
    }

    func testSendsAgainAfterAWeek() async throws {
        let sync = try await beginSharing()
        await sync.sync(store: store, now: now.addingTimeInterval(6 * 86_400))
        XCTAssertEqual(relay.puts, 1)
        await sync.sync(store: store, now: now.addingTimeInterval(7 * 86_400))
        XCTAssertEqual(relay.puts, 2)
    }

    func testAChangeMadeOfflineGoesOutLater() async throws {
        let first = try await beginSharing()
        relay.offline = true
        store.logPeriodStart(on: now)
        await first.sync(store: store, now: now)
        XCTAssertEqual(first.status, .waiting)
        XCTAssertNotNil(first.link)
        relay.offline = false
        let sync = reopen()
        XCTAssertTrue(sync.isSharing)
        await sync.sync(store: store, now: now)
        XCTAssertEqual(try seen()?.start, CycleStore.dayKey(now))
        XCTAssertEqual(sync.status, .sent(now))
    }

    func testTheOfflineNoteHoldsStillWhileTryingAgain() async throws {
        let sync = try await beginSharing()
        XCTAssertFalse(sync.isBehind)
        relay.offline = true
        store.saveAsk(.hold, on: now)
        await sync.sync(store: store, now: now)
        XCTAssertTrue(sync.isBehind)
        relay.offline = false
        relay.during = { XCTAssertTrue(sync.isBehind) }
        await sync.sync(store: store, now: now)
        XCTAssertFalse(sync.isBehind)
        XCTAssertEqual(try seen()?.ask, "hold")
    }

    func testPronounsAreSentKeptAndForgotten() async throws {
        let sync = try await beginSharing()
        XCTAssertEqual(try seen()?.pronouns, "she")
        sync.pronouns = .he
        await sync.sync(store: store, now: now)
        XCTAssertEqual(try seen()?.pronouns, "he")
        XCTAssertEqual(reopen().pronouns, .he)
        sync.reset()
        XCTAssertEqual(reopen().pronouns, .she)
    }

    func testThePlaybookIsSentKeptAndForgotten() async throws {
        let sync = try await beginSharing()
        XCTAssertNil(try seen()?.playbook)
        sync.playbook.set("a hug first. don\u{2019}t fix it.", for: .upset)
        sync.playbook.set("soup", for: .food)
        await sync.sync(store: store, now: now)
        XCTAssertEqual(try seen()?.playbook, ["upset": "a hug first. don't fix it.", "food": "soup"])
        XCTAssertEqual(reopen().playbook, sync.playbook)
        // the one that goes with a check-in stays home when feelings do
        sync.sharesFeelings = false
        await sync.sync(store: store, now: now)
        XCTAssertEqual(try seen()?.playbook, ["food": "soup"])
        sync.reset()
        XCTAssertEqual(reopen().playbook, Playbook())
    }

    func testStoppingOfflineStillDeletes() async throws {
        let first = try await beginSharing()
        relay.offline = true
        first.stop()
        await first.sync(store: store, now: now)
        XCTAssertFalse(first.isSharing)
        XCTAssertNil(first.link)
        XCTAssertEqual(relay.records.count, 1)
        // closed, opened again, back online
        relay.offline = false
        let sync = reopen()
        XCTAssertTrue(sync.hasUnfinishedDeletes)
        await sync.sync(store: store, now: now)
        XCTAssertEqual(relay.records.count, 0)
        XCTAssertFalse(sync.hasUnfinishedDeletes)
    }

    func testStoppingWhileARecordIsOnItsWay() async throws {
        let sync = try await beginSharing()
        store.logPeriodStart(on: now)
        relay.during = {
            sync.stop()
            await sync.sync(store: self.store, now: self.now)
        }
        await sync.sync(store: store, now: now)
        XCTAssertEqual(relay.records.count, 0)
        XCTAssertNil(sync.link)
        XCTAssertEqual(sync.status, .idle)
    }

    func testAChangeWhileARecordIsOnItsWay() async throws {
        let sync = try await beginSharing()
        store.cycleLength = 30
        relay.during = {
            self.store.cycleLength = 33
            await sync.sync(store: self.store, now: self.now)
        }
        await sync.sync(store: store, now: now)
        XCTAssertEqual(try seen()?.cycle, 33)
    }

    func testANewLinkReplacesTheOldOne() async throws {
        let sync = try await beginSharing()
        let old = try XCTUnwrap(keychain.saved.share)
        try sync.newLink()
        XCTAssertNil(sync.link)
        await sync.sync(store: store, now: now)
        let new = try XCTUnwrap(keychain.saved.share)
        XCTAssertNotEqual(old.id, new.id)
        XCTAssertNotEqual(old.key, new.key)
        XCTAssertNil(relay.records[old.id])
        XCTAssertEqual(try seen()?.name, "june")
    }

    func testStartOverStopsSharing() async throws {
        let sync = try await beginSharing()
        store.hasOnboarded = false
        sync.reset()
        await sync.sync(store: store, now: now)
        XCTAssertEqual(relay.records.count, 0)
        XCTAssertEqual(sync.name, "")
        XCTAssertFalse(reopen().isSharing)
    }

    func testAnInviteLeftByADeletedAppIsCleanedUp() async throws {
        _ = try await beginSharing()
        // the keychain stays when the app goes; its settings don't
        defaults = UserDefaults(suiteName: "partner.\(UUID().uuidString)")!
        let sync = reopen()
        XCTAssertFalse(sync.isSharing)
        await sync.sync(store: store, now: now)
        XCTAssertEqual(relay.records.count, 0)
    }

    func testADeleteThatIsRefusedIsNotRetriedForever() async throws {
        let sync = try await beginSharing()
        relay.refuses = true
        sync.stop()
        await sync.sync(store: store, now: now)
        XCTAssertFalse(sync.hasUnfinishedDeletes)
    }

    func testStopsEvenIfThePhoneWontSaveIt() async throws {
        let sync = try await beginSharing()
        keychain.broken = true
        sync.stop()
        XCTAssertFalse(sync.isSharing)
        await sync.sync(store: store, now: now)
        XCTAssertEqual(relay.records.count, 0)
    }

    func testWorkChangesOnlyWhenThereIsSomethingToDo() async throws {
        let sync = try await beginSharing()
        let before = sync.work(for: store, now: now)
        XCTAssertEqual(before, sync.work(for: store, now: now.addingTimeInterval(1)))
        store.saveCheckIn([.happy], on: now, cycleDay: 11)
        XCTAssertNotEqual(before, sync.work(for: store, now: now))
        let felt = sync.work(for: store, now: now)
        store.saveAsk(.listen, on: now)
        XCTAssertNotEqual(felt, sync.work(for: store, now: now))
        sync.stop()
        XCTAssertNil(sync.work(for: store, now: now).record)
    }
}
