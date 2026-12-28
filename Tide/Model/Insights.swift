import Foundation

/// Something that keeps coming back at the same point in your cycle.
struct InsightPattern: Identifiable, Equatable {
    let feeling: Feeling
    let window: CycleWindow
    /// Cycles where you said it in that window.
    let cycles: Int
    /// Cycles where you checked in during that window at all.
    let outOf: Int

    var id: String { "\(feeling.rawValue)-\(window.rawValue)" }

    /// "cramps came up in your menstrual days in 4 of your last 5 cycles"
    var line: String {
        "\(feeling.word) came up \(window.insightPlace) in \(cycles) of \(outOf) cycles"
    }

    var advice: String { feeling.insightAdvice }
}

extension CycleWindow {
    /// Reads after "came up": "in your period days", "just before your period".
    var insightPlace: String {
        switch self {
        case .menstrual: "on your period days"
        case .follicular: "in the week after your period"
        case .ovulatory: "around ovulation"
        case .earlyLuteal: "in the week after ovulation"
        case .lateLuteal: "in the days before your period"
        }
    }
}

extension CycleWindow {
    /// A line for when you tend to feel good here. Plain, and tied to the cycle.
    var bestNote: String {
        switch self {
        case .menstrual: "your period isn't holding you back. rest when you need to, move if you feel like it."
        case .follicular: "rising estrogen tends to lift energy and mood. a good week for starting things."
        case .ovulatory: "estrogen peaks around now. energy and mood are often at their best."
        case .earlyLuteal: "progesterone is rising but you feel steady. keep eating well. being hungrier is normal."
        case .lateLuteal: "feeling good this close to your period is worth noting. steady meals and sleep help protect it."
        }
    }
}

extension Feeling {
    /// What tends to help, in tidaily's voice. Nothing here treats anything.
    var insightAdvice: String {
        switch self {
        case .cramps: "heat on your belly and gentle movement work well for cramps. ginger and omega-3s help many people too, and magnesium is worth a try."
        case .sleptBadly: "keep caffeine to the morning, skip evening alcohol, and take a warm bath an hour or two before bed. a cool room helps too."
        case .anxious: "go easy on caffeine and alcohol in those days, keep meals steady, and move in a way you like. lemon balm tea can take the edge off."
        case .bloated: "warm, cooked food, less salt and less alcohol. ginger or fennel tea can help."
        case .tired: "enough protein and carbs, iron-rich foods, and real rest. if you're tired all month, ask your doctor to check iron."
        case .headache: "drink enough water, keep meals steady, keep caffeine and alcohol modest, and try magnesium."
        case .achy: "warmth and omega-3s can calm aches. gentle movement helps more than none."
        case .low: "daylight, regular exercise and steady meals. getting enough calcium from food may help before a period. if it lingers or deepens, talk to someone you trust or your doctor."
        case .irritable: "protein with each meal helps keep blood sugar steady, and an early night helps too. regular exercise makes pms milder."
        case .foggy: "protein at breakfast, enough water, sleep, and a short walk. it usually lifts as your cycle moves on."
        case .energized, .calm, .rested, .clear, .strong, .happy, .good: ""
        }
    }
}

/// What your own history says, read from your logged periods and check-ins.
struct CycleInsights: Equatable {
    /// A pattern needs this many cycles.
    static let minCycles = 3
    /// ...and to show up in at least this share of the cycles you checked in.
    static let minShare = 0.6

    var patterns: [InsightPattern]
    /// "your cycles run 27–30 days. your periods last about 5 days."
    var shape: String?
    /// Gentle "worth mentioning to your doctor" lines.
    var flags: [String]
    /// How many cycles have any check-in, to say how much it has to go on.
    var cyclesWithEntries: Int
    /// The good words that keep coming back: when you tend to feel your best.
    var best: [InsightPattern] = []

    var isEmpty: Bool { patterns.isEmpty && best.isEmpty && shape == nil && flags.isEmpty }

    static func make(periods: [PeriodEntry], checkIns: [CheckIn], calendar: CycleCalendar,
                     cal: Calendar = .current) -> CycleInsights {
        let sorted = periods.sorted { $0.start < $1.start }
        let starts = sorted.map { cal.startOfDay(for: $0.start) }

        // which cycle a day belongs to: the last period start on or before it
        func cycleIndex(_ day: Date) -> Int? {
            starts.lastIndex { $0 <= cal.startOfDay(for: day) }
        }

        // cycle -> window -> feelings said, and which windows had any check-in
        var said: [Int: [CycleWindow: Set<Feeling>]] = [:]
        var checked: [Int: Set<CycleWindow>] = [:]
        var heavyDays: [Int: Int] = [:]
        for entry in checkIns {
            guard let i = cycleIndex(entry.day) else { continue }
            let w = calendar.window(forDay: entry.cycleDay)
            checked[i, default: []].insert(w)
            for f in entry.feelings {
                said[i, default: [:]][w, default: []].insert(f)
            }
            if entry.flow == .heavy { heavyDays[i, default: 0] += 1 }
        }

        func repeating(good: Bool) -> [InsightPattern] {
            var found: [InsightPattern] = []
            for window in CycleWindow.allCases {
                for feeling in Feeling.allCases where feeling.isGood == good {
                    let outOf = checked.values.filter { $0.contains(window) }.count
                    let hits = said.values.filter { $0[window]?.contains(feeling) == true }.count
                    guard hits >= minCycles, outOf > 0, Double(hits) / Double(outOf) >= minShare else { continue }
                    found.append(InsightPattern(feeling: feeling, window: window, cycles: hits, outOf: outOf))
                }
            }
            // most repeated first, then in the order of the cycle
            return found.sorted {
                if $0.cycles != $1.cycles { return $0.cycles > $1.cycles }
                return CycleWindow.allCases.firstIndex(of: $0.window)! < CycleWindow.allCases.firstIndex(of: $1.window)!
            }
        }
        let patterns = repeating(good: false)
        // a few is plenty: this is a nice thing to notice, not a report
        let best = Array(repeating(good: true).prefix(3))

        // the shape of your cycles
        let lengths = CycleStats.cycleLengths(periods, calendar: cal)
        let periodLens = CycleStats.periodLengths(periods, calendar: cal)
        var shape: [String] = []
        if lengths.count >= 2, let lo = lengths.min(), let hi = lengths.max() {
            shape.append(lo == hi ? "your cycles run \(lo) days." : "your cycles run \(lo)–\(hi) days.")
        }
        if periodLens.count >= 2 {
            let avg = Int((Double(periodLens.reduce(0, +)) / Double(periodLens.count)).rounded())
            shape.append("your periods last about \(avg) days.")
        }

        // gentle flags, only when it repeats
        var flags: [String] = []
        if lengths.filter({ $0 < 21 || $0 > 35 }).count >= 2 {
            flags.append("cycles shorter than 21 or longer than 35 days, more than once. worth mentioning to your doctor.")
        }
        if periodLens.filter({ $0 > 7 }).count >= 2 {
            flags.append("periods longer than a week, more than once. worth mentioning to your doctor.")
        }
        if heavyDays.values.filter({ $0 >= 3 }).count >= 2 {
            flags.append("heavy flow on three or more days, in more than one cycle. worth mentioning to your doctor.")
        }

        return CycleInsights(patterns: patterns,
                             shape: shape.isEmpty ? nil : shape.joined(separator: " "),
                             flags: flags,
                             cyclesWithEntries: checked.count,
                             best: best)
    }
}

extension CycleInsights {
    /// When a suggestion's need answers something that keeps coming back at
    /// this point in your cycle: "cramps came up on your period days in 4 of 4
    /// cycles. this one is for that." Nil otherwise.
    func note(for suggestion: Suggestion, moment: Moment, calendar: CycleCalendar) -> String? {
        guard !patterns.isEmpty, let need = suggestion.need?.lowercased(),
              let day = (1...max(1, calendar.cycleLength)).first(where: { calendar.moment(forDay: $0) == moment })
        else { return nil }
        let window = calendar.window(forDay: day)
        let match = patterns.first { p in
            p.window == window && p.feeling.needs.contains { need.contains($0) }
        }
        return match.map { "\($0.line). this one is for that." }
    }
}
