import Foundation

/// The nine things the "your body today" forecast tracks.
enum BodySignal: String, CaseIterable, Identifiable {
    case strength, recovery, metabolism, temperature, sleep, digestion, mood, focus, libido

    var id: String { rawValue }

    var label: String {
        switch self {
        case .temperature: "body temp"
        default: rawValue
        }
    }

    /// A word for today's level.
    func word(for v: Double) -> String {
        switch self {
        case .metabolism: v >= 0.75 ? "a little higher" : v >= 0.5 ? "rising" : "baseline"
        case .temperature: v >= 0.7 ? "raised" : v >= 0.45 ? "rising" : "baseline"
        case .digestion: v >= 0.7 ? "easy" : v >= 0.45 ? "slower" : "touchy"
        case .sleep: v >= 0.75 ? "deep" : v >= 0.5 ? "steady" : "lighter"
        default: v >= 0.85 ? "peak" : v >= 0.65 ? "high" : v >= 0.45 ? "moderate" : "low"
        }
    }

    /// How this signal moves across the whole cycle.
    var explanation: String {
        switch self {
        case .strength:
            "your strength barely changes across the month, and muscle builds just as well in either half. what changes is how hard it feels, usually when you're crampy, tired or a few days from your period. lift all month and go by feel."
        case .recovery:
            "studies that measured muscle repair found it works the same all month. sleep, food and stress matter more than the day of your cycle. if you feel sore longer before your period, lighter sleep may be why."
        case .metabolism:
            "your resting metabolism is lowest in the first half and climbs a little after ovulation. the change is small, somewhere around 30 to 120 calories a day. appetite climbs more than that, so being hungrier before your period is normal."
        case .temperature:
            "your resting temperature sits low until ovulation, then progesterone lifts it by a few tenths of a degree until your period. warm days and hard workouts can feel hotter in the second half."
        case .sleep:
            "after ovulation you run a little warmer, and studies find more waking in the night. sleep is often lightest in the last days before your period and the first days of it."
        case .digestion:
            "bloating is more common after ovulation. studies are split on whether your gut really slows down then. around the start of your period, prostaglandins can cause cramping and looser stools."
        case .mood:
            "many people feel brighter as estrogen rises, and lower or snappier as hormones drop before a period. plenty of people notice no pattern at all. your check-ins show yours."
        case .focus:
            "your mind works the same all month. a review of more than a hundred studies found no real change in memory, attention or creativity. poor sleep, cramps and pms can make you feel foggier, though."
        case .libido:
            "desire climbs with estrogen and peaks around ovulation, when testosterone bumps up too. it usually dips in the late luteal phase and during bleeding."
        }
    }
}

/// The deeper, at-a-glance detail for each moment: body forecast, plate,
/// movement and what you might notice.
struct MomentDetail {
    /// One value per `BodySignal`, in `BodySignal.allCases` order.
    let forecast: [Double]
    /// How today's needs compare to your usual.
    let protein: Shift
    let carbs: Shift
    let fats: Shift
    let calories: Shift
    /// One line on how to eat today.
    let fuelNote: String
    /// The nutrients that matter most today, each with foods that bring it.
    let nutrients: [Nutrient]
    let easeOff: [String]
    /// 0 = rest … 1 = all out.
    let intensity: Double
    let bestFor: [String]
    let expect: [String]

    enum Shift {
        case more, usual, less
        var arrow: String {
            switch self {
            case .more: "↑"
            case .usual: "→"
            case .less: "↓"
            }
        }
        var word: String {
            switch self {
            case .more: "more"
            case .usual: "usual"
            case .less: "less"
            }
        }
    }

    struct Nutrient: Hashable {
        let name: String
        let foods: [String]
    }

    func value(_ signal: BodySignal) -> Double {
        guard let i = BodySignal.allCases.firstIndex(of: signal), i < forecast.count else { return 0.5 }
        return forecast[i]
    }

    static func intensityWord(_ v: Double) -> String {
        v >= 0.85 ? "all out" : v >= 0.65 ? "strong" : v >= 0.45 ? "moderate" : v >= 0.25 ? "gentle" : "rest"
    }
}

extension Moment {
    var detail: MomentDetail { MomentDetails.detail(for: self) }
}

/// Blends per-moment values across the cycle, anchored at each moment's middle
/// day, so readings change gradually from one day to the next.
enum CycleBlend {
    static func values(day rawDay: Int, calendar: CycleCalendar, _ value: (Moment) -> [Double]) -> [Double] {
        let length = max(calendar.cycleLength, 1)
        let day = min(max(rawDay, 1), length)
        var anchors: [(position: Double, values: [Double])] = Moment.allCases.compactMap { m in
            guard let r = calendar.days(of: m) else { return nil }
            return (position: Double(r.lowerBound + r.upperBound) / 2, values: value(m))
        }
        anchors.sort { $0.position < $1.position }
        guard let first = anchors.first, let last = anchors.last else {
            return value(calendar.moment(forDay: day))
        }
        anchors.insert((last.position - Double(length), last.values), at: 0)
        anchors.append((first.position + Double(length), first.values))

        let x = Double(day)
        for i in 0..<(anchors.count - 1) where anchors[i].position <= x && x <= anchors[i + 1].position {
            let a = anchors[i], b = anchors[i + 1]
            let span = b.position - a.position
            let t = span > 0 ? (x - a.position) / span : 0
            return zip(a.values, b.values).map { $0 + ($1 - $0) * t }
        }
        return value(calendar.moment(forDay: day))
    }
}
