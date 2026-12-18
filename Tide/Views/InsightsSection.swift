import SwiftUI

/// What your own history says. Quiet until there's enough to see.
struct InsightsSection: View {
    @EnvironmentObject private var store: CycleStore

    var body: some View {
        let insights = CycleInsights.make(periods: store.periods, checkIns: store.checkIns, calendar: store.cycle)
        VStack(alignment: .leading, spacing: 18) {
            SectionTitle(title: "your patterns", subtitle: "what keeps coming back, from what you've told me")

            if insights.isEmpty {
                Text(waiting(insights.cyclesWithEntries))
                    .font(TideFont.body(16))
                    .italic()
                    .lineSpacing(4)
                    .foregroundStyle(Palette.ink.opacity(0.75))
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(insights.patterns) { p in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(p.line)
                            .font(TideFont.body(16))
                            .foregroundStyle(Palette.ink)
                        Text(p.advice)
                            .font(TideFont.body(14))
                            .lineSpacing(2)
                            .foregroundStyle(Palette.soft)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                if !insights.best.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        Eyebrow("when you feel your best")
                        ForEach(Array(insights.best.enumerated()), id: \.element.id) { i, p in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(p.line)
                                    .font(TideFont.body(16))
                                    .foregroundStyle(Palette.ink)
                                // one note per part of the cycle
                                if !insights.best[..<i].contains(where: { $0.window == p.window }) {
                                    Text(p.window.bestNote)
                                        .font(TideFont.body(14))
                                        .lineSpacing(2)
                                        .foregroundStyle(Palette.soft)
                                }
                            }
                            .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                if insights.patterns.isEmpty && insights.best.isEmpty {
                    Text(waiting(insights.cyclesWithEntries))
                        .font(TideFont.body(16))
                        .italic()
                        .foregroundStyle(Palette.ink.opacity(0.75))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let shape = insights.shape {
                    Text(shape)
                        .font(TideFont.body(15))
                        .italic()
                        .foregroundStyle(Palette.soft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(insights.flags, id: \.self) { flag in
                    Text(flag)
                        .font(TideFont.body(15))
                        .lineSpacing(3)
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func waiting(_ cycles: Int) -> String {
        cycles == 0
            ? "check in for a few cycles and i'll point out what repeats."
            : "nothing repeats yet. it takes about three cycles of check-ins to see a pattern."
    }
}
