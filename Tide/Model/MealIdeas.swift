import Foundation

// Meal ideas for every moment of the cycle: four per meal, chosen for what
// your hormones need right then (iron while you bleed, fiber and cruciferous
// veg as estrogen peaks, protein and B6 as progesterone rises, magnesium,
// calcium and steady blood sugar before your period). Each day shows its own
// pair, rotating through the moment, so neighboring days differ.

struct Meal: Hashable {
    let name: String
    /// What it does for you today, in a few words.
    let why: String
}

struct MealSlot: Identifiable {
    let slot: String
    let meals: [Meal]
    var id: String { slot }
}

struct MealPlan {
    let breakfast: [Meal]
    let lunch: [Meal]
    let dinner: [Meal]
    let snack: [Meal]

    /// Today's two ideas for each meal.
    func forDay(_ dayInMoment: Int) -> [MealSlot] {
        func pick(_ options: [Meal]) -> [Meal] {
            guard !options.isEmpty else { return [] }
            let start = (max(dayInMoment, 0) * 2) % options.count
            return [options[start], options[(start + 1) % options.count]]
        }
        return [MealSlot(slot: "breakfast", meals: pick(breakfast)),
                MealSlot(slot: "lunch", meals: pick(lunch)),
                MealSlot(slot: "dinner", meals: pick(dinner)),
                MealSlot(slot: "snack", meals: pick(snack))]
    }
}

private func m(_ name: String, _ why: String) -> Meal { Meal(name: name, why: why) }

extension Moment {
    var meals: MealPlan {
        switch self {
        case .firstDay:
            MealPlan(
                breakfast: [m("warm oats with cacao & pumpkin seeds", "magnesium for cramps, easy on your gut"),
                            m("eggs scrambled with spinach", "iron and b12 as you start to bleed"),
                            m("congee with ginger & a soft egg", "warm and gentle; ginger eases cramps"),
                            m("warm chia pudding with cinnamon", "omega-3s to calm cramping")],
                lunch: [m("chicken & ginger soup", "warmth, fluid and minerals"),
                        m("lentil soup with lemon", "iron, with vitamin c to absorb it"),
                        m("salmon & rice bowl with cooked greens", "omega-3s ease cramps"),
                        m("miso soup with tofu & seaweed", "minerals and warmth, easy to digest")],
                dinner: [m("beef & vegetable stew", "iron to replace what you lose"),
                         m("salmon, sweet potato & wilted kale", "omega-3, magnesium and iron together"),
                         m("dal with spinach & rice", "iron and protein, warm and soothing"),
                         m("bone broth noodle soup with greens", "minerals, protein and warmth")],
                snack: [m("dark chocolate & almonds", "magnesium for cramps"),
                        m("dates & walnuts", "quick energy plus omega-3s"),
                        m("warm golden milk", "turmeric and ginger soothe"),
                        m("a handful of pumpkin seeds", "magnesium and zinc")]
            )
        case .menstrual:
            MealPlan(
                breakfast: [m("eggs, sautéed greens & orange slices", "iron with vitamin c to absorb it"),
                            m("greek yogurt, berries & pumpkin seeds", "protein, zinc and vitamin c"),
                            m("smoked salmon on rye with tomato", "b12, omega-3 and protein"),
                            m("fortified cereal with strawberries", "quick iron, with vitamin c alongside")],
                lunch: [m("lentil salad with peppers & lemon", "plant iron plus vitamin c"),
                        m("sardines on toast with tomato", "iron, b12 and omega-3"),
                        m("steak & sautéed greens with citrus", "the most absorbable iron, served warm"),
                        m("chickpea & spinach curry", "iron, zinc and protein")],
                dinner: [m("beef & broccoli stir-fry", "iron plus vitamin c from the broccoli"),
                         m("turkey chili with beans", "iron, zinc and protein"),
                         m("mussels with tomato & crusty bread", "rich in iron and b12"),
                         m("tofu, bok choy & red pepper stir-fry", "plant iron with vitamin c")],
                snack: [m("an orange & cashews", "vitamin c plus zinc"),
                        m("hummus with red pepper strips", "iron with vitamin c"),
                        m("a hard-boiled egg", "protein and b12"),
                        m("dried apricots & pumpkin seeds", "iron and zinc")]
            )
        case .endOfBleed:
            MealPlan(
                breakfast: [m("spinach & feta omelet", "folate and iron to rebuild"),
                            m("avocado toast with an egg & sprouts", "folate, good fats and protein"),
                            m("beet & berry smoothie with yogurt", "folate for the new follicle"),
                            m("oats with ground flax & berries", "fiber and fresh energy")],
                lunch: [m("roasted beet & lentil salad", "folate and iron together"),
                        m("asparagus & chicken grain bowl", "folate and protein"),
                        m("black bean bowl with salsa", "folate, iron and fiber"),
                        m("tuna niçoise", "protein, b12 and folate from the greens")],
                dinner: [m("lamb meatballs with greens", "iron and zinc to rebuild"),
                         m("salmon with asparagus & quinoa", "folate, omega-3 and protein"),
                         m("chickpea & spinach shakshuka", "folate, iron and protein"),
                         m("shrimp & broccoli stir-fry", "zinc and vitamin c")],
                snack: [m("pumpkin seeds & an apple", "zinc and fiber"),
                        m("edamame", "folate and protein"),
                        m("beet hummus with crackers", "folate and fiber"),
                        m("a clementine & almonds", "vitamin c and vitamin e")]
            )
        case .intoFollicular:
            MealPlan(
                breakfast: [m("overnight oats with berries", "fiber and b vitamins"),
                            m("green smoothie with kiwi & spinach", "vitamin c and folate, light and fresh"),
                            m("eggs on whole-grain toast with sprouts", "b vitamins for rising energy"),
                            m("yogurt with citrus & granola", "probiotics and vitamin c")],
                lunch: [m("chickpea & roasted vegetable salad", "fiber and plant protein"),
                        m("quinoa tabbouleh with lemon & herbs", "fiber, folate and vitamin c"),
                        m("soba noodle salad with edamame", "light protein and b vitamins"),
                        m("veggie & hummus wrap", "fiber and plant protein")],
                dinner: [m("lemon herb chicken & roasted vegetables", "lean protein, fresh flavors"),
                         m("fish tacos with crunchy slaw", "light protein and fiber"),
                         m("spring vegetable pasta with peas", "fiber and b vitamins"),
                         m("tofu & veggie stir-fry with brown rice", "fiber and plant protein")],
                snack: [m("a bowl of berries", "vitamin c and antioxidants"),
                        m("snap peas & carrots with hummus", "fiber"),
                        m("two kiwis", "vitamin c and fiber"),
                        m("a brazil nut or two", "selenium, which supports healthy follicles")]
            )
        case .earlyFollicular:
            MealPlan(
                breakfast: [m("kefir smoothie with flax & banana", "probiotics and carbs for training"),
                            m("yogurt parfait with ground flax", "probiotics and fiber"),
                            m("oats with banana & nut butter", "carbs to fuel training"),
                            m("veggie egg scramble with sourdough", "protein and easy carbs")],
                lunch: [m("grain bowl with kimchi & an egg", "probiotics, fiber and protein"),
                        m("salmon poke with rice", "protein and carbs to train on"),
                        m("lentil & roasted veg salad", "fiber and plant protein"),
                        m("chicken & sauerkraut sandwich on rye", "probiotics and fiber")],
                dinner: [m("chicken, rice & roasted veggies", "refuel after training"),
                         m("shrimp fried rice with peas", "carbs and protein"),
                         m("black bean & sweet potato tacos", "fiber and slow carbs"),
                         m("miso-glazed salmon with brown rice", "protein, carbs and fermented flavor")],
                snack: [m("banana with almond butter", "quick carbs before training"),
                        m("yogurt with honey", "probiotics and protein"),
                        m("rice cakes with avocado", "easy carbs and good fats"),
                        m("a handful of nuts & some sauerkraut", "protein and probiotics")]
            )
        case .lateFollicular:
            MealPlan(
                breakfast: [m("oats with berries & greek yogurt", "carbs and protein for hard sessions"),
                            m("egg & veggie breakfast burrito", "protein and carbs before training"),
                            m("sweet potato hash with eggs", "slow carbs to fuel your peak"),
                            m("banana, oat & protein smoothie", "fuel you can drink")],
                lunch: [m("quinoa bowl with roasted broccoli", "cruciferous veg help clear estrogen as it climbs"),
                        m("arugula, chicken & farro salad", "bitter greens support your liver"),
                        m("turkey wrap with brussels sprout slaw", "cruciferous crunch and protein"),
                        m("tuna & cucumber rice bowl", "carbs and lean protein")],
                dinner: [m("steak, roasted cauliflower & potatoes", "protein, carbs and cruciferous veg"),
                         m("salmon, broccoli & brown rice", "the classic, for good reason"),
                         m("pasta with sausage & broccoli rabe", "carbs plus bitter greens"),
                         m("chicken & bok choy stir-fry with noodles", "cruciferous veg and carbs")],
                snack: [m("chocolate milk after training", "carbs and protein to recover"),
                        m("toast with nut butter & banana", "pre-training fuel"),
                        m("roasted chickpeas", "fiber and protein"),
                        m("dates & a few walnuts", "quick carbs")]
            )
        case .intoOvulation:
            MealPlan(
                breakfast: [m("warm quinoa porridge with berries", "antioxidants and steady carbs"),
                            m("oats with pomegranate & pistachios", "antioxidants and carbs"),
                            m("eggs with tomato & avocado on toast", "lycopene and good fats"),
                            m("yogurt with mango & kiwi", "vitamin c and probiotics")],
                lunch: [m("watermelon, feta & mint salad with chicken", "hydrating and fresh"),
                        m("roasted tomato soup with a grain salad", "antioxidants, easy to digest"),
                        m("rainbow grain bowl", "a spread of antioxidants"),
                        m("salmon salad with citrus", "omega-3s and vitamin c")],
                dinner: [m("grilled fish, quinoa & charred peppers", "light and colorful, fuels training"),
                         m("chicken souvlaki with tzatziki & cucumber", "protein and hydrating veg"),
                         m("pasta primavera", "carbs and antioxidants"),
                         m("shrimp & mango rice bowl", "carbs, protein and vitamin c")],
                snack: [m("coconut water & berries", "electrolytes and antioxidants"),
                        m("cucumber & hummus", "hydrating"),
                        m("grapes & pistachios", "hydrating and sweet"),
                        m("orange slices & almonds", "vitamin c and vitamin e")]
            )
        case .ovulation:
            MealPlan(
                breakfast: [m("chia pudding with berries", "omega-3s and fiber"),
                            m("smoked salmon & avocado toast", "omega-3s at your estrogen high"),
                            m("turmeric tofu scramble", "anti-inflammatory, with protein"),
                            m("oats with ground flax & raspberries", "fiber helps clear peak estrogen")],
                lunch: [m("salmon or sardine salad with greens", "omega-3s calm inflammation"),
                        m("warm quinoa salad with roasted veggies & beans", "fiber to keep digestion moving"),
                        m("lentil soup with turmeric", "fiber and an anti-inflammatory spice"),
                        m("tuna & white bean salad", "omega-3s and fiber")],
                dinner: [m("baked salmon, asparagus & quinoa", "omega-3s and fiber"),
                         m("ginger chicken with broccoli & rice", "anti-inflammatory and cruciferous"),
                         m("trout or mackerel with roasted veg", "rich in omega-3s"),
                         m("chickpea & vegetable curry", "fiber and anti-inflammatory spices")],
                snack: [m("walnuts & berries", "omega-3s and antioxidants"),
                        m("roasted veggies & guacamole", "fiber and good fats"),
                        m("a ripe pear", "fiber"),
                        m("edamame with sea salt", "fiber and protein")]
            )
        case .intoLuteal:
            MealPlan(
                breakfast: [m("eggs, sweet potato & greens", "protein and slow carbs"),
                            m("oats with banana & walnuts", "b6 from the banana, slow carbs"),
                            m("greek yogurt, granola & pear", "protein and fiber"),
                            m("turkey & veggie breakfast wrap", "b6 and protein")],
                lunch: [m("chickpea & roasted squash salad", "b6 and slow carbs"),
                        m("turkey & avocado on whole grain", "b6 and protein"),
                        m("brown rice bowl with salmon", "protein and steady carbs"),
                        m("lentil & sweet potato soup", "fiber and slow carbs")],
                dinner: [m("roast chicken with squash & brown rice", "protein and slow carbs as progesterone rises"),
                         m("turkey meatballs with whole-wheat pasta", "b6 and protein"),
                         m("salmon, roasted potatoes & green beans", "protein, b6 and carbs"),
                         m("chickpea & spinach stew", "b6 and fiber")],
                snack: [m("banana & peanut butter", "b6 and protein"),
                        m("hummus & whole-grain crackers", "b6 and slow carbs"),
                        m("trail mix with sunflower seeds", "b6 and vitamin e"),
                        m("cottage cheese & fruit", "protein")]
            )
        case .earlyLuteal:
            MealPlan(
                breakfast: [m("eggs, avocado & whole-grain toast", "protein to start, steady energy"),
                            m("greek yogurt with sunflower seeds", "protein, b6 and vitamin e"),
                            m("turkey & veggie breakfast hash", "protein and fiber"),
                            m("cottage cheese with berries & oats", "protein and fiber")],
                lunch: [m("chicken, quinoa & roasted squash bowl", "protein and fiber"),
                        m("tuna & chickpea salad", "protein and b6"),
                        m("turkey & hummus wrap", "b6 and protein"),
                        m("lentil salad with feta", "fiber and protein")],
                dinner: [m("baked cod with squash & greens", "lean protein, easy on a slower gut"),
                         m("turkey chili", "protein, b6 and fiber"),
                         m("tofu & vegetable curry with brown rice", "protein and fiber"),
                         m("chicken thighs with lentils & greens", "protein and fiber")],
                snack: [m("a protein shake after training", "20–25 g protein within half an hour"),
                        m("roasted chickpeas", "fiber and b6"),
                        m("greek yogurt with honey", "protein"),
                        m("sunflower seeds & an apple", "b6, vitamin e and fiber")]
            )
        case .midLuteal:
            MealPlan(
                breakfast: [m("oats with cacao, banana & pumpkin seeds", "magnesium and steady carbs"),
                            m("eggs with spinach & sweet potato", "magnesium, protein and slow carbs"),
                            m("chia pudding with almond butter", "omega-3s and magnesium"),
                            m("smoked salmon bagel", "omega-3s and the extra fuel you need now")],
                lunch: [m("salmon & quinoa bowl with greens", "omega-3s and magnesium"),
                        m("black bean & sweet potato bowl", "magnesium and slow carbs"),
                        m("lentil soup & crusty bread", "protein, fiber and warmth"),
                        m("chicken & avocado grain salad", "protein and good fats")],
                dinner: [m("salmon, brown rice & spinach", "omega-3 and magnesium together"),
                         m("beef & sweet potato chili", "protein, iron and slow carbs"),
                         m("trout with roasted potatoes", "omega-3s, plus potassium for bloating"),
                         m("chicken & greens with buckwheat noodles", "magnesium and protein")],
                snack: [m("dark chocolate & almonds", "magnesium for cravings"),
                        m("banana & peanut butter", "potassium and protein"),
                        m("pumpkin seeds & dried figs", "magnesium"),
                        m("a handful of walnuts", "omega-3s")]
            )
        case .lateLuteal:
            MealPlan(
                breakfast: [m("yogurt with oats, berries & sesame", "calcium and steady blood sugar"),
                            m("eggs, spinach & whole-grain toast", "protein and magnesium, no crash"),
                            m("kefir smoothie with banana & almond butter", "calcium and magnesium for pms"),
                            m("warm buckwheat porridge with cinnamon", "slow carbs; cinnamon steadies blood sugar")],
                lunch: [m("beet, lentil & goat cheese salad", "nitrates for headaches, plus calcium"),
                        m("salmon & spinach salad with sesame", "calcium, magnesium and omega-3"),
                        m("chicken & vegetable soup", "easy to digest, keeps you steady"),
                        m("sardines with greens & potatoes", "calcium and omega-3s")],
                dinner: [m("roast chicken, beets & quinoa", "protein, nitrates and slow carbs"),
                         m("tofu & bok choy stir-fry with brown rice", "calcium and magnesium"),
                         m("salmon, sweet potato & spinach", "omega-3, magnesium and slow carbs"),
                         m("lentil & vegetable stew", "steady energy, gentle on your gut")],
                snack: [m("dark chocolate & almonds", "magnesium instead of a sugar crash"),
                        m("yogurt with pomegranate", "calcium and nitrates"),
                        m("a pear with cheese", "fiber and calcium"),
                        m("oatcakes with almond butter", "steady blood sugar")]
            )
        case .beforeBleeding:
            MealPlan(
                breakfast: [m("warm oats with cacao & pumpkin seeds", "magnesium before cramps start"),
                            m("congee with ginger & an egg", "warm and gentle"),
                            m("eggs with sweet potato", "protein and slow carbs, simple"),
                            m("warm chia pudding", "omega-3s ahead of your period")],
                lunch: [m("ginger chicken soup", "warm; ginger eases coming cramps"),
                        m("miso soup with salmon & rice", "omega-3 and warmth"),
                        m("leftover stew", "easy, warm, already made"),
                        m("lentil & spinach soup", "iron ahead of your period")],
                dinner: [m("a big pot of soup, enough for tomorrow", "warm now, ready when you bleed"),
                         m("baked salmon with roasted roots", "omega-3s and warmth"),
                         m("beef & vegetable stew", "iron before you start to lose it"),
                         m("dal with rice & ginger", "warm and gentle, with iron and protein")],
                snack: [m("a square or two of dark chocolate", "magnesium for cramps"),
                        m("ginger tea & dates", "warmth and quick energy"),
                        m("a handful of walnuts", "omega-3s"),
                        m("warm golden milk", "turmeric and ginger soothe")]
            )
        }
    }
}
