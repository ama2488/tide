import Foundation

// At-a-glance detail for each moment. Forecast order:
// strength, recovery, metabolism, body temp, sleep, digestion, mood, focus, libido
//
// Fuel shifts are relative to your usual eating, following how needs move
// through the cycle: carbs fuel training well in the follicular phase; protein
// matters more once progesterone rises; resting metabolism runs ~5–10% higher
// (about 100–200 kcal) in the days before your period.

enum MomentDetails {
    private typealias N = MomentDetail.Nutrient

    static func detail(for moment: Moment) -> MomentDetail {
        switch moment {
        case .firstDay:
            MomentDetail(
                forecast: [0.45, 0.6, 0.3, 0.2, 0.5, 0.4, 0.35, 0.35, 0.25],
                protein: .usual, carbs: .usual, fats: .more, calories: .usual,
                fuelNote: "warm, cooked and easy to digest. good fats and minerals over anything raw or iced.",
                nutrients: [
                    N(name: "iron", foods: ["red meat", "lentils", "spinach"]),
                    N(name: "magnesium", foods: ["dark chocolate", "pumpkin seeds", "leafy greens"]),
                    N(name: "omega-3", foods: ["salmon", "sardines", "walnuts"]),
                    N(name: "warmth", foods: ["bone broth", "chicken & ginger soup", "red date tea"])
                ],
                easeOff: ["iced drinks", "a packed calendar", "alcohol"],
                intensity: 0.15,
                bestFor: ["rest", "walking", "gentle yoga", "deep squats"],
                expect: ["cramps", "low back ache", "fatigue", "looser digestion", "wanting to withdraw"]
            )
        case .menstrual:
            MomentDetail(
                forecast: [0.6, 0.7, 0.3, 0.2, 0.6, 0.55, 0.45, 0.45, 0.3],
                protein: .more, carbs: .usual, fats: .usual, calories: .usual,
                fuelNote: "iron at every meal, with vitamin c alongside to absorb it.",
                nutrients: [
                    N(name: "iron + vitamin c", foods: ["lentils with lemon", "sardines", "spinach", "citrus"]),
                    N(name: "zinc", foods: ["pumpkin seeds", "beef", "chickpeas"]),
                    N(name: "b12", foods: ["eggs", "fish", "yogurt"])
                ],
                easeOff: ["iced drinks", "skipping meals"],
                intensity: 0.45,
                bestFor: ["strength, if you feel good", "walking", "yoga"],
                expect: ["tapering flow", "lingering cramps", "tiredness lifting", "a clearer head"]
            )
        case .endOfBleed:
            MomentDetail(
                forecast: [0.7, 0.8, 0.35, 0.2, 0.75, 0.7, 0.6, 0.6, 0.4],
                protein: .usual, carbs: .usual, fats: .usual, calories: .usual,
                fuelNote: "rebuild iron, folate and zinc as the new follicle develops.",
                nutrients: [
                    N(name: "iron", foods: ["beets", "dark greens", "beef"]),
                    N(name: "folate", foods: ["lentils", "beets", "asparagus"]),
                    N(name: "zinc", foods: ["pumpkin seeds", "oysters", "chickpeas"])
                ],
                easeOff: ["jumping straight back into a full schedule"],
                intensity: 0.55,
                bestFor: ["brisk walks", "strength", "cycling"],
                expect: ["energy returning", "lighter mood", "bleeding ending"]
            )
        case .intoFollicular:
            MomentDetail(
                forecast: [0.75, 0.8, 0.35, 0.25, 0.8, 0.75, 0.7, 0.7, 0.5],
                protein: .usual, carbs: .usual, fats: .less, calories: .usual,
                fuelNote: "lighter and fresher. appetite eases as estrogen rises.",
                nutrients: [
                    N(name: "fiber", foods: ["big salads", "sprouts", "whole grains"]),
                    N(name: "vitamin c", foods: ["citrus", "berries", "peppers"]),
                    N(name: "b vitamins", foods: ["eggs", "oats", "leafy greens"])
                ],
                easeOff: ["overbooking yourself"],
                intensity: 0.6,
                bestFor: ["dance", "a new class", "strength", "cardio"],
                expect: ["a surge of energy", "restlessness", "optimism"]
            )
        case .earlyFollicular:
            MomentDetail(
                forecast: [0.85, 0.85, 0.4, 0.25, 0.85, 0.8, 0.8, 0.8, 0.6],
                protein: .usual, carbs: .more, fats: .usual, calories: .usual,
                fuelNote: "carbs fuel training well right now. eat them around your workouts.",
                nutrients: [
                    N(name: "probiotics", foods: ["kimchi", "sauerkraut", "yogurt"]),
                    N(name: "fiber", foods: ["ground flax", "oats", "berries"]),
                    N(name: "protein", foods: ["eggs", "fish", "beans"])
                ],
                easeOff: ["cutting carbs before training"],
                intensity: 0.8,
                bestFor: ["heavy lifting", "intervals", "new skills", "running"],
                expect: ["rising energy", "better mood", "curiosity", "clearer skin"]
            )
        case .lateFollicular:
            MomentDetail(
                forecast: [0.95, 0.9, 0.45, 0.3, 0.85, 0.8, 0.9, 0.9, 0.8],
                protein: .usual, carbs: .more, fats: .usual, calories: .usual,
                fuelNote: "fuel the hard sessions: carbs and protein before, protein after.",
                nutrients: [
                    N(name: "cruciferous veg", foods: ["broccoli", "cauliflower", "brussels sprouts"]),
                    N(name: "complex carbs", foods: ["quinoa", "oats", "rice"]),
                    N(name: "bitter greens", foods: ["arugula", "dandelion greens", "radicchio"])
                ],
                easeOff: ["training on an empty stomach"],
                intensity: 0.95,
                bestFor: ["personal bests", "intervals", "heavy lifts", "team sports"],
                expect: ["peak confidence", "rising libido", "slippery cervical fluid", "strong workouts"]
            )
        case .intoOvulation:
            MomentDetail(
                forecast: [0.95, 0.85, 0.5, 0.35, 0.8, 0.75, 0.9, 0.85, 0.95],
                protein: .usual, carbs: .more, fats: .usual, calories: .usual,
                fuelNote: "keep fueling training, and drink more than you think you need.",
                nutrients: [
                    N(name: "antioxidants", foods: ["berries", "citrus", "leafy greens"]),
                    N(name: "fluids", foods: ["water", "coconut water", "hibiscus tea"])
                ],
                easeOff: ["getting dehydrated"],
                intensity: 0.9,
                bestFor: ["group classes", "high intensity", "sport"],
                expect: ["egg-white cervical fluid", "high libido", "confidence", "a brief wobble for some"]
            )
        case .ovulation:
            MomentDetail(
                forecast: [1.0, 0.8, 0.55, 0.5, 0.75, 0.7, 0.95, 0.8, 1.0],
                protein: .usual, carbs: .more, fats: .usual, calories: .usual,
                fuelNote: "fuel your peak, and add omega-3s and fiber for the estrogen high.",
                nutrients: [
                    N(name: "omega-3", foods: ["salmon", "sardines", "chia"]),
                    N(name: "fiber", foods: ["quinoa", "raw vegetables", "beans"]),
                    N(name: "anti-inflammatory", foods: ["turmeric", "ginger", "berries"])
                ],
                easeOff: ["skipping your warm-up"],
                intensity: 1.0,
                bestFor: ["sprints", "power lifts", "dance", "sport"],
                expect: ["peak energy", "high libido", "a one-sided twinge", "slight bloating"]
            )
        case .intoLuteal:
            MomentDetail(
                forecast: [0.8, 0.65, 0.65, 0.75, 0.7, 0.6, 0.75, 0.75, 0.7],
                protein: .more, carbs: .usual, fats: .usual, calories: .usual,
                fuelNote: "start leaning on protein and slow carbs as progesterone rises.",
                nutrients: [
                    N(name: "complex carbs", foods: ["sweet potato", "squash", "brown rice"]),
                    N(name: "b6", foods: ["chickpeas", "bananas", "turkey"])
                ],
                easeOff: ["max-intensity sessions"],
                intensity: 0.65,
                bestFor: ["moderate strength", "steady cardio"],
                expect: ["energy settling", "feeling warmer", "wanting to finish things"]
            )
        case .earlyLuteal:
            MomentDetail(
                forecast: [0.7, 0.55, 0.7, 0.85, 0.6, 0.5, 0.7, 0.75, 0.55],
                protein: .more, carbs: .usual, fats: .usual, calories: .usual,
                fuelNote: "protein at every meal, and 20–25 g within half an hour of training.",
                nutrients: [
                    N(name: "protein", foods: ["eggs", "greek yogurt", "cottage cheese", "fish"]),
                    N(name: "b6", foods: ["chickpeas", "turkey", "bananas"]),
                    N(name: "fiber", foods: ["squash", "oats", "lentils"])
                ],
                easeOff: ["training in the heat", "skipping protein after workouts"],
                intensity: 0.6,
                bestFor: ["moderate strength", "pilates", "steady endurance"],
                expect: ["running warmer", "slower digestion", "bigger appetite", "steady focus"]
            )
        case .midLuteal:
            MomentDetail(
                forecast: [0.6, 0.45, 0.8, 0.9, 0.55, 0.45, 0.55, 0.65, 0.45],
                protein: .more, carbs: .more, fats: .usual, calories: .more,
                fuelNote: "you burn about 100–200 more calories a day now. eat more, mostly protein and slow carbs.",
                nutrients: [
                    N(name: "magnesium", foods: ["pumpkin seeds", "cacao", "leafy greens"]),
                    N(name: "omega-3", foods: ["salmon", "walnuts", "sardines"]),
                    N(name: "sodium", foods: ["salty broth before hot workouts"])
                ],
                easeOff: ["sweaty workouts without electrolytes", "late nights", "alcohol"],
                intensity: 0.45,
                bestFor: ["yoga", "pilates", "long walks", "easy cardio"],
                expect: ["early bloating", "breast tenderness", "bigger appetite", "lighter sleep"]
            )
        case .lateLuteal:
            MomentDetail(
                forecast: [0.45, 0.35, 0.9, 0.85, 0.4, 0.35, 0.35, 0.45, 0.35],
                protein: .more, carbs: .more, fats: .usual, calories: .more,
                fuelNote: "eat regularly to keep blood sugar steady. answer cravings with slow carbs and protein.",
                nutrients: [
                    N(name: "calcium", foods: ["yogurt", "kefir", "sesame"]),
                    N(name: "magnesium", foods: ["dark chocolate", "almonds", "spinach"]),
                    N(name: "nitrates", foods: ["beets", "spinach", "pomegranate"])
                ],
                easeOff: ["caffeine", "alcohol", "salty snacks", "hard training"],
                intensity: 0.3,
                bestFor: ["stretching", "swimming", "walking", "rest"],
                expect: ["bloating", "cravings", "irritability", "low mood", "headaches", "breakouts"]
            )
        case .beforeBleeding:
            MomentDetail(
                forecast: [0.4, 0.4, 0.85, 0.6, 0.45, 0.4, 0.3, 0.4, 0.3],
                protein: .usual, carbs: .usual, fats: .usual, calories: .more,
                fuelNote: "warm, simple food, and something ready for tomorrow.",
                nutrients: [
                    N(name: "magnesium", foods: ["dark chocolate", "pumpkin seeds"]),
                    N(name: "omega-3", foods: ["sardines", "walnuts"]),
                    N(name: "warmth", foods: ["soup", "fresh ginger", "chamomile"])
                ],
                easeOff: ["caffeine", "alcohol", "big plans for tomorrow"],
                intensity: 0.2,
                bestFor: ["deep squats", "gentle stretching", "rest"],
                expect: ["spotting", "cramps starting", "fatigue", "relief soon"]
            )
        }
    }
}
