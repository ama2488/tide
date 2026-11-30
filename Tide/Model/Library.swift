import Foundation

// Copy voice: lowercase, plain, direct. No hedging, no therapy-speak.
// The one disclaimer lives in settings.

enum Library {
    // MARK: - Phase overviews

    static func content(for phase: Phase) -> PhaseContent {
        switch phase {
        case .menstrual:
            PhaseContent(
                tagline: "rest and replenish.",
                hormones: "estrogen and progesterone are at their lowest. the drop signals your lining to shed, and prostaglandins make the uterus contract, which is where cramps come from. most of the lining leaves in the first day or two.",
                feel: "tired, quieter, sometimes clearer. low hormones also mean less pain sensitivity and fast recovery, so movement can feel surprisingly good once the first heavy day passes."
            )
        case .follicular:
            PhaseContent(
                tagline: "build.",
                hormones: "follicle-stimulating hormone wakes a group of follicles, and the leading one releases estrogen. estrogen climbs through this phase, rebuilding your lining and lifting mood, focus and verbal ease. testosterone rises toward the end.",
                feel: "lighter, curious, social, motivated. your body uses carbohydrates well and builds strength more easily than in the second half of the cycle."
            )
        case .ovulatory:
            PhaseContent(
                tagline: "peak.",
                hormones: "estrogen peaks and triggers a surge of luteinizing hormone, which releases an egg. testosterone bumps up too. right after, your temperature rises slightly and stays up until your period.",
                feel: "high energy, confident, expressive, magnetic. some people feel a one-sided twinge or a little bloating."
            )
        case .luteal:
            PhaseContent(
                tagline: "slow down and finish.",
                hormones: "the empty follicle becomes the corpus luteum and releases progesterone, which warms and calms. estrogen dips after ovulation, then makes a second, smaller rise. progesterone peaks about a week before your period, then both fall, and that fall sets off pms.",
                feel: "first steady and focused, then more sensitive, hungrier and slower as hormones drop. metabolism runs higher, muscle is harder to build, heat feels hotter, and hard exercise feels harder."
            )
        }
    }

    // MARK: - Seed cycling

    /// Flax + pumpkin from day 1 through ovulation, sunflower + sesame after.
    enum SeedHalf { case first, second }

    static func seedHalf(forDay day: Int, ovulationDay: Int) -> SeedHalf {
        day <= ovulationDay ? .first : .second
    }

    static func seeds(_ half: SeedHalf) -> Suggestion {
        switch half {
        case .first:
            Suggestion(
                kind: .seeds,
                name: "flax + pumpkin",
                action: "a tablespoon each of ground flax and pumpkin seeds",
                why: "in the first half of the cycle, seed cycling uses flax and pumpkin. flax's lignans help your body balance rising estrogen, and pumpkin seeds bring zinc for the follicle as it matures. grind the flax, or buy it ground, so your body can use it. you'll switch to sunflower and sesame after ovulation."
            )
        case .second:
            Suggestion(
                kind: .seeds,
                name: "sunflower + sesame",
                action: "a tablespoon each of sunflower and sesame seeds",
                why: "after ovulation, seed cycling switches to sunflower and sesame. sunflower seeds bring vitamin e and selenium, and sesame brings zinc and its own lignans, all used to support progesterone in the second half of the cycle. you'll switch back to flax and pumpkin when your next period starts."
            )
        }
    }

    /// Today's seeds, with a nudge on the days it changes over.
    static func seeds(forDay day: Int, ovulationDay: Int) -> Suggestion {
        let half = seedHalf(forDay: day, ovulationDay: ovulationDay)
        let base = seeds(half)
        var note: String?
        if half == .first && day == 1 { note = "new cycle, back to: " }
        if half == .second && day == ovulationDay + 1 { note = "time to switch: " }
        guard let note else { return base }
        return Suggestion(kind: base.kind, name: base.name, action: note + base.action, why: base.why)
    }

    /// Which seeds belong to a phase, for the phase detail page.
    static func seeds(for phase: Phase) -> [Suggestion] {
        switch phase {
        case .menstrual, .follicular: [seeds(.first)]
        case .ovulatory: [seeds(.first), seeds(.second)]
        case .luteal: [seeds(.second)]
        }
    }
}
