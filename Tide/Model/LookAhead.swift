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

    /// The day nearest a point on the wheel. 0 is the top, going clockwise to 1.
    /// A day's spot is where its color ends, so that's what you aim for.
    func day(at turn: Double) -> Int {
        let day = Int(((turn - turn.rounded(.down)) * Double(length)).rounded())
        return day == 0 ? length : min(day, length)
    }

    /// Where a day's color ends on the wheel, for the mark that keeps today's place.
    func mark(ofDay day: Int) -> Double {
        filled(upTo: day)?.to ?? Double(day) / Double(length)
    }

    /// The day a tap on the wheel goes to. Today is easy to hit, so it's never
    /// hard to get back, and a tap just behind it doesn't jump a whole cycle.
    func offset(tapping turn: Double, showing offset: Int) -> Int {
        guard !isWaiting else { return 0 }
        var apart = turn - Double(todayDay) / Double(length)
        apart -= apart.rounded()
        let days = apart * Double(length)
        if days >= -1, days <= (offset == 0 ? 0.5 : 1) { return 0 }
        return self.offset(forDay: day(at: turn))
    }

    /// Where a phase sits on the wheel, with a small break at each end.
    func arc(of phase: Phase) -> (from: Double, to: Double)? {
        let b = calendar.bounds(of: phase)
        guard b.end >= b.start else { return nil }
        let from = Double(b.start - 1) / Double(length) + 0.009
        let to = Double(b.end) / Double(length) - 0.009
        return to > from ? (from: from, to: to) : nil
    }

    /// How much of its own phase a day has reached, that day included.
    func filled(upTo day: Int) -> (from: Double, to: Double)? {
        guard let arc = arc(of: calendar.phase(forDay: day)) else { return nil }
        let to = min(Double(day) / Double(length), arc.to)
        return to > arc.from ? (from: arc.from, to: to) : nil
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

    /// How far off a day is. Past the next period it's only about.
    func distance(offset: Int) -> String {
        switch offset {
        case 0: "today"
        case 1: isEstimate(offset: 1) ? "maybe tomorrow" : "tomorrow"
        default: isEstimate(offset: offset) ? "in about \(offset) days" : "in \(offset) days"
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

/// One drag around the ring. It follows how far your finger goes from where it
/// landed, and stops at today and at the last day: they sit side by side on
/// the ring, so a small slip backward would otherwise jump a whole cycle.
struct RingTurn {
    private let start: Int
    private let length: Int
    private var last: Double
    private var turned = 0.0

    /// `turn` is where the finger landed: 0 is the top, going clockwise to 1.
    /// Close to the day that's showing it picks that day up. Anywhere else it
    /// goes to the day it touched.
    init(at turn: Double, showing offset: Int, ahead: LookAhead) {
        let touched = ahead.offset(forDay: ahead.day(at: turn))
        let apart = abs(touched - offset)
        start = min(apart, ahead.length - apart) <= 2 ? offset : touched
        length = ahead.length
        last = turn
    }

    /// The day the finger has turned to, in days from today.
    mutating func move(to turn: Double) -> Int {
        var step = turn - last
        step -= step.rounded()          // the short way around, past the top too
        turned += step
        last = turn
        return min(max(start + Int((turned * Double(length)).rounded()), 0), length - 1)
    }
}
