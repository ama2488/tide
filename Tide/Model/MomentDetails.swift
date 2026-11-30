import Foundation

// At-a-glance detail for each moment. Forecast order:
// strength, recovery, metabolism, body temp, sleep, digestion, mood, focus, libido

enum MomentDetails {
    static func detail(for moment: Moment) -> MomentDetail {
        switch moment {
        case .firstDay:
            MomentDetail(
                forecast: [0.45, 0.6, 0.3, 0.2, 0.5, 0.4, 0.35, 0.35, 0.25],
                carbs: 0.5, protein: 0.6, fat: 0.6,
                nutrients: ["iron", "magnesium", "vitamin c", "omega-3"],
                foods: ["bone broth", "chicken soup", "fresh ginger", "red dates", "dark chocolate", "lentils"],
                easeOff: ["iced drinks", "a packed calendar", "alcohol"],
                intensity: 0.15,
                bestFor: ["rest", "walking", "gentle yoga", "deep squats"],
                expect: ["cramps", "low back ache", "fatigue", "looser digestion", "wanting to withdraw"]
            )
        case .menstrual:
            MomentDetail(
                forecast: [0.6, 0.7, 0.3, 0.2, 0.6, 0.55, 0.45, 0.45, 0.3],
                carbs: 0.55, protein: 0.65, fat: 0.55,
                nutrients: ["iron", "vitamin c", "zinc", "b12"],
                foods: ["lentils", "spinach with lemon", "sardines", "black beans", "eggs", "congee", "black sesame"],
                easeOff: ["iced drinks", "skipping meals"],
                intensity: 0.45,
                bestFor: ["strength, if you feel good", "walking", "yoga"],
                expect: ["tapering flow", "lingering cramps", "tiredness lifting", "a clearer head"]
            )
        case .endOfBleed:
            MomentDetail(
                forecast: [0.7, 0.8, 0.35, 0.2, 0.75, 0.7, 0.6, 0.6, 0.4],
                carbs: 0.6, protein: 0.6, fat: 0.5,
                nutrients: ["iron", "folate", "zinc", "protein"],
                foods: ["beets", "eggs", "pumpkin seeds", "dark greens", "nettle tea"],
                easeOff: ["jumping straight back into a full schedule"],
                intensity: 0.55,
                bestFor: ["brisk walks", "strength", "cycling"],
                expect: ["energy returning", "lighter mood", "bleeding ending"]
            )
        case .intoFollicular:
            MomentDetail(
                forecast: [0.75, 0.8, 0.35, 0.25, 0.8, 0.75, 0.7, 0.7, 0.5],
                carbs: 0.65, protein: 0.55, fat: 0.45,
                nutrients: ["fiber", "vitamin c", "b vitamins"],
                foods: ["big salads", "citrus", "sprouts", "eggs", "whole grains"],
                easeOff: ["overbooking yourself"],
                intensity: 0.6,
                bestFor: ["dance", "a new class", "strength", "cardio"],
                expect: ["a surge of energy", "restlessness", "optimism"]
            )
        case .earlyFollicular:
            MomentDetail(
                forecast: [0.85, 0.85, 0.4, 0.25, 0.85, 0.8, 0.8, 0.8, 0.6],
                carbs: 0.7, protein: 0.6, fat: 0.45,
                nutrients: ["fiber", "probiotics", "zinc", "b vitamins"],
                foods: ["kimchi", "yogurt", "ground flax", "eggs", "oats", "berries"],
                easeOff: ["cutting carbs before training"],
                intensity: 0.8,
                bestFor: ["heavy lifting", "intervals", "new skills", "running"],
                expect: ["rising energy", "better mood", "curiosity", "clearer skin"]
            )
        case .lateFollicular:
            MomentDetail(
                forecast: [0.95, 0.9, 0.45, 0.3, 0.85, 0.8, 0.9, 0.9, 0.8],
                carbs: 0.7, protein: 0.65, fat: 0.45,
                nutrients: ["fiber", "antioxidants", "cruciferous compounds"],
                foods: ["broccoli", "cauliflower", "arugula", "beets", "quinoa", "olive oil"],
                easeOff: ["training on an empty stomach"],
                intensity: 0.95,
                bestFor: ["personal bests", "intervals", "heavy lifts", "team sports"],
                expect: ["peak confidence", "rising libido", "slippery cervical fluid", "strong workouts"]
            )
        case .intoOvulation:
            MomentDetail(
                forecast: [0.95, 0.85, 0.5, 0.35, 0.8, 0.75, 0.9, 0.85, 0.95],
                carbs: 0.65, protein: 0.6, fat: 0.5,
                nutrients: ["antioxidants", "fiber", "water"],
                foods: ["berries", "leafy greens", "citrus", "seeds"],
                easeOff: ["getting dehydrated"],
                intensity: 0.9,
                bestFor: ["group classes", "high intensity", "sport"],
                expect: ["egg-white cervical fluid", "high libido", "confidence", "a brief wobble for some"]
            )
        case .ovulation:
            MomentDetail(
                forecast: [1.0, 0.8, 0.55, 0.5, 0.75, 0.7, 0.95, 0.8, 1.0],
                carbs: 0.6, protein: 0.65, fat: 0.55,
                nutrients: ["omega-3", "fiber", "antioxidants"],
                foods: ["salmon", "sardines", "quinoa", "raw vegetables", "berries", "turmeric"],
                easeOff: ["skipping your warm-up"],
                intensity: 1.0,
                bestFor: ["sprints", "power lifts", "dance", "sport"],
                expect: ["peak energy", "high libido", "a one-sided twinge", "slight bloating"]
            )
        case .intoLuteal:
            MomentDetail(
                forecast: [0.8, 0.65, 0.65, 0.75, 0.7, 0.6, 0.75, 0.75, 0.7],
                carbs: 0.6, protein: 0.7, fat: 0.55,
                nutrients: ["complex carbs", "b6", "magnesium"],
                foods: ["sweet potato", "squash", "brown rice", "chickpeas"],
                easeOff: ["max-intensity sessions"],
                intensity: 0.65,
                bestFor: ["moderate strength", "steady cardio"],
                expect: ["energy settling", "feeling warmer", "wanting to finish things"]
            )
        case .earlyLuteal:
            MomentDetail(
                forecast: [0.7, 0.55, 0.7, 0.85, 0.6, 0.5, 0.7, 0.75, 0.55],
                carbs: 0.6, protein: 0.85, fat: 0.55,
                nutrients: ["protein", "b6", "magnesium", "fiber"],
                foods: ["eggs", "greek yogurt", "fish", "tempeh", "squash", "chickpeas"],
                easeOff: ["training in the heat", "skipping protein after workouts"],
                intensity: 0.6,
                bestFor: ["moderate strength", "pilates", "steady endurance"],
                expect: ["running warmer", "slower digestion", "bigger appetite", "steady focus"]
            )
        case .midLuteal:
            MomentDetail(
                forecast: [0.6, 0.45, 0.8, 0.9, 0.55, 0.45, 0.55, 0.65, 0.45],
                carbs: 0.65, protein: 0.8, fat: 0.6,
                nutrients: ["magnesium", "omega-3", "sodium", "b6"],
                foods: ["pumpkin seeds", "cacao", "salmon", "walnuts", "leafy greens", "salty broth"],
                easeOff: ["long hot workouts without salt", "late nights"],
                intensity: 0.45,
                bestFor: ["yoga", "pilates", "long walks", "easy cardio"],
                expect: ["early bloating", "breast tenderness", "bigger appetite", "lighter sleep"]
            )
        case .lateLuteal:
            MomentDetail(
                forecast: [0.45, 0.35, 0.9, 0.85, 0.4, 0.35, 0.35, 0.45, 0.35],
                carbs: 0.7, protein: 0.75, fat: 0.6,
                nutrients: ["calcium", "magnesium", "omega-3", "nitrates"],
                foods: ["yogurt", "kefir", "beets", "spinach", "pomegranate", "dark chocolate", "almonds"],
                easeOff: ["caffeine", "alcohol", "salty snacks", "hard training"],
                intensity: 0.3,
                bestFor: ["stretching", "swimming", "walking", "rest"],
                expect: ["bloating", "cravings", "irritability", "low mood", "headaches", "breakouts"]
            )
        case .beforeBleeding:
            MomentDetail(
                forecast: [0.4, 0.4, 0.85, 0.6, 0.45, 0.4, 0.3, 0.4, 0.3],
                carbs: 0.65, protein: 0.7, fat: 0.6,
                nutrients: ["magnesium", "omega-3", "warm foods"],
                foods: ["soup", "fresh ginger", "chamomile", "dark chocolate"],
                easeOff: ["caffeine", "big plans for tomorrow"],
                intensity: 0.2,
                bestFor: ["deep squats", "gentle stretching", "rest"],
                expect: ["spotting", "cramps starting", "fatigue", "relief soon"]
            )
        }
    }
}
