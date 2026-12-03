import SwiftUI

enum Phase: String, CaseIterable, Identifiable, Hashable {
    case menstrual, follicular, ovulatory, luteal

    var id: String { rawValue }
    var name: String { rawValue }

    var season: String {
        switch self {
        case .menstrual: "inner winter"
        case .follicular: "inner spring"
        case .ovulatory: "inner summer"
        case .luteal: "inner autumn"
        }
    }

    /// clay · sage · marigold · plum
    var color: Color {
        switch self {
        case .menstrual: .dynamic(light: 0xB4523A, dark: 0xD9785E)
        case .follicular: .dynamic(light: 0x7E9466, dark: 0xA9C08E)
        case .ovulatory: .dynamic(light: 0xD99A2B, dark: 0xEDB851)
        case .luteal: .dynamic(light: 0x8A5A78, dark: 0xB88AA6)
        }
    }

    var seed: UInt64 {
        switch self {
        case .menstrual: 3
        case .follicular: 17
        case .ovulatory: 29
        case .luteal: 41
        }
    }

    var content: PhaseContent { Library.content(for: self) }
}

enum SuggestionKind: String, CaseIterable, Hashable, Codable {
    case nourish, steep, move, tend, seeds

    var label: String { rawValue }

    var plural: String {
        switch self {
        case .nourish: "foods to nourish"
        case .steep: "herbs to steep"
        case .move: "ways to move"
        case .tend: "ways to tend"
        case .seeds: "seed cycling"
        }
    }

    /// What the things inside a protocol of this kind are called.
    func itemNoun(_ count: Int) -> String {
        let one = count == 1
        switch self {
        case .steep: return one ? "tea" : "teas"
        case .nourish: return one ? "food" : "foods"
        case .move: return one ? "move" : "moves"
        case .tend, .seeds: return one ? "step" : "steps"
        }
    }
}

struct Suggestion: Identifiable, Hashable {
    let kind: SuggestionKind
    /// Short noun, e.g. "pumpkin seeds".
    let name: String
    /// The call to action for today, e.g. "snack on a handful of pumpkin seeds".
    let action: String
    /// Why this helps right now. Secondary, shown on tap.
    let why: String
    /// Set when this is one of the person's own rituals.
    var ritualID: UUID? = nil
    /// The items in a ritual protocol, e.g. three teas.
    var details: [String] = []
    /// A small label shown above it when it rides along under a pick,
    /// e.g. "every night · until you bleed".
    var tag: String? = nil
    /// What it's best for, e.g. "sleep" or "anxiety & irritability", so the
    /// other options can be offered by need.
    var need: String? = nil

    var isRitual: Bool { ritualID != nil }
    var id: String { ritualID.map { "ritual.\($0.uuidString)" } ?? "\(kind.rawValue).\(name)" }
    /// "steep", or "steep · yours" for the person's own rituals.
    var label: String { isRitual ? "\(kind.label) · yours" : kind.label }
}

/// The plain-language overview for a phase, shown on its detail page.
struct PhaseContent {
    /// A few words for the phase.
    let tagline: String
    let hormones: String
    let feel: String
}
