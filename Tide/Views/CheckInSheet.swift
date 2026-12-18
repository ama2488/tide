import SwiftUI

/// How are you today? A few words to tap, as many as are true. Each tap is
/// saved at once, and a quiet line says what it changed.
struct CheckInSheet: View {
    @EnvironmentObject private var store: CycleStore
    @Environment(\.dismiss) private var dismiss
    let page: DayPage

    @State private var chosen: [Feeling] = []
    @State private var flow: Flow?

    /// The sip that answers how you feel, if one does.
    private var answer: Suggestion? {
        CheckIn.bestSip(for: chosen, in: page.content.steep, usual: page.support[1])
    }

    var body: some View {
        ZStack {
            PaperBackground()
            VStack(alignment: .leading, spacing: 26) {
                SheetHeader(title: "how are you today") { dismiss() }

                Text("tap whatever's true. it's just for you.")
                    .font(TideFont.display(24))
                    .italic()
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)

                FlowLayout(spacing: 10, lineSpacing: 12) {
                    ForEach(Feeling.allCases) { chip($0) }
                }

                if page.phase == .menstrual {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("flow today")
                            .font(TideFont.body(16))
                            .italic()
                            .foregroundStyle(Palette.ink.opacity(0.75))
                        FlowLayout(spacing: 10, lineSpacing: 12) {
                            ForEach(Flow.allCases) { flowChip($0) }
                        }
                    }
                }

                Group {
                    if let answer {
                        Text("today's sip: \(answer.name)")
                    } else if !chosen.isEmpty {
                        Text("noted.")
                    }
                }
                .font(TideFont.body(16))
                .italic()
                .foregroundStyle(Palette.ink.opacity(0.75))
                .transition(.opacity)

                Spacer(minLength: 0)

                HStack {
                    Spacer()
                    InkLink(title: "done") { dismiss() }
                    Spacer()
                }
            }
            .padding(28)
        }
        .onAppear {
            let entry = store.checkIn(on: page.date)
            chosen = entry?.feelings ?? []
            flow = entry?.flow
        }
        .sensoryFeedback(.selection, trigger: chosen)
        .sensoryFeedback(.selection, trigger: flow)
        .presentationDetents([.medium])
        .presentationBackground(Palette.paper)
    }

    private func chip(_ f: Feeling) -> some View {
        pill(f.word, on: chosen.contains(f)) { toggle(f) }
    }

    private func flowChip(_ f: Flow) -> some View {
        pill(f.word, on: flow == f) {
            withAnimation(.easeInOut(duration: 0.2)) { flow = (flow == f) ? nil : f }
            save()
        }
    }

    private func pill(_ word: String, on: Bool, action: @escaping () -> Void) -> some View {
        let seed = UInt64(word.count * 7 + 3)
        return Button(action: action) {
            Text(word)
                .font(TideFont.body(17))
                .foregroundStyle(on ? Palette.paper : Palette.ink)
                .padding(.vertical, 9)
                .padding(.horizontal, 15)
                .background {
                    ZStack {
                        WobblyCapsule(seed: seed, amount: 1, cornerRadius: 10).fill(on ? Palette.ink : Color.clear)
                        WobblyCapsule(seed: seed, amount: 1, cornerRadius: 10).stroke(Palette.ink.opacity(on ? 1 : 0.55), lineWidth: 1)
                    }
                }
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
