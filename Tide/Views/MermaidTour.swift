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

    private struct Page {
        let title: String
        let line: String
    }

    private let pages = [
        Page(title: "tap anything",
             line: "every suggestion has a reason behind it. tap one to read why it's there today."),
        Page(title: "dive with me",
             line: "find me at the bottom of your page. tap me for your hormones, how you'll likely feel, and how to eat and train today."),
        Page(title: "make it yours",
             line: "add the teas, foods and rituals you already love in settings. they'll show up on the right days.")
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            // the painting stays visible, just a little hushed
            Palette.paper.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture {}

            VStack(spacing: -6) {
                swimmer
                card
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 34)
            .offset(y: shown ? 0 : 60)
            .opacity(shown ? 1 : 0)
        }
        .onAppear { withAnimation(.spring(response: 0.7, dampingFraction: 0.8)) { shown = true } }
    }

    /// She bobs, trails bubbles, and swims a little further across on each page.
    private var swimmer: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                Bubbles(t: t)
                    .frame(width: 30, height: 60)
                    .offset(x: -6, y: -46)
                Mermaid(tail: tail, hair: hair)
                    .frame(width: 74, height: 88)
                    .rotationEffect(.degrees(sin(t * 0.8) * 6))
                    .offset(y: sin(t * 1.1) * 4)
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
                    InkLink(title: "add one now") { onAddRitual() }
                } else {
                    Button("skip") { onDone() }
                        .font(TideFont.label(11))
                        .tracking(1.2)
                        .foregroundStyle(Palette.ink.opacity(0.6))
                        .buttonStyle(.plain)
                }
                InkButton(title: last ? "let's go" : "next", filled: true, seed: UInt64(page + 40)) {
                    if last {
                        onDone()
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
            // a little painted bubble: today's sky washed across paper
            ZStack {
                Palette.paper
                if let state = SheetPaint.state {
                    WatercolorPage(state: state, style: .sheet, night: colorScheme == .dark)
                        .equatable()
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            .shadow(color: .black.opacity(0.12), radius: 18, y: 8)
        }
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
