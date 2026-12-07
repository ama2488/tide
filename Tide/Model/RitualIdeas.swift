import Foundation

/// A small idea for a ritual of your own: something tidaily doesn't already
/// suggest, offered on the rituals page so adding one isn't a blank form.
struct RitualIdea: Identifiable, Hashable {
    let name: String
    let kind: SuggestionKind
    let window: CycleWindow
    var id: String { name }
}

enum RitualIdeas {
    /// One per part of the cycle, kept short so the page stays calm.
    static let all: [RitualIdea] = [
        RitualIdea(name: "cozy socks & a favorite movie", kind: .tend, window: .menstrual),
        RitualIdea(name: "try a new recipe", kind: .nourish, window: .follicular),
        RitualIdea(name: "a date night", kind: .tend, window: .ovulatory),
        RitualIdea(name: "a walk at golden hour", kind: .move, window: .earlyLuteal),
        RitualIdea(name: "a face mask & an early night", kind: .tend, window: .lateLuteal)
    ]

    /// Every name tidaily suggests on its own, lowercased.
    static var builtInNames: Set<String> {
        var names = Set<String>()
        for moment in Moment.allCases {
            let c = moment.content
            for s in [c.nourish, c.steep, c.move, c.tend].joined() { names.insert(s.name.lowercased()) }
            if let daily = c.daily { names.insert(daily.name.lowercased()) }
        }
        return names
    }

    /// The ideas still worth offering: none that tidaily already suggests,
    /// and none you've already added (ignoring case and spaces).
    static func available(excluding rituals: [Ritual]) -> [RitualIdea] {
        let builtIn = builtInNames
        let mine = Set(rituals.map(normalized))
        return all.filter { idea in
            let key = normalized(idea.name)
            return !builtIn.contains(key) && !mine.contains(key)
        }
    }

    private static func normalized(_ ritual: Ritual) -> String { normalized(ritual.name) }
    private static func normalized(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
