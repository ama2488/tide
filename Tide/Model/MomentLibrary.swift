import SwiftUI

// Every moment's page: what's happening, three readings, four curated kinds of
// support (each with a short line and the full reasoning), daily lines, and how
// the day is painted.
//
// Guidance draws on ideas from (in our own words, no quoted text):
//   Stacy Sims, ROAR — training, fueling, hydration, heat and sleep by phase
//   Alexandra Pope & Sjanie Hugo Wurlitzer, Wild Power — inner seasons, crossover days
//   Heng Ou, Awakening Fertility & The First Forty Days — warmth, rest, traditional foods
// A book saying it isn't proof: every health claim is also checked against studies.
// Where they disagree, the studies win. See docs/audit/2026-12-28-evidence-audit.md.
// Traditional practices (Ayurveda, Chinese medicine) are named as such.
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
            n("kitchari", "rice and mung beans, cooked soft",
              "ayurveda's food for days when your digestion wants a break: warm, soft and easy, with cumin, ginger and a little ghee."),
            n("dark chocolate, 70% or darker", "a little magnesium",
              "dark chocolate is a good source of magnesium, and most people don't get enough. in a few small studies magnesium helped with cramps. a few squares counts.")
        ],
        steep: [
            s("fresh ginger & honey", "eases period pain",
              "ginger eased period pain in several studies, partly by lowering prostaglandins. most of them used powdered ginger, so make your tea strong: a thumb of fresh ginger, ten minutes, then honey.", need: "cramps"),
            s("red raspberry leaf", "a traditional uterine tonic",
              "used for generations to support the uterus through bleeding. drink it warm.", need: "a gentle tonic"),
            s("turmeric golden milk", "warm, golden, ayurvedic",
              "ayurveda's cup for aches: turmeric simmered in warm milk with a pinch of black pepper and a little ghee. sip it slowly under a blanket.", need: "aches & inflammation"),
            s("chamomile before bed", "helps you wind down",
              "calming before sleep, and small studies suggest it can ease period pain too.", need: "sleep")
        ],
        move: [
            m("rest, or a slow walk", "go by feel today",
              "rest if you need it. if you feel good, move. gentle movement is one of the better-studied ways to ease cramps."),
            m("deep squats", "five long breaths, a few times today",
              "a supported squat, heels down and back against a wall if you like, opens the pelvis and eases the heavy, dragging feeling. hold for five slow breaths.")
        ],
        tend: [
            t("clear your evening", "say no to one thing",
              "drop whatever you can today. phone away early, nothing on the calendar you don't need. it's the day your body most wants you to stop."),
            t("heat on your belly", "hot water bottle, warm socks",
              "heat relaxes the uterine muscle and eases cramps. traditional chinese medicine also keeps the feet warm while you bleed."),
            t("press the spot above your ankle", "acupressure for cramps",
              "four finger-widths above your inner ankle bone, just behind the shin. chinese medicine calls it spleen 6. press with your thumb for a minute or two on each leg, a few times today. it gets easier with practice.")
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
              "lentils and greens replace the iron you're losing, and vitamin c from lemon helps you absorb it. coffee and tea block iron, so have them an hour after you eat. heavy periods, or always exhausted? ask for a ferritin test."),
            n("congee with black sesame", "soft, warm, rebuilding",
              "slow-cooked rice porridge is gentle on digestion. black sesame is a traditional chinese food for rebuilding after bleeding."),
            n("sardines, eggs, black beans", "building foods",
              "iron, protein, healthy fats and minerals. traditional chinese medicine calls these building foods for replenishing your reserves."),
            n("beef, mussels or clams", "the easiest iron to absorb",
              "your body takes in the iron from meat and shellfish far better than the iron from plants. a good trade for what you're losing this week.")
        ],
        steep: [
            s("nettle leaf", "a traditional mineral tea",
              "traditionally drunk to rebuild after bleeding. brew it strong and drink it warm.", need: "replenishing minerals"),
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
            m("strength training, if you feel up to it", "it counts just as much this week",
              "you can build strength on any day of your cycle, this week included. studies that measured muscle directly found it responds the same all month. go by how you feel.")
        ],
        tend: [
            t("write down what comes up", "ideas surface now",
              "your attention is turned inward and the noise is quieter. keep a notebook nearby; what you notice now often matters most."),
            t("a warm bath", "for cramps and a sore back",
              "warmth relaxes the muscles of the uterus and lower back. ten minutes is enough."),
            t("in bed by ten", "an extra hour this week",
              "cramps and bleeding can make sleep lighter. chinese medicine puts the most restorative sleep before midnight. go to bed early either way."),
            t("press the spot above your ankle", "acupressure for cramps",
              "four finger-widths above your inner ankle bone, just behind the shin. chinese medicine calls it spleen 6. press with your thumb for a minute or two on each leg. it gets easier with practice.")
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
            n("beets & eggs", "folate and protein",
              "beets bring folate, and eggs bring protein and choline. add lentils or beef if you want the iron too."),
            n("pumpkin seeds & greens", "zinc, magnesium and folate",
              "small, easy, and good every week of the month. add lemon to the greens so you absorb more of their iron."),
            n("oats with black sesame, goji & dates", "building foods",
              "in chinese medicine, the week after your period is for rebuilding your blood. black sesame, goji and red dates are the classic foods for it.")
        ],
        steep: [
            s("dong quai & red date tea", "chinese medicine's herb for women",
              "simmer a few slices of dong quai root with red dates and ginger for twenty minutes. chinese medicine uses it after your period, once bleeding stops, to rebuild your blood.", need: "rebuilding"),
            s("nettle & mint", "a mineral tea, with something bright",
              "nettle is the traditional tea for rebuilding after bleeding. mint lifts it as your energy returns.", need: "replenishing minerals"),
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
              "estrogen is about to bring drive and momentum. decide now what you want to point it at."),
            t("warm oil massage", "ten minutes before your shower",
              "abhyanga is ayurveda's daily self-massage. warm a little sesame oil, use long strokes toward your heart, then rinse. it's traditionally skipped while you bleed, so this is the week to start. mind the slippery floor.")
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
              "appetite and digestion lighten as estrogen rises. fresh flavors and lightly cooked greens fit that without chilling your digestion."),
            n("beans, greens & a whole grain", "fiber, any day of the month",
              "most people don't get enough. fiber feeds your gut, keeps you full and keeps things moving. a can of beans is an easy way in.")
        ],
        steep: [
            s("lemon balm", "bright and calm at once",
              "lemon balm lifts mood and settles nerves at the same time. good for a re-entry day.", need: "mood"),
            s("green tea", "clear, steady focus",
              "a little caffeine with l-theanine for calm focus as your energy comes back. keep it to the morning.", need: "focus"),
            s("nettle leaf", "a traditional mineral tea",
              "traditionally used to replenish after your period.", need: "replenishing minerals")
        ],
        move: [
            m("dance or a playful class", "have fun with it",
              "mood often lifts with estrogen. move for fun before you move for performance.")
        ],
        tend: [
            t("keep one quiet hour", "don't fill the whole day",
              "transition days go better when you don't overbook them. protect an hour of the calm you just had."),
            t("ten minutes of morning light", "outside, before you scroll",
              "morning light sets your body clock, which helps you feel awake now and sleepy tonight. worth doing every day of the month.")
        ],
        words: ["start small.", "one thing, then the next."],
        art: MomentArt(palette: palette(0xE7B9A0, 0xF0CFA8, 0xC8D5AE, 0xF7E6CF),
                       lightText: false, motif: .spiral, weather: .motes, intensity: 0.35)
    )

    static let earlyFollicular = MomentContent(
        body: "estrogen climbs steadily, and mood, energy and curiosity often climb with it.",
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
            n("fermented foods: kimchi, kraut, yogurt", "good for your gut",
              "the bacteria in your gut help with digestion, and may play a part in mood. kimchi, sauerkraut, yogurt and kefir keep them varied. look for \"live and active cultures\" on the label."),
            n("citrus & leafy greens", "vitamin c and folate",
              "folate and vitamin c, and the vitamin c helps you absorb the iron you're rebuilding."),
            n("eggs & whole grains", "fuel the rising energy",
              "protein plus steady carbs, so you have something behind the energy you feel coming back."),
            n("ground flax on breakfast", "fiber and lignans",
              "flax brings fiber, omega-3s and plant compounds called lignans. eaten every day, it eased breast pain before periods in a couple of studies. grind it, or buy it ground."),
            n("protein at breakfast", "eggs, yogurt or last night's dinner",
              "a palm-sized portion keeps you full until lunch. good any day of the month.")
        ],
        steep: [
            s("green tea", "clear, steady focus",
              "gentle caffeine with l-theanine gives focus without the spike. keep it to the morning.", need: "focus"),
            s("rooibos with orange", "bright and caffeine-free",
              "a lift without caffeine, for the afternoons.", need: "skipping caffeine"),
            s("date & cardamom latte", "warm, creamy, a little sweet",
              "warm milk blended with two soft dates, a pinch of cardamom and a little ghee. in ayurveda, milk, dates and ghee are the foods that build you back up.", need: "nourishing"),
            s("shatavari in warm milk", "ayurveda's tonic for women",
              "a half teaspoon of the powdered root in warm milk, with a little honey. ayurveda has given it to women for centuries to nourish and cool.", need: "a gentle tonic"),
            s("matcha, before noon", "calm, steady focus",
              "caffeine with l-theanine gives clear focus without the jitters. keep it to the morning.", need: "calm focus"),
            s("lemon balm", "light and uplifting",
              "lifts mood and settles nerves, without caffeine.", need: "mood")
        ],
        move: [
            m("lift heavier than usual", "go up a little in weight",
              "lifting twice a week, all month, is one of the best things you can do for your muscles, bones and blood sugar. energy is often good now, so add some weight."),
            m("a long walk or hike", "build your base",
              "energy is climbing. a long, easy effort is good for your heart and your head."),
            m("strength, then a short run", "if you have the energy, use it",
              "lift first while you're fresh, then run easy for fifteen minutes."),
            m("try something new", "walk into a class",
              "energy and curiosity often run higher now. a nice week to be a beginner at something.")
        ],
        tend: [
            t("brainstorm", "ten ideas, keep one",
              "energy and optimism are often up. get the ideas on paper while they're coming."),
            t("plan the month", "while you feel good about it",
              "it's easier to plan from a good mood. map out the weeks ahead, and leave some room before your period."),
            t("go somewhere new", "novelty feels good now",
              "a new café, a new route. curiosity and motivation run high as estrogen climbs."),
            t("make plans with friends", "social energy is often up",
              "many people feel more social in this phase. say yes to someone."),
            t("gua sha or a face massage", "five slow minutes",
              "a chinese tradition. a little oil, a smooth stone or your knuckles, light strokes up and out. it brings blood to your skin, loosens your jaw, and feels good."),
            t("pick a bedtime and keep it", "give or take half an hour",
              "sleeping and waking at regular times is one of the best things you can do for sleep, all month long."),
            t("get your bloodwork done", "iron, vitamin d, thyroid",
              "have a checkup coming, or feel tired a lot? ask about ferritin, vitamin d and thyroid. low iron is common when you have periods, and easy to miss.")
        ],
        words: ["try the new thing.", "say yes before you overthink it."],
        art: MomentArt(palette: palette(0xB9CB98, 0xF2C9A6, 0xE9DDB4, 0xF8EEDC),
                       lightText: false, motif: .spiral, weather: .motes, intensity: 0.5)
    )

    static let lateFollicular = MomentContent(
        body: "estrogen nears its peak and testosterone rises. energy, confidence and desire often run high.",
        focus: "momentum · power",
        readings: MomentReadings(
            energy: 0.85, energyLabel: "high tide",
            energyWhy: "energy is near its peak. take on something big.",
            attention: 0.25, attentionLabel: "outward",
            attentionWhy: "confidence and drive point you outward. good days for asking, pitching, starting.",
            hormoneLabel: "estrogen near peak",
            hormoneWhy: "estrogen is close to its highest point and testosterone is climbing. together they can lift drive and libido."
        ),
        nourish: [
            n("carbs & protein before hard workouts", "fuel the big efforts",
              "carbs are the fuel for hard efforts, any week of the month. eat a real meal or snack with carbs and protein before you go."),
            n("broccoli, cauliflower, sprouts", "fiber, folate and vitamin c",
              "some of the best vegetables you can eat, and good for your liver. you'll hear that they clear out estrogen. when premenopausal women ate them daily for eight weeks, that didn't change. eat them anyway."),
            n("bitter greens, beets & olive oil", "a traditional liver-supporting plate",
              "arugula, dandelion greens, beets and olive oil: traditional chinese medicine pairs bitter and sour flavors with liver support around the estrogen peak."),
            n("ground flax & berries", "fiber and omega-3s",
              "ground flax brings fiber and omega-3s, and berries add more fiber. grind the flax, or buy it ground, so your body can absorb it."),
            n("three real meals", "even when you're busy",
              "it's easy to run on coffee when your energy is up. eating too little for too long can throw off your cycle, so sit down and eat.")
        ],
        steep: [
            s("green tea", "focus for a high-output stretch",
              "steady caffeine and l-theanine for long, productive days. keep it to the morning and keep it modest.", need: "focus"),
            s("matcha before a hard session", "caffeine that fuels training",
              "caffeine about 45 minutes before training helps you push harder. earlier in the day is kinder to your sleep.", need: "training hard"),
            s("coconut water after training", "electrolytes for big efforts",
              "replaces the potassium you sweat out on hard days.", need: "hydration"),
            s("hibiscus", "tart and bright after hard efforts",
              "rich in antioxidants, and it replaces some of the fluid you sweat out.", need: "cooling off")
        ],
        move: [
            m("intervals or a heavy lift", "a good week to go hard",
              "if the energy is there, use it. your strength is about the same all month. the drive may be what's different right now."),
            m("a tempo run or spin class", "hold a hard pace",
              "a sustained hard effort trains your heart. good energy makes it easier to stay with."),
            m("a team sport or a match", "competitive energy is up",
              "high estrogen often brings drive and confidence. warm up well: some studies find knees a little looser around ovulation."),
            m("a hard run or ride", "push the pace",
              "if you feel good, go. if you don't, an easy one still counts."),
            m("a walk after dinner", "ten minutes is enough",
              "walking after you eat steadies your blood sugar. good any night of the month.")
        ],
        tend: [
            t("start the project", "drive is high",
              "begin the thing you've been putting off, while the motivation is here."),
            t("book the big things", "put demanding things here",
              "presentations, tough workouts, hard conversations. energy and confidence often peak around now."),
            t("pitch it", "say yes to the meeting",
              "confidence often runs high near ovulation. a good week to ask, sell or network."),
            t("ask for what you want", "confidence is on your side",
              "a raise, a favor, a date. asking is easier when you feel good.")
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
              "antioxidants and fiber for the hormonal high point of the cycle."),
            n("fish, greens & good olive oil", "the way to eat for hormones",
              "your body makes estrogen and progesterone out of cholesterol and energy, so eat enough, and get good fats. this plate is a good default for the whole month.")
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
              "the next few days are your highest-energy stretch. pick the one thing you want to pour it into."),
            t("wear what makes you feel gorgeous", "for you",
              "confidence and desire often climb around ovulation. enjoy it: the dress, the perfume, the red lip.")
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
              "sip something beautiful. in chinese medicine, rose keeps your qi moving and lifts a heavy mood.", need: "pleasure"),
            s("turmeric with black pepper", "warming, for aches",
              "turmeric is warming and anti-inflammatory; black pepper helps you absorb it.", need: "aches & twinges")
        ],
        move: [
            m("sprint, lift, play", "if the energy is there",
              "energy often peaks now. enjoy it. warm up well: some studies find knees a little looser around ovulation."),
            m("dance", "move for joy",
              "high energy and high mood. put on music and go.")
        ],
        tend: [
            t("have the conversation", "say the hard thing kindly",
              "confidence and warmth often run high around ovulation. a good time for the talk you've been putting off."),
            t("do something just for pleasure", "food, sun, music",
              "desire often peaks around now, and not only for sex. indulge your senses."),
            t("get outside first thing", "ten minutes, before you scroll",
              "morning daylight sets your body clock, so you fall asleep easier tonight. good any day of the month.")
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
            n("sweet potato, squash & warm grains", "slow carbs from here",
              "appetite often climbs from now until your period. slow carbs keep you full for longer. chinese medicine favors warm, sweet roots for this half of the cycle."),
            n("stewed apples with cinnamon & ghee", "an ayurvedic breakfast",
              "soft, warm and a little sweet. ayurveda starts the day with cooked fruit to wake up digestion gently. add yogurt or nuts for protein.")
        ],
        steep: [
            s("tulsi", "steadying as the pace changes",
              "a gentle adaptogen for the shift from high gear to steady.", need: "stress"),
            s("peppermint", "for bloating and gas",
              "bloating is more common in this half of the cycle. peppermint relaxes the gut and helps settle it.", need: "digestion"),
            s("chamomile after dinner", "to wind down",
              "calming as progesterone rises and your pace starts to slow.", need: "winding down")
        ],
        move: [
            m("keep lifting", "your strength is still here",
              "muscle builds just as well in this half of your cycle. keep your usual weights, and go lighter only if it feels harder.")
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
        body: "progesterone is climbing and calming. your temperature is up a little, and your appetite may be too.",
        focus: "finish · steady",
        readings: MomentReadings(
            energy: 0.62, energyLabel: "steady",
            energyWhy: "energy is steady rather than surging. good for long, focused work.",
            attention: 0.55, attentionLabel: "balanced",
            attentionWhy: "attention settles toward detail and completion. finishing comes easier than starting.",
            hormoneLabel: "progesterone climbing",
            hormoneWhy: "estrogen dips right after ovulation, then starts to climb again, more gently, while progesterone climbs too. progesterone raises your body temperature and can have a calming effect."
        ),
        nourish: [
            n("protein after training", "20–25 g is plenty",
              "it helps your muscles repair. there's no half-hour deadline: within a couple of hours is fine, and your total for the day matters more. eggs, greek yogurt, cottage cheese or fish."),
            n("chickpeas, bananas & sunflower seeds", "steady energy and protein",
              "appetite climbs after ovulation. chickpeas bring protein and fiber, bananas easy carbohydrate, and sunflower seeds good fats, so you stay full and steady."),
            n("oats, rice or fruit before you move", "helps a steady workout feel easier",
              "carbs make exercise feel easier, and you may be hungrier now anyway. have some about an hour before, with a little protein."),
            n("protein at every meal", "it keeps you full",
              "appetite climbs after ovulation. protein at each meal keeps you full and helps you hold on to muscle for life."),
            n("squash & warm roots", "steady, warming carbs",
              "slow carbs keep you full as cravings start, and warm cooked roots are easy to digest.")
        ],
        steep: [
            s("peppermint", "for bloating and gas",
              "peppermint relaxes the gut and eases that heavy, full feeling.", need: "digestion"),
            s("ginger tea", "for bloating",
              "bloating is common after ovulation. ginger helps your stomach empty and settles it.", need: "bloating"),
            s("cumin, coriander & fennel tea", "ayurveda's digestion tea",
              "half a teaspoon of each seed, steeped for ten minutes. ayurveda's everyday tea for bloating and a heavy stomach.", need: "bloating"),
            s("chasteberry tea", "an old herb for pms",
              "also called vitex. european herbalists have used it for pms and sore breasts for centuries, usually as a cup a day for a few months.", need: "pms"),
            s("tulsi", "steadying as progesterone rises",
              "a caffeine-free herbal tea traditionally used for stress, as your pace starts to shift.", need: "stress"),
            s("cinnamon tea", "sweet without sugar",
              "cinnamon tastes sweet on its own, which can take the edge off a craving. ayurveda and chinese medicine both use it to warm you up.", need: "cravings")
        ],
        move: [
            m("moderate strength or pilates", "keep your two days a week",
              "lifting works just as well now as it did two weeks ago. you may run warmer, so pick somewhere cool and keep water close."),
            m("swim laps", "train without overheating",
              "your temperature runs a little higher after ovulation. water keeps you cool."),
            m("a moderate hike", "steady effort, outdoors",
              "long, steady effort is good for your heart and your mood, and you get the daylight too."),
            m("a steady jog or ride", "easy enough to talk",
              "most of your cardio can feel like this. it still counts.")
        ],
        tend: [
            t("finish one lingering task", "close a loop",
              "attention often settles now. finish something old before you open something new."),
            t("morning light, ten minutes", "for steadier sleep",
              "progesterone can make sleep lighter now. early light steadies your body clock."),
            t("batch cook", "freeze half for your period",
              "make a double batch of soup or stew. you'll be glad of it in a week."),
            t("make lunch the big meal", "and dinner a little lighter",
              "ayurveda says digestion is strongest at midday. research leans the same way: your body handles food better earlier in the day than late at night."),
            t("keep the bedroom cool", "you run warmer now",
              "progesterone raises your body temperature, which can make sleep lighter. a cooler room helps.")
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
            hormoneWhy: "progesterone is at its highest point of the cycle. estrogen dipped after ovulation and has risen again, but only to a second, smaller hump, well below its pre-ovulation peak. bloating can start around now. in a few days both will fall."
        ),
        nourish: [
            n("dark leafy greens & pumpkin seeds", "magnesium from food",
              "most people don't get enough magnesium. greens, seeds, beans and dark chocolate are the best food sources."),
            n("yogurt, tahini or tofu", "the best-studied one for pms",
              "calcium eased pms in a large trial, after about three months of getting plenty every day. yogurt, tahini, tofu, sardines and greens all count."),
            n("an extra snack", "you're hungrier for a reason",
              "people eat more after ovulation, about 170 extra calories a day on average. have the snack."),
            n("a slow carb at dinner", "to keep you full",
              "sweet potato, oats or brown rice. people who eat more whole grains tend to have milder pms.")
        ],
        steep: [
            s("turmeric golden milk", "warm, golden, ayurvedic",
              "ayurveda's cup for aches: turmeric simmered in warm milk with a pinch of black pepper and a little ghee. a good one to start the week before your period.", need: "aches & pms"),
            s("dandelion leaf", "for early bloating",
              "a gentle, traditional tea for water retention.", need: "water retention"),
            s("fennel tea", "for bloating and gas",
              "traditionally used to ease bloating and gas, which build in the second half of your cycle.", need: "gas & bloating"),
            s("rooibos in the afternoon", "caffeine-free, so sleep stays deep",
              "sleep is getting lighter. switching to caffeine-free after noon protects it.", need: "skipping caffeine"),
            s("chamomile", "calms and relaxes muscle",
              "relaxes smooth muscle and settles the nervous system.", need: "tension"),
            s("ashwagandha moon milk", "ayurveda's bedtime drink",
              "a half teaspoon of ashwagandha in warm milk with cinnamon, nutmeg and honey. ayurveda uses it for stress and deep sleep. sip it about an hour before bed.", need: "stress & sleep"),
            s("tart cherry juice before bed", "a small glass",
              "a few small studies found it helps people who sleep badly. others found no difference. have it about 30 minutes before bed. it's sweet, so keep it small.", need: "sleep")
        ],
        move: [
            m("yoga or a long walk", "slower and longer, if that sounds good",
              "regular exercise makes pms milder, and yoga is one of the best-studied kinds. it doesn't have to be hard to count."),
            m("an easy bike ride", "steady and low-impact",
              "keeps you moving without the strain. go by feel; it's normal for effort to feel harder now."),
            m("pilates", "strong and slow",
              "controlled work that keeps you strong without wiping you out."),
            m("light strength work", "lighter weights, no rush",
              "keep lifting, just go lighter and rest longer between sets. it can feel harder now, and that doesn't mean you're losing strength."),
            m("tai chi or qigong", "slow movement, slow breath",
              "chinese medicine's way to keep qi moving when everything feels a bit stuck. ten minutes with a video is plenty.")
        ],
        tend: [
            t("say no to one thing", "protect the week ahead",
              "your capacity is about to dip. clear space now."),
            t("no caffeine after noon", "sleep is getting lighter",
              "progesterone peaks and runs you warm, so sleep is more easily broken. caffeine late in the day makes it worse."),
            t("edit something", "your eye is sharp",
              "discernment is high. cut, tidy, revise."),
            t("keep the bedroom cool", "as sleep turns lighter",
              "progesterone peaks now, raising your temperature and making sleep lighter. cool room, light covers."),
            t("a warm foot soak", "twenty minutes, an hour before bed",
              "a chinese medicine habit, and a good one. warming your feet helps the rest of your body cool down, which is how you fall asleep."),
            t("the same bedtime all week", "give or take half an hour",
              "sleep gets lighter from here, and regular hours help protect it.")
        ],
        words: ["say no to one thing.", "keep only what matters."],
        art: MomentArt(palette: palette(0x9A6B88, 0xC98A6B, 0xE2AE52, 0xE9CFC6),
                       lightText: false, motif: .arcs, weather: .leaves, intensity: 0.55),
        daily: Suggestion(kind: .nourish, name: "magnesium & omega-3s", action: "nightly, from a week before your period",
                          why: "for the 7 nights before your period, take 250 mg of magnesium and 1 g of omega-3s. some people get milder cramps and pms. the research is stronger for omega-3s than for magnesium. from food: greens, pumpkin seeds and cacao for magnesium; salmon, sardines or walnuts for omega-3s.",
                          details: ["250 mg magnesium", "1 g omega-3s"], tag: "every night · until you bleed")
    )

    static let lateLuteal = MomentContent(
        body: "hormones are falling. bloating, tender breasts, low mood or a short fuse are common now. exercise can feel harder. it isn't your fitness.",
        focus: "simplify · soften",
        readings: MomentReadings(
            energy: 0.3, energyLabel: "ebbing",
            energyWhy: "energy is low and dropping toward your period. plan for less.",
            attention: 0.85, attentionLabel: "inward",
            attentionWhy: "attention is turned inward and the inner critic gets loud. your perception is sharp, so write things down before acting on them.",
            hormoneLabel: "both falling",
            hormoneWhy: "without a pregnancy, the corpus luteum winds down and estrogen and progesterone fall. for some people the drop brings on pms, and falling estrogen can bring headaches."
        ),
        nourish: [
            n("warm oats with yogurt & sesame", "calcium and whole grains",
              "people who get plenty of calcium from food are less likely to have pms, and whole grains may help too. it works as a habit, not a one-day fix."),
            n("sardines on whole-grain toast", "calcium, omega-3s and protein",
              "the soft bones are where the calcium is, so eat them. the protein helps you stay full as cravings climb."),
            n("easy-to-digest meals", "your gut is touchier now",
              "digestive upset is more common in the days before your period. soups, stews and cooked vegetables are gentler than big raw salads."),
            n("salmon or trout", "omega-3s before your period",
              "oily fish is the best food source of omega-3s. in studies, they made pms milder for some people.")
        ],
        steep: [
            s("ginger tea", "for bloating and a touchy gut",
              "digestion gets touchier as hormones fall. ginger settles nausea and bloating, and can ease cramps once your period starts.", need: "bloating & nausea"),
            s("turmeric golden milk", "warm, golden, ayurvedic",
              "ayurveda's cup for aches: turmeric simmered in warm milk with a pinch of black pepper and a little ghee. good for the achy, heavy days before your period.", need: "aches & inflammation"),
            s("chamomile before bed", "settles you for sleep",
              "calming, and studies suggest it can ease pms mood and cramping.", need: "low mood & cramps"),
            s("passionflower at night", "when sleep turns light",
              "sleep can get lighter before your period. in a small study, people said they slept better on passionflower tea.", need: "sleep"),
            s("valerian at night", "an old sleep herb",
              "a strong, earthy tea people have taken for sleep since ancient greece. have it about an hour before bed.", need: "sleep"),
            s("warm spiced milk", "an ayurvedic nightcap",
              "warm milk with cardamom, cinnamon and a pinch of nutmeg. ayurveda's drink for a busy mind at bedtime, and the milk brings calcium.", need: "sleep"),
            s("lemon balm", "takes the edge off",
              "settles anxiety and irritability without making you sleepy.", need: "anxiety & irritability"),
            s("rose", "for a short fuse",
              "in chinese medicine, the snappy, tight feeling before your period is stuck qi, and rose is the tea that moves it.", need: "irritability")
        ],
        move: [
            m("a long, slow stretch", "keep it gentle",
              "hard workouts can feel harder now. move in whatever way feels good, and skip what doesn't."),
            m("a short walk after meals", "steadies blood sugar",
              "ten minutes of walking after eating smooths out blood sugar, which helps with cravings and mood swings."),
            m("restorative yoga", "legs up the wall",
              "yoga is one of the better-studied ways to ease pms. gentle poses, slow breathing, nothing to prove."),
            m("an easy swim", "takes the weight off",
              "water takes the pressure off a bloated, tender body.")
        ],
        tend: [
            t("write it before you say it", "sort useful from harsh",
              "your inner critic is loud and your eye is sharp. put it on paper first, then keep what's true."),
            t("a warm bath before bed", "an hour or two before",
              "your body cools down afterward, which helps you fall asleep faster. the heat eases aches too."),
            t("allow yourself a nap", "20 minutes, early afternoon",
              "sleep can get lighter before your period. a short nap early in the afternoon helps, without costing you tonight's sleep."),
            t("head off a headache", "eat, drink, sleep on time",
              "falling estrogen can set off headaches. being hungry, thirsty or short on sleep makes one more likely, so cover the basics this week."),
            t("oil your feet before bed", "then put on socks",
              "an ayurvedic habit for a busy mind. rub a little warm sesame oil into your feet, slowly, and get into bed."),
            t("skip the wine tonight", "tea in a nice glass instead",
              "alcohol breaks up your sleep, which is already lighter now. people who drink more also tend to have worse pms.")
        ],
        words: ["hold off on big decisions.", "keep it simple.", "three things, max."],
        art: MomentArt(palette: palette(0x5E4A6E, 0x9A6B88, 0xC98A6B, 0xE2B08C),
                       lightText: true, motif: .crescent, weather: .leaves, intensity: 0.5),
        daily: Suggestion(kind: .nourish, name: "magnesium & omega-3s", action: "nightly, until your period starts",
                          why: "keep going each night until your period starts: 250 mg of magnesium and 1 g of omega-3s. dark chocolate and almonds count toward magnesium.",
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
              "put something warm in the fridge for the first day of bleeding, when you won't want to cook."),
            n("kitchari", "rice and mung beans, cooked soft",
              "ayurveda's food for days when your digestion wants a break: warm, soft and easy. make enough for tomorrow.")
        ],
        steep: [
            s("chamomile", "relaxes cramping muscle",
              "calming, and it relaxes the muscles that are about to start cramping.", need: "cramping"),
            s("ginger", "start a day early",
              "in some studies people started ginger a day or two before bleeding, and their cramps were milder.", need: "getting ahead of cramps"),
            s("passionflower at night", "when sleep turns light",
              "sleep can be lighter right before your period. in a small study, people said they slept better on passionflower tea.", need: "sleep"),
            s("turmeric golden milk", "warm, golden, ayurvedic",
              "ayurveda's cup for aches: turmeric simmered in warm milk with a pinch of black pepper and a little ghee. have it tonight, before the cramps do.", need: "aches & inflammation")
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
                          why: "the final night of your pre-period magnesium and omega-3s.",
                          details: ["250 mg magnesium", "1 g omega-3s"], tag: "tonight · the last night")
    )
}
