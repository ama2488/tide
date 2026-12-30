import Foundation

/// Everything one day's page shows. The picks move on each cycle, so every one
/// of them gets its turn, and the next cycle doesn't repeat this one.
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
    /// How today is painted: unique to this cycle day.
    let painting: PaintingState

    /// Today's body forecast, one value per `BodySignal`, blended day by day.
    let forecast: [Double]
    /// Which day of this moment today is (0 = its first day).
    let dayInMoment: Int
    /// Which of the moment's picks today gets: carries on from last cycle's.
    let pick: Int
    /// Energy, attention and hormones, worded for this day.
    let readings: MomentReadings

    /// Today's meal ideas: two per meal, rotating through the moment.
    var meals: [MealSlot] { moment.meals.forDay(pick) }

    /// The nightly magnesium & omega-3s, shown for the 7 nights before your
    /// period (and any days it runs late).
    var daily: Suggestion? { daysUntilPeriod <= 7 ? content.daily : nil }

    var moonPhase: Double { painting.moonPhase }
    var detail: MomentDetail { moment.detail }

    func value(_ signal: BodySignal) -> Double {
        guard let i = BodySignal.allCases.firstIndex(of: signal), i < forecast.count else { return 0.5 }
        return forecast[i]
    }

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
                     rituals: [Ritual] = [], habits: [DailyHabit] = []) -> DayPage {
        let day = calendar.cycleDay(on: date)
        let moment = calendar.moment(forDay: day)
        let content = moment.content
        let window = calendar.window(forDay: day)
        // which day of this moment today is (0 = its first day)
        let days = calendar.days(of: moment)
        let dayInMoment = max(day - (days?.lowerBound ?? day), 0)
        let pick = dayInMoment + turn(for: date, cycleDay: day, calendar: calendar) * max(days?.count ?? 1, 1)

        return DayPage(
            date: date,
            cycleDay: day,
            cycleLength: calendar.cycleLength,
            phase: moment.phase,
            moment: moment,
            daysUntilPeriod: calendar.daysUntilNextPeriod(from: date),
            support: content.support(pick: pick, habits: habits),
            seeds: includeSeeds ? Library.seeds(forDay: day, ovulationDay: calendar.ovulationDay) : nil,
            words: content.words(dayInMoment: dayInMoment),
            rituals: rituals.filter { $0.windows.contains(window) },
            painting: PaintingState.make(day: day, calendar: calendar),
            forecast: CycleBlend.values(day: day, calendar: calendar) { $0.detail.forecast },
            dayInMoment: dayInMoment,
            pick: pick,
            readings: DailyReadings.readings(day: day, calendar: calendar)
        )
    }

    /// Counts cycles, near enough: it goes up by about one each time a new one
    /// starts, and stays the same all through it.
    static func turn(for date: Date, cycleDay: Int, calendar: CycleCalendar) -> Int {
        let cal = calendar.calendar
        let today = cal.startOfDay(for: date)
        let began = cal.date(byAdding: .day, value: 1 - cycleDay, to: today) ?? today
        let origin = cal.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        let days = cal.dateComponents([.day], from: origin, to: began).day ?? 0
        return max(Int((Double(days) / 28).rounded()), 0)
    }
}
