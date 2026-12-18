import SwiftUI

/// How are you today? A few words to tap, as many as are true. Each tap is
/// saved at once, and a quiet line says what it changed.
struct CheckInSheet: View {
    @EnvironmentObject private var store: CycleStore
    @Environment(\.dismiss) private var dismiss
    let page: DayPage

    @State private var chosen: [Feeling] = []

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
        .onAppear { chosen = store.checkIn(on: page.date)?.feelings ?? [] }
        .sensoryFeedback(.selection, trigger: chosen)
        .presentationDetents([.medium])
        .presentationBackground(Palette.paper)
    }

    private func chip(_ f: Feeling) -> some View {
        let on = chosen.contains(f)
        let seed = UInt64(f.word.count * 7 + 3)
        return Button { toggle(f) } label: {
            Text(f.word)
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
                chosen = [.good]                 // feeling good stands alone
            } else {
                chosen.removeAll { $0 == .good }
                chosen.append(f)
            }
        }
        store.saveCheckIn(chosen, on: page.date, cycleDay: page.cycleDay)
    }
}
