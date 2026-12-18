import SwiftUI

/// What to buy for the days ahead: the next week, or a whole cycle. Grouped
/// by aisle, with a few words on why. Tap an item to tick it off.
struct GroceriesSheet: View {
    @Environment(\.dismiss) private var dismiss
    let calendar: CycleCalendar
    let seedCycling: Bool
    let today: Date

    private enum Range { case week, month }
    @State private var range: Range = .week
    @State private var ticks = GroceryTicks.load()

    private var plan: GroceryPlan {
        .make(from: today, calendar: calendar, seedCycling: seedCycling,
              days: range == .week ? 7 : calendar.cycleLength)
    }

    var body: some View {
        let current = self.plan
        ZStack {
            PaperBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 30) {
                    SheetHeader(title: "groceries") { dismiss() }

                    HStack(spacing: 26) {
                        switchButton("this week", .week)
                        switchButton("this month", .month)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(current.headerLines, id: \.self) { line in
                            Text(line)
                                .font(TideFont.body(16))
                                .italic()
                                .foregroundStyle(Palette.ink.opacity(0.75))
                        }
                    }

                    ForEach(current.aisles) { group in
                        VStack(alignment: .leading, spacing: 20) {
                            Eyebrow(group.aisle.rawValue)
                            ForEach(group.lines) { line in
                                row(line, plan: current)
                            }
                        }
                    }

                    Text("ticks clear on their own after a few days.")
                        .font(TideFont.body(14))
                        .italic()
                        .foregroundStyle(Palette.soft)
                }
                .padding(28)
            }
        }
        .sensoryFeedback(.selection, trigger: ticks)
        .presentationDetents([.large])
        .presentationBackground(Palette.paper)
    }

    private func switchButton(_ title: String, _ value: Range) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) { range = value }
        } label: {
            VStack(spacing: 3) {
                Text(title)
                    .font(TideFont.display(22))
                    .italic()
                    .foregroundStyle(Palette.ink.opacity(range == value ? 1 : 0.5))
                WobblyLine(seed: value == .week ? 4 : 5, amplitude: 1)
                    .stroke(SuggestionKind.nourish.color, lineWidth: 1.5)
                    .frame(height: 4)
                    .opacity(range == value ? 1 : 0)
            }
            .fixedSize()
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }

    private func row(_ line: GroceryPlan.Line, plan: GroceryPlan) -> some View {
        let done = ticks.isTicked(line.item.name, now: Date())
        var why = line.item.why
        if let from = line.from { why += " · from \(plan.label(from))" }

        // only the box and the name tick the item, so a brush while
        // scrolling, or a tap on the line of words below, does nothing
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeOut(duration: 0.2)) {
                    ticks.toggle(line.item.name, now: Date())
                }
                ticks.save()
            } label: {
                HStack(spacing: 14) {
                    ZStack {
                        WobblyCircle(seed: UInt64(line.item.name.count + 5))
                            .stroke(Palette.ink.opacity(0.6), lineWidth: 1.2)
                        if done {
                            CheckMark()
                                .stroke(Palette.ink, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                                .padding(5)
                        }
                    }
                    .frame(width: 22, height: 22)

                    Text(line.item.name)
                        .font(TideFont.body(19))
                        .strikethrough(done, color: Palette.ink.opacity(0.5))
                        .foregroundStyle(Palette.ink)
                }
                .padding(.vertical, 4)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(line.item.name), \(why)")
            .accessibilityValue(done ? "ticked" : "not ticked")

            Text(why)
                .font(TideFont.body(15))
                .italic()
                .foregroundStyle(Palette.ink.opacity(0.72))
                .padding(.leading, 36)
        }
        .opacity(done ? 0.4 : 1)
    }
}
