import SwiftUI

// Every moment's page: what's happening, three readings, four curated kinds of
// support (each with a short line and the full reasoning), daily lines, and how
// the day is painted.
//
// Sources the guidance draws on (ideas only, in our own words): Stacy Sims,
// ROAR; Alexandra Pope & Sjanie Hugo Wurlitzer, Wild Power; Heng Ou, The First
// Forty Days and Awakening Fertility.

enum MomentLibrary {
    static func content(for moment: Moment) -> MomentContent {
        switch moment {
        case .firstDay: firstDay
        case .menstrual: menstrual
        case .endOfBleed: endOfBleed
        case .intoFollicular: intoFollicular
        case .earlyFollicular: earlyFollicular
        case .lateFollicular: lateFollicular
        case .intoOvulation: intoOvulation
        case .ovulation: ovulation
        case .intoLuteal: intoLuteal
        case .earlyLuteal: earlyLuteal
        case .midLuteal: midLuteal
        case .lateLuteal: lateLuteal
        case .beforeBleeding: beforeBleeding
        }
    }

    private static func n(_ name: String, _ short: String, _ why: String) -> Suggestion {
        Suggestion(kind: .nourish, name: name, action: short, why: why)
    }
    private static func s(_ name: String, _ short: String, _ why: String) -> Suggestion {
        Suggestion(kind: .steep, name: name, action: short, why: why)
    }
    private static func m(_ name: String, _ short: String, _ why: String) -> Suggestion {
        Suggestion(kind: .move, name: name, action: short, why: why)
    }
    private static func t(_ name: String, _ short: String, _ why: String) -> Suggestion {
        Suggestion(kind: .tend, name: name, action: short, why: why)
    }

    private static func palette(_ hexes: UInt32...) -> [UInt32] { hexes }

    // MARK: - Inner winter

    static let firstDay = MomentContent(
        body: "estrogen and progesterone are at their lowest and your lining begins to shed. most of it leaves in the first day or two.",
        focus: "rest · warmth · less",
        readings: MomentReadings(
            energy: 0.15, energyLabel: "low tide",
            energyWhy: "with both hormones at the bottom and your body doing the work of shedding, energy is at its lowest point of the cycle. it comes back over the next few days.",
            attention: 0.92, attentionLabel: "inward",
            attentionWhy: "the first day of bleeding pulls attention inward. it's the natural time to cancel, retreat and do as little as your life allows.",
            hormoneLabel: "both at their lowest",
            hormoneWhy: "the drop in progesterone at the end of last cycle triggered your period. prostaglandins make the uterus contract to release the lining, which is what causes cramps."
        ),
        nourish: [
            n("warm broth or soup", "warm, easy, mineral-rich",
              "warm, cooked food is the easiest thing to digest today, and broth replaces minerals and fluid you're losing. keep everything warm and skip icy drinks; cold makes cramping worse."),
            n("chicken, ginger & red date soup", "a classic warming soup",
              "a traditional soup for bleeding days. chicken for protein and iron, ginger to warm and ease cramping, red dates to nourish the blood.")
        ],
        steep: [
            s("fresh ginger & honey", "eases cramps, warms",
              "ginger calms the prostaglandins behind cramping and warms you from the middle. slice a thumb of fresh ginger, steep ten minutes, add honey."),
            s("red raspberry leaf", "a uterine tonic",
              "raspberry leaf tones the muscles of the uterus. sip it warm through the first days of bleeding.")
        ],
        move: [
            m("rest, or a slow walk", "go by feel today",
              "rest if you need it. if you feel good, go: low hormones mean less pain and faster recovery, and your body is primed to perform once bleeding starts."),
            m("deep squats", "a few long breaths at a time",
              "a supported squat, heels down and back against a wall if you like, opens the pelvis and helps the downward flow of your period. hold for five breaths a few times today.")
        ],
        tend: [
            t("clear your evening", "say no to one thing",
              "the more you can drop today, the better the rest of your cycle goes. cancel one thing, put your phone away early, and let yourself be unavailable."),
            t("heat on your belly", "a hot water bottle, socks on",
              "heat relaxes the uterine muscle and eases cramps. keep your feet warm too.")
        ],
        words: ["cancel something.", "do less, on purpose.", "the bare minimum is plenty today."],
        art: MomentArt(palette: palette(0x3E2B3F, 0x7E4450, 0xB85E4A, 0xD99A86),
                       lightText: true, motif: .ripples, weather: .drops, intensity: 0.5)
    )

    static let menstrual = MomentContent(
        body: "hormones stay low and steady while bleeding tapers off. iron dips a little, and energy starts coming back toward the last days.",
        focus: "nourish · rest · notice",
        readings: MomentReadings(
            energy: 0.3, energyLabel: "low tide",
            energyWhy: "energy is still low but climbing. the heaviest bleeding is usually behind you after the first two days.",
            attention: 0.85, attentionLabel: "inward",
            attentionWhy: "attention stays turned inward. this is a reflective stretch, when ideas and clarity tend to surface if you give them space.",
            hormoneLabel: "low and steady",
            hormoneWhy: "estrogen and progesterone stay low. behind the scenes, follicle-stimulating hormone is already waking the follicles for next cycle."
        ),
        nourish: [
            n("lentils & dark greens with lemon", "rebuild iron",
              "lentils and greens replace the iron you're losing, and the vitamin c in lemon helps your body absorb it."),
            n("congee with black sesame", "soft, warm, rebuilding",
              "slow-cooked rice porridge is gentle on digestion, and black sesame is a traditional food for rebuilding after bleeding.")
        ],
        steep: [
            s("nettle leaf", "minerals to replenish",
              "nettle is dense with iron, calcium and magnesium. brew it strong and drink it warm."),
            s("red date & goji tea", "warm and gently sweet",
              "simmer a handful of red dates and goji berries for fifteen minutes. a traditional tea for nourishing the blood.")
        ],
        move: [
            m("strength training, if you're up for it", "your strongest window starts now",
              "low hormones are the best time to build strength: you recover faster and feel less pain. if you feel good, lift."),
            m("slow yoga for hips & low back", "ease leftover cramps",
              "gentle hip openers and low-back stretches release the tension that collects with cramping.")
        ],
        tend: [
            t("write down what comes up", "ideas surface now",
              "your attention is turned inward and the noise is quieter. keep a notebook nearby; what you notice now is often what matters most."),
            t("go to bed early", "sleep is lighter while you bleed",
              "give yourself an extra hour. sleep is often lighter during your period.")
        ],
        words: ["rest counts.", "slow is fine.", "you don't have to earn a quiet day."],
        art: MomentArt(palette: palette(0x4A3346, 0x8A4C58, 0xC06E58, 0xE2AE98),
                       lightText: true, motif: .ripples, weather: .drops, intensity: 0.35)
    )

    static let endOfBleed = MomentContent(
        body: "bleeding is ending. estrogen begins to rise as a new follicle develops.",
        focus: "rebuild · ease back",
        readings: MomentReadings(
            energy: 0.45, energyLabel: "turning",
            energyWhy: "energy is turning the corner. rising estrogen starts to lift mood and motivation over the next few days.",
            attention: 0.7, attentionLabel: "mostly inward",
            attentionWhy: "you're still half in your quiet period space. ease out of it rather than jumping straight back into a full schedule.",
            hormoneLabel: "estrogen starting to rise",
            hormoneWhy: "a leading follicle has been chosen and is producing more estrogen each day, which will start rebuilding your lining."
        ),
        nourish: [
            n("beets & eggs", "rebuild what you lost",
              "beets bring folate and iron, eggs bring protein and choline. together they help rebuild after bleeding."),
            n("dark chocolate", "magnesium for the last cramps",
              "a few squares of 70% or darker for magnesium, which relaxes muscle and steadies mood.")
        ],
        steep: [
            s("nettle & mint", "minerals, and something bright",
              "nettle keeps replenishing minerals; mint lifts it as your energy returns.")
        ],
        move: [
            m("a brisk walk outside", "help the energy along",
              "daylight and steady movement help your energy come back up.")
        ],
        tend: [
            t("name one thing you want this cycle", "give your energy somewhere to go",
              "estrogen is about to bring drive and momentum. decide now what you want to point it at.")
        ],
        words: ["ease back in.", "no need to sprint."],
        art: MomentArt(palette: palette(0x6B4A62, 0xB0624F, 0xE0A08A, 0xF0CDBF),
                       lightText: true, motif: .ripples, weather: .motes, intensity: 0.3)
    )

    // MARK: - Inner spring

    static let intoFollicular = MomentContent(
        body: "a transition day. estrogen is climbing and energy is returning, sometimes faster than you're ready for.",
        focus: "fresh start · go gently",
        readings: MomentReadings(
            energy: 0.55, energyLabel: "rising",
            energyWhy: "energy is rising with estrogen. it can feel like a surge after the quiet of your period.",
            attention: 0.55, attentionLabel: "balanced",
            attentionWhy: "you're crossing from inward to outward. the task today is to come back out without overloading yourself.",
            hormoneLabel: "estrogen rising",
            hormoneWhy: "estrogen is climbing steadily. it lifts serotonin and dopamine, which is why mood and motivation pick up now."
        ),
        nourish: [
            n("something fresh: a big salad or citrus", "lighter food feels good now",
              "digestion lightens as estrogen rises. crisp, fresh food fits how your body feels.")
        ],
        steep: [
            s("lemon balm", "bright and calm at once",
              "lemon balm lifts mood and settles nerves, good for a re-entry day.")
        ],
        move: [
            m("dance or a playful class", "have fun with it",
              "coordination and mood lift with estrogen. move for fun before you move for performance.")
        ],
        tend: [
            t("keep one quiet hour", "don't fill the whole day",
              "transition days go best when you don't overbook them. protect an hour of the calm you just had.")
        ],
        words: ["start small.", "one thing, then the next."],
        art: MomentArt(palette: palette(0xE7B9A0, 0xF0CFA8, 0xC8D5AE, 0xF7E6CF),
                       lightText: false, motif: .spiral, weather: .motes, intensity: 0.35)
    )

    static let earlyFollicular = MomentContent(
        body: "estrogen climbs steadily, lifting mood, focus and curiosity. your body handles carbs and hard training well.",
        focus: "curiosity · play · try",
        readings: MomentReadings(
            energy: 0.65, energyLabel: "rising",
            energyWhy: "energy keeps building day by day. this is a good stretch for starting things.",
            attention: 0.4, attentionLabel: "mostly outward",
            attentionWhy: "attention turns outward: more social, more curious, more willing to try.",
            hormoneLabel: "estrogen rising",
            hormoneWhy: "estrogen rises each day as the leading follicle grows. progesterone stays low."
        ),
        nourish: [
            n("fermented foods: kimchi, kraut, yogurt", "support estrogen balance",
              "your gut helps process and clear estrogen. fermented foods keep that system healthy as estrogen climbs."),
            n("eggs & whole grains", "fuel the rising energy",
              "protein plus steady carbohydrates. your body uses carbs well in this phase, so eat them.")
        ],
        steep: [
            s("green tea", "clear, steady focus",
              "gentle caffeine with l-theanine for focus without the spike."),
            s("lemon balm", "light and uplifting",
              "lifts mood and sharpens focus.")
        ],
        move: [
            m("try something new", "learning comes easily now",
              "motivation and coordination are high, so new skills and new classes stick."),
            m("lift heavier than usual", "strength builds faster now",
              "strength gains come more easily in the first half of the cycle. push the weight up.")
        ],
        tend: [
            t("brainstorm", "ten ideas, keep one",
              "verbal and creative thinking are strong. get the ideas out on paper."),
            t("make plans with friends", "social energy is up",
              "you're more social in this phase. say yes to people.")
        ],
        words: ["try the new thing.", "say yes before you overthink it."],
        art: MomentArt(palette: palette(0xB9CB98, 0xF2C9A6, 0xE9DDB4, 0xF8EEDC),
                       lightText: false, motif: .spiral, weather: .motes, intensity: 0.5)
    )

    static let lateFollicular = MomentContent(
        body: "estrogen nears its peak and testosterone rises. strength, power and confidence are close to their best, and you recover quickly.",
        focus: "momentum · power",
        readings: MomentReadings(
            energy: 0.85, energyLabel: "high tide",
            energyWhy: "energy is near its peak. your body is built for big efforts right now.",
            attention: 0.25, attentionLabel: "outward",
            attentionWhy: "confidence and drive point you outward. good days for asking, pitching, starting.",
            hormoneLabel: "estrogen near peak",
            hormoneWhy: "estrogen is close to its highest point and testosterone is climbing. together they lift power, drive and libido."
        ),
        nourish: [
            n("carbs & protein before hard workouts", "fuel the big efforts",
              "your body burns carbohydrates efficiently now. eat before hard sessions and you'll feel the difference."),
            n("broccoli, cauliflower, sprouts", "help process peak estrogen",
              "cruciferous vegetables support the liver as it processes estrogen near its peak.")
        ],
        steep: [
            s("green tea", "focus for a high-output stretch",
              "steady caffeine and l-theanine for long, productive days."),
            s("iced hibiscus", "tart and cooling",
              "full of antioxidants and good cold, as your body warms up toward ovulation.")
        ],
        move: [
            m("intervals or a heavy lift", "your strongest window",
              "more power, less perceived pain, faster recovery. this is the week for personal bests."),
            m("a hard run or ride", "go for a best",
              "endurance and power are both high. push the pace.")
        ],
        tend: [
            t("start the project", "drive is high",
              "begin the thing you've been putting off. motivation won't be this easy for another month."),
            t("ask for what you want", "you're persuasive this week",
              "a raise, a favor, a date. confidence and verbal skill are near their peak.")
        ],
        words: ["lift heavy.", "go for it.", "ask."],
        art: MomentArt(palette: palette(0x9FB585, 0xF0B987, 0xF4D8A2, 0xFBEBD3),
                       lightText: false, motif: .spiral, weather: .motes, intensity: 0.75)
    )

    // MARK: - Inner summer

    static let intoOvulation = MomentContent(
        body: "a transition day. an LH surge is coming and ovulation is close. confidence and libido climb.",
        focus: "commit · choose",
        readings: MomentReadings(
            energy: 0.9, energyLabel: "high tide",
            energyWhy: "energy is close to its peak for the cycle.",
            attention: 0.15, attentionLabel: "outward",
            attentionWhy: "you're about as outward-facing as you get. the task today is to choose where that energy goes before it scatters.",
            hormoneLabel: "LH surge",
            hormoneWhy: "peak estrogen triggers a surge of luteinizing hormone, which releases the egg within about a day and a half."
        ),
        nourish: [
            n("berries", "antioxidants at the peak",
              "antioxidants and fiber help your body through the high point of the cycle.")
        ],
        steep: [
            s("hibiscus", "cooling and tart",
              "a good match for the warmest, highest-energy part of the cycle.")
        ],
        move: [
            m("a group class", "social, high-energy movement",
              "you're at your most social and competitive. let the room carry you.")
        ],
        tend: [
            t("pick one thing and commit", "decide where the energy goes",
              "the next few days are your highest-energy stretch. pick the one thing you want to pour it into.")
        ],
        words: ["pick one.", "commit."],
        art: MomentArt(palette: palette(0xEFA65A, 0xF2C27A, 0xE9A2A0, 0xF8DFC6),
                       lightText: false, motif: .rosette, weather: .sparkle, intensity: 0.7)
    )

    static let ovulation = MomentContent(
        body: "estrogen peaks and an egg is released. energy, communication and magnetism crest, then your temperature rises slightly.",
        focus: "visibility · pleasure",
        readings: MomentReadings(
            energy: 1.0, energyLabel: "high tide",
            energyWhy: "this is the top of the tide: the highest energy of your cycle.",
            attention: 0.05, attentionLabel: "outward",
            attentionWhy: "fully outward. you're most visible, expressive and connected now.",
            hormoneLabel: "estrogen peak · ovulation",
            hormoneWhy: "estrogen peaks, the egg is released, and testosterone bumps up. once the egg is out, progesterone begins to rise and your temperature lifts."
        ),
        nourish: [
            n("salmon or sardines", "omega-3s for ovulation",
              "omega-3 fats calm the inflammation that comes with ovulation."),
            n("a quinoa bowl with raw veg", "fiber to clear estrogen",
              "fiber binds excess estrogen and carries it out, so it doesn't recirculate.")
        ],
        steep: [
            s("rose", "for the pleasure of it",
              "sip something beautiful. this is the season for pleasure."),
            s("turmeric with black pepper", "for ovulation twinges",
              "turmeric is anti-inflammatory; black pepper helps you absorb it.")
        ],
        move: [
            m("sprint, lift, play", "your power peak",
              "peak energy and power. warm up well: joints are slightly looser around ovulation."),
            m("dance", "move for joy",
              "high energy and high mood. put on music and go.")
        ],
        tend: [
            t("have the conversation", "say the hard thing kindly",
              "verbal skill and confidence peak. this is the easiest time of the month for difficult conversations."),
            t("do something just for pleasure", "food, sun, music",
              "indulge your senses. you're wired for it right now.")
        ],
        words: ["say it out loud.", "be seen.", "take up room."],
        art: MomentArt(palette: palette(0xE8875F, 0xF2B66A, 0xEFA3A6, 0xF9DCC9),
                       lightText: false, motif: .rosette, weather: .petals, intensity: 1.0)
    )

    // MARK: - Inner autumn

    static let intoLuteal = MomentContent(
        body: "a transition day. progesterone starts to rise, your temperature lifts, and attention turns inward.",
        focus: "take stock · slow down",
        readings: MomentReadings(
            energy: 0.7, energyLabel: "turning",
            energyWhy: "energy is still good but past its peak. the tide is turning.",
            attention: 0.45, attentionLabel: "balanced",
            attentionWhy: "attention starts turning back inward. it's a natural moment to look back at what you did.",
            hormoneLabel: "progesterone rising",
            hormoneWhy: "the empty follicle becomes the corpus luteum and starts producing progesterone, which warms and calms you."
        ),
        nourish: [
            n("sweet potato & warm grains", "steady blood sugar from here",
              "your metabolism ticks up from now until your period. complex carbs keep blood sugar and mood steady.")
        ],
        steep: [
            s("tulsi", "steadying as the pace changes",
              "a gentle adaptogen for the shift from high gear to steady.")
        ],
        move: [
            m("steady strength, a little lighter", "keep training, ease off",
              "keep lifting, but trim the intensity as progesterone rises.")
        ],
        tend: [
            t("list what you got done", "take stock before the slowdown",
              "write down this cycle's wins before the inward half begins. it makes the late-luteal critic easier to meet.")
        ],
        words: ["take stock.", "look at what you did."],
        art: MomentArt(palette: palette(0xD9A35A, 0xE7C08E, 0xC98A6B, 0xF2E0C6),
                       lightText: false, motif: .arcs, weather: .leaves, intensity: 0.35)
    )

    static let earlyLuteal = MomentContent(
        body: "progesterone is high and calming. metabolism rises, building muscle gets harder, and heat feels hotter.",
        focus: "finish · steady",
        readings: MomentReadings(
            energy: 0.62, energyLabel: "steady",
            energyWhy: "energy is steady rather than surging. good for long, focused work.",
            attention: 0.55, attentionLabel: "balanced",
            attentionWhy: "attention settles toward detail and completion. finishing comes easier than starting.",
            hormoneLabel: "progesterone high",
            hormoneWhy: "estrogen dipped right after ovulation and is now rising again, more gently this time, while progesterone climbs. progesterone raises body temperature, speeds muscle breakdown and slows digestion."
        ),
        nourish: [
            n("protein at every meal", "protect your muscle",
              "high progesterone breaks down muscle faster. eggs, fish, tempeh and beans at every meal, and protein within half an hour after training."),
            n("an extra snack", "you burn more now",
              "metabolism runs higher in the second half of the cycle. you genuinely need a little more food.")
        ],
        steep: [
            s("peppermint", "for slower digestion",
              "progesterone slows the gut. mint relaxes it and eases that heavy feeling."),
            s("cinnamon tea", "steady blood sugar",
              "cinnamon helps keep blood sugar even as cravings start.")
        ],
        move: [
            m("moderate strength or pilates", "hold your strength, stay cool",
              "keep strength work going at a moderate load. progesterone raises your core temperature, so drink extra water and stay cool."),
            m("a steady jog or ride", "conversational pace",
              "endurance at an easy pace suits this phase better than all-out efforts.")
        ],
        tend: [
            t("finish one lingering task", "completion comes easier now",
              "detail-oriented focus is strong. close loops instead of opening new ones."),
            t("batch cook", "freeze half for your period",
              "make a double batch of soup or stew. you'll be glad of it in a week.")
        ],
        words: ["finish what you started.", "steady wins."],
        art: MomentArt(palette: palette(0xC98A6B, 0xE2AE52, 0xD9B49A, 0xF1DEC8),
                       lightText: false, motif: .arcs, weather: .leaves, intensity: 0.45)
    )

    static let midLuteal = MomentContent(
        body: "progesterone reaches its peak and estrogen makes a second, smaller rise. this is the week to get ahead of cramps.",
        focus: "prepare · edit",
        readings: MomentReadings(
            energy: 0.5, energyLabel: "ebbing",
            energyWhy: "energy is ebbing. hard efforts start to feel harder from here.",
            attention: 0.7, attentionLabel: "mostly inward",
            attentionWhy: "attention turns inward and gets more discerning. you see what isn't working more clearly.",
            hormoneLabel: "progesterone peak · estrogen's second rise",
            hormoneWhy: "progesterone is at its highest point of the cycle. estrogen dipped after ovulation and has risen again, but only to a second, smaller hump, well below its pre-ovulation peak. with both elevated, bloating starts and plasma volume drops, which makes exercise feel harder. in a few days both will fall."
        ),
        nourish: [
            n("magnesium: greens, pumpkin seeds, cacao", "head off cramps",
              "magnesium in the week before your period calms the chemicals that cause cramping."),
            n("salmon or walnuts", "omega-3s for cramps",
              "omega-3 fats work alongside magnesium to reduce cramping before it starts."),
            n("salty broth before a hot workout", "replace the sodium you lose",
              "progesterone makes you lose more sodium in sweat. a salty broth the night before a hot session helps you hold on to fluid.")
        ],
        steep: [
            s("dandelion leaf", "for early bloating",
              "a gentle diuretic for the water retention that starts now."),
            s("chamomile", "calms and relaxes muscle",
              "relaxes smooth muscle and settles the nervous system.")
        ],
        move: [
            m("yoga or a long walk", "lower intensity, longer time",
              "trade intensity for duration. your body handles steady work better than sprints now."),
            m("pilates", "core work for bloating",
              "controlled core work helps with bloating and keeps you strong.")
        ],
        tend: [
            t("say no to one thing", "protect the week ahead",
              "your capacity is about to dip. clear space now."),
            t("edit something", "your eye is sharp",
              "discernment is high. cut, tidy, revise.")
        ],
        words: ["say no to one thing.", "edit."],
        art: MomentArt(palette: palette(0x9A6B88, 0xC98A6B, 0xE2AE52, 0xE9CFC6),
                       lightText: false, motif: .arcs, weather: .leaves, intensity: 0.55)
    )

    static let lateLuteal = MomentContent(
        body: "hormones are falling. bloating, tender breasts, low mood or a short fuse are common now. exercise feels harder; it isn't your fitness.",
        focus: "simplify · soften",
        readings: MomentReadings(
            energy: 0.3, energyLabel: "ebbing",
            energyWhy: "energy is low and dropping toward your period. plan for less.",
            attention: 0.85, attentionLabel: "inward",
            attentionWhy: "attention is turned inward and the inner critic gets loud. your perception is sharp, so write things down before acting on them.",
            hormoneLabel: "both falling",
            hormoneWhy: "without a pregnancy, the corpus luteum winds down and estrogen and progesterone fall. the drop causes pms, and the change in blood vessels can bring headaches."
        ),
        nourish: [
            n("beets, spinach & pomegranate", "for pre-period headaches",
              "nitrate-rich foods keep blood vessels relaxed through the hormone drop, which helps prevent pre-period headaches."),
            n("yogurt or kefir", "calcium for mood & cravings",
              "calcium eases mood swings, bloating and cravings."),
            n("dark chocolate & almonds", "magnesium, and worth it",
              "magnesium for cramps and sleep. the craving is worth answering.")
        ],
        steep: [
            s("passionflower at night", "for lighter sleep",
              "calming, and it helps as sleep gets lighter before your period."),
            s("lemon balm", "takes the edge off",
              "settles irritability without making you sleepy.")
        ],
        move: [
            m("a long, slow stretch", "keep it gentle",
              "keep moving, skip the intensity. hard workouts feel harder now and you won't get as much from them."),
            m("an easy swim", "takes the weight off",
              "water takes the pressure off a bloated, tender body.")
        ],
        tend: [
            t("write it before you say it", "sort useful from harsh",
              "your inner critic is loud and your eye is sharp. put it on paper first, then keep what's true."),
            t("pick three must-dos", "trim the list",
              "your capacity is lower. do three things and let the rest wait.")
        ],
        words: ["hold off on big decisions.", "keep it simple.", "three things, max."],
        art: MomentArt(palette: palette(0x5E4A6E, 0x9A6B88, 0xC98A6B, 0xE2B08C),
                       lightText: true, motif: .crescent, weather: .leaves, intensity: 0.5)
    )

    static let beforeBleeding = MomentContent(
        body: "the hormone drop is nearly complete. your period is likely a day away.",
        focus: "let go · get ready",
        readings: MomentReadings(
            energy: 0.2, energyLabel: "low tide",
            energyWhy: "energy is at a low ebb, right before the reset.",
            attention: 0.95, attentionLabel: "inward",
            attentionWhy: "fully inward. tie up what you can and step back from the world.",
            hormoneLabel: "nearly bottomed out",
            hormoneWhy: "progesterone has nearly finished falling. when it bottoms out, your lining starts to shed."
        ),
        nourish: [
            n("make tomorrow's soup", "stock up for day one",
              "put something warm in the fridge for the first day of bleeding, when you won't want to cook.")
        ],
        steep: [
            s("chamomile", "relaxes cramping muscle",
              "calming, and it relaxes the muscles that are about to start cramping.")
        ],
        move: [
            m("deep squats & long breaths", "gentle and grounding",
              "a few supported squats and slow breathing settle you before bleeding starts.")
        ],
        tend: [
            t("clear tomorrow", "move what you can",
              "reschedule what you can, tell people you'll be slow, and set out a heat pack."),
            t("ask for help", "line up meals, rides, favors",
              "tell the people around you what's coming, and let them help.")
        ],
        words: ["clear tomorrow.", "almost there."],
        art: MomentArt(palette: palette(0x3F3450, 0x6E4A62, 0x9A5A5E, 0xC9877A),
                       lightText: true, motif: .crescent, weather: .drops, intensity: 0.3)
    )
}
