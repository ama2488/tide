import SwiftUI

/// The habits you keep, as one small group at the end of today's picks.
struct DailyHabitsRow: View {
    let habits: [DailyHabit]
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text("every day")
                    .font(TideFont.label(11))
                    .tracking(2.2)
                    .foregroundStyle(Palette.ink.opacity(0.72))
                VStack(spacing: 4) {
                    ForEach(DailyHabit.lines(habits), id: \.self) { line in
                        Text(line)
                            .font(TideFont.body(18))
                            .italic()
                            .foregroundStyle(Palette.ink)
                    }
                }
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
            .background { PaperGlow() }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityHint("choose which habits to show")
    }
}

/// Choose which of the basics to see every day. Each tap is saved at once:
/// the ones you keep sit on a wash of paint, the rest fade back.
struct DailyHabitsPicker: View {
    /// Tall enough for all four.
    static let height: PopUpHeight = .points(570)

    @EnvironmentObject private var store: CycleStore
    @Environment(\.popUp) private var popUp

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 22) {
                VStack(spacing: 6) {
                    SheetHeader(title: "") { popUp.close() }
                    Text("the everyday basics")
                        .font(TideFont.display(32))
                        .italic()
                        .foregroundStyle(Palette.ink)
                    Text("tap the ones you want to see every day.")
                        .font(TideFont.body(16))
                        .italic()
                        .foregroundStyle(Palette.ink.opacity(0.72))
                }
                .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: 4) {
                    ForEach(DailyHabit.allCases) { row($0) }
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(28)
        }
        .sensoryFeedback(.selection, trigger: store.habits)
        .tidePopUp()
    }

    private func row(_ habit: DailyHabit) -> some View {
        let on = store.habits.contains(habit)
        return Button {
            var chosen = Set(store.habits)
            if on { chosen.remove(habit) } else { chosen.insert(habit) }
            withAnimation(.easeInOut(duration: 0.25)) { store.keep(chosen) }
        } label: {
            VStack(spacing: 2) {
                Text(habit.name)
                    .font(TideFont.display(24))
                    .italic()
                    .foregroundStyle(Palette.ink)
                Text(habit.why)
                    .font(TideFont.body(15))
                    .italic()
                    .foregroundStyle(Palette.ink.opacity(0.72))
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 13)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity)
            .opacity(on ? 1 : 0.5)
            .background { HabitWash(seed: UInt64(habit.name.count)).opacity(on ? 1 : 0) }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// A few flat, see-through passes of the same brush, never quite lined up.
private struct HabitWash: View {
    let seed: UInt64

    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { pass in
                WobblyBlob(seed: seed &+ UInt64(pass), wobble: 0.05)
                    .fill(Color(hex: 0xD9A183).opacity(0.15))
                    .padding(.horizontal, CGFloat(pass) * 3)
                    .padding(.vertical, CGFloat(pass))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
