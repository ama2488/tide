import Foundation

/// What would help today. One at a time, only for a partner, and only for the
/// day it was picked. What the partner reads for each is in web/content/partner-lines.md.
enum Ask: String, Codable, CaseIterable, Identifiable {
    case hold, space, load, listen, nothing

    var id: String { rawValue }

    var word: String {
        switch self {
        case .hold: "hold me"
        case .space: "give me space"
        case .load: "take something off my plate"
        case .listen: "just listen"
        case .nothing: "nothing today"
        }
    }
}

/// How your partner's page talks about you. The words for each are in web/public/partner/pronouns.js.
enum Pronouns: String, CaseIterable, Identifiable {
    case she, he, they

    var id: String { rawValue }

    var word: String {
        switch self {
        case .she: "she/her"
        case .he: "he/him"
        case .they: "they/them"
        }
    }
}

/// The latest ask. Kept apart from the check-ins, so it's never part of your
/// patterns, your daily line or a backup.
struct DayAsk: Codable, Equatable {
    var ask: Ask
    var day: String
}

/// Everything a partner's page gets to know, and nothing else: no flow, no past
/// periods, no patterns, no rituals. It's replaced each time, never added to.
/// The page reads the same fields in web/public/partner/crypto.js.
struct PartnerRecord: Codable, Equatable {
    var v = 1
    /// What the partner calls you.
    var name: String
    /// Optional so a record saved before this existed still reads. The page takes a missing one as "she".
    var pronouns: String?
    /// Days are "yyyy-MM-dd", so a partner in another time zone sees the same one.
    var start: String
    var cycle: Int
    var period: Int
    var grace: Int
    /// Today's check-in, if you share how you feel.
    var feelings: [String]
    var feltOn: String?
    /// What would help, if you asked for something today.
    var ask: String?
    var askedOn: String?
    /// Your answers, by question (Playbook.swift).
    var playbook: [String: String]?
    var updated: String

    func sameContent(as other: PartnerRecord) -> Bool {
        var a = self, b = other
        a.updated = ""
        b.updated = ""
        return a == b
    }

    // MARK: name

    static let longestName = 24

    /// One line, no longer than fits next to a full playbook. The byte limit is for names made of emoji.
    static func clean(_ name: String) -> String {
        let visible = String(name.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) || $0 == "\u{200D}" })
        var short = String(visible.trimmingCharacters(in: .whitespacesAndNewlines).prefix(longestName))
        while short.utf8.count > 96 { short.removeLast() }
        return short.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

extension CycleStore {
    /// What a partner would see right now.
    func partnerRecord(name: String, pronouns: Pronouns = .she, playbook: Playbook = Playbook(), includeFeelings: Bool, on now: Date) -> PartnerRecord {
        let c = cycle
        let felt = includeFeelings ? (checkIn(on: now)?.feelings ?? []) : []
        let asked = ask(on: now)
        return PartnerRecord(
            name: PartnerRecord.clean(name),
            pronouns: pronouns.rawValue,
            start: Self.dayKey(c.lastPeriodStart),
            cycle: c.cycleLength,
            period: c.periodLength,
            grace: c.lateGrace,
            feelings: felt.map(\.rawValue),
            feltOn: felt.isEmpty ? nil : Self.dayKey(now),
            ask: asked?.rawValue,
            askedOn: asked == nil ? nil : Self.dayKey(now),
            playbook: playbook.shared(includeFeelings: includeFeelings),
            updated: ISO8601DateFormatter().string(from: now)
        )
    }
}
