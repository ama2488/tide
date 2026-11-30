import Foundation

/// Everything one day's page shows. Built from the cycle day, so the same
/// day of the cycle always gets the same, deliberately chosen support.
struct DayPage {
    let date: Date
    let cycleDay: Int
    let cycleLength: Int
    let phase: Phase
    let moment: Moment
    let daysUntilPeriod: Int
    /// nourish, steep, move, tend
    let support: [Suggestion]
    let seeds: Suggestion?
    let words: String
    /// The person's own rituals that belong to today.
    let rituals: [Ritual]
    /// 0 = new moon (day 1) … 0.5 = full (around ovulation) … 1 = new again.
    let moonPhase: Double

    var content: MomentContent { moment.content }

    /// "day 10 of 28 · inner spring"
    var eyebrow: String {
        cycleDay > cycleLength
            ? "day \(cycleDay) · \(phase.season)"
            : "day \(cycleDay) of \(cycleLength) · \(phase.season)"
    }

    /// "period in ~18 days", "period day 2", "running 2 days long"…
    var periodLine: String {
        if phase == .menstrual { return "period day \(cycleDay)" }
        switch daysUntilPeriod {
        case ..<(-1): return "running \(-daysUntilPeriod) days long"
        case -1: return "running a day long"
        case 0: return "period due today"
        case 1: return "period likely tomorrow"
        default: return "period in ~\(daysUntilPeriod) days"
        }
    }

    static func make(for date: Date, calendar: CycleCalendar, includeSeeds: Bool = true,
                     rituals: [Ritual] = []) -> DayPage {
        let day = calendar.cycleDay(on: date)
        let moment = calendar.moment(forDay: day)
        let content = moment.content
        let window = calendar.window(forDay: day)
        let length = Double(max(calendar.cycleLength, 1))

        return DayPage(
            date: date,
            cycleDay: day,
            cycleLength: calendar.cycleLength,
            phase: moment.phase,
            moment: moment,
            daysUntilPeriod: calendar.daysUntilNextPeriod(from: date),
            support: content.support(forDay: day),
            seeds: includeSeeds ? Library.seeds(forDay: day, ovulationDay: calendar.ovulationDay) : nil,
            words: content.words(forDay: day),
            rituals: rituals.filter { $0.windows.contains(window) },
            moonPhase: min(Double(day - 1) / length, 0.999)
        )
    }
}
