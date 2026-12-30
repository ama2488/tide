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

/// Choose which of the basics to see every day. All of them to begin with.
struct DailyHabitsPicker: View {
    /// Tall enough for all four and the button.
    static let height: PopUpHeight = .points(590)

    @EnvironmentObject private var store: CycleStore
    @Environment(\.popUp) private var popUp
    @State private var chosen: Set<DailyHabit>

    init(habits: [DailyHabit]) {
        _chosen = State(initialValue: Set(habits.isEmpty ? DailyHabit.allCases : habits))
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                SheetHeader(title: "every day") { popUp.close() }

                Text("the everyday basics")
                    .font(TideFont.display(32))
                    .italic()
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 16) {
                    ForEach(DailyHabit.allCases) { row($0) }
                }

                InkButton(title: chosen.isEmpty ? "leave them off" : "show these every day", filled: true, seed: 27) {
                    withAnimation(.easeInOut(duration: 0.3)) { store.keep(chosen) }
                    popUp.close()
                }
            }
            .padding(28)
        }
        .tidePopUp()
    }

    private func row(_ habit: DailyHabit) -> some View {
        let on = chosen.contains(habit)
        return Button {
            if on { chosen.remove(habit) } else { chosen.insert(habit) }
        } label: {
            HStack(spacing: 14) {
                HandCheck(isOn: on, color: Phase.follicular.color, seed: UInt64(habit.name.count))
                VStack(alignment: .leading, spacing: 2) {
                    Text(habit.name)
                        .font(TideFont.body(19))
                        .foregroundStyle(Palette.ink)
                    Text(habit.why)
                        .font(TideFont.body(15))
                        .italic()
                        .foregroundStyle(Palette.soft)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: on)
    }
}
