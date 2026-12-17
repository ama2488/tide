import Foundation

// A shopping list for the days ahead: real, shoppable things for each part of
// your cycle, drawn from the foods, teas and supplements tidaily already
// suggests. Look ahead a week, or a whole cycle, and buy once.

enum Aisle: String, CaseIterable {
    case produce, protein, fridge, pantry, teas, supplements
}

struct GroceryItem: Hashable {
    let name: String
    let aisle: Aisle
    /// A few words on what it's for.
    let why: String
}

enum GroceryLibrary {
    private static func g(_ aisle: Aisle, _ name: String, _ why: String) -> GroceryItem {
        GroceryItem(name: name, aisle: aisle, why: why)
    }

    /// What to buy for one part of your cycle, in the order it's shown.
    static func items(for window: CycleWindow) -> [GroceryItem] {
        switch window {
        case .menstrual:
            [
                g(.produce, "spinach", "iron"),
                g(.produce, "lemons", "help your body absorb iron"),
                g(.produce, "fresh ginger", "warmth for cramps"),
                g(.produce, "beets", "iron & folate"),
                g(.protein, "beef or lamb", "iron"),
                g(.protein, "lentils", "iron & fiber"),
                g(.protein, "salmon or sardines", "omega-3s, easier cramps"),
                g(.protein, "chicken, for soup", "warmth"),
                g(.fridge, "eggs", "b12"),
                g(.pantry, "dark chocolate", "magnesium"),
                g(.pantry, "bone broth", "warmth"),
                g(.teas, "ginger tea", "warmth & cramps"),
                g(.teas, "red raspberry leaf tea", "a gentle uterine tonic"),
                g(.teas, "nettle leaf tea", "minerals"),
                g(.teas, "chamomile tea", "to unwind")
            ]
        case .follicular:
            [
                g(.produce, "berries", "fiber & vitamin c"),
                g(.produce, "bell peppers", "vitamin c"),
                g(.produce, "sprouts", "fresh, light fiber"),
                g(.produce, "leafy greens", "b vitamins"),
                g(.protein, "fish", "lean protein"),
                g(.protein, "beans", "protein & fiber"),
                g(.fridge, "eggs", "protein & b vitamins"),
                g(.fridge, "yogurt", "probiotics"),
                g(.fridge, "kimchi or sauerkraut", "probiotics"),
                g(.pantry, "oats", "fiber"),
                g(.teas, "green tea", "a gentle lift"),
                g(.teas, "matcha", "calm focus, before noon"),
                g(.teas, "rooibos", "caffeine-free, afternoons"),
                g(.teas, "hibiscus tea", "antioxidants")
            ]
        case .ovulatory:
            [
                g(.produce, "broccoli & cauliflower", "help clear estrogen"),
                g(.produce, "arugula or radicchio", "bitter greens"),
                g(.produce, "berries", "antioxidants"),
                g(.produce, "fresh ginger", "calms inflammation"),
                g(.protein, "salmon or sardines", "omega-3s"),
                g(.protein, "beans", "fiber"),
                g(.fridge, "coconut water", "fluids"),
                g(.pantry, "quinoa", "fiber & steady carbs"),
                g(.pantry, "chia seeds", "omega-3s"),
                g(.teas, "hibiscus tea", "fluids & antioxidants"),
                g(.teas, "green tea", "a gentle lift"),
                g(.teas, "rose tea", "a little floral calm")
            ]
        case .earlyLuteal:
            [
                g(.produce, "sweet potatoes & squash", "steady energy"),
                g(.produce, "bananas", "b6"),
                g(.produce, "leafy greens", "magnesium"),
                g(.protein, "turkey", "b6"),
                g(.protein, "chickpeas", "b6 & fiber"),
                g(.protein, "salmon or sardines", "omega-3s"),
                g(.fridge, "eggs", "protein"),
                g(.fridge, "greek yogurt", "protein"),
                g(.pantry, "brown rice", "steady carbs"),
                g(.pantry, "oats", "fiber"),
                g(.pantry, "walnuts", "omega-3s"),
                g(.teas, "tulsi tea", "steadies stress"),
                g(.teas, "peppermint tea", "settles your gut"),
                g(.teas, "chamomile tea", "to unwind"),
                g(.teas, "cinnamon tea", "warm & steadying")
            ]
        case .lateLuteal:
            [
                g(.produce, "spinach", "magnesium"),
                g(.produce, "beets", "nitrates, for pre-period headaches"),
                g(.produce, "pomegranate", "nitrates"),
                g(.produce, "fresh ginger", "bloating"),
                g(.produce, "sweet potatoes & squash", "steady blood sugar"),
                g(.protein, "salmon or sardines", "omega-3s"),
                g(.fridge, "yogurt or kefir", "calcium"),
                g(.pantry, "dark chocolate", "magnesium"),
                g(.pantry, "almonds", "magnesium"),
                g(.pantry, "walnuts", "omega-3s"),
                g(.teas, "ginger tea", "bloating & a touchy gut"),
                g(.teas, "chamomile tea", "a calmer night"),
                g(.teas, "passionflower tea", "for nights sleep turns light"),
                g(.teas, "lemon balm tea", "anxiety & irritability")
            ]
        }
    }

    /// The seeds for whichever half of your cycle you're in.
    static func seeds(_ half: Library.SeedHalf) -> GroceryItem {
        switch half {
        case .first: g(.pantry, "flax & pumpkin seeds", "seed cycling")
        case .second: g(.pantry, "sunflower & sesame seeds", "seed cycling")
        }
    }

    /// The two supplements tidaily suggests, for the week before your period.
    static let supplements: [GroceryItem] = [
        g(.supplements, "magnesium", "250 mg a night"),
        g(.supplements, "omega-3s", "1 g a night")
    ]
}

/// What to buy over the next `days` days, merged across the parts of your
/// cycle they cover.
struct GroceryPlan {
    /// A stretch of days spent in one part of the cycle.
    struct Span: Equatable {
        let window: CycleWindow
        let start: Date
        let end: Date
    }

    struct Line: Identifiable, Hashable {
        let item: GroceryItem
        /// The first day it's needed, or nil when it's needed from today.
        let from: Date?
        var id: String { item.name }
    }

    struct AisleGroup: Identifiable {
        let aisle: Aisle
        let lines: [Line]
        var id: Aisle { aisle }
    }

    let days: Int
    let spans: [Span]
    let aisles: [AisleGroup]
    private let calendar: Calendar

    private static let weekdays = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]
    private static let months = ["jan", "feb", "mar", "apr", "may", "jun",
                                 "jul", "aug", "sep", "oct", "nov", "dec"]

    /// A short day label: a weekday for a week, "nov 24" for longer.
    func label(_ date: Date) -> String {
        if days <= 7 {
            return Self.weekdays[calendar.component(.weekday, from: date) - 1]
        }
        return "\(Self.months[calendar.component(.month, from: date) - 1]) \(calendar.component(.day, from: date))"
    }

    /// One line per span, e.g. "fri–mon after ovulation".
    var headerLines: [String] {
        spans.map { span in
            let range = span.start == span.end
                ? label(span.start)
                : "\(label(span.start))–\(label(span.end))"
            return "\(range) \(span.window.hint)"
        }
    }

    var headerLine: String { headerLines.joined(separator: " · ") }

    static func make(from today: Date, calendar cycle: CycleCalendar,
                     seedCycling: Bool, days: Int = 7) -> GroceryPlan {
        let cal = cycle.calendar
        let start = cal.startOfDay(for: today)

        var spans: [Span] = []
        var order: [String] = []                       // item names, first-needed order
        var kept: [String: (item: GroceryItem, first: Date)] = [:]

        func need(_ item: GroceryItem, on date: Date) {
            if kept[item.name] == nil {
                kept[item.name] = (item, date)
                order.append(item.name)
            }
        }

        for offset in 0..<max(days, 1) {
            guard let date = cal.date(byAdding: .day, value: offset, to: start) else { continue }
            let day = cycle.cycleDay(on: date)
            let window = cycle.window(forDay: day)

            if let last = spans.last, last.window == window {
                spans[spans.count - 1] = Span(window: window, start: last.start, end: date)
            } else {
                spans.append(Span(window: window, start: date, end: date))
            }

            for item in GroceryLibrary.items(for: window) { need(item, on: date) }
            if seedCycling {
                let half = Library.seedHalf(forDay: day, ovulationDay: cycle.ovulationDay)
                need(GroceryLibrary.seeds(half), on: date)
            }
            if cycle.moment(forDay: day).content.daily != nil {
                for item in GroceryLibrary.supplements { need(item, on: date) }
            }
        }

        let lines = order.compactMap { name -> Line? in
            guard let entry = kept[name] else { return nil }
            return Line(item: entry.item, from: entry.first == start ? nil : entry.first)
        }
        let groups = Aisle.allCases.compactMap { aisle -> AisleGroup? in
            let inAisle = lines.filter { $0.item.aisle == aisle }
            return inAisle.isEmpty ? nil : AisleGroup(aisle: aisle, lines: inAisle)
        }
        return GroceryPlan(days: days, spans: spans, aisles: groups, calendar: cal)
    }
}

/// Which items you've ticked off. Ticks last three days, so the next trip
/// starts fresh.
struct GroceryTicks: Codable, Equatable {
    var ticked: [String: Date]

    static let lifetime: TimeInterval = 3 * 86_400
    private static let key = "tide.groceryTicks"

    func isTicked(_ name: String, now: Date) -> Bool {
        guard let when = ticked[name] else { return false }
        return now.timeIntervalSince(when) <= Self.lifetime
    }

    mutating func toggle(_ name: String, now: Date) {
        if isTicked(name, now: now) {
            ticked[name] = nil
        } else {
            ticked[name] = now
        }
    }

    /// Reads saved ticks, dropping any that have run out.
    static func load(_ defaults: UserDefaults = .standard, now: Date = Date()) -> GroceryTicks {
        guard let data = defaults.data(forKey: key),
              var saved = try? JSONDecoder().decode(GroceryTicks.self, from: data) else {
            return GroceryTicks(ticked: [:])
        }
        saved.ticked = saved.ticked.filter { now.timeIntervalSince($0.value) <= lifetime }
        return saved
    }

    func save(_ defaults: UserDefaults = .standard) {
        if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: Self.key) }
    }
}
