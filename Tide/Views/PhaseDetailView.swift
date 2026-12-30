import SwiftUI

/// The deeper read on a phase: what's happening, a hormone sketch, and the
/// moments inside it with what each one calls for.
struct PhaseDetailView: View {
    @EnvironmentObject private var store: CycleStore
    @Environment(\.popUp) private var popUp

    let phase: Phase
    let calendar: CycleCalendar
    let today: Int?
    /// Opens the reason behind one pick, over the top of this.
    let onSelect: (Suggestion, Moment) -> Void

    var body: some View {
        let content = phase.content
        let moments = Moment.allCases.filter { $0.phase == phase && calendar.days(of: $0) != nil }

        ZStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 40) {
                    SheetHeader(title: phase.season) { popUp.close() }

                    VStack(spacing: 14) {
                        PhaseGlyph(phase).frame(width: 120, height: 120)
                        Text(phase.name)
                            .font(TideFont.display(42))
                            .italic()
                        Text(content.tagline)
                            .font(TideFont.body(19))
                            .foregroundStyle(Palette.soft)
                    }
                    .frame(maxWidth: .infinity)

                    Prose(title: "what's happening", text: content.hormones)
                    HormoneChart(calendar: calendar, today: today)
                    Prose(title: "how it tends to feel", text: content.feel)

                    VStack(alignment: .leading, spacing: 30) {
                        Eyebrow("the moments in this phase")
                        ForEach(moments) { moment in
                            momentBlock(moment)
                        }
                    }

                    PhaseRitualsSection(phase: phase)

                    if store.seedCycling {
                        VStack(alignment: .leading, spacing: 12) {
                            Eyebrow("seed cycling")
                            ForEach(Library.seeds(for: phase)) { seeds in
                                Button {
                                    onSelect(seeds, moments.first ?? .firstDay)
                                } label: {
                                    HStack(spacing: 12) {
                                        KindIcon(kind: .seeds, size: 30)
                                        Text(seeds.name).font(TideFont.body(18)).foregroundStyle(Palette.ink)
                                        Spacer()
                                        Text("why →").font(TideFont.label(10)).foregroundStyle(SuggestionKind.seeds.color)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(PressStyle())
                            }
                        }
                    }
                }
                .padding(28)
            }
        }
        .tidePopUp()
    }

    private func momentBlock(_ moment: Moment) -> some View {
        let c = moment.content
        let range = calendar.days(of: moment)
        let days = range.map { $0.lowerBound == $0.upperBound ? "day \($0.lowerBound)" : "days \($0.lowerBound)–\($0.upperBound)" } ?? ""
        let isToday = today.map { calendar.moment(forDay: $0) == moment } ?? false
        let picks = [c.nourish.first, c.steep.first, c.move.first, c.tend.first].compactMap { $0 }

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(moment.name)
                    .font(TideFont.body(21))
                    .italic(isToday)
                    .foregroundStyle(Palette.ink)
                Spacer()
                Eyebrow(isToday ? "\(days) · today" : days)
            }
            Text(c.body)
                .font(TideFont.body(15))
                .lineSpacing(2)
                .foregroundStyle(Palette.soft)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(picks) { item in
                Button {
                    onSelect(item, moment)
                } label: {
                    HStack(spacing: 12) {
                        KindIcon(kind: item.kind, size: 28)
                        Text(item.name)
                            .font(TideFont.body(16))
                            .foregroundStyle(Palette.ink)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 6)
                        Text("why →").font(TideFont.label(10)).foregroundStyle(item.kind.color)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
            }

            WobblyLine(seed: UInt64(moment.rawValue.count), amplitude: 0.8)
                .stroke(Palette.faint, lineWidth: 1)
                .frame(height: 3)
                .padding(.top, 6)
        }
    }
}

// MARK: - Showing it

/// The phase pop-up, and the pop-up its picks open. Both sit over the whole
/// page, one after the other, so the second isn't squeezed inside the first.
private struct PhasePopUp: ViewModifier {
    @EnvironmentObject private var store: CycleStore
    @Binding var isPresented: Bool
    let phase: Phase
    let today: Int?

    private struct Pick: Identifiable {
        let suggestion: Suggestion
        let moment: Moment
        var id: String { "\(moment.rawValue)|\(suggestion.name)" }
    }
    @State private var pick: Pick?

    func body(content: Content) -> some View {
        content
            .popUp(isPresented: $isPresented, height: .tall) {
                PhaseDetailView(phase: phase, calendar: store.cycle, today: today) { suggestion, moment in
                    pick = Pick(suggestion: suggestion, moment: moment)
                }
                .environmentObject(store)
            }
            .popUp(item: $pick) { pick in
                SupportSheet(suggestion: pick.suggestion, moment: pick.moment)
                    .environmentObject(store)
            }
    }
}

extension View {
    /// The deeper read on a phase, over this whole page.
    func phasePopUp(isPresented: Binding<Bool>, phase: Phase, today: Int?) -> some View {
        modifier(PhasePopUp(isPresented: isPresented, phase: phase, today: today))
    }
}
