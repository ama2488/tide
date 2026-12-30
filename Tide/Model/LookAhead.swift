import Foundation

/// One lap of the wheel: today, and every day until the wheel comes back
/// around to it. Days after the next period assume it starts on time.
struct LookAhead {
    let calendar: CycleCalendar
    let today: Date
    /// The everyday basics you keep, so a day ahead shows what it will on the day.
    var habits: [DailyHabit] = []

    var length: Int { max(calendar.cycleLength, 1) }
    var todayDay: Int { calendar.cycleDay(on: today) }

    /// The period is due and hasn't been logged. Nobody knows which day starts
    /// the next cycle, so there's nothing ahead to show yet.
    var isWaiting: Bool { todayDay > length }

    /// How many days from today a spot on the wheel is.
    func offset(forDay day: Int) -> Int {
        guard !isWaiting else { return 0 }
        return ((day - todayDay) % length + length) % length
    }

    /// The day of the cycle, 1 to `length`, that many days from today.
    func wheelDay(offset: Int) -> Int {
        isWaiting ? length : (todayDay - 1 + offset) % length + 1
    }

    /// The day under a point on the wheel. 0 is the top, going clockwise to 1.
    func day(at turn: Double) -> Int {
        let t = turn - turn.rounded(.down)
        return min(Int(t * Double(length)) + 1, length)
    }

    /// Past the next period, dates are a guess.
    func isEstimate(offset: Int) -> Bool { !isWaiting && todayDay + offset > length }

    func date(offset: Int) -> Date {
        calendar.calendar.date(byAdding: .day, value: offset, to: today) ?? today
    }

    func page(offset: Int) -> DayPage {
        var c = calendar
        // looking ahead, the next cycle starts on time instead of running late
        if !isWaiting { c.lateGrace = 0 }
        return DayPage.make(for: date(offset: offset), calendar: c, includeSeeds: false, habits: habits)
    }

    /// The small line above a day.
    func caption(offset: Int) -> String {
        if isEstimate(offset: offset) { return offset == 1 ? "maybe tomorrow" : "in about \(offset) days" }
        let line = page(offset: offset).periodLine
        return switch offset {
        case 0: "today · \(line)"
        case 1: "tomorrow · \(line)"
        default: "in \(offset) days · \(line)"
        }
    }

    /// The next change, for the home page: "mid luteal, tomorrow".
    var comingUp: String {
        if isWaiting { return "your period, any day now" }
        let now = calendar.moment(forDay: todayDay)
        guard let next = (1...length).first(where: { calendar.moment(forDay: wheelDay(offset: $0)) != now }) else { return "" }
        let moment = calendar.moment(forDay: wheelDay(offset: next))
        if moment == .firstDay { return next == 1 ? "your period, maybe tomorrow" : "your period, in about \(next) days" }
        return next == 1 ? "\(moment.name), tomorrow" : "\(moment.name), in \(next) days"
    }
}
