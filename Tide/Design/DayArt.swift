import SwiftUI

// Each day is an abstract watercolor: soft washes in colors that drift from
// day to day across the cycle, a fine-line moon in today's real phase, a
// gesture that grows through the season, and a little weather. No two days
// are alike, and each is gently animated.

struct DayPainting: View {
    let state: PaintingState

    @State private var shown = false

    var body: some View {
        let colors = state.colors
        let seed = state.seed
        let light = state.lightText

        ZStack {
            Washes(colors: colors, base: state.base, dark: light, seed: seed)

            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { context, size in
                    let ink: Color = light ? Color(hex: 0xFBF1E4) : Color(hex: 0x2A2420)
                    Sky.stars(in: &context, size: size, seed: seed, t: t, ink: ink,
                              count: 12 + Int(state.darkness * 16))
                    if let echo = state.echo {
                        var faded = context
                        faded.opacity = state.echoAmount
                        Sky.motif(echo, in: &faded, size: size, t: t, ink: ink, colors: colors, growth: 1, seed: seed)
                    }
                    Sky.motif(state.motif, in: &context, size: size, t: t, ink: ink, colors: colors,
                              growth: state.growth, seed: seed)
                    Sky.moon(in: &context, size: size, phase: state.moonPhase, t: t, ink: ink,
                             glow: colors[light ? 3 : 1])
                    Sky.weather(state.weather, amount: state.weatherAmount, in: &context, size: size,
                                t: t, seed: seed, light: light)
                }
            }

            Grain(dark: light)
        }
        .opacity(shown ? 1 : 0)
        .scaleEffect(shown ? 1 : 1.04)
        .onAppear { withAnimation(.easeOut(duration: 1.4)) { shown = true } }
        .clipped()
        .accessibilityHidden(true)
    }
}

// MARK: - Watercolor washes

private struct Washes: View {
    let colors: [Color]
    let base: (top: Color, bottom: Color)
    let dark: Bool
    let seed: Int

    @State private var drift = false

    private struct Blob {
        let x, y, size, dx, dy, opacity: Double
        let color: Color
        let seed: UInt64
    }

    private func blobs(in size: CGSize) -> [Blob] {
        var rng = SeededRandom(seed: UInt64(seed) &* 7919 &+ 3)
        let w = Double(size.width), h = Double(size.height)
        return (0..<7).map { i in
            Blob(
                x: w * (0.05 + rng.unit() * 0.9),
                y: h * (0.08 + rng.unit() * 0.8),
                size: w * (0.55 + rng.unit() * 0.55),
                dx: (rng.unit() - 0.5) * 36,
                dy: (rng.unit() - 0.5) * 26,
                opacity: 0.45 + rng.unit() * 0.4,
                color: colors[(i + 1) % colors.count],
                seed: UInt64(i * 31 + seed)
            )
        }
    }

    var body: some View {
        GeometryReader { geo in
            let specs = blobs(in: geo.size)
            ZStack {
                LinearGradient(colors: [base.top, base.bottom], startPoint: .top, endPoint: .bottom)

                ForEach(specs.indices, id: \.self) { i in
                    let b = specs[i]
                    ZStack {
                        // the wash
                        WobblyCircle(seed: b.seed, wobble: 0.14, closed: true)
                            .fill(RadialGradient(colors: [b.color.opacity(b.opacity), b.color.opacity(0)],
                                                 center: .center, startRadius: 0, endRadius: b.size * 0.5))
                        // pigment pooling at the edge, like real watercolor
                        if i % 2 == 0 {
                            WobblyCircle(seed: b.seed &+ 5, wobble: 0.14)
                                .stroke(b.color.opacity(0.22), lineWidth: 3)
                                .blur(radius: 2)
                                .scaleEffect(0.82)
                        }
                    }
                    .frame(width: b.size, height: b.size * 0.82)
                    .position(x: b.x, y: b.y)
                    .offset(x: drift ? b.dx : -b.dx, y: drift ? b.dy : -b.dy)
                    .blendMode(dark ? .screen : .multiply)
                }
            }
            .blur(radius: 14)
            .drawingGroup()
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 11).repeatForever(autoreverses: true)) { drift = true }
        }
    }
}

// MARK: - Paper grain

private struct Grain: View {
    let dark: Bool

    var body: some View {
        Canvas { context, size in
            var rng = SeededRandom(seed: 9)
            let w = Double(size.width), h = Double(size.height)
            let ink = dark ? Color.white : Color(hex: 0x3A2E26)
            for _ in 0..<Int(w * h / 70) {
                let r = 0.5 + rng.unit() * 0.9
                context.fill(Path(ellipseIn: CGRect(x: rng.unit() * w, y: rng.unit() * h, width: r, height: r)),
                             with: .color(ink.opacity(0.03 + rng.unit() * 0.06)))
            }
        }
        .drawingGroup()
        .allowsHitTesting(false)
    }
}

// MARK: - Line art, moon and weather

private enum Sky {
    static func center(_ size: CGSize) -> CGPoint {
        CGPoint(x: size.width * 0.5, y: size.height * 0.52)
    }
    static func moonRadius(_ size: CGSize) -> Double { Double(size.width) * 0.12 }

    /// A circle traced by hand, as a path.
    static func wobblyRing(center c: CGPoint, radius r: Double, seed: UInt64, wobble: Double = 0.03) -> Path {
        WobblyCircle(seed: seed, wobble: wobble)
            .path(in: CGRect(x: Double(c.x) - r, y: Double(c.y) - r, width: r * 2, height: r * 2))
    }

    // tiny stars, twinkling
    static func stars(in context: inout GraphicsContext, size: CGSize, seed: Int, t: Double, ink: Color, count: Int) {
        var rng = SeededRandom(seed: UInt64(seed) &+ 404)
        let w = Double(size.width), h = Double(size.height)
        for _ in 0..<count {
            let x = rng.unit() * w, y = rng.unit() * h * 0.7
            let r = 0.6 + rng.unit() * 1.1
            let tw = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * (0.6 + rng.unit()) + rng.unit() * 6.28))
            context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                         with: .color(ink.opacity(0.45 * tw)))
        }
    }

    // the moon in today's phase, with an orbit line
    static func moon(in context: inout GraphicsContext, size: CGSize, phase: Double, t: Double, ink: Color, glow: Color) {
        let c = center(size), r = moonRadius(size)
        let cx = Double(c.x), cy = Double(c.y)

        // soft glow, breathing
        let g = r * (2.1 + 0.08 * sin(t * 0.8))
        context.fill(Path(ellipseIn: CGRect(x: cx - g, y: cy - g, width: g * 2, height: g * 2)),
                     with: .radialGradient(Gradient(colors: [glow.opacity(0.55), glow.opacity(0)]),
                                           center: c, startRadius: 0, endRadius: g))

        // orbit
        var orbit = Path()
        orbit.addEllipse(in: CGRect(x: cx - r * 2.6, y: cy - r * 0.9, width: r * 5.2, height: r * 1.8))
        context.stroke(orbit, with: .color(ink.opacity(0.22)), style: StrokeStyle(lineWidth: 0.8, dash: [2, 5]))

        // unlit disc
        context.fill(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                     with: .color(ink.opacity(0.06)))

        // lit part: outer edge on the lit side, terminator back across
        let waxing = phase < 0.5
        let side: Double = waxing ? 1 : -1
        let k = waxing ? cos(2 * .pi * phase) : -cos(2 * .pi * (phase - 0.5))
        var lit = Path()
        let steps = 48
        for i in 0...steps {
            let a = -Double.pi / 2 + Double.pi * Double(i) / Double(steps)
            let p = CGPoint(x: cx + side * r * cos(a), y: cy + r * sin(a))
            if i == 0 { lit.move(to: p) } else { lit.addLine(to: p) }
        }
        for i in stride(from: steps, through: 0, by: -1) {
            let a = -Double.pi / 2 + Double.pi * Double(i) / Double(steps)
            lit.addLine(to: CGPoint(x: cx + side * r * cos(a) * k, y: cy + r * sin(a)))
        }
        lit.closeSubpath()
        context.fill(lit, with: .linearGradient(Gradient(colors: [Color(hex: 0xFBEFD9), Color(hex: 0xF1C98E)]),
                                                startPoint: CGPoint(x: cx, y: cy - r), endPoint: CGPoint(x: cx, y: cy + r)))

        // pencil outline, drawn twice
        context.stroke(wobblyRing(center: c, radius: r, seed: 11), with: .color(ink.opacity(0.65)), lineWidth: 1)
        context.stroke(wobblyRing(center: c, radius: r * 1.03, seed: 29, wobble: 0.045),
                       with: .color(ink.opacity(0.22)), lineWidth: 0.7)
    }

    // the season's gesture, drawn around the moon
    /// `growth` (0–1) is how far through the season today is; each gesture grows with it.
    static func motif(_ motif: MomentArt.Motif, in context: inout GraphicsContext, size: CGSize,
                      t: Double, ink: Color, colors: [Color], growth: Double, seed: Int) {
        let c = center(size), r = moonRadius(size)
        let cx = Double(c.x), cy = Double(c.y)
        let line = ink.opacity(0.4)

        switch motif {
        case .ripples:
            // rings widening out from the moon, like rain on still water;
            // strong on day 1, spreading wider and quieter as bleeding ends
            let count = 6 - Int(growth * 3)
            for k in 0..<count {
                let p = (t * 0.06 + Double(k) / Double(count)).truncatingRemainder(dividingBy: 1)
                let radius = r * (1.3 + p * (2.2 + growth * 2.0))
                context.stroke(wobblyRing(center: c, radius: radius, seed: UInt64(k + 3 + seed), wobble: 0.025),
                               with: .color(ink.opacity((0.48 - growth * 0.2) * (1 - p))), lineWidth: 0.9)
            }

        case .spiral:
            // a line unfurling outward, turning slowly
            var path = Path()
            // unfurls a little more every day of spring
            let turns = 0.7 + growth * 2.6
            let maxA = turns * 2 * .pi
            let spin = t * 0.05
            let steps = 220
            for i in 0...steps {
                let a = maxA * Double(i) / Double(steps)
                let rr = r * 1.25 + a * r * 0.17
                let wob = 1 + 0.02 * sin(a * 3 + Double(seed))
                let p = CGPoint(x: cx + cos(a + spin) * rr * wob, y: cy + sin(a + spin) * rr * wob * 0.92)
                if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
            }
            context.stroke(path, with: .color(line), style: StrokeStyle(lineWidth: 1, lineCap: .round))
            // buds along the line, more of them as the season grows
            let buds = 1 + Int(growth * 5)
            for j in 1...buds {
                let a = maxA * Double(j) / (Double(buds) + 0.6)
                let rr = r * 1.25 + a * r * 0.17
                let p = CGPoint(x: cx + cos(a + spin) * rr, y: cy + sin(a + spin) * rr * 0.92)
                let s = 3.0 + Double(j) * 0.8
                context.fill(Path(ellipseIn: CGRect(x: Double(p.x) - s, y: Double(p.y) - s, width: s * 2, height: s * 2)),
                             with: .color(colors[1].opacity(0.85)))
            }

        case .rosette:
            // petals opening around the moon, fuller each day toward ovulation
            let petals = 6 + Int(growth * 6)
            let spin = t * 0.025
            let length = r * (0.9 + growth * 1.9)
            for k in 0..<petals {
                let a = Double(k) / Double(petals) * 2 * .pi + spin
                var petal = Path()
                let base = CGPoint(x: cx + cos(a) * r * 1.15, y: cy + sin(a) * r * 1.15)
                let tip = CGPoint(x: cx + cos(a) * (r * 1.15 + length), y: cy + sin(a) * (r * 1.15 + length))
                let side = length * 0.32
                let mid = CGPoint(x: (Double(base.x) + Double(tip.x)) / 2, y: (Double(base.y) + Double(tip.y)) / 2)
                let n = CGPoint(x: -sin(a), y: cos(a))
                petal.move(to: base)
                petal.addQuadCurve(to: tip, control: CGPoint(x: Double(mid.x) + Double(n.x) * side, y: Double(mid.y) + Double(n.y) * side))
                petal.addQuadCurve(to: base, control: CGPoint(x: Double(mid.x) - Double(n.x) * side, y: Double(mid.y) - Double(n.y) * side))
                context.fill(petal, with: .color(colors[k % 2 == 0 ? 2 : 1].opacity(0.28)))
                context.stroke(petal, with: .color(line), lineWidth: 0.8)
            }

        case .arcs:
            // arcs settling below the moon like a slow sunset, a little lower every day of autumn
            let arcs = 2 + Int(growth * 4)
            for k in 0..<arcs {
                let drop = 6 * sin(t * 0.3 + Double(k)) + growth * r * 1.2
                let radius = r * (1.6 + Double(k) * 0.55)
                var arc = Path()
                arc.addArc(center: CGPoint(x: cx, y: cy + r * 1.4 + drop), radius: radius,
                           startAngle: .degrees(200), endAngle: .degrees(340), clockwise: false)
                context.stroke(arc, with: .color(ink.opacity(0.36 - Double(k) * 0.05)),
                               style: StrokeStyle(lineWidth: 1, lineCap: .round))
            }

        case .crescent:
            // long orbits sweeping past, more of them as the night closes in
            let orbits = 1 + Int(growth * 3)
            for k in 0..<orbits {
                var arc = Path()
                let radius = r * (2.4 + Double(k) * 0.9)
                let start = -150.0 + 8 * sin(t * 0.15 + Double(k))
                arc.addArc(center: c, radius: radius, startAngle: .degrees(start), endAngle: .degrees(start + 110), clockwise: false)
                context.stroke(arc, with: .color(ink.opacity(0.3)),
                               style: StrokeStyle(lineWidth: 0.9, lineCap: .round, dash: k == 1 ? [2, 5] : []))
            }
        }
    }

    // drops, motes, petals, sparkle or leaves
    static func weather(_ weather: MomentArt.Weather, amount: Double, in context: inout GraphicsContext,
                        size: CGSize, t: Double, seed: Int, light: Bool) {
        guard weather != .none else { return }
        var rng = SeededRandom(seed: UInt64(seed) &+ 77)
        let w = Double(size.width), h = Double(size.height)
        let full: Int = switch weather {
        case .drops: 30
        case .motes: 26
        case .petals: 16
        case .sparkle: 22
        case .leaves: 11
        case .none: 0
        }

        let count = max(1, Int((Double(full) * amount).rounded()))
        for _ in 0..<count {
            let x0 = rng.unit() * w, y0 = rng.unit() * h
            let speed = rng.unit(), sway = rng.unit() * 6.28, size0 = rng.unit()

            switch weather {
            case .drops:
                let y = (y0 + t * (90 + speed * 60)).truncatingRemainder(dividingBy: h + 40) - 20
                var p = Path()
                p.move(to: CGPoint(x: x0, y: y))
                p.addLine(to: CGPoint(x: x0 - 1.5, y: y + 10 + size0 * 8))
                context.stroke(p, with: .color((light ? Color.white : Color(hex: 0x2A2420)).opacity(0.28)),
                               style: StrokeStyle(lineWidth: 1.1, lineCap: .round))

            case .motes:
                var y = (y0 - t * (14 + speed * 22)).truncatingRemainder(dividingBy: h + 40)
                if y < -20 { y += h + 40 }
                let x = x0 + sin(t * 0.5 + sway) * 12
                let r = 1.4 + size0 * 1.8
                context.fill(Path(ellipseIn: CGRect(x: x - r * 3, y: y - r * 3, width: r * 6, height: r * 6)),
                             with: .color(Color(hex: 0xFFE7B8).opacity(0.18)))
                context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                             with: .color(Color(hex: 0xFFF3D6).opacity(0.85)))

            case .petals, .leaves:
                let y = (y0 + t * (14 + speed * 18)).truncatingRemainder(dividingBy: h + 40) - 20
                let x = x0 + sin(t * 0.6 + sway) * 22
                let rot = t * (0.4 + speed) + sway
                let colors: [UInt32] = weather == .petals
                    ? [0xF2A9A6, 0xF6C6B8, 0xEFA65A]
                    : [0xC98A3E, 0xB4523A, 0xD9A35A]
                var g = context
                g.translateBy(x: x, y: y)
                g.rotate(by: .radians(rot))
                let lw = 7 + size0 * 6, lh = lw * 0.55
                var leaf = Path()
                leaf.move(to: CGPoint(x: -lw / 2, y: 0))
                leaf.addQuadCurve(to: CGPoint(x: lw / 2, y: 0), control: CGPoint(x: 0, y: -lh))
                leaf.addQuadCurve(to: CGPoint(x: -lw / 2, y: 0), control: CGPoint(x: 0, y: lh))
                g.fill(leaf, with: .color(Color(hex: colors[Int(size0 * 2.99)]).opacity(0.85)))

            case .sparkle:
                let tw = 0.5 + 0.5 * sin(t * (1 + speed * 2) + sway)
                let s = (2 + size0 * 4) * tw
                var star = Path()
                star.move(to: CGPoint(x: x0 - s, y: y0)); star.addLine(to: CGPoint(x: x0 + s, y: y0))
                star.move(to: CGPoint(x: x0, y: y0 - s)); star.addLine(to: CGPoint(x: x0, y: y0 + s))
                context.stroke(star, with: .color(Color(hex: 0xFFF6E2).opacity(0.85 * tw)),
                               style: StrokeStyle(lineWidth: 1, lineCap: .round))

            case .none:
                break
            }
        }
    }
}
