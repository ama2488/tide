import Foundation

/// Which feeling list takes over from the cycle's, from your recent check-ins.
enum LineMood: CaseIterable {
    case low, anxious, tired, achy, good
}

/// One original line a day. Written in tidaily's voice, reviewed and edited
/// by Amanda: none of them is a quote. The short nudges ("lift heavy.") are
/// the old day words, merged in.
enum DailyLines {
    static func lines(for window: CycleWindow) -> [String] {
        switch window {
        case .menstrual: [
            "rest is not a pause from your life. it's part of it.",
            "let today be slow. nothing that matters is going anywhere.",
            "it's okay to let go.",
            "what leaves you now makes room.",
            "the quiet you feel isn't emptiness. it's space.",
            "a soft day is productive.",
            "listen inward. the truest answers are quiet.",
            "you're not obligated to carry anything into the next moment.",
            "be as gentle with yourself as you'd be with someone you love.",
            "even the sea pulls back before it rises.",
            "get cozy. it's wintertime.",
            "warmth, rest, a little less.",
            "let what's heavy pass through you.",
            "every cycle begins in the dark, the way every seed does.",
            "today, being is enough.",
            "cancel something.",
            "do less, on purpose.",
            "the bare minimum is plenty today.",
            "rest counts.",
            "slow is fine.",
            "you don't have to earn a quiet day.",
            "ease back in.",
            "no need to sprint.",
        ]
        case .follicular: [
            "something in you is waking up. follow it.",
            "begin before you feel ready. ready shows up on the way.",
            "choose who you want to be.",
            "try the new thing. your body is on your side right now.",
            "curiosity is a kind of courage.",
            "let yourself be new.",
            "do one small thing that excites you today.",
            "lightness is coming back. let it.",
            "plant something this week: an idea, a habit, a hope, a seed.",
            "what would it feel like to already have everything you want?",
            "energy is rising. spend it on what you love.",
            "you'll see more of the road once you're on it.",
            "you don't have to know how. you only have to begin.",
            "what would you do today if you trusted yourself completely?",
            "play counts.",
            "more is possible than you've let yourself imagine.",
            "let it be easy.",
            "small steps today carry you tomorrow.",
            "make the plan.",
            "you're allowed to want more.",
            "the new you is only as far as the next choice you make.",
            "start small.",
            "one thing, then the next.",
            "try the new thing.",
            "say yes before you overthink it.",
            "lift heavy.",
            "go for it.",
            "ask.",
        ]
        case .ovulatory: [
            "let yourself be seen today.",
            "expand into love.",
            "say the thing. your words land well right now.",
            "what you love is chasing you.",
            "you're magnetic when you're fully yourself.",
            "reach out. connection comes easily today.",
            "take up all the space you need.",
            "pleasure isn't a reward. it's part of being fully alive.",
            "be generous with your warmth. it finds its way back.",
            "pick one.",
            "commit.",
            "say it out loud.",
            "be seen.",
            "take up room.",
        ]
        case .earlyLuteal: [
            "finish what you start. that's its own kind of magic.",
            "slow and steady is a real speed.",
            "feed yourself well. you're doing more than you think.",
            "turning inward is an act of courage.",
            "focus on one thing and let the rest wait.",
            "notice what's working, and do more of it.",
            "trust yourself.",
            "let your days have edges.",
            "tend to what you planted.",
            "say no to one thing today. say yes to yourself.",
            "the details are where you shine this week.",
            "protect your energy.",
            "steady is beautiful.",
            "close loops, clear space, keep it simple.",
            "your body is working hard behind the scenes. thank it.",
            "you only have to do the next thing.",
            "drop your shoulders. unclench your jaw. breathe out.",
            "do fewer things, warmly.",
            "you can feel deeply and still be okay.",
            "notice the thought, then let it go.",
            "comfort is strength.",
            "friction is information.",
            "what's one gift you can give yourself today?",
            "there's nothing to fix. only something to tend.",
            "take stock.",
            "look at what you did.",
            "finish what you started.",
            "steady wins.",
            "say no to one thing.",
            "keep only what matters.",
        ]
        case .lateLuteal: [
            "let yourself be held.",
            "give space to what comes up this week. write it down.",
            "tears clear the way for something new.",
            "rest before you need it.",
            "it's okay to cancel.",
            "go easy. this will pass.",
            "the ache is asking for kindness, not fixing.",
            "boundaries are a form of love.",
            "you are the love of your life.",
            "don't believe everything you think.",
            "soften your grip.",
            "quiet is a gift.",
            "create space for all of it.",
            "be your own warm place to land.",
            "you already know the way through. listen.",
            "hold off on big decisions.",
            "keep it simple.",
            "three things, max.",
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

    /// Today's line. Cycle lists carry on from where the last cycle stopped,
    /// so nothing repeats for about three cycles.
    static func line(on date: Date, calendar: CycleCalendar, cycleNumber: Int,
                     checkIns: [CheckIn], cal: Calendar = .current) -> String {
        let day = calendar.cycleDay(on: date)
        let window = calendar.window(forDay: day)
        let days = (1...max(1, calendar.cycleLength)).filter { calendar.window(forDay: $0) == window }
        let length = max(1, days.count)
        let first = days.first ?? 1
        let inWindow = max(0, day - first)
        if let mood = mood(from: checkIns, on: date, cal: cal),
           mood != .tired || tiredFits(window: window, dayInWindow: inWindow, windowLength: length) {
            let pool = lines(for: mood)
            return pool[wrap(dayCount(date, cal: cal), pool.count)]
        }
        let pool = lines(for: window)
        return pool[wrap(cycleNumber * length + inWindow, pool.count)]
    }

    /// "tired" lines only make sense in the mid-to-late luteal phase: the
    /// second half of early luteal, and late luteal. Elsewhere the cycle's own
    /// line stands in.
    static func tiredFits(window: CycleWindow, dayInWindow: Int, windowLength: Int) -> Bool {
        switch window {
        case .lateLuteal: return true
        case .earlyLuteal: return dayInWindow * 2 >= windowLength
        default: return false
        }
    }

    private static func dayCount(_ date: Date, cal: Calendar) -> Int {
        let ref = Date(timeIntervalSinceReferenceDate: 0)
        return cal.dateComponents([.day], from: cal.startOfDay(for: ref), to: cal.startOfDay(for: date)).day ?? 0
    }

    private static func wrap(_ i: Int, _ n: Int) -> Int { ((i % n) + n) % n }
}
