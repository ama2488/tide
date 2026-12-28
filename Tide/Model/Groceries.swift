import Foundation

// A shopping list for the days ahead: real, shoppable things for each part of
// your cycle, drawn from the foods, teas and supplements tidaily already
// suggests. Look ahead a week, or a whole cycle, and buy once.

enum Aisle: String, CaseIterable {
    case produce, meatAndFish, dairyAndEggs, pantry, teas, supplements

    /// Named like the signs in a store.
    var label: String {
        switch self {
        case .produce: "produce"
        case .meatAndFish: "meat & fish"
        case .dairyAndEggs: "dairy & eggs"
        case .pantry: "pantry"
        case .teas: "teas"
        case .supplements: "supplements"
        }
    }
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
                g(.produce, "beets", "folate"),
                g(.meatAndFish, "beef or lamb", "iron"),
                g(.pantry, "lentils", "iron & fiber"),
                g(.meatAndFish, "salmon or sardines", "omega-3s, easier cramps"),
                g(.meatAndFish, "chicken, for soup", "warmth"),
                g(.dairyAndEggs, "eggs", "b12"),
                g(.pantry, "dark chocolate", "magnesium"),
                g(.pantry, "bone broth", "warmth"),
                g(.teas, "ginger tea", "warmth & cramps"),
                g(.teas, "red raspberry leaf tea", "a traditional uterine tonic"),
                g(.teas, "dong quai", "chinese medicine's herb for women"),
                g(.teas, "nettle leaf tea", "a traditional mineral tea"),
                g(.teas, "chamomile tea", "to unwind")
            ]
        case .follicular:
            [
                g(.produce, "berries", "fiber & vitamin c"),
                g(.produce, "bell peppers", "vitamin c"),
                g(.produce, "sprouts", "fresh, light fiber"),
                g(.produce, "leafy greens", "b vitamins"),
                g(.meatAndFish, "fish", "lean protein"),
                g(.pantry, "beans", "protein & fiber"),
                g(.dairyAndEggs, "eggs", "protein & b vitamins"),
                g(.dairyAndEggs, "yogurt", "probiotics"),
                g(.produce, "kimchi or sauerkraut", "probiotics"),
                g(.pantry, "oats", "fiber"),
                g(.pantry, "dates & cardamom", "for a warm latte"),
                g(.teas, "shatavari powder", "ayurveda's tonic for women"),
                g(.teas, "green tea", "steady focus, in the morning"),
                g(.teas, "matcha", "calm, steady focus, before noon"),
                g(.teas, "rooibos", "caffeine-free, afternoons"),
                g(.teas, "hibiscus tea", "tart and cooling")
            ]
        case .ovulatory:
            [
                g(.produce, "broccoli & cauliflower", "fiber & vitamin c"),
                g(.produce, "arugula or radicchio", "bitter greens"),
                g(.produce, "berries", "antioxidants"),
                g(.produce, "fresh ginger", "warming"),
                g(.meatAndFish, "salmon or sardines", "omega-3s"),
                g(.pantry, "beans", "fiber"),
                g(.pantry, "coconut water", "fluids"),
                g(.pantry, "quinoa", "fiber & steady carbs"),
                g(.pantry, "chia seeds", "omega-3s"),
                g(.teas, "hibiscus tea", "tart and cooling"),
                g(.teas, "green tea", "steady focus, in the morning"),
                g(.teas, "rose tea", "for the pleasure of it")
            ]
        case .earlyLuteal:
            [
                g(.produce, "sweet potatoes & squash", "steady energy"),
                g(.produce, "bananas", "steady carbs"),
                g(.produce, "leafy greens", "magnesium"),
                g(.meatAndFish, "turkey", "lean protein"),
                g(.pantry, "chickpeas", "protein & fiber"),
                g(.meatAndFish, "salmon or sardines", "omega-3s"),
                g(.dairyAndEggs, "eggs", "protein"),
                g(.dairyAndEggs, "greek yogurt", "protein"),
                g(.pantry, "brown rice", "steady carbs"),
                g(.pantry, "oats", "fiber"),
                g(.pantry, "walnuts", "omega-3s"),
                g(.pantry, "tart cherry juice", "a small glass before bed"),
                g(.teas, "ashwagandha powder", "for moon milk"),
                g(.teas, "chasteberry tea", "an old herb for pms"),
                g(.teas, "tulsi tea", "steadying as progesterone rises"),
                g(.teas, "peppermint tea", "bloating & gas"),
                g(.teas, "chamomile tea", "to unwind"),
                g(.teas, "cinnamon tea", "sweet without sugar")
            ]
        case .lateLuteal:
            [
                g(.produce, "spinach", "magnesium"),
                g(.produce, "beets", "folate & fiber"),
                g(.produce, "pomegranate", "antioxidants"),
                g(.produce, "fresh ginger", "bloating"),
                g(.produce, "sweet potatoes & squash", "slow carbs"),
                g(.meatAndFish, "salmon or sardines", "omega-3s"),
                g(.dairyAndEggs, "yogurt or kefir", "calcium & protein"),
                g(.pantry, "dark chocolate", "magnesium"),
                g(.pantry, "almonds", "magnesium"),
                g(.pantry, "oats", "whole grains"),
                g(.pantry, "tahini or sesame", "calcium"),
                g(.teas, "ginger tea", "bloating & a touchy gut"),
                g(.teas, "chamomile tea", "a calmer night"),
                g(.teas, "valerian tea", "an old sleep herb"),
                g(.teas, "passionflower tea", "when sleep turns light"),
                g(.teas, "rose tea", "a short fuse"),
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

/// Two lists with different jobs: fresh things for a trip this week, and
/// shelf-stable things to stock up on for your whole cycle.
struct GroceryPlan {
    enum Kind {
        /// Produce, protein and fridge items for the next 7 days.
        case week
        /// Pantry, teas and supplements for one whole cycle.
        case stockUp

        var aisles: [Aisle] {
            switch self {
            case .week: [.produce, .meatAndFish, .dairyAndEggs]
            case .stockUp: [.pantry, .teas, .supplements]
            }
        }
    }

    struct AisleGroup: Identifiable {
        let aisle: Aisle
        let items: [GroceryItem]
        var id: Aisle { aisle }
    }

    let kind: Kind
    let aisles: [AisleGroup]

    static func make(from today: Date, calendar cycle: CycleCalendar,
                     seedCycling: Bool, kind: Kind) -> GroceryPlan {
        let cal = cycle.calendar
        let start = cal.startOfDay(for: today)
        let days = kind == .week ? 7 : max(cycle.cycleLength, 7)

        var kept: [GroceryItem] = []                    // first-needed order, one per name
        var seen = Set<String>()
        func need(_ item: GroceryItem) {
            guard kind.aisles.contains(item.aisle), seen.insert(item.name).inserted else { return }
            kept.append(item)
        }

        for offset in 0..<days {
            guard let date = cal.date(byAdding: .day, value: offset, to: start) else { continue }
            let day = cycle.cycleDay(on: date)
            for item in GroceryLibrary.items(for: cycle.window(forDay: day)) { need(item) }
            if seedCycling {
                let half = Library.seedHalf(forDay: day, ovulationDay: cycle.ovulationDay)
                need(GroceryLibrary.seeds(half))
            }
            // the nightly pair runs for the 7 nights before your period
            if cycle.moment(forDay: day).content.daily != nil,
               cycle.daysUntilNextPeriod(from: date) <= 7 {
                for item in GroceryLibrary.supplements { need(item) }
            }
        }

        let groups = kind.aisles.compactMap { aisle -> AisleGroup? in
            let inAisle = kept.filter { $0.aisle == aisle }
            return inAisle.isEmpty ? nil : AisleGroup(aisle: aisle, items: inAisle)
        }
        return GroceryPlan(kind: kind, aisles: groups)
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

    /// Forgets every tick whose key starts with `prefix`.
    mutating func clear(prefix: String) {
        ticked = ticked.filter { !$0.key.hasPrefix(prefix) }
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
