import Foundation
import Combine

/// Sends the scrambled record. Tests use a fake one.
protocol PartnerTransport {
    func put(id: String, token: String, blob: String) async throws
    func delete(id: String, token: String) async throws
}

enum PartnerTransportError: Error {
    /// The record belongs to someone else, or never existed. Trying again won't help.
    case refused
    case unavailable
}

struct PartnerSecrets: Codable, Equatable {
    var share: PartnerShare?
    /// Records to delete that we haven't been able to yet.
    var toDelete: [PartnerShare] = []
}

protocol PartnerSecretStore {
    func load() -> PartnerSecrets
    func save(_ secrets: PartnerSecrets) throws
}

/// Keeps a partner's page up to date while sharing is on. Everything goes
/// through `sync`, one at a time: it deletes what should be gone, then sends the
/// record if anything in it changed.
@MainActor
final class PartnerSync: ObservableObject {
    enum Status: Equatable {
        case idle, sending
        case sent(Date)
        /// Couldn't get through. It's tried again when the app is next opened.
        case waiting
    }

    private struct Sent: Codable { var record: PartnerRecord; var at: Date }

    private enum Keys {
        static let on = "tide.partner.on"
        static let name = "tide.partner.name"
        static let pronouns = "tide.partner.pronouns"
        static let playbook = "tide.partner.playbook"
        static let feelings = "tide.partner.feelings"
        static let sent = "tide.partner.sent"
    }

    /// Sent again this often even when nothing changed, so it isn't cleared away as abandoned.
    static let refreshEvery: TimeInterval = 7 * 86_400

    /// What the partner calls you.
    @Published var name: String { didSet { defaults.set(name, forKey: Keys.name) } }
    @Published var pronouns: Pronouns { didSet { defaults.set(pronouns.rawValue, forKey: Keys.pronouns) } }
    @Published var playbook: Playbook { didSet { defaults.set(try? JSONEncoder().encode(playbook), forKey: Keys.playbook) } }
    @Published var sharesFeelings: Bool { didSet { defaults.set(sharesFeelings, forKey: Keys.feelings) } }
    @Published private(set) var status: Status = .idle
    /// The last try didn't get through. Stays put while the next one is on its way,
    /// so a note about it doesn't flicker with every tap.
    @Published private(set) var isBehind = false
    @Published private var secrets: PartnerSecrets
    @Published private var sent: Sent? {
        didSet { defaults.set(sent.flatMap { try? JSONEncoder().encode($0) }, forKey: Keys.sent) }
    }

    private let defaults: UserDefaults
    private let transport: PartnerTransport
    private let keychain: PartnerSecretStore
    private var running = false
    private var again = false

    init(defaults: UserDefaults = .standard, transport: PartnerTransport, keychain: PartnerSecretStore) {
        self.defaults = defaults
        self.transport = transport
        self.keychain = keychain
        name = defaults.string(forKey: Keys.name) ?? ""
        pronouns = defaults.string(forKey: Keys.pronouns).flatMap(Pronouns.init) ?? .she
        playbook = defaults.data(forKey: Keys.playbook).flatMap { try? JSONDecoder().decode(Playbook.self, from: $0) } ?? Playbook()
        sharesFeelings = defaults.object(forKey: Keys.feelings) as? Bool ?? true
        sent = defaults.data(forKey: Keys.sent).flatMap { try? JSONDecoder().decode(Sent.self, from: $0) }
        var loaded = keychain.load()
        // the keychain outlives a deleted app, so an old share can turn up in a
        // fresh install. nobody turned it on here, so it goes
        if let left = loaded.share, !defaults.bool(forKey: Keys.on) {
            loaded.toDelete.append(left)
            loaded.share = nil
            try? keychain.save(loaded)
        }
        secrets = loaded
    }

    var isSharing: Bool { secrets.share != nil }
    /// The invite, once there's something for it to open.
    var link: URL? { sent == nil ? nil : secrets.share?.link }
    var hasName: Bool { !PartnerRecord.clean(name).isEmpty }
    var hasUnfinishedDeletes: Bool { !secrets.toDelete.isEmpty }

    // MARK: on, off, start again

    func start() throws {
        guard !isSharing else { return }
        try update { $0.share = .make() }
    }

    /// A fresh id and key. The old link stops working.
    func newLink() throws {
        try update {
            if let old = $0.share { $0.toDelete.append(old) }
            $0.share = .make()
        }
    }

    func stop() {
        guard isSharing else { return }
        do {
            try update {
                if let old = $0.share { $0.toDelete.append(old) }
                $0.share = nil
            }
        } catch {
            // even if the phone won't save it, stop for as long as the app is
            // open, and `on` being off cleans up next time
            if let old = secrets.share { secrets.toDelete.append(old) }
            secrets.share = nil
            defaults.set(false, forKey: Keys.on)
            sent = nil
        }
    }

    /// "start over": stops sharing and forgets what the partner calls you and your playbook.
    func reset() {
        stop()
        name = ""
        pronouns = .she
        playbook = Playbook()
        sharesFeelings = true
    }

    private func update(_ change: (inout PartnerSecrets) -> Void) throws {
        var next = secrets
        change(&next)
        try keychain.save(next)
        secrets = next
        sent = nil
        status = .idle
        isBehind = false
        defaults.set(next.share != nil, forKey: Keys.on)
    }

    // MARK: sending

    /// What a change in means there's something to do.
    struct Work: Equatable {
        var share: PartnerShare?
        var record: PartnerRecord?
        var deletes: Int
    }

    func work(for store: CycleStore, now: Date) -> Work {
        var record = isSharing && hasName && store.hasOnboarded
            ? store.partnerRecord(name: name, pronouns: pronouns, playbook: playbook, includeFeelings: sharesFeelings, on: now) : nil
        record?.updated = ""
        return Work(share: secrets.share, record: record, deletes: secrets.toDelete.count)
    }

    func sync(store: CycleStore, now: Date = Date()) async {
        // one at a time; whoever arrives in the middle gets another round after
        guard !running else { again = true; return }
        running = true
        defer { running = false }
        repeat {
            again = false
            await finishDeletes()
            await send(from: store, now: now)
        } while again
    }

    private func finishDeletes() async {
        for share in secrets.toDelete {
            do {
                try await transport.delete(id: share.id, token: share.token)
            } catch PartnerTransportError.refused {
                // not ours to delete, so there's nothing left to do
            } catch {
                continue
            }
            secrets.toDelete.removeAll { $0 == share }
            try? keychain.save(secrets)
        }
    }

    private func send(from store: CycleStore, now: Date) async {
        guard let share = secrets.share, hasName, store.hasOnboarded else { return }
        let record = store.partnerRecord(name: name, pronouns: pronouns, playbook: playbook, includeFeelings: sharesFeelings, on: now)
        if let sent, sent.record.sameContent(as: record), abs(now.timeIntervalSince(sent.at)) < Self.refreshEvery {
            status = .sent(sent.at)
            isBehind = false
            return
        }
        status = .sending
        do {
            try await transport.put(id: share.id, token: share.token, blob: PartnerCipher.seal(record, with: share))
            // stopped or given a new link while this was on its way
            guard secrets.share == share else { return }
            sent = Sent(record: record, at: now)
            status = .sent(now)
            isBehind = false
        } catch {
            if secrets.share == share {
                status = .waiting
                isBehind = true
            }
        }
    }
}
