import SwiftUI

/// Thirteen points in the cycle, each with its own curated page. They scale to
/// the person's own cycle and period length (see `CycleCalendar.moment`).
enum Moment: String, CaseIterable, Identifiable, Hashable {
    case firstDay, menstrual, endOfBleed
    case intoFollicular, earlyFollicular, lateFollicular
    case intoOvulation, ovulation
    case intoLuteal, earlyLuteal, midLuteal, lateLuteal, beforeBleeding

    var id: String { rawValue }

    var name: String {
        switch self {
        case .firstDay: "first day"
        case .menstrual: "menstrual"
        case .endOfBleed: "end of bleed"
        case .intoFollicular: "into follicular"
        case .earlyFollicular: "early follicular"
        case .lateFollicular: "late follicular"
        case .intoOvulation: "into ovulation"
        case .ovulation: "ovulation"
        case .intoLuteal: "into luteal"
        case .earlyLuteal: "early luteal"
        case .midLuteal: "mid luteal"
        case .lateLuteal: "late luteal"
        case .beforeBleeding: "before bleeding"
        }
    }

    var phase: Phase {
        switch self {
        case .firstDay, .menstrual, .endOfBleed: .menstrual
        case .intoFollicular, .earlyFollicular, .lateFollicular: .follicular
        case .intoOvulation, .ovulation: .ovulatory
        case .intoLuteal, .earlyLuteal, .midLuteal, .lateLuteal, .beforeBleeding: .luteal
        }
    }

    /// A transition day between two phases.
    var isCrossover: Bool {
        let crossovers: [Moment] = [.intoFollicular, .intoOvulation, .intoLuteal, .beforeBleeding]
        return crossovers.contains(self)
    }

    var content: MomentContent { MomentLibrary.content(for: self) }
}

extension CycleCalendar {
    func moment(forDay day: Int) -> Moment {
        switch phase(forDay: day) {
        case .menstrual:
            if day <= 1 { return .firstDay }
            if day >= periodLength { return .endOfBleed }
            return .menstrual
        case .follicular:
            let b = bounds(of: .follicular)
            if day == b.start { return .intoFollicular }
            let rest = b.end - b.start          // days after the transition day
            return day - b.start <= (rest + 1) / 2 ? .earlyFollicular : .lateFollicular
        case .ovulatory:
            return day < ovulationDay ? .intoOvulation : .ovulation
        case .luteal:
            if day >= cycleLength { return .beforeBleeding }
            if isLateLuteal(day: day) { return .lateLuteal }
            let start = bounds(of: .luteal).start
            if day == start { return .intoLuteal }
            let span = (cycleLength - 4) - (start + 1)   // early + mid days
            return day - (start + 1) < span / 2 ? .earlyLuteal : .midLuteal
        }
    }

    func moment(on date: Date) -> Moment { moment(forDay: cycleDay(on: date)) }

    /// First and last cycle day of a moment in this cycle, if it occurs.
    func days(of moment: Moment) -> ClosedRange<Int>? {
        let hits = (1...cycleLength).filter { self.moment(forDay: $0) == moment }
        guard let first = hits.first, let last = hits.last else { return nil }
        return first...last
    }
}

// MARK: - Content types

/// How a day is painted.
struct MomentArt {
    enum Motif { case ripples, spiral, rosette, arcs, crescent }
    enum Weather { case drops, motes, petals, sparkle, leaves, none }

    /// Four watercolor washes, deepest first, as hex (so days can blend between moments).
    let palette: [UInt32]
    /// Title text sits light on dark paintings.
    let lightText: Bool
    let motif: Motif
    let weather: Weather
    /// 0–1: how much is going on in the painting.
    let intensity: Double
}

/// The infographic for a moment: three readings, each with an explanation.
struct MomentReadings {
    /// 0–1, drawn as a tide gauge.
    let energy: Double
    let energyLabel: String
    let energyWhy: String
    /// 0 = fully outward, 1 = fully inward.
    let attention: Double
    let attentionLabel: String
    let attentionWhy: String
    /// e.g. "estrogen rising"
    let hormoneLabel: String
    let hormoneWhy: String
}

struct MomentContent {
    /// One plain sentence about what's happening today.
    let body: String
    /// Three words for the day.
    let focus: String
    let readings: MomentReadings
    let nourish: [Suggestion]
    let steep: [Suggestion]
    let move: [Suggestion]
    let tend: [Suggestion]
    /// Short, practical lines. One shows per day.
    let words: [String]
    let art: MomentArt
    /// Something so important for this moment it shows every day, under
    /// eat, rather than taking turns with the other picks.
    var daily: Suggestion? = nil

    /// One pick per kind. Each list is an authored sequence: days take the
    /// entries in order, and the next cycle carries on where this one stopped.
    /// Picks that repeat a habit you keep every day sit out.
    func support(pick i: Int, habits: [DailyHabit] = []) -> [Suggestion] {
        let said = Set(habits.flatMap(\.alreadySays))
        return [nourish, steep, move, tend].map { all in
            let left = all.filter { !said.contains($0.name) }
            let list = left.isEmpty ? all : left
            return list[max(i, 0) % list.count]
        }
    }

    func words(dayInMoment i: Int) -> String { words[max(i, 0) % words.count] }
}
