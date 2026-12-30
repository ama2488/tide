import Foundation

/// The everyday basics: the few things that help your hormones on every day of
/// your cycle. Off until you add them from the rituals page; the ones you keep
/// sit together at the end of today's picks.
enum DailyHabit: String, CaseIterable, Identifiable, Codable {
    // in the order a day goes
    case morningLight, realMeals, walk, bedtime

    var id: String { rawValue }

    var name: String {
        switch self {
        case .morningLight: "morning light"
        case .realMeals: "three real meals"
        case .walk: "walk after meals"
        case .bedtime: "same bedtime"
        }
    }

    /// Why it's worth doing, in a few words.
    var why: String {
        switch self {
        case .morningLight: "ten minutes outside sets your body clock"
        case .realMeals: "eating enough keeps your cycle steady"
        case .walk: "ten minutes steadies your blood sugar"
        case .bedtime: "regular hours mean better sleep"
        }
    }

    /// Picks that say the same thing. They sit out while you keep the habit, so
    /// the page never says it twice.
    var alreadySays: [String] {
        switch self {
        case .morningLight: ["ten minutes of morning light", "get outside first thing", "morning light, ten minutes"]
        case .realMeals: ["three real meals"]
        case .walk: ["a walk after dinner", "a short walk after meals"]
        case .bedtime: ["pick a bedtime and keep it", "the same bedtime all week"]
        }
    }

    /// Two to a line, so all four take up two short lines.
    static func lines(_ habits: [DailyHabit]) -> [String] {
        let names = habits.map(\.name)
        return stride(from: 0, to: names.count, by: 2).map { i in
            names[i..<min(i + 2, names.count)].joined(separator: " · ")
        }
    }
}
