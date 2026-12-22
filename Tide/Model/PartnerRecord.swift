import Foundation

/// Everything a partner's page gets to know, and nothing else: no flow, no past
/// periods, no patterns, no rituals. It's replaced each time, never added to.
/// The page reads the same fields in web/public/partner/crypto.js.
struct PartnerRecord: Codable, Equatable {
    var v = 1
    /// What the partner calls you.
    var name: String
    /// Days are "yyyy-MM-dd", so a partner in another time zone sees the same one.
    var start: String
    var cycle: Int
    var period: Int
    var grace: Int
    /// Today's check-in, if you share how you feel.
    var feelings: [String]
    var feltOn: String?
    var updated: String

    func sameContent(as other: PartnerRecord) -> Bool {
        var a = self, b = other
        a.updated = ""
        b.updated = ""
        return a == b
    }

    // MARK: name

    static let longestName = 24

    /// One line, no longer than fits. The byte limit is for names made of emoji.
    static func clean(_ name: String) -> String {
        let visible = String(name.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) || $0 == "\u{200D}" })
        var short = String(visible.trimmingCharacters(in: .whitespacesAndNewlines).prefix(longestName))
        while short.utf8.count > 300 { short.removeLast() }
        return short.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

extension CycleStore {
    /// What a partner would see right now.
    func partnerRecord(name: String, includeFeelings: Bool, on now: Date) -> PartnerRecord {
        let c = cycle
        let felt = includeFeelings ? (checkIn(on: now)?.feelings ?? []) : []
        return PartnerRecord(
            name: PartnerRecord.clean(name),
            start: Self.dayKey(c.lastPeriodStart),
            cycle: c.cycleLength,
            period: c.periodLength,
            grace: c.lateGrace,
            feelings: felt.map(\.rawValue),
            feltOn: felt.isEmpty ? nil : Self.dayKey(now),
            updated: ISO8601DateFormatter().string(from: now)
        )
    }
}
