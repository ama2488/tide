import Foundation

/// "how to help me": a few answers in your own words, for a partner's page.
/// Where each one shows up there is in web/public/partner/words.js.
enum PlaybookQuestion: String, CaseIterable, Identifiable {
    case upset, energy, dont, food

    var id: String { rawValue }

    var words: String {
        switch self {
        case .upset: "when i'm upset, first…"
        case .energy: "when i'm wiped out, take over…"
        case .dont: "don't say…"
        case .food: "bring me…"
        }
    }

    /// Answers to tap, or to start from.
    var ideas: [String] {
        switch self {
        case .upset: ["hug me", "just listen", "give me an hour alone", "make me laugh", "ask if i want advice"]
        case .energy: ["dinner", "the dishes", "the kids or the pets", "the errands", "making plans"]
        case .dont: ["“are you on your period?”", "“calm down”", "“you're overreacting”", "“what's wrong now?”"]
        case .food: ["chocolate", "something salty", "takeout from our place", "a warm drink", "flowers"]
        }
    }

    /// How the answer reads on a partner's page. The same words are in
    /// web/public/partner/words.js and app.js.
    func seen(_ answer: String, from name: String) -> (label: String, words: String) {
        let quoted = { (words: String) in words.contains("\"") ? words : "“\(words)”" }
        switch self {
        case .upset: return ("\(name) says", quoted("when i'm upset, first: \(answer)"))
        case .energy: return ("\(name) says", quoted("when i'm wiped out, take over: \(answer)"))
        case .dont: return ("\(name) says, please don't say", quoted(answer))
        case .food: return ("\(name) says, bring me", quoted(answer))
        }
    }

    /// When a partner sees the answer.
    var shows: String {
        switch self {
        case .upset: "shows when you check in as low, anxious or irritable."
        case .energy: "shows when you check in as tired or slept badly."
        case .dont: "always there, next to what to say."
        case .food: "shows on the grocery list, and on days for a treat."
        }
    }

    /// Goes along with a check-in, so it's only sent if you share how you feel.
    var needsFeelings: Bool { self == .upset || self == .energy }
}

struct Playbook: Codable, Equatable {
    private(set) var answers: [String: String] = [:]
    private var skipped: Set<String> = []
    private var asking: String?
    private var askedOn: Date?

    func answer(to q: PlaybookQuestion) -> String { answers[q.rawValue] ?? "" }

    /// An empty answer takes it out.
    mutating func set(_ text: String, for q: PlaybookQuestion) {
        let clean = Self.clean(text)
        answers[q.rawValue] = clean.isEmpty ? nil : clean
    }

    /// Not asked again. It can still be answered from the partner settings.
    mutating func skip(_ q: PlaybookQuestion) { skipped.insert(q.rawValue) }

    func isOpen(_ q: PlaybookQuestion) -> Bool { answers[q.rawValue] == nil && !skipped.contains(q.rawValue) }

    // MARK: asking

    static let daysBetweenQuestions = 3

    /// One question for the day, then none for a few days. An ignored one comes
    /// around again after the others.
    mutating func question(on day: Date, calendar: Calendar = .current) -> PlaybookQuestion? {
        let last = asking.flatMap(PlaybookQuestion.init)
        if let askedOn {
            let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: askedOn), to: calendar.startOfDay(for: day)).day ?? 0
            if days == 0 { return last.flatMap { isOpen($0) ? $0 : nil } }
            // a clock that was set back shouldn't stop the questions for good
            if days > 0, days < Self.daysBetweenQuestions { return nil }
        }
        let all = PlaybookQuestion.allCases, from = last.flatMap { all.firstIndex(of: $0) }.map { $0 + 1 } ?? 0
        guard let next = (all[from...] + all[..<from]).first(where: isOpen) else { return nil }
        asking = next.rawValue
        askedOn = day
        return next
    }

    // MARK: tapping ideas

    private static func parts(_ text: String) -> [String] {
        plain(text).split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    static func has(_ idea: String, in text: String) -> Bool {
        parts(text).contains { $0.lowercased() == plain(idea) }
    }

    /// Adds an idea after what's already written, or takes it back out. Stays
    /// as it was if there's no room.
    static func toggling(_ idea: String, in text: String) -> String {
        if has(idea, in: text) {
            return parts(text).filter { $0.lowercased() != plain(idea) }.joined(separator: ", ")
        }
        let end = CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: ",."))
        var start = plain(text).trimmingCharacters(in: .whitespacesAndNewlines)
        while let last = start.unicodeScalars.last, end.contains(last) { start.unicodeScalars.removeLast() }
        let longer = start.isEmpty ? plain(idea) : "\(start), \(plain(idea))"
        return fits(longer) ? longer : text
    }

    // MARK: sending

    /// Characters, and bytes once it's written into the record. Four full answers and
    /// a full name have to fit, because every record is the same size.
    static let longest = 100
    static let longestBytes = 110

    static func fits(_ text: String) -> Bool {
        guard text.count <= longest, let json = try? JSONEncoder().encode([text]) else { return false }
        return json.count - 4 <= longestBytes   // without the ["…"] around it
    }

    /// One line, with the phone's curly quotes made plain (the page curls them again).
    static func clean(_ text: String) -> String {
        var out = plain(text).components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
        while !fits(out) { out.removeLast() }
        return out.trimmingCharacters(in: .whitespaces)
    }

    static func plain(_ text: String) -> String {
        let visible = String(String.UnicodeScalarView(text.unicodeScalars.map { scalar -> Unicode.Scalar in
            switch scalar {
            case "\u{2018}", "\u{2019}": "'"
            case "\u{201C}", "\u{201D}": "\""
            case "\u{200D}": scalar   // holds some emoji together
            default: CharacterSet.controlCharacters.contains(scalar) ? " " : scalar
            }
        }))
        return visible
    }

    func shared(includeFeelings: Bool) -> [String: String]? {
        let sent = answers.filter { key, _ in
            guard let q = PlaybookQuestion(rawValue: key) else { return false }
            return includeFeelings || !q.needsFeelings
        }
        return sent.isEmpty ? nil : sent
    }
}
