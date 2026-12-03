import SwiftUI

/// Meal ideas for today: two for each meal, picked for this point in your
/// cycle, each with a short line on what it does for you. Below them, the
/// foods to lean on today, grouped by what they give you.
struct MealsSheet: View {
    @Environment(\.dismiss) private var dismiss
    let page: DayPage
    /// How many times "other ideas" was tapped.
    @State private var shift = 0

    private var plan: [MealSlot] {
        page.moment.meals.forDay(page.dayInMoment + shift)
    }

    var body: some View {
        ZStack {
            PaperBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 30) {
                    SheetHeader(title: "eat today · \(page.moment.name)") { dismiss() }

                    Text(page.detail.fuelNote)
                        .font(TideFont.display(24))
                        .italic()
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)

                    ForEach(plan) { slot in
                        VStack(alignment: .leading, spacing: 14) {
                            Eyebrow(slot.slot)
                            ForEach(slot.meals, id: \.self) { meal in
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(meal.name)
                                        .font(TideFont.body(19))
                                        .foregroundStyle(Palette.ink)
                                    Text(meal.why)
                                        .font(TideFont.body(15))
                                        .italic()
                                        .foregroundStyle(Palette.ink.opacity(0.72))
                                }
                                .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .id("\(slot.slot).\(shift)")
                        .transition(.opacity)
                    }

                    InkLink(title: "other ideas") {
                        withAnimation(.easeInOut(duration: 0.3)) { shift += 1 }
                    }

                    WobblyLine(seed: 9, amplitude: 1)
                        .stroke(SuggestionKind.nourish.color, lineWidth: 1.5)
                        .frame(width: 64, height: 4)

                    VStack(alignment: .leading, spacing: 14) {
                        Eyebrow("foods to lean on today")
                        ForEach(page.detail.nutrients, id: \.self) { n in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(n.name)
                                    .font(TideFont.label(11))
                                    .tracking(1.6)
                                    .foregroundStyle(Palette.ink.opacity(0.7))
                                Text(n.foods.joined(separator: " · "))
                                    .font(TideFont.body(17))
                                    .foregroundStyle(Palette.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
                .padding(28)
            }
        }
        .presentationDetents([.large])
        .presentationBackground(Palette.paper)
    }
}
