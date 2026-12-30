import Foundation

// At-a-glance detail for each moment. Forecast order:
// strength, recovery, metabolism, body temp, sleep, digestion, mood, focus, libido
//
// Strength, recovery and focus stay nearly flat: measured directly, they barely
// change across the cycle. Fuel shifts are relative to your usual eating and
// follow appetite, which climbs after ovulation.

enum MomentDetails {
    private typealias N = MomentDetail.Nutrient

    static func detail(for moment: Moment) -> MomentDetail {
        switch moment {
        case .firstDay:
            MomentDetail(
                forecast: [0.6, 0.62, 0.3, 0.2, 0.5, 0.4, 0.35, 0.54, 0.25],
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
                forecast: [0.63, 0.64, 0.3, 0.2, 0.6, 0.55, 0.45, 0.56, 0.3],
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
                forecast: [0.65, 0.66, 0.35, 0.2, 0.75, 0.7, 0.6, 0.6, 0.4],
                protein: .usual, carbs: .usual, fats: .usual, calories: .usual,
                fuelNote: "rebuild what you lost: iron, folate and zinc.",
                nutrients: [
                    N(name: "iron", foods: ["lentils", "dark greens", "beef"]),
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
                forecast: [0.67, 0.66, 0.35, 0.25, 0.8, 0.75, 0.7, 0.62, 0.5],
                protein: .usual, carbs: .usual, fats: .less, calories: .usual,
                fuelNote: "lighter and fresher. appetite eases as estrogen rises.",
                nutrients: [
                    N(name: "fiber", foods: ["cooked greens", "beans", "whole grains"]),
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
                forecast: [0.69, 0.67, 0.4, 0.25, 0.85, 0.8, 0.8, 0.65, 0.6],
                protein: .usual, carbs: .more, fats: .usual, calories: .usual,
                fuelNote: "plenty of plants, enough protein, and carbs around your workouts.",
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
                forecast: [0.71, 0.68, 0.45, 0.3, 0.85, 0.8, 0.9, 0.68, 0.8],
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
                forecast: [0.71, 0.67, 0.5, 0.35, 0.8, 0.75, 0.9, 0.66, 0.95],
                protein: .usual, carbs: .more, fats: .usual, calories: .usual,
                fuelNote: "keep eating enough to back up the energy, and keep water close.",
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
                forecast: [0.72, 0.66, 0.55, 0.5, 0.75, 0.7, 0.95, 0.65, 1.0],
                protein: .usual, carbs: .more, fats: .usual, calories: .usual,
                fuelNote: "eat enough to back up the energy, with omega-3s and fiber.",
                nutrients: [
                    N(name: "omega-3", foods: ["salmon", "sardines", "chia"]),
                    N(name: "fiber", foods: ["quinoa", "roasted vegetables", "beans"]),
                    N(name: "anti-inflammatory", foods: ["turmeric", "ginger", "berries"])
                ],
                easeOff: ["skipping your warm-up"],
                intensity: 1.0,
                bestFor: ["sprints", "power lifts", "dance", "sport"],
                expect: ["peak energy", "high libido", "a one-sided twinge", "slight bloating"]
            )
        case .intoLuteal:
            MomentDetail(
                forecast: [0.68, 0.63, 0.65, 0.75, 0.7, 0.6, 0.75, 0.64, 0.7],
                protein: .more, carbs: .usual, fats: .usual, calories: .usual,
                fuelNote: "start leaning on protein and slow carbs as progesterone rises.",
                nutrients: [
                    N(name: "complex carbs", foods: ["sweet potato", "squash", "brown rice"]),
                    N(name: "protein", foods: ["turkey", "eggs", "chickpeas"])
                ],
                easeOff: ["saying yes to everything"],
                intensity: 0.65,
                bestFor: ["moderate strength", "steady cardio"],
                expect: ["energy settling", "a brief mood dip for some", "feeling warmer", "wanting to finish things"]
            )
        case .earlyLuteal:
            MomentDetail(
                forecast: [0.65, 0.61, 0.7, 0.85, 0.6, 0.5, 0.7, 0.64, 0.55],
                protein: .more, carbs: .usual, fats: .usual, calories: .usual,
                fuelNote: "protein at every meal, and slow carbs when you're hungrier.",
                nutrients: [
                    N(name: "protein", foods: ["eggs", "greek yogurt", "cottage cheese", "fish"]),
                    N(name: "fiber", foods: ["squash", "oats", "lentils"])
                ],
                easeOff: ["training in the heat", "skipping meals"],
                intensity: 0.6,
                bestFor: ["moderate strength", "pilates", "steady endurance"],
                expect: ["running warmer", "bloating", "bigger appetite", "steady focus"]
            )
        case .midLuteal:
            MomentDetail(
                forecast: [0.63, 0.59, 0.8, 0.9, 0.55, 0.45, 0.55, 0.61, 0.45],
                protein: .more, carbs: .more, fats: .usual, calories: .more,
                fuelNote: "you may be hungrier now. eat more, mostly protein and slow carbs.",
                nutrients: [
                    N(name: "magnesium", foods: ["pumpkin seeds", "cacao", "leafy greens"]),
                    N(name: "omega-3", foods: ["salmon", "walnuts", "sardines"]),
                    N(name: "calcium", foods: ["yogurt", "tahini", "tofu"])
                ],
                easeOff: ["caffeine after noon", "late nights", "alcohol"],
                intensity: 0.45,
                bestFor: ["yoga", "pilates", "long walks", "easy cardio"],
                expect: ["early bloating", "breast tenderness", "bigger appetite", "lighter sleep"]
            )
        case .lateLuteal:
            MomentDetail(
                forecast: [0.6, 0.57, 0.9, 0.85, 0.4, 0.35, 0.35, 0.56, 0.35],
                protein: .more, carbs: .more, fats: .usual, calories: .more,
                fuelNote: "eat regularly to keep blood sugar steady. answer cravings with slow carbs and protein.",
                nutrients: [
                    N(name: "calcium", foods: ["yogurt", "sardines", "sesame"]),
                    N(name: "magnesium", foods: ["dark chocolate", "almonds", "spinach"]),
                    N(name: "omega-3", foods: ["salmon", "sardines", "walnuts"])
                ],
                easeOff: ["caffeine after noon", "alcohol", "pushing through"],
                intensity: 0.3,
                bestFor: ["stretching", "swimming", "walking", "rest"],
                expect: ["bloating", "cravings", "irritability", "low mood", "headaches", "breakouts"]
            )
        case .beforeBleeding:
            MomentDetail(
                forecast: [0.59, 0.58, 0.85, 0.6, 0.45, 0.4, 0.3, 0.55, 0.3],
                protein: .usual, carbs: .usual, fats: .usual, calories: .more,
                fuelNote: "warm, simple food, and something ready for tomorrow.",
                nutrients: [
                    N(name: "magnesium", foods: ["dark chocolate", "pumpkin seeds"]),
                    N(name: "omega-3", foods: ["sardines", "walnuts"]),
                    N(name: "warmth", foods: ["soup", "fresh ginger", "chamomile"])
                ],
                easeOff: ["caffeine after noon", "alcohol", "big plans for tomorrow"],
                intensity: 0.2,
                bestFor: ["deep squats", "gentle stretching", "rest"],
                expect: ["spotting", "cramps starting", "fatigue", "relief soon"]
            )
        }
    }
}
