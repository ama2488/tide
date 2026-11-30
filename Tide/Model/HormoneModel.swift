import Foundation

/// A smooth, illustrative model of the five main cycle hormones, scaled to the
/// person's own cycle length and ovulation day. Shapes, not lab values.
struct HormoneModel {
    let calendar: CycleCalendar

    enum Hormone: String, CaseIterable, Identifiable {
        case estrogen, progesterone, testosterone, lh, fsh

        var id: String { rawValue }

        var name: String {
            switch self {
            case .estrogen: "estrogen"
            case .progesterone: "progesterone"
            case .testosterone: "testosterone"
            case .lh: "LH"
            case .fsh: "FSH"
            }
        }

        var role: String {
            switch self {
            case .estrogen:
                "builds the uterine lining, lifts mood, focus and verbal skill, supports bone and muscle, and helps you use fat for fuel. it peaks just before ovulation and makes a second, smaller rise in the luteal phase."
            case .progesterone:
                "made after ovulation. it calms and warms, prepares the lining, raises body temperature, slows digestion and breaks muscle down faster. its fall at the end of the cycle starts your period."
            case .testosterone:
                "present in small amounts. it drives libido, confidence and power, and bumps up around ovulation."
            case .lh:
                "luteinizing hormone. it stays low most of the cycle, then surges for about a day to release the egg."
            case .fsh:
                "follicle-stimulating hormone. it rises at the start of each cycle to wake and grow the follicles, with a smaller spike alongside the LH surge."
            }
        }
    }

    enum Trend { case rising, falling, steady
        var arrow: String {
            switch self {
            case .rising: "↑"
            case .falling: "↓"
            case .steady: "→"
            }
        }
        var word: String {
            switch self {
            case .rising: "rising"
            case .falling: "falling"
            case .steady: "steady"
            }
        }
    }

    private var length: Double { Double(max(calendar.cycleLength, 1)) }
    private var ovX: Double { (Double(calendar.ovulationDay) - 0.5) / length }

    private func g(_ x: Double, _ m: Double, _ s: Double) -> Double { exp(-((x - m) * (x - m)) / (2 * s * s)) }

    /// Level 0–1 at a fractional position through the cycle (0 = start of day 1, 1 = end of last day).
    func level(_ h: Hormone, at x: Double) -> Double {
        let lutMid = ovX + (1 - ovX) * 0.5, lutW = (1 - ovX) * 0.26
        switch h {
        case .estrogen: return 0.1 + 0.8 * g(x, ovX - 0.03, 0.075) + 0.3 * g(x, lutMid, lutW)
        case .progesterone: return 0.05 + 0.8 * g(x, lutMid, lutW)
        case .testosterone: return 0.3 + 0.45 * g(x, ovX - 0.02, 0.07)
        case .lh: return 0.06 + 0.9 * g(x, ovX - 0.02, 0.022)
        case .fsh: return 0.18 + 0.22 * g(x, 0.03, 0.07) + 0.15 * g(x, 1.0, 0.05) + 0.4 * g(x, ovX - 0.02, 0.025)
        }
    }

    func level(_ h: Hormone, day: Int) -> Double {
        level(h, at: (Double(min(max(day, 1), calendar.cycleLength)) - 0.5) / length)
    }

    func trend(_ h: Hormone, day: Int) -> Trend {
        let before = level(h, at: (Double(min(max(day, 1), calendar.cycleLength)) - 1.5) / length)
        let after = level(h, at: (Double(min(max(day, 1), calendar.cycleLength)) + 0.5) / length)
        let delta = after - before
        return delta > 0.03 ? .rising : delta < -0.03 ? .falling : .steady
    }

    static func word(_ v: Double) -> String {
        v >= 0.8 ? "peak" : v >= 0.5 ? "high" : v >= 0.25 ? "moderate" : "low"
    }
}
