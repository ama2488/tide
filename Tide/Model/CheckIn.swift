import Foundation

/// How you feel today, in a word. Each one points to the "need" labels that
/// tidaily's sips already carry, so today's sip can answer it.
enum Feeling: String, Codable, CaseIterable, Identifiable {
    case tired, sleptBadly, bloated, cramps, headache, achy
    case anxious, low, irritable, foggy
    case energized, calm, rested, clear, strong, happy, good

    var id: String { rawValue }

    /// The good ones. They have no sip to answer and no pattern to chase.
    var isGood: Bool {
        switch self {
        case .energized, .calm, .rested, .clear, .strong, .happy, .good: true
        default: false
        }
    }

    var word: String {
        switch self {
        case .tired: "tired"
        case .sleptBadly: "slept badly"
        case .bloated: "bloated"
        case .cramps: "cramps"
        case .headache: "headache"
        case .achy: "achy"
        case .anxious: "anxious"
        case .low: "low"
        case .irritable: "irritable"
        case .foggy: "foggy"
        case .energized: "energized"
        case .calm: "calm"
        case .rested: "rested"
        case .clear: "clear-headed"
        case .strong: "strong"
        case .happy: "happy"
        case .good: "feeling good"
        }
    }

    /// Pieces of a sip's need label this feeling points to (lowercased).
    var needs: [String] {
        switch self {
        case .tired: ["minerals", "warmth"]
        case .sleptBadly: ["sleep", "winding down"]
        case .bloated: ["bloating", "gas", "water retention", "digestion"]
        case .cramps: ["cramp", "aches"]
        case .headache: ["aches", "hydration"]
        case .achy: ["aches"]
        case .anxious: ["anxiety", "stress", "tension", "winding down"]
        case .low: ["mood"]
        case .irritable: ["irritab", "anxiety"]
        case .foggy: ["focus"]
        case .energized, .calm, .rested, .clear, .strong, .happy, .good: []
        }
    }
}

/// How heavy a period day is. Only asked on period days.
enum Flow: String, Codable, CaseIterable, Identifiable {
    case spotting, light, medium, heavy

    var id: String { rawValue }
    var word: String { rawValue }
}

/// One day's check-in. Kept on the phone, one per day.
struct CheckIn: Codable, Equatable, Identifiable {
    /// Start of the day it was made for.
    var day: Date
    var feelings: [Feeling]
    var cycleDay: Int
    /// Only set on period days; older entries have none.
    var flow: Flow? = nil

    var id: Date { day }

    /// Fits a corner: "tired", "tired, bloated", "tired +2". Nil when empty.
    static func short(for feelings: [Feeling]) -> String? {
        let words = Feeling.allCases.filter { feelings.contains($0) }.map(\.word)
        switch words.count {
        case 0: return nil
        case 1, 2: return words.joined(separator: ", ")
        default: return "\(words[0]) +\(words.count - 1)"
        }
    }

    /// "tired and bloated today"
    static func line(for feelings: [Feeling]) -> String {
        let words = Feeling.allCases.filter { feelings.contains($0) }.map(\.word)
        switch words.count {
        case 0: return ""
        case 1: return "\(words[0]) today"
        case 2: return "\(words[0]) and \(words[1]) today"
        default: return "\(words.dropLast().joined(separator: ", ")) and \(words[words.count - 1]) today"
        }
    }

    /// The sip whose need best matches how you feel: the one that matches the
    /// most feelings, with ties keeping the order the options come in. Nil
    /// when nothing matches, so the day's usual pick stands.
    static func bestSip(for feelings: [Feeling], in options: [Suggestion], usual: Suggestion?) -> Suggestion? {
        func score(_ s: Suggestion) -> Int {
            guard let need = s.need?.lowercased() else { return 0 }
            return feelings.filter { f in f.needs.contains { need.contains($0) } }.count
        }
        // the usual pick goes first, so it wins a tie
        var ordered = options
        if let usual, let i = ordered.firstIndex(where: { $0.name == usual.name }) {
            ordered.remove(at: i)
            ordered.insert(usual, at: 0)
        }
        var best: Suggestion?
        var bestScore = 0
        for s in ordered where score(s) > bestScore {
            best = s
            bestScore = score(s)
        }
        return best
    }
}
