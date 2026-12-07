import SwiftUI

/// A tiny first-visit guide: the mermaid swims up with a painted bubble and
/// three short pages: tap for the why, dive with her, make it yours.
/// She drifts a little further across with each page.
struct MermaidTour: View {
    let tail: Color
    let hair: Color
    let onAddRitual: () -> Void
    let onDone: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var page = 0
    @State private var shown = false
    /// When she started her goodbye dive.
    @State private var diveStart: Date?
    private let diveDuration = 1.6

    private struct Page {
        let title: String
        let line: String
    }

    private let pages = [
        Page(title: "tap anything",
             line: "tap on anything to see why it's here today."),
        Page(title: "dive deeper with me",
             line: "come find me. i live at the bottom of your page. tap me to go deeper into your hormones, food and training."),
        Page(title: "make it yours",
             line: "add the rituals you already love, and i'll bring them back on the right days.")
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            // the painting stays visible, just a little hushed
            Palette.paper.opacity(diveStart == nil ? 0.45 : 0)
                .ignoresSafeArea()
                .onTapGesture {}

            VStack(spacing: -14) {
                // she rests on the card's edge, drawn over it, like a rock
                swimmer
                    .zIndex(1)
                card
                    .opacity(diveStart == nil ? 1 : 0)
                    .scaleEffect(diveStart == nil ? 1 : 0.96)
                    .allowsHitTesting(diveStart == nil)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 34)
            .offset(y: shown ? 0 : 60)
            .opacity(shown ? 1 : 0)
        }
        .onAppear { withAnimation(.spring(response: 0.7, dampingFraction: 0.8)) { shown = true } }
    }

    /// She bobs, trails bubbles, and swims a little further across on each
    /// page. At the end she leaps and dives, head first, out of sight.
    private var swimmer: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let d = diveAmount(at: timeline.date)
            let bob = sin(t * 1.1) * 4
            let sway = sin(t * 0.8) * 6
            ZStack {
                Bubbles(t: t, burst: d)
                    .frame(width: 30, height: 60)
                    .offset(x: -6, y: -46)
                Splash(progress: d)
                    .frame(width: 90, height: 24)
                    .offset(x: 26, y: 46)
                Mermaid(tail: tail, hair: hair)
                    .frame(width: 74, height: 88)
                    .rotationEffect(.degrees(sway * (1 - d) + 175 * d))
                    .scaleEffect(1 - 0.3 * d)
                    .offset(x: 30 * d,
                            y: bob * (1 - d) - 22 * sin(.pi * min(d * 1.15, 1)) + 72 * d * d)
                    .opacity(d < 0.62 ? 1 : 1 - (d - 0.62) / 0.38)
            }
            .frame(width: 84, height: 100)
        }
        .offset(x: CGFloat(page - 1) * 70)
        .animation(.spring(response: 0.9, dampingFraction: 0.75), value: page)
        .accessibilityHidden(true)
    }

    private var card: some View {
        let current = pages[page]
        let last = page == pages.count - 1

        return VStack(spacing: 14) {
            VStack(spacing: 8) {
                Text(current.title)
                    .font(TideFont.display(28))
                    .italic()
                    .foregroundStyle(Palette.ink)
                Text(current.line)
                    .font(TideFont.body(16))
                    .foregroundStyle(Palette.ink.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .id(page)
            .transition(.opacity.combined(with: .offset(x: 16)))

            dots

            HStack(spacing: 22) {
                if last {
                    InkLink(title: "add one now") { dive(then: onAddRitual) }
                } else {
                    Button("skip") { dive(then: onDone) }
                        .font(TideFont.label(11))
                        .tracking(1.2)
                        .foregroundStyle(Palette.ink.opacity(0.6))
                        .buttonStyle(.plain)
                }
                InkButton(title: last ? "let's go" : "next", filled: true, seed: UInt64(page + 40),
                          cornerRadius: 14) {
                    if last {
                        dive(then: onDone)
                    } else {
                        withAnimation(.easeInOut(duration: 0.35)) { page += 1 }
                    }
                }
                .frame(maxWidth: 170)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 26)
        .padding(.bottom, 22)
        .frame(maxWidth: .infinity)
        .background {
            // a scrap of painted paper: today's sky washed across it,
            // its edge traced by hand
            ZStack {
                Palette.paper
                if let state = SheetPaint.state {
                    WatercolorPage(state: state, style: .sheet, night: colorScheme == .dark)
                        .equatable()
                }
            }
            .clipShape(WobblyCapsule(seed: 31, amount: 2, cornerRadius: 18))
            .shadow(color: .black.opacity(0.12), radius: 18, y: 8)
            .overlay {
                WobblyCapsule(seed: 31, amount: 2, cornerRadius: 18)
                    .stroke(Palette.ink.opacity(0.45), lineWidth: 1)
                WobblyCapsule(seed: 44, amount: 2.6, cornerRadius: 18)
                    .stroke(Palette.ink.opacity(0.15), lineWidth: 0.8)
            }
        }
    }

    /// 0 = swimming, 1 = fully under.
    private func diveAmount(at now: Date) -> Double {
        guard let start = diveStart else { return 0 }
        let p = min(max(now.timeIntervalSince(start) / diveDuration, 0), 1)
        return p * p * (3 - 2 * p)
    }

    /// The card fades, she dives, and only then does the guide close.
    private func dive(then finish: @escaping () -> Void) {
        guard diveStart == nil else { return }
        withAnimation(.easeOut(duration: 0.45)) { diveStart = Date() }
        DispatchQueue.main.asyncAfter(deadline: .now() + diveDuration - 0.1) { finish() }
    }

    private var dots: some View {
        HStack(spacing: 8) {
            ForEach(pages.indices, id: \.self) { i in
                WobblyCircle(seed: UInt64(i + 70), wobble: 0.1, closed: true)
                    .fill(i == page ? Palette.ink : Palette.faint)
                    .frame(width: 6, height: 6)
            }
        }
        .accessibilityHidden(true)
    }
}
