import SwiftUI

/// The deeper read on a phase: what's happening, a hormone sketch, and the
/// moments inside it with what each one calls for.
struct PhaseDetailView: View {
    @EnvironmentObject private var store: CycleStore
    @Environment(\.dismiss) private var dismiss

    let phase: Phase
    let calendar: CycleCalendar
    let today: Int?
    var showsClose: Bool = true

    @State private var selected: Suggestion?
    @State private var selectedMoment: Moment = .firstDay

    var body: some View {
        let content = phase.content
        let moments = Moment.allCases.filter { $0.phase == phase && calendar.days(of: $0) != nil }

        ZStack {
            PaperBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 40) {
                    if showsClose {
                        SheetHeader(title: phase.season) { dismiss() }
                    }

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
                                    selectedMoment = moments.first ?? .firstDay
                                    selected = seeds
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
        .toolbarBackground(.hidden, for: .navigationBar)
        .sheet(item: $selected) { item in
            SupportSheet(suggestion: item, moment: selectedMoment).environmentObject(store)
        }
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
                    selectedMoment = moment
                    selected = item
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
