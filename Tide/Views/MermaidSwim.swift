import SwiftUI

// The first-visit guide: the mermaid swims down the home page, touches
// today's eat pick and the "add your own ritual" link, and settles into her
// spot at the bottom. No card, no pop-up: she shows what can be tapped.

enum SwimStop: Hashable, CaseIterable {
    case eat, rituals, home
}

/// Where each stop is on screen right now. A plain reference, not state, so
/// the page can update it while scrolling without re-rendering; the swim
/// reads it every frame.
final class SwimTargets {
    var frames: [SwimStop: CGRect] = [:]
}

extension View {
    /// Keeps `targets` up to date with this view's frame in the home page's
    /// scroll space (which matches the screen).
    func swimTarget(_ stop: SwimStop, in targets: SwimTargets) -> some View {
        self
            // where it is as soon as it appears…
            .background {
                GeometryReader { proxy in
                    Color.clear.onAppear {
                        targets.frames[stop] = proxy.frame(in: .named("todayScroll"))
                    }
                }
            }
            // …and wherever it moves after that
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .named("todayScroll"))
            } action: { frame in
                targets.frames[stop] = frame
            }
    }
}

struct MermaidSwim: View {
    let tail: Color
    let hair: Color
    let targets: SwimTargets
    /// Glide the page so this stop is in view.
    let scrollTo: (SwimStop) -> Void
    let onDone: () -> Void

    @State private var start = Date()

    // the choreography, in seconds from the start
    private let arriveEat = 1.4, leaveEat = 3.0
    private let arriveRituals = 4.4, leaveRituals = 6.0
    private let arriveHome = 7.4, finish = 8.4

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSince(start)
            let clock = timeline.date.timeIntervalSinceReferenceDate
            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .topLeading) {
                    // taps wait until she's done
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture {}

                    if let eat = rippleCenter(.eat), t >= arriveEat, t < leaveEat {
                        TouchRipple(progress: (t - arriveEat) / (leaveEat - arriveEat),
                                    width: targets.frames[.eat]?.width ?? 200)
                            .position(eat)
                    }
                    if let link = rippleCenter(.rituals), t >= arriveRituals, t < leaveRituals {
                        TouchRipple(progress: (t - arriveRituals) / (leaveRituals - arriveRituals),
                                    width: targets.frames[.rituals]?.width ?? 160)
                            .position(link)
                    }

                    let spot = position(at: t, width: w)
                    swimmer(clock: clock)
                        .position(spot)

                    whisper(at: t, near: spot)
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .task {
            start = Date()
            try? await Task.sleep(for: .seconds(leaveEat))
            guard !Task.isCancelled else { return }
            scrollTo(.rituals)
            try? await Task.sleep(for: .seconds(leaveRituals - leaveEat))
            guard !Task.isCancelled else { return }
            scrollTo(.home)
            try? await Task.sleep(for: .seconds(finish - leaveRituals))
            guard !Task.isCancelled else { return }
            onDone()
        }
    }

    // MARK: where things are

    /// The ripple sits on the pick's name (just under the "eat" label) and on
    /// the middle of the link.
    private func rippleCenter(_ stop: SwimStop) -> CGPoint? {
        guard let f = targets.frames[stop] else { return nil }
        switch stop {
        case .eat: return CGPoint(x: f.midX, y: f.minY + 44)
        case .rituals: return CGPoint(x: f.midX, y: f.midY)
        case .home: return CGPoint(x: f.midX, y: f.minY + 50)
        }
    }

    /// Where she hovers at each stop: just above and to the right of what
    /// she touches, kept on screen. At home she sits exactly where the footer
    /// mermaid lives, so the hand-off is seamless.
    private func hover(_ stop: SwimStop, width: CGFloat) -> CGPoint? {
        guard let c = rippleCenter(stop) else { return nil }
        if stop == .home { return c }
        return CGPoint(x: min(c.x + 110, width - 46), y: c.y - 46)
    }

    private func position(at t: Double, width: CGFloat) -> CGPoint {
        let eat = hover(.eat, width: width) ?? CGPoint(x: width / 2, y: 520)
        let rituals = hover(.rituals, width: width) ?? eat
        let home = hover(.home, width: width) ?? rituals
        let entry = CGPoint(x: -60, y: eat.y - 120)

        switch t {
        case ..<arriveEat: return lerp(entry, eat, ease(t / arriveEat))
        case ..<leaveEat: return eat
        case ..<arriveRituals: return lerp(eat, rituals, ease((t - leaveEat) / (arriveRituals - leaveEat)))
        case ..<leaveRituals: return rituals
        case ..<arriveHome: return lerp(rituals, home, ease((t - leaveRituals) / (arriveHome - leaveRituals)))
        default: return home
        }
    }

    // MARK: what you see

    private func swimmer(clock: Double) -> some View {
        let bob = sin(clock * 1.1) * 4
        let sway = sin(clock * 0.8) * 6
        return ZStack {
            Bubbles(t: clock)
                .frame(width: 30, height: 60)
                .offset(x: -6, y: -46)
            Mermaid(tail: tail, hair: hair)
                .frame(width: 74, height: 88)
                .rotationEffect(.degrees(sway))
                .offset(y: bob)
        }
        .frame(width: 84, height: 100)
    }

    /// A few quiet words at each stop, fading in as she arrives and out as
    /// she leaves. At home the words sit where the footer's own label is.
    private struct Words {
        let text: String
        let from: Double
        let to: Double
    }

    private func words(at t: Double) -> Words {
        if t < leaveEat { return Words(text: "tap anything for why", from: arriveEat, to: leaveEat) }
        if t < leaveRituals { return Words(text: "add your own", from: arriveRituals, to: leaveRituals) }
        return Words(text: "dive deeper", from: arriveHome - 0.4, to: finish + 1)
    }

    @ViewBuilder
    private func whisper(at t: Double, near spot: CGPoint) -> some View {
        let w = words(at: t)
        let text = w.text
        let fade = 0.35
        let opacity = max(0, min(1, (t - w.from) / fade, (w.to - t) / fade))
        if opacity > 0 {
            if text == "dive deeper" {
                Text(text)
                    .font(TideFont.label(9))
                    .tracking(1.2)
                    .foregroundStyle(Palette.soft)
                    .position(x: spot.x, y: spot.y + 58)
                    .opacity(opacity)
            } else {
                Text(text)
                    .font(TideFont.body(15))
                    .italic()
                    .foregroundStyle(Palette.ink.opacity(0.8))
                    .padding(.horizontal, 10)
                    .background { PaperGlow() }
                    .fixedSize()
                    .position(x: spot.x - 30, y: spot.y - 62)
                    .opacity(opacity)
            }
        }
    }

    private func ease(_ x: Double) -> Double {
        let p = min(max(x, 0), 1)
        return p * p * (3 - 2 * p)
    }

    private func lerp(_ a: CGPoint, _ b: CGPoint, _ p: Double) -> CGPoint {
        CGPoint(x: a.x + (b.x - a.x) * p, y: a.y + (b.y - a.y) * p)
    }
}

/// A fingertip touching the water: a pale disc presses down, then rings
/// spread out, flattened like ripples. Drawn in paper and ink, so it reads by
/// day and on the night painting.
struct TouchRipple: View {
    /// 0 → 1 over the touch.
    let progress: Double
    /// The width of what's being touched; the rings spread a little past it.
    let width: CGFloat

    var body: some View {
        let reach = width * 0.6 + 60
        Canvas { context, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let p = progress

            // the fingertip: presses in, then lifts away
            if p < 0.42 {
                let touch = sin(min(p / 0.42, 1) * .pi)
                let r = 22 - 6 * min(p / 0.15, 1)
                let disc = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - 4 - r, width: r * 2, height: r * 2))
                context.fill(disc, with: .color(Palette.paper.opacity(0.5 * touch)))
                context.stroke(disc, with: .color(Palette.ink.opacity(0.28 * touch)), lineWidth: 1.2)
            }

            // three rings, each a little later than the last
            for i in 0..<3 {
                let q = (p - 0.12 - Double(i) * 0.13) / 0.72
                guard q > 0, q < 1 else { continue }
                let rad = 14 + q * reach
                let fade = (1 - q) * (1 - q)
                let ring = Path(ellipseIn: CGRect(x: c.x - rad, y: c.y - rad * 0.3, width: rad * 2, height: rad * 0.6))
                context.stroke(ring, with: .color(Palette.paper.opacity(0.95 * fade)), lineWidth: 2.4 * (1 - q) + 0.6)
                context.stroke(ring.offsetBy(dx: 0, dy: 2), with: .color(Palette.ink.opacity(0.35 * fade)), lineWidth: 1.2)
            }
        }
        .frame(width: reach * 2 + 40, height: reach * 0.6 + 60)
        .allowsHitTesting(false)
    }
}
