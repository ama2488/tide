import Foundation

/// How energy and attention read on one day.
struct ReadingStep: Equatable {
    let energyLabel: String
    let energyWhy: String
    let attentionLabel: String
    let attentionWhy: String

    init(_ energyLabel: String, _ energyWhy: String, _ attentionLabel: String, _ attentionWhy: String) {
        self.energyLabel = energyLabel
        self.energyWhy = energyWhy
        self.attentionLabel = attentionLabel
        self.attentionWhy = attentionWhy
    }
}

/// Words for the moments that last more than a day, in order from the moment's
/// first day to its last. A moment that lasts one day keeps its own words.
enum DailyReadings {
    static func steps(for moment: Moment) -> [ReadingStep] {
        switch moment {
        case .menstrual: [
            .init("low tide", "energy is still low. bleeding is often heaviest around now.",
                  "inward", "attention stays turned inward. it's a reflective stretch, when ideas and clarity surface if you give them room."),
            .init("climbing", "energy is still low but climbing. the heaviest bleeding is usually over after the first two days.",
                  "quiet", "good ideas can show up when things are quiet. write them down."),
            .init("lifting", "energy is starting to lift. you may notice a little more spark than yesterday.",
                  "mostly inward", "still quiet, with a little more interest in the outside world.")
        ]
        case .earlyFollicular: [
            .init("rising", "estrogen is climbing and energy is coming with it. start with something small.",
                  "opening up", "people and plans can start to sound good again."),
            .init("building", "energy keeps building day by day. this is a good stretch for starting things.",
                  "mostly outward", "attention turns outward: more social, more curious, more willing to try."),
            .init("picking up", "you may have more to give than you did a few days ago. use it.",
                  "curious", "new things come easier now. try the one you've been putting off."),
            .init("strong", "energy is strong, and you bounce back fast.",
                  "social", "you're warming up to people. make the plan. send the text.")
        ]
        case .lateFollicular: [
            .init("climbing", "energy is strong and still climbing. take on the big thing.",
                  "outward", "confidence and drive point you outward. good days for asking, pitching, starting."),
            .init("running high", "hard efforts can feel easier now. make them count.",
                  "confident", "it's easier to say what you want right now. so say it."),
            .init("high tide", "energy is near its peak. your body is ready for big efforts right now.",
                  "talkative", "words come easily. have the conversation, make the call."),
            .init("almost peak", "almost at the top. don't book every hour just because you can.",
                  "outward", "it's easy to say yes to everyone right now. be picky.")
        ]
        case .ovulation: [
            .init("high tide", "the top of the tide: the highest energy of your cycle.",
                  "outward", "fully outward. you're most visible, expressive and connected now."),
            .init("cresting", "still high, and about to level off. enjoy it.",
                  "open", "still easy with people. save some for yourself.")
        ]
        case .earlyLuteal: [
            .init("still good", "the peak has passed, and there's plenty left.",
                  "balanced", "still up for people, just not all of them."),
            .init("steady", "energy is steady rather than surging. good for long, focused work.",
                  "focused", "attention settles toward detail and completion. finishing comes easier than starting."),
            .init("mellow", "steady, and a little softer than a few days ago. pace yourself.",
                  "narrowing", "fewer things, done well. let the small stuff wait.")
        ]
        case .midLuteal: [
            .init("easing off", "progesterone is high, and it slows things down a little. let it.",
                  "drawing in", "staying in starts to sound better than going out."),
            .init("ebbing", "energy is ebbing. hard efforts start to feel harder from here.",
                  "mostly inward", "attention turns inward and gets more discerning. you see what isn't working more clearly."),
            .init("slower", "you may feel slower and hungrier. eat the snack.",
                  "choosy", "you know what's worth your time. act like it."),
            .init("winding down", "there's less to go around than last week. put something down.",
                  "quieter", "less noise, fewer people. that's allowed.")
        ]
        case .lateLuteal: [
            .init("ebbing", "energy is low and dropping toward your period. plan for less.",
                  "inward", "attention is turned inward and the inner critic gets loud. your perception is sharp, so write things down before acting on them."),
            .init("dipping", "progesterone is falling, and energy can go with it. go to bed early.",
                  "tender", "things can land harder right now. sleep on it before you answer that text."),
            .init("running low", "do less, on purpose. nothing has to be impressive today.",
                  "sorting", "small things can feel big. some of it is real. write it down and look again next week."),
            .init("low", "close to the bottom. rest isn't falling behind.",
                  "close to home", "almost through it. keep the circle small.")
        ]
        case .firstDay, .endOfBleed, .intoFollicular, .intoOvulation, .intoLuteal, .beforeBleeding: []
        }
    }

    /// Spreads a moment's words over however many days it lasts this cycle, so
    /// the first day gets the first and the last day gets the last.
    static func step(for moment: Moment, dayInMoment: Int, of count: Int) -> ReadingStep? {
        let steps = steps(for: moment)
        guard !steps.isEmpty else { return nil }
        guard count > 1 else { return steps[steps.count / 2] }
        let along = Double(min(max(dayInMoment, 0), count - 1)) / Double(count - 1)
        return steps[Int((along * Double(steps.count - 1)).rounded())]
    }

    /// Today's readings: the moment's own, with the levels blended toward the
    /// days on either side and the words for this day.
    static func readings(day: Int, calendar: CycleCalendar) -> MomentReadings {
        let moment = calendar.moment(forDay: day), base = moment.content.readings
        let levels = CycleBlend.values(day: day, calendar: calendar) { [$0.content.readings.energy, $0.content.readings.attention] }
        let days = calendar.days(of: moment)
        let words = step(for: moment, dayInMoment: day - (days?.lowerBound ?? day), of: days?.count ?? 1)
        return MomentReadings(
            energy: levels[0],
            energyLabel: words?.energyLabel ?? base.energyLabel,
            energyWhy: words?.energyWhy ?? base.energyWhy,
            attention: levels[1],
            attentionLabel: words?.attentionLabel ?? base.attentionLabel,
            attentionWhy: words?.attentionWhy ?? base.attentionWhy,
            hormoneLabel: base.hormoneLabel,
            hormoneWhy: base.hormoneWhy
        )
    }
}
