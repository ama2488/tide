import SwiftUI

// Every moment's page: what's happening, three readings, four curated kinds of
// support (each with a short line and the full reasoning), daily lines, and how
// the day is painted.
//
// Guidance draws on ideas from (in our own words, no quoted text):
//   Stacy Sims, ROAR — training, fueling, hydration, heat and sleep by phase
//   Alexandra Pope & Sjanie Hugo Wurlitzer, Wild Power — inner seasons, crossover days
//   Heng Ou, Awakening Fertility & The First Forty Days — warmth, rest, traditional foods
// Traditional practices are described as traditional; physiology as physiology.
// The one disclaimer lives in settings.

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
    private static func s(_ name: String, _ short: String, _ why: String, need: String? = nil) -> Suggestion {
        Suggestion(kind: .steep, name: name, action: short, why: why, need: need)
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
            energy: 0.3, energyLabel: "turning",
            energyWhy: "hormones are at the bottom, which can feel like a relief. some people feel energy coming back today, while cramps or heavy bleeding keep others on the couch. go by how you feel.",
            attention: 0.92, attentionLabel: "inward",
            attentionWhy: "the first day of bleeding pulls attention inward. it's the natural day to cancel, retreat and do as little as your life allows.",
            hormoneLabel: "both at their lowest",
            hormoneWhy: "progesterone fell at the end of last cycle, which triggered your period. prostaglandins make the uterus contract to release the lining, and those contractions are what you feel as cramps."
        ),
        nourish: [
            n("warm broth or soup", "warm, easy, mineral-rich",
              "broth replaces fluid and minerals, and warm, cooked food takes the least effort to digest. chinese and ayurvedic tradition keeps everything warm while you bleed and skips iced drinks."),
            n("chicken, ginger & red date soup", "a traditional warming soup",
              "a classic chinese soup for bleeding days: chicken for protein and iron, fresh ginger for warmth and cramps, red dates for sweetness and minerals."),
            n("dark chocolate, 70% or darker", "magnesium for cramps",
              "magnesium helps muscles relax, including the uterus. a few squares counts.")
        ],
        steep: [
            s("fresh ginger & honey", "eases period pain",
              "ginger has been shown to ease period pain, partly by lowering prostaglandins. slice a thumb of fresh ginger, steep ten minutes, add honey.", need: "cramps"),
            s("red raspberry leaf", "a traditional uterine tonic",
              "raspberry leaf has been used for generations to support the uterus through bleeding. drink it warm.", need: "a gentle tonic"),
            s("turmeric golden milk", "for cramps and aches",
              "curcumin, turmeric's active compound, calms inflammation and has been shown to ease period pain. black pepper and a little fat help you absorb it.", need: "aches & inflammation"),
            s("chamomile before bed", "helps you sleep through cramps",
              "calming, and it relaxes the muscles that cramp. studies suggest it can ease period pain.", need: "sleep")
        ],
        move: [
            m("rest, or a slow walk", "go by feel today",
              "rest if you need it. if you feel good, move: once bleeding starts, hormones are low and many people find training feels easier and recovery faster."),
            m("deep squats", "five long breaths, a few times today",
              "a supported squat, heels down and back against a wall if you like, opens the pelvis and eases the heavy, dragging feeling. hold for five slow breaths.")
        ],
        tend: [
            t("clear your evening", "say no to one thing",
              "drop whatever you can today. phone away early, nothing on the calendar you don't need. it's the day your body most wants you to stop."),
            t("heat on your belly", "hot water bottle, warm socks",
              "heat relaxes the uterine muscle and eases cramps. traditional chinese medicine also keeps the feet warm while you bleed.")
        ],
        words: ["cancel something.", "do less, on purpose.", "the bare minimum is plenty today."],
        art: MomentArt(palette: palette(0x3E2B3F, 0x7E4450, 0xB85E4A, 0xD99A86),
                       lightText: true, motif: .ripples, weather: .drops, intensity: 0.5)
    )

    static let menstrual = MomentContent(
        body: "hormones stay low and steady while bleeding tapers off. you're losing iron, and energy starts coming back toward the last days.",
        focus: "rebuild · rest · notice",
        readings: MomentReadings(
            energy: 0.3, energyLabel: "low tide",
            energyWhy: "energy is still low but climbing. the heaviest bleeding is usually over after the first two days.",
            attention: 0.85, attentionLabel: "inward",
            attentionWhy: "attention stays turned inward. it's a reflective stretch, when ideas and clarity surface if you give them room.",
            hormoneLabel: "low and steady",
            hormoneWhy: "estrogen and progesterone stay low. behind the scenes, follicle-stimulating hormone is already waking the follicles for next cycle."
        ),
        nourish: [
            n("lentils & dark greens with lemon", "iron, plus vitamin c to absorb it",
              "lentils and greens replace the iron you're losing, and vitamin c from lemon helps you absorb plant iron. heavy periods, or always exhausted? ask for a ferritin test."),
            n("congee with black sesame", "soft, warm, rebuilding",
              "slow-cooked rice porridge is gentle on digestion. black sesame is a traditional chinese food for rebuilding after bleeding."),
            n("sardines, eggs, black beans", "building foods",
              "iron, protein, healthy fats and minerals. traditional chinese medicine calls these building foods for replenishing your reserves.")
        ],
        steep: [
            s("nettle leaf", "minerals to replenish",
              "nettle is rich in iron, calcium and magnesium. brew it strong and drink it warm.", need: "replenishing minerals"),
            s("rooibos", "caffeine-free",
              "low in tannins, so unlike black tea or coffee it won't get in the way of the iron you're eating.", need: "skipping caffeine"),
            s("red date & goji tea", "warm and gently sweet",
              "simmer a handful of red dates and goji berries for fifteen minutes. a traditional chinese tea for rebuilding after your period.", need: "warmth")
        ],
        move: [
            m("slow yoga for hips & low back", "ease leftover cramping",
              "hip openers and low-back stretches release the tension that collects with cramping."),
            m("an easy walk in daylight", "gentle movement eases cramps",
              "light movement improves blood flow and can take the edge off cramps, and daylight lifts a low mood."),
            m("strength training, if you feel up to it", "a good time to build strength",
              "the low-hormone half of the cycle is a good time to lift: you tend to feel stronger and recover faster. lift more often in these two weeks, and go by feel.")
        ],
        tend: [
            t("write down what comes up", "ideas surface now",
              "your attention is turned inward and the noise is quieter. keep a notebook nearby; what you notice now often matters most."),
            t("a warm bath", "for cramps and a sore back",
              "warmth relaxes the muscles of the uterus and lower back. ten minutes is enough."),
            t("in bed by ten", "sleep is lighter while you bleed",
              "traditional chinese medicine treats sleep between nine or ten and dawn as the most restorative. give yourself the extra hour this week.")
        ],
        words: ["rest counts.", "slow is fine.", "you don't have to earn a quiet day."],
        art: MomentArt(palette: palette(0x4A3346, 0x8A4C58, 0xC06E58, 0xE2AE98),
                       lightText: true, motif: .ripples, weather: .drops, intensity: 0.35)
    )

    static let endOfBleed = MomentContent(
        body: "bleeding is ending. estrogen begins to rise as a new follicle takes the lead.",
        focus: "rebuild · ease back",
        readings: MomentReadings(
            energy: 0.45, energyLabel: "turning",
            energyWhy: "energy is turning the corner. rising estrogen starts lifting mood and motivation over the next few days.",
            attention: 0.7, attentionLabel: "mostly inward",
            attentionWhy: "you're still half in your quiet period space. ease out of it rather than jumping straight back into a full schedule.",
            hormoneLabel: "estrogen starting to rise",
            hormoneWhy: "one follicle has taken the lead and is producing more estrogen each day, which starts rebuilding your lining."
        ),
        nourish: [
            n("beets & eggs", "rebuild what you lost",
              "beets bring folate and iron; eggs bring protein and choline. together they help you rebuild after bleeding."),
            n("pumpkin seeds & greens", "zinc and iron",
              "zinc supports the follicle that's now developing, and greens keep iron coming in.")
        ],
        steep: [
            s("nettle & mint", "minerals, and something bright",
              "nettle keeps replenishing minerals; mint lifts it as your energy returns.", need: "replenishing minerals"),
            s("lemon balm", "lifts and settles",
              "lifts mood and settles nerves, without making you sleepy.", need: "mood"),
            s("rooibos", "caffeine-free",
              "low in tannins, so unlike black tea or coffee it won't get in the way of the iron you're rebuilding.", need: "skipping caffeine")
        ],
        move: [
            m("a brisk walk outside", "help the energy along",
              "daylight and steady movement help your energy come back up. pick up the pace if you feel like it.")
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
            energyWhy: "energy is rising with estrogen. after the quiet of your period it can arrive as a surge.",
            attention: 0.55, attentionLabel: "balanced",
            attentionWhy: "you're crossing from inward to outward. the task today is to come back out without overloading yourself.",
            hormoneLabel: "estrogen rising",
            hormoneWhy: "estrogen is climbing steadily. it boosts serotonin and dopamine, which is why mood and motivation pick up now."
        ),
        nourish: [
            n("something fresh: citrus, sprouts or lightly cooked greens", "lighter food feels good now",
              "appetite and digestion lighten as estrogen rises. fresh flavors and lightly cooked greens fit that without chilling your digestion.")
        ],
        steep: [
            s("lemon balm", "bright and calm at once",
              "lemon balm lifts mood and settles nerves at the same time. good for a re-entry day.", need: "mood"),
            s("green tea", "clear, steady focus",
              "a little caffeine with l-theanine for calm focus as your energy comes back. keep it to the morning.", need: "focus"),
            s("nettle leaf", "minerals to rebuild",
              "a mineral-rich herbal tea, traditionally used to replenish after your period.", need: "replenishing minerals")
        ],
        move: [
            m("dance or a playful class", "have fun with it",
              "coordination and mood lift with estrogen. move for fun before you move for performance.")
        ],
        tend: [
            t("keep one quiet hour", "don't fill the whole day",
              "transition days go better when you don't overbook them. protect an hour of the calm you just had.")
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
            hormoneWhy: "estrogen rises each day as the leading follicle grows, and it starts rebuilding your lining. progesterone stays low."
        ),
        nourish: [
            n("fermented foods: kimchi, kraut, yogurt", "for your gut and your mood",
              "the bacteria in your gut shape digestion, mood and cravings. kimchi, sauerkraut, yogurt and kefir keep that system diverse. look for \"live and active cultures\" on the label."),
            n("citrus & leafy greens", "vitamin c and folate",
              "as estrogen rises and a new egg matures, folate and vitamin c support the work, and they help you absorb the iron you're rebuilding."),
            n("eggs & whole grains", "fuel the rising energy",
              "protein plus steady carbohydrates. your body uses carbs well in this half of the cycle, so don't skimp."),
            n("ground flax on breakfast", "fiber and lignans",
              "flax adds fiber, which helps carry used estrogen out, plus lignans and omega-3s.")
        ],
        steep: [
            s("green tea", "clear, steady focus",
              "gentle caffeine with l-theanine gives focus without the spike. keep it to the morning.", need: "focus"),
            s("rooibos with orange", "bright and caffeine-free",
              "a lift without caffeine, for the afternoons.", need: "skipping caffeine"),
            s("matcha, before noon", "calm, steady focus",
              "caffeine with l-theanine gives clear focus without the jitters. keep it to the morning.", need: "calm focus"),
            s("lemon balm", "light and uplifting",
              "lifts mood and sharpens focus.", need: "mood")
        ],
        move: [
            m("lift heavier than usual", "strength builds well now",
              "in one study, women who lifted more often in this low-hormone half of the cycle, and rested more in the second half, more than doubled their strength gains. push the weight up."),
            m("a long walk or hike", "build your base",
              "energy is climbing and you recover well now. a long, easy effort builds endurance for the harder weeks ahead."),
            m("strength, then a short run", "you bounce back fast now",
              "recovery is quick in the follicular phase, so stacking sessions works better now than later in your cycle."),
            m("try something new", "learning comes easily now",
              "motivation and coordination are high, so new skills and classes stick.")
        ],
        tend: [
            t("brainstorm", "ten ideas, keep one",
              "verbal and creative thinking are strong. get the ideas out on paper."),
            t("plan the month", "big-picture thinking comes easily",
              "rising estrogen favors planning and new ideas. map out the weeks ahead, and put the demanding things before your luteal phase."),
            t("go somewhere new", "novelty feels good now",
              "a new café, a new route. curiosity and motivation run high as estrogen climbs."),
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
            energyWhy: "energy is near its peak. your body is ready for big efforts right now.",
            attention: 0.25, attentionLabel: "outward",
            attentionWhy: "confidence and drive point you outward. good days for asking, pitching, starting.",
            hormoneLabel: "estrogen near peak",
            hormoneWhy: "estrogen is close to its highest point and testosterone is climbing. together they lift power, drive and libido."
        ),
        nourish: [
            n("carbs & protein before hard workouts", "fuel the big efforts",
              "your body burns carbohydrates efficiently in this phase. eat a real meal or snack with carbs and protein before hard sessions."),
            n("broccoli, cauliflower, sprouts", "help process peak estrogen",
              "cruciferous vegetables contain compounds that support how the liver breaks down estrogen, useful as it nears its peak."),
            n("bitter greens, beets & olive oil", "a traditional liver-supporting plate",
              "arugula, dandelion greens, beets and olive oil: traditional chinese medicine pairs bitter and sour flavors with liver support around the estrogen peak."),
            n("ground flax & berries", "fiber and omega-3s",
              "ground flax brings fiber and omega-3s, and berries add more fiber. grind the flax, or buy it ground, so your body can absorb it.")
        ],
        steep: [
            s("green tea", "focus for a high-output stretch",
              "steady caffeine and l-theanine for long, productive days. keep it to the morning and keep it modest.", need: "focus"),
            s("matcha before a hard session", "caffeine that fuels training",
              "caffeine about 45 minutes before training helps you push harder. earlier in the day is kinder to your sleep.", need: "training hard"),
            s("coconut water after training", "electrolytes for big efforts",
              "replaces the potassium you sweat out on hard days.", need: "hydration"),
            s("iced hibiscus", "tart and cooling after hard efforts",
              "rich in antioxidants. cold is welcome when you're hot from a hard session; the rest of the time, have it warm or at room temperature.", need: "cooling off")
        ],
        move: [
            m("intervals or a heavy lift", "your best window for intensity",
              "high intensity feels easier now than in the second half of the cycle, and you recover faster. go for a personal best."),
            m("a tempo run or spin class", "hold a hard pace",
              "your body handles intensity and recovers well now. a sustained hard effort makes the most of it."),
            m("a team sport or a match", "competitive energy is up",
              "high estrogen brings drive and confidence. warm up well, since ligaments can be a little looser near ovulation."),
            m("a hard run or ride", "push the pace",
              "endurance and power are both high.")
        ],
        tend: [
            t("start the project", "drive is high",
              "begin the thing you've been putting off. motivation won't come this easily again for a few weeks."),
            t("book the big things", "put demanding tasks here",
              "schedule presentations, tough workouts and hard conversations for this stretch, while energy and confidence peak."),
            t("pitch it", "say yes to the meeting",
              "verbal fluency and confidence are high near ovulation. a good week to ask, sell or network."),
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
            attentionWhy: "you're about as outward-facing as you get. the task today is choosing where that energy goes before it scatters.",
            hormoneLabel: "LH surge",
            hormoneWhy: "peak estrogen triggers a surge of luteinizing hormone, and the egg is released roughly a day to a day and a half later."
        ),
        nourish: [
            n("berries", "antioxidants at the peak",
              "antioxidants and fiber for the hormonal high point of the cycle.")
        ],
        steep: [
            s("hibiscus", "cooling and tart",
              "a good match for the warmest, highest-energy part of the cycle.", need: "cooling off"),
            s("green tea", "focus for a busy day",
              "caffeine with l-theanine gives clear focus without the jitters. keep it to the morning.", need: "focus"),
            s("coconut water", "electrolytes for big efforts",
              "replaces the potassium you sweat out when you're training hard.", need: "hydration")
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
            energyWhy: "the top of the tide: the highest energy of your cycle.",
            attention: 0.05, attentionLabel: "outward",
            attentionWhy: "fully outward. you're most visible, expressive and connected now.",
            hormoneLabel: "estrogen peak · ovulation",
            hormoneWhy: "estrogen peaks, the egg is released, and testosterone bumps up. once the egg is out, progesterone begins to rise and your resting temperature lifts by a few tenths of a degree."
        ),
        nourish: [
            n("salmon or sardines", "omega-3s, and calmer inflammation",
              "omega-3 fats help keep inflammation in check. salmon, sardines, trout and mackerel all count."),
            n("a warm quinoa bowl with sprouts on top", "fiber, and a little raw crunch",
              "cooked vegetables are easier on digestion than a pile of raw ones. a few sprouts on top add freshness without chilling the bowl.")
        ],
        steep: [
            s("rose", "for the pleasure of it",
              "sip something beautiful. this is the season for pleasure.", need: "pleasure"),
            s("turmeric with black pepper", "warming, for aches",
              "turmeric is warming and anti-inflammatory; black pepper helps you absorb it.", need: "aches & twinges")
        ],
        move: [
            m("sprint, lift, play", "your power peak",
              "peak energy and power. warm up well: ligaments can be slightly looser around ovulation."),
            m("dance", "move for joy",
              "high energy and high mood. put on music and go.")
        ],
        tend: [
            t("have the conversation", "say the hard thing kindly",
              "verbal skill and confidence peak. it's the easiest time of the month for difficult conversations."),
            t("do something just for pleasure", "food, sun, music",
              "indulge your senses. you're wired for it right now.")
        ],
        words: ["say it out loud.", "be seen.", "take up room."],
        art: MomentArt(palette: palette(0xE8875F, 0xF2B66A, 0xEFA3A6, 0xF9DCC9),
                       lightText: false, motif: .rosette, weather: .petals, intensity: 1.0)
    )

    // MARK: - Inner autumn

    static let intoLuteal = MomentContent(
        body: "a transition day. progesterone starts to rise, your temperature lifts, and attention begins turning inward.",
        focus: "take stock · slow down",
        readings: MomentReadings(
            energy: 0.7, energyLabel: "turning",
            energyWhy: "energy is still good but past its peak. the tide is turning.",
            attention: 0.45, attentionLabel: "balanced",
            attentionWhy: "attention starts turning back inward. a natural moment to look back at what you did.",
            hormoneLabel: "progesterone rising",
            hormoneWhy: "the empty follicle becomes the corpus luteum and starts producing progesterone, which warms and calms you. estrogen dips after its peak."
        ),
        nourish: [
            n("sweet potato, squash & warm grains", "steady blood sugar from here",
              "metabolism starts to climb from now until your period. complex carbs keep blood sugar and mood steady. traditional chinese medicine favors warm, sweet roots for this half of the cycle.")
        ],
        steep: [
            s("tulsi", "steadying as the pace changes",
              "a gentle adaptogen for the shift from high gear to steady.", need: "stress"),
            s("peppermint", "for slower digestion",
              "rising progesterone slows your gut. peppermint helps settle bloating and gas.", need: "digestion"),
            s("chamomile after dinner", "to wind down",
              "calming as progesterone rises and your pace starts to slow.", need: "winding down")
        ],
        move: [
            m("steady strength, a little lighter", "keep training, ease the intensity",
              "keep lifting, but trim the intensity as progesterone rises. your recovery is about to slow down.")
        ],
        tend: [
            t("list what you got done", "take stock before the slowdown",
              "write down this cycle's wins before the inward half begins. it makes the late-luteal critic easier to face.")
        ],
        words: ["take stock.", "look at what you did."],
        art: MomentArt(palette: palette(0xD9A35A, 0xE7C08E, 0xC98A6B, 0xF2E0C6),
                       lightText: false, motif: .arcs, weather: .leaves, intensity: 0.35)
    )

    static let earlyLuteal = MomentContent(
        body: "progesterone is climbing and calming. your temperature is up, recovery slows, and heat feels hotter.",
        focus: "finish · steady",
        readings: MomentReadings(
            energy: 0.62, energyLabel: "steady",
            energyWhy: "energy is steady rather than surging. good for long, focused work.",
            attention: 0.55, attentionLabel: "balanced",
            attentionWhy: "attention settles toward detail and completion. finishing comes easier than starting.",
            hormoneLabel: "progesterone climbing",
            hormoneWhy: "estrogen dipped right after ovulation and is now rising again, more gently, while progesterone climbs. progesterone raises body temperature, speeds muscle breakdown and slows digestion."
        ),
        nourish: [
            n("protein after training", "20–25 g within half an hour",
              "progesterone breaks muscle down faster and makes rebuilding harder. aim for 20–25 g of protein within 30 minutes of a workout: eggs, greek yogurt, cottage cheese or fish. whey is especially rich in leucine, the amino acid that rebuilds muscle."),
            n("chickpeas, bananas & sunflower seeds", "steady energy and protein",
              "appetite climbs after ovulation. chickpeas bring protein and fiber, bananas easy carbohydrate, and sunflower seeds good fats, so you stay full and steady."),
            n("a few more carbs when you train hard", "your body saves carbs now",
              "in the high-hormone half of your cycle your body leans on fat and spares its carbohydrate, which makes hard efforts feel harder. take in a little more carbohydrate than you did before ovulation, from real food like oats, rice or fruit, alongside some protein."),
            n("protein at every meal", "protect your muscle",
              "spreading protein across the day helps you hold on to muscle while progesterone is high."),
            n("squash & warm roots", "steady, warming carbs",
              "slow carbs keep blood sugar even as cravings start, and warm cooked roots are easy on slower digestion.")
        ],
        steep: [
            s("peppermint", "for slower digestion",
              "progesterone slows the gut. mint relaxes it and eases that heavy feeling.", need: "digestion"),
            s("ginger tea", "for bloating and a slower gut",
              "progesterone slows digestion. ginger helps food move along and settles bloating.", need: "bloating"),
            s("tulsi", "steadying as progesterone rises",
              "a caffeine-free herbal tea traditionally used for stress, as your pace starts to shift.", need: "stress"),
            s("cinnamon tea", "steady blood sugar",
              "cinnamon helps keep blood sugar even.", need: "cravings")
        ],
        move: [
            m("moderate strength or pilates", "hold your strength, stay cool",
              "keep strength work going at a moderate load and lift a little less often than in the first half. progesterone raises your core temperature, so train somewhere cool and drink extra."),
            m("swim laps", "train without overheating",
              "progesterone raises your temperature, so you tire sooner in the heat. water keeps you cool."),
            m("a moderate hike", "steady effort, outdoors",
              "steady, moderate work suits this phase better than all-out intervals."),
            m("a steady jog or ride", "conversational pace",
              "easy endurance suits this phase better than all-out efforts.")
        ],
        tend: [
            t("finish one lingering task", "completion comes easier now",
              "detail-oriented focus is strong. close loops instead of opening new ones."),
            t("morning light, ten minutes", "steadier sleep while your body runs warm",
              "bright light early in the day steadies your body clock, which helps now that progesterone raises your body temperature and makes sleep lighter."),
            t("batch cook", "freeze half for your period",
              "make a double batch of soup or stew. you'll be glad of it in a week."),
            t("keep the bedroom cool", "progesterone runs you warm",
              "progesterone raises your core temperature and interferes with melatonin, which can make sleep lighter. a cooler room helps.")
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
            n("dark leafy greens & pumpkin seeds", "magnesium from food",
              "magnesium eases pms cramps, bloating and low mood. greens, seeds, beans and dark chocolate are the best food sources."),
            n("salty broth before a hot workout", "replace the sodium you lose",
              "progesterone makes you lose more sodium and lowers plasma volume. a salty broth the night before a hot session helps you hold on to fluid."),
            n("an extra snack", "you burn more now",
              "your resting metabolism rises before your period, roughly 100–200 calories a day. eat a little more."),
            n("a slow carb at dinner", "for mood and sleep",
              "carbs help tryptophan reach your brain, supporting serotonin and sleep as progesterone peaks. sweet potato, oats or brown rice.")
        ],
        steep: [
            s("turmeric golden milk", "start a week before your period",
              "curcumin, turmeric's active compound, has been shown to ease pms when taken through the week before a period. black pepper and a little fat help you absorb it.", need: "aches & pms"),
            s("dandelion leaf", "for early bloating",
              "a traditional, gentle diuretic for the water retention that starts now.", need: "water retention"),
            s("fennel tea", "for bloating and gas",
              "traditionally used to ease bloating and gas, which build in the second half of your cycle.", need: "gas & bloating"),
            s("rooibos in the afternoon", "caffeine-free, so sleep stays deep",
              "sleep is getting lighter. switching to caffeine-free after noon protects it.", need: "skipping caffeine"),
            s("chamomile", "calms and relaxes muscle",
              "relaxes smooth muscle and settles the nervous system.", need: "tension"),
            s("tart cherry juice before bed", "a small, cold glass",
              "tart cherry is naturally high in melatonin and calms inflammation, which can disrupt sleep. a cold glass about 30 minutes before bed also helps your core temperature drop, just what lighter luteal sleep needs. it's sweet, so keep it small.", need: "sleep")
        ],
        move: [
            m("yoga or a long walk", "lower intensity, longer time",
              "trade intensity for duration. your body handles steady work better than sprints now."),
            m("an easy bike ride", "steady and low-impact",
              "keeps you moving without the strain. go by feel; it's normal for effort to feel harder now."),
            m("pilates", "core work for bloating",
              "controlled core work helps with bloating and keeps you strong."),
            m("drink on a schedule", "thirst is muted now",
              "high hormones dampen thirst even when you need more fluid. drink before and during workouts, not just when you're thirsty.")
        ],
        tend: [
            t("say no to one thing", "protect the week ahead",
              "your capacity is about to dip. clear space now."),
            t("no caffeine after noon", "sleep is getting lighter",
              "progesterone peaks and runs you warm, so sleep is more easily broken. caffeine late in the day makes it worse."),
            t("edit something", "your eye is sharp",
              "discernment is high. cut, tidy, revise."),
            t("keep the bedroom cool", "as sleep turns lighter",
              "progesterone peaks now, raising your temperature and making sleep lighter. cool room, light covers.")
        ],
        words: ["say no to one thing.", "keep only what matters."],
        art: MomentArt(palette: palette(0x9A6B88, 0xC98A6B, 0xE2AE52, 0xE9CFC6),
                       lightText: false, motif: .arcs, weather: .leaves, intensity: 0.55),
        daily: Suggestion(kind: .nourish, name: "magnesium & omega-3s", action: "nightly, from a week before your period",
                          why: "for the 7 nights before your period, 250 mg of magnesium and 1 g of omega-3s can reduce cramping and pms. from food: greens, pumpkin seeds and cacao for magnesium; salmon, sardines or walnuts for omega-3s. pumpkin seeds, oysters and beef also bring zinc, which the full protocol adds.",
                          details: ["250 mg magnesium", "1 g omega-3s"], tag: "every night · until you bleed")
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
            hormoneWhy: "without a pregnancy, the corpus luteum winds down and estrogen and progesterone fall. the drop brings on pms, and the shift in blood vessels can bring headaches."
        ),
        nourish: [
            n("beets, spinach & pomegranate", "for pre-period headaches",
              "foods rich in nitric oxide, like beets, spinach, pomegranate and watermelon, help blood vessels stay relaxed through the hormone drop, which can head off pre-period headaches. staying hydrated helps too."),
            n("yogurt or kefir", "probiotics and protein",
              "live cultures look after your gut and your mood, and the protein keeps blood sugar steadier as cravings climb. look for \"live and active cultures\" on the label."),
            n("easy-to-digest meals", "your gut is touchier now",
              "digestive upset is more common in the days before your period. soups, stews and cooked vegetables are gentler than big raw salads."),
            n("salmon or sardines", "omega-3s for cramps and mood",
              "oily fish is the best food source of omega-3s, which calm the inflammation behind cramps and pms.")
        ],
        steep: [
            s("ginger tea", "for bloating and a touchy gut",
              "digestion gets touchier as hormones fall. ginger settles nausea and bloating, and can ease cramps once your period starts.", need: "bloating & nausea"),
            s("turmeric golden milk", "for aches and inflammation",
              "curcumin calms inflammation, and taking it through the week before a period has been shown to ease pms. small studies suggest it may also help with headaches. black pepper and a little fat help you absorb it.", need: "aches & inflammation"),
            s("chamomile before bed", "settles you for sleep",
              "calming, and studies suggest it can ease pms mood and cramping.", need: "low mood & cramps"),
            s("passionflower at night", "when sleep turns light",
              "sleep gets lighter and more broken before your period. passionflower is calming and may help you fall and stay asleep.", need: "sleep"),
            s("valerian at night", "an old sleep herb",
              "valerian tea or capsules helped people fall asleep faster and sleep better in studies. it's worth trying before melatonin. skip it, or ask your doctor first, if you take sleep or anxiety medicine.", need: "sleep"),
            s("lemon balm", "takes the edge off",
              "settles anxiety and irritability without making you sleepy.", need: "anxiety & irritability")
        ],
        move: [
            m("a long, slow stretch", "keep it gentle",
              "keep moving, skip the intensity. hard workouts feel harder now and you get less out of them. save the big efforts for next week."),
            m("a short walk after meals", "steadies blood sugar",
              "ten minutes of walking after eating smooths out blood sugar, which helps with cravings and mood swings."),
            m("restorative yoga", "legs up the wall",
              "gentle poses and slow breathing ease bloating, back ache and tension."),
            m("an easy swim", "takes the weight off",
              "water takes the pressure off a bloated, tender body.")
        ],
        tend: [
            t("write it before you say it", "sort useful from harsh",
              "your inner critic is loud and your eye is sharp. put it on paper first, then keep what's true."),
            t("a warm bath before bed", "loosens tension, helps sleep",
              "warming up then cooling down helps you fall asleep, and the heat eases aches and bloating."),
            t("allow yourself a nap", "20 minutes, early afternoon",
              "sleep gets lighter before your period and energy dips. a short nap early in the afternoon restores focus better than a second coffee, without costing you tonight's sleep."),
            t("water with a pinch of salt", "keep a bottle close today",
              "headaches before your period come from blood vessels adjusting to the hormone drop, and being even a little dehydrated makes them worse. a pinch of salt helps the water stay with you. sip through the day.")
        ],
        words: ["hold off on big decisions.", "keep it simple.", "three things, max."],
        art: MomentArt(palette: palette(0x5E4A6E, 0x9A6B88, 0xC98A6B, 0xE2B08C),
                       lightText: true, motif: .crescent, weather: .leaves, intensity: 0.5),
        daily: Suggestion(kind: .nourish, name: "magnesium & omega-3s", action: "nightly, until your period starts",
                          why: "keep up the 250 mg of magnesium and 1 g of omega-3s each night until your period starts. it can make cramps and pms milder. dark chocolate and almonds count toward magnesium.",
                          details: ["250 mg magnesium", "1 g omega-3s"], tag: "every night · until you bleed")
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
            hormoneWhy: "progesterone has almost finished falling. when it bottoms out, your lining starts to shed."
        ),
        nourish: [
            n("make tomorrow's soup", "stock up for day one",
              "put something warm in the fridge for the first day of bleeding, when you won't want to cook.")
        ],
        steep: [
            s("chamomile", "relaxes cramping muscle",
              "calming, and it relaxes the muscles that are about to start cramping.", need: "cramping"),
            s("ginger", "start a day early",
              "starting ginger tea the day before bleeding can make cramps milder.", need: "getting ahead of cramps"),
            s("passionflower at night", "when sleep turns light",
              "sleep is lighter and more broken right before your period. passionflower is calming and may help you fall and stay asleep.", need: "sleep"),
            s("turmeric golden milk", "for aches and cramps ahead",
              "curcumin, turmeric's active compound, calms inflammation and has been shown to ease period pain. black pepper and a little fat help you absorb it.", need: "aches & inflammation")
        ],
        move: [
            m("deep squats & long breaths", "gentle and grounding",
              "a few supported squats and slow breathing settle you before bleeding starts.")
        ],
        tend: [
            t("clear tomorrow", "move what you can",
              "reschedule what you can, tell people you'll be slow, and set out a heat pack."),
            t("ask for help", "line up meals and favors",
              "tell the people around you what's coming, and let them help.")
        ],
        words: ["clear tomorrow.", "almost there."],
        art: MomentArt(palette: palette(0x3F3450, 0x6E4A62, 0x9A5A5E, 0xC9877A),
                       lightText: true, motif: .crescent, weather: .drops, intensity: 0.3),
        daily: Suggestion(kind: .nourish, name: "magnesium & omega-3s", action: "the last night before your period",
                          why: "the final night of your pre-period magnesium and omega-3s, which can make the cramps ahead milder.",
                          details: ["250 mg magnesium", "1 g omega-3s"], tag: "tonight · the last night")
    )
}
