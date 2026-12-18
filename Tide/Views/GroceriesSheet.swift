import SwiftUI

/// What to buy: fresh things for a trip this week, or shelf-stable things to
/// stock up on for your whole cycle. Grouped by aisle, with a few words on
/// why. Tap an item to tick it off.
struct GroceriesSheet: View {
    @Environment(\.dismiss) private var dismiss
    let calendar: CycleCalendar
    let seedCycling: Bool
    let today: Date

    @State private var kind: GroceryPlan.Kind = .week
    @State private var ticks = GroceryTicks.load()

    private var plan: GroceryPlan {
        .make(from: today, calendar: calendar, seedCycling: seedCycling, kind: kind)
    }

    /// Ticks belong to one list, so ticking salmon for the week doesn't tick it
    /// anywhere else.
    private var keyPrefix: String { "\(kind)|" }
    private func key(_ item: GroceryItem) -> String { keyPrefix + item.name }

    var body: some View {
        let current = self.plan
        ZStack {
            PaperBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 30) {
                    SheetHeader(title: "groceries") { dismiss() }

                    HStack(spacing: 26) {
                        switchButton("this week", .week)
                        switchButton("stock up", .stockUp)
                    }

                    Text(kind == .week
                         ? "fresh things for the next 7 days."
                         : "shelf-stable things to have on hand for your whole cycle.")
                        .font(TideFont.body(16))
                        .italic()
                        .foregroundStyle(Palette.ink.opacity(0.75))
                        .fixedSize(horizontal: false, vertical: true)

                    if ticks.ticked.keys.contains(where: { $0.hasPrefix(keyPrefix) }) {
                        HStack {
                            Spacer(minLength: 0)
                            Button {
                                withAnimation(.easeOut(duration: 0.2)) { ticks.clear(prefix: keyPrefix) }
                                ticks.save()
                            } label: {
                                Text("clear all ticks")
                                    .font(TideFont.body(16))
                                    .italic()
                                    .foregroundStyle(Palette.ink.opacity(0.75))
                                    .padding(.vertical, 8)
                                    .padding(.leading, 12)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.top, -14)
                        .transition(.opacity)
                    }

                    ForEach(current.aisles) { group in
                        VStack(alignment: .leading, spacing: 20) {
                            Eyebrow(group.aisle.rawValue)
                            ForEach(group.items, id: \.name) { item in
                                row(item)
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

    private func switchButton(_ title: String, _ value: GroceryPlan.Kind) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) { kind = value }
        } label: {
            VStack(spacing: 3) {
                Text(title)
                    .font(TideFont.display(22))
                    .italic()
                    .foregroundStyle(Palette.ink.opacity(kind == value ? 1 : 0.5))
                WobblyLine(seed: value == .week ? 4 : 5, amplitude: 1)
                    .stroke(SuggestionKind.nourish.color, lineWidth: 1.5)
                    .frame(height: 4)
                    .opacity(kind == value ? 1 : 0)
            }
            .fixedSize()
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }

    private func row(_ item: GroceryItem) -> some View {
        let done = ticks.isTicked(key(item), now: Date())
        let why = item.why

        // only the box and the name tick the item, so a brush while
        // scrolling, or a tap on the line of words below, does nothing
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeOut(duration: 0.2)) {
                    ticks.toggle(key(item), now: Date())
                }
                ticks.save()
            } label: {
                HStack(spacing: 14) {
                    ZStack {
                        if done {
                            WobblyCircle(seed: UInt64(item.name.count + 5))
                                .fill(Palette.ink.opacity(0.12))
                        }
                        WobblyCircle(seed: UInt64(item.name.count + 5))
                            .stroke(Palette.ink.opacity(0.6), lineWidth: 1.2)
                        if done {
                            CheckMark()
                                .stroke(Palette.ink, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                                .padding(5)
                        }
                    }
                    .frame(width: 22, height: 22)

                    Text(item.name)
                        .font(TideFont.body(19))
                        .strikethrough(done, color: Palette.ink.opacity(0.5))
                        .foregroundStyle(Palette.ink)
                }
                .padding(.vertical, 4)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(item.name), \(why)")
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
