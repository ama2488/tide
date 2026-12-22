import Foundation

/// Which feeling list takes over from the cycle's, from your recent check-ins.
enum LineMood: CaseIterable {
    case low, anxious, tired, achy, good
}

/// One original line a day, from the cycle's 13 moments. Written in tidaily's voice, reviewed and edited
/// by Amanda: none of them is a quote. The short nudges ("lift heavy.") are
/// the old day words, merged in.
enum DailyLines {
    static func lines(for moment: Moment) -> [String] {
        switch moment {
        case .firstDay: [
            "let today be slow. nothing that matters is going anywhere.",
            "it's okay to let go.",
            "what leaves you now makes room.",
            "every cycle begins in the dark, the way every seed does.",
            "cancel something.",
            "do less, on purpose.",
            "the bare minimum is plenty today.",
        ]
        case .menstrual: [
            "rest is not a pause from your life. it's part of it.",
            "the quiet you feel isn't emptiness. it's space.",
            "a soft day is productive.",
            "listen inward. the truest answers are quiet.",
            "you're not obligated to carry anything into the next moment.",
            "warmth, rest, a little less.",
            "get cozy. it's wintertime.",
            "be as gentle with yourself as you'd be with someone you love.",
            "rest counts.",
            "slow is fine.",
            "you don't have to earn a quiet day.",
        ]
        case .endOfBleed: [
            "even the sea pulls back before it rises.",
            "today, being is enough.",
            "let what's heavy pass through you.",
            "ease back in.",
            "no need to sprint.",
        ]
        case .intoFollicular: [
            "something in you is waking up. follow it.",
            "begin before you feel ready. ready shows up on the way.",
            "let yourself be new.",
            "lightness is coming back. let it.",
            "you don't have to know how. you only have to begin.",
            "start small.",
            "one thing, then the next.",
        ]
        case .earlyFollicular: [
            "choose who you want to be.",
            "try the new thing. your body is on your side right now.",
            "curiosity is a kind of courage.",
            "do one small thing that excites you today.",
            "plant something this week: an idea, a habit, a hope, a seed.",
            "you'll see more of the road once you're on it.",
            "play counts.",
            "small steps today carry you tomorrow.",
            "try the new thing.",
            "say yes before you overthink it.",
        ]
        case .lateFollicular: [
            "what would it feel like to already have everything you want?",
            "energy is rising. spend it on what you love.",
            "what would you do today if you trusted yourself completely?",
            "more is possible than you've let yourself imagine.",
            "let it be easy.",
            "make the plan.",
            "you're allowed to want more.",
            "the new you is only as far as the next choice you make.",
            "lift heavy.",
            "go for it.",
            "ask.",
        ]
        case .intoOvulation: [
            "expand into love.",
            "reach out. connection comes easily today.",
            "be generous with your warmth. it finds its way back.",
            "pick one.",
            "commit.",
        ]
        case .ovulation: [
            "let yourself be seen today.",
            "say the thing. your words land well right now.",
            "what you love is chasing you.",
            "you're magnetic when you're fully yourself.",
            "take up all the space you need.",
            "pleasure isn't a reward. it's part of being fully alive.",
            "say it out loud.",
            "be seen.",
            "take up room.",
        ]
        case .intoLuteal: [
            "feed yourself well. you're doing more than you think.",
            "turning inward is an act of courage.",
            "trust yourself.",
            "your body is working hard behind the scenes. thank it.",
            "take stock.",
            "look at what you did.",
        ]
        case .earlyLuteal: [
            "focus on one thing and let the rest wait.",
            "notice what's working, and do more of it.",
            "let your days have edges.",
            "tend to what you planted.",
            "the details are where you shine this week.",
            "you only have to do the next thing.",
            "what's one gift you can give yourself today?",
            "there's nothing to fix. only something to tend.",
            "finish what you started.",
            "steady wins.",
        ]
        case .midLuteal: [
            "finish what you start. that's its own kind of magic.",
            "slow and steady is a real speed.",
            "say no to one thing today. say yes to yourself.",
            "protect your energy.",
            "steady is beautiful.",
            "close loops, clear space, keep it simple.",
            "drop your shoulders. unclench your jaw. breathe out.",
            "do fewer things, warmly.",
            "you can feel deeply and still be okay.",
            "notice the thought, then let it go.",
            "comfort is strength.",
            "friction is information.",
            "say no to one thing.",
            "keep only what matters.",
        ]
        case .lateLuteal: [
            "give space to what comes up this week. write it down.",
            "tears clear the way for something new.",
            "rest before you need it.",
            "it's okay to cancel.",
            "go easy. this will pass.",
            "the ache is asking for kindness, not fixing.",
            "boundaries are a form of love.",
            "don't believe everything you think.",
            "soften your grip.",
            "quiet is a gift.",
            "create space for all of it.",
            "you already know the way through. listen.",
            "hold off on big decisions.",
            "keep it simple.",
            "three things, max.",
        ]
        case .beforeBleeding: [
            "let yourself be held.",
            "you are the love of your life.",
            "be your own warm place to land.",
            "clear tomorrow.",
            "almost there.",
        ]
        }
    }

    static func lines(for mood: LineMood) -> [String] {
        switch mood {
        case .low: [
            "even on low days, you're still on your way.",
            "a low day is just a day, not a verdict.",
            "find one thought that feels a little lighter, and rest there.",
            "you're still loved on the days you forget.",
            "small and kind is enough today.",
        ]
        case .tired: [
            "tired is a message, listen.",
            "do one small thing well, then rest.",
            "go to bed early.",
            "let today be a half day, even if no one else knows.",
            "rest now, even for 5 minutes.",
        ]
        case .anxious: [
            "breathe out longer than you breathe in.",
            "this feeling is moving through. let it.",
            "nothing needs solving in the next five minutes.",
            "put a hand on your heart. you're here and held.",
            "let the edge be there without letting it drive.",
        ]
        case .achy: [
            "warmth, water, rest. you know what helps.",
            "your body is working for you, even when it hurts.",
            "be tender with the parts of you that ache.",
            "move slowly. the world can wait.",
            "this too shall pass.",
        ]
        case .good: [
            "notice this. remember how good feels.",
            "let it be this good.",
            "how good can it get?",
            "feeling good is information too. what's working?",
        ]
        }
    }

    /// The list today's check-in points to (earlier days never count),
    /// or nil to stay with the cycle's.
    static func mood(from checkIns: [CheckIn], on date: Date, cal: Calendar = .current) -> LineMood? {
        let today = cal.startOfDay(for: date)
        guard let latest = checkIns.first(where: { cal.isDate($0.day, inSameDayAs: today) }) else { return nil }
        let felt = Set(latest.feelings)
        if felt.contains(.low) { return .low }
        if felt.contains(.anxious) || felt.contains(.irritable) { return .anxious }
        if felt.contains(.tired) || felt.contains(.sleptBadly) { return .tired }
        if !felt.isDisjoint(with: [.cramps, .achy, .headache, .bloated]) { return .achy }
        if felt.contains(where: \.isGood) { return .good }
        return nil
    }

    /// Today's line. Each moment's list carries on from where the last cycle
    /// stopped, so nothing repeats for about three cycles.
    static func line(on date: Date, calendar: CycleCalendar, cycleNumber: Int,
                     checkIns: [CheckIn], cal: Calendar = .current) -> String {
        let day = calendar.cycleDay(on: date)
        let moment = calendar.moment(forDay: day)
        if let mood = mood(from: checkIns, on: date, cal: cal),
           mood != .tired || tiredFits(moment) {
            let pool = lines(for: mood)
            return pool[wrap(dayCount(date, cal: cal), pool.count)]
        }
        let pool = lines(for: moment)
        let range = calendar.days(of: moment)
        let length = max(1, range?.count ?? 1)
        let inMoment = max(0, day - (range?.lowerBound ?? day))
        return pool[wrap(cycleNumber * length + inMoment, pool.count)]
    }

    /// "tired" lines only make sense from the middle of the luteal phase on.
    /// Elsewhere the cycle's own line stands in.
    static func tiredFits(_ moment: Moment) -> Bool {
        switch moment {
        case .midLuteal, .lateLuteal, .beforeBleeding: return true
        default: return false
        }
    }

    private static func dayCount(_ date: Date, cal: Calendar) -> Int {
        let ref = Date(timeIntervalSinceReferenceDate: 0)
        return cal.dateComponents([.day], from: cal.startOfDay(for: ref), to: cal.startOfDay(for: date)).day ?? 0
    }

    private static func wrap(_ i: Int, _ n: Int) -> Int { ((i % n) + n) % n }
}
