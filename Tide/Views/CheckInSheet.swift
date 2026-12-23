import SwiftUI

/// How are you today? A few words to tap, as many as are true. Each tap is
/// saved at once, and a quiet line says what it changed.
struct CheckInSheet: View {
    @EnvironmentObject private var store: CycleStore
    @EnvironmentObject private var partner: PartnerSync
    @Environment(\.dismiss) private var dismiss
    let page: DayPage

    @State private var chosen: [Feeling] = []
    @State private var flow: Flow?
    @State private var ask: Ask?

    var body: some View {
        ZStack {
            PaperBackground()
            ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 26) {
                SheetHeader(title: "check in") { dismiss() }

                VStack(alignment: .leading, spacing: 8) {
                    Text("how ya feelin today?")
                        .font(TideFont.display(38))
                        .italic()
                        .foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(sharing ? "tap whatever's true. your partner sees it too." : "tap whatever's true. it's just for you.")
                        .font(TideFont.body(18))
                        .italic()
                        .foregroundStyle(Palette.ink.opacity(0.62))
                }
                .padding(.bottom, 6)

                group("the harder stuff", good: false)
                group("the good stuff", good: true)

                if page.phase == .menstrual {
                    VStack(alignment: .leading, spacing: 14) {
                        Eyebrow("flow today")
                        FlowLayout(spacing: 12, lineSpacing: 14) {
                            ForEach(Flow.allCases) { flowChip($0) }
                        }
                        if sharing { Eyebrow("just for you") }
                    }
                }

                if partner.link != nil { help }
                if sharing, !chosen.isEmpty, ask == nil { PartnerNote() }
            }
            .padding(28)
            }
        }
        .onAppear {
            let entry = store.checkIn(on: page.date)
            chosen = entry?.feelings ?? []
            flow = entry?.flow
            ask = store.ask(on: page.date)
        }
        .sensoryFeedback(.selection, trigger: chosen)
        .sensoryFeedback(.selection, trigger: flow)
        .sensoryFeedback(.selection, trigger: ask)
        .presentationDetents([.large])
        .presentationBackground(Palette.paper)
    }

    private var sharing: Bool { partner.link != nil && partner.sharesFeelings }

    private func group(_ title: String, good: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Eyebrow(title)
            FlowLayout(spacing: 12, lineSpacing: 14) {
                ForEach(Feeling.allCases.filter { $0.isGood == good }) { f in
                    pill(f.word, on: chosen.contains(f), wash: good ? .good : .hard) { toggle(f) }
                }
            }
        }
    }

    private func flowChip(_ f: Flow) -> some View {
        pill(f.word, on: flow == f, wash: .hard) {
            withAnimation(.easeInOut(duration: 0.2)) { flow = (flow == f) ? nil : f }
            save()
        }
    }

    /// What would help, for a partner's page. Works without picking any feelings.
    private var help: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("what would help today?")
                    .font(TideFont.display(26))
                    .italic()
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if ask == nil { Eyebrow("pick one, and your partner sees it") } else { PartnerNote() }
            }
            FlowLayout(spacing: 12, lineSpacing: 14) {
                ForEach(Ask.allCases) { a in
                    pill(a.word, on: ask == a, wash: .ask) {
                        withAnimation(.easeInOut(duration: 0.2)) { ask = (ask == a) ? nil : a }
                        store.saveAsk(ask, on: page.date)
                    }
                }
            }
        }
        .padding(.top, 8)
    }

    private enum Wash {
        case hard, good, ask

        var fill: Color {
            switch self {
            case .hard: Color(hex: 0xE89682).opacity(0.42)
            case .good: Color(hex: 0x96BEAA).opacity(0.55)
            case .ask: Color(hex: 0xE2AE52).opacity(0.6)
            }
        }
        var line: Color { self == .good ? Color(hex: 0x466E64) : Palette.ink }
    }

    /// A hand-placed label: slightly crooked, with a soft painted wash when picked.
    private func pill(_ word: String, on: Bool, wash: Wash, action: @escaping () -> Void) -> some View {
        let seed = UInt64(word.count * 7 + 3)
        let tilt = Double(Int(seed % 5) - 2) * 0.45
        return Button(action: action) {
            Text(word)
                .font(TideFont.body(18))
                .foregroundStyle(Palette.ink)
                .padding(.vertical, 9)
                .padding(.horizontal, 17)
                .background {
                    ZStack {
                        WobblyCapsule(seed: seed, amount: 1, cornerRadius: 12)
                            .fill(on ? wash.fill : Palette.paper.opacity(0.35))
                        WobblyCapsule(seed: seed, amount: 1, cornerRadius: 12)
                            .stroke(wash.line.opacity(on ? 0.8 : 0.5), lineWidth: 1.1)
                    }
                }
                .rotationEffect(.degrees(tilt))
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func toggle(_ f: Feeling) {
        withAnimation(.easeInOut(duration: 0.2)) {
            if let i = chosen.firstIndex(of: f) {
                chosen.remove(at: i)
            } else if f == .good {
                // "feeling good" doesn't sit with the hard words; the other good ones can
                chosen.removeAll { !$0.isGood }
                chosen.append(.good)
            } else {
                if !f.isGood { chosen.removeAll { $0 == .good } }
                chosen.append(f)
            }
        }
        save()
    }

    private func save() {
        store.saveCheckIn(chosen, flow: flow, on: page.date, cycleDay: page.cycleDay)
    }
}
