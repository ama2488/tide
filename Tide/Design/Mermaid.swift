import SwiftUI

/// A small hand-drawn mermaid who swims at the bottom of each day's painting.
/// Tap her and she dives, with a splash, before "today in depth" opens.
/// She quietly resurfaces while the page is open.
struct MermaidButton: View {
    /// Colors for her tail and hair, taken from today's painting.
    let tail: Color
    let hair: Color
    let action: () -> Void

    @State private var diveStart: Date?
    @State private var surfaceStart: Date?

    private let diveDuration = 1.6
    private let surfaceDuration = 1.3

    var body: some View {
        WhileSeen { seen in swimmer(moving: seen) }
    }

    private func swimmer(moving: Bool) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !moving)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let d = diveAmount(at: timeline.date)
            let bob = sin(t * 1.1) * 4
            let sway = sin(t * 0.8) * 5

            VStack(spacing: 2) {
                ZStack {
                    Bubbles(t: t, burst: d)
                        .frame(width: 30, height: 60)
                        .offset(x: -6, y: -46)
                    Splash(progress: d)
                        .frame(width: 90, height: 24)
                        .offset(x: 26, y: 46)
                    Mermaid(tail: tail, hair: hair)
                        .equatable()          // she moves, but the drawing never changes
                        .frame(width: 74, height: 88)
                        // a leap up and forward, curving over head-first into the water
                        .rotationEffect(.degrees(sway * (1 - d) + 175 * d))
                        .scaleEffect(1 - 0.3 * d)
                        .offset(x: 30 * d,
                                y: bob * (1 - d) - 22 * sin(.pi * min(d * 1.15, 1)) + 72 * d * d)
                        .opacity(d < 0.62 ? 1 : 1 - (d - 0.62) / 0.38)
                }
                .frame(width: 84, height: 100)

                Text("dive deeper")
                    .font(TideFont.label(9))
                    .tracking(1.2)
                    .foregroundStyle(Palette.soft)
                    .opacity(1 - d)
            }
            .contentShape(Rectangle())
            .onTapGesture { dive() }
        }
        .accessibilityElement()
        .accessibilityLabel("today in depth")
        .accessibilityHint("opens the detail behind today")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { dive() }
    }

    /// 0 = swimming, 1 = fully under.
    private func diveAmount(at now: Date) -> Double {
        func progress(_ start: Date, _ duration: Double) -> Double {
            min(max(now.timeIntervalSince(start) / duration, 0), 1)
        }
        if let s = surfaceStart {
            let p = progress(s, surfaceDuration)
            return 1 - (1 - (1 - p) * (1 - p))          // ease out as she comes back up
        }
        if let s = diveStart {
            let p = progress(s, diveDuration)
            return p * p * (3 - 2 * p)                    // smooth in and out: a graceful arc
        }
        return 0
    }

    private func dive() {
        guard diveStart == nil else { return }
        diveStart = Date()
        DispatchQueue.main.asyncAfter(deadline: .now() + diveDuration - 0.1) {
            action()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + diveDuration + 0.6) {
            surfaceStart = Date()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + diveDuration + 0.6 + surfaceDuration + 0.1) {
            diveStart = nil
            surfaceStart = nil
        }
    }
}

/// A soft painted wave for the footer, gently moving.
struct WaveFooter: View {
    let color: Color

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let w = Double(size.width), h = Double(size.height)
                for layer in 0..<2 {
                    var wave = Path()
                    let base = h * (0.35 + Double(layer) * 0.25)
                    wave.move(to: CGPoint(x: 0, y: h))
                    for i in 0...60 {
                        let x = w * Double(i) / 60
                        let y = base + 4 * sin(Double(i) / 60 * 2 * .pi * 2 + t * (0.8 + Double(layer) * 0.3) + Double(layer))
                        wave.addLine(to: CGPoint(x: x, y: y))
                    }
                    wave.addLine(to: CGPoint(x: w, y: h))
                    wave.closeSubpath()
                    var soft = context
                    soft.addFilter(.blur(radius: 1.5))
                    soft.fill(wave, with: .color(color.opacity(layer == 0 ? 0.16 : 0.24)))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// Rings spreading on the water where she went under.
struct Splash: View {
    let progress: Double

    var body: some View {
        Canvas { context, size in
            guard progress > 0.6 else { return }
            let p = (progress - 0.6) / 0.4
            let w = Double(size.width), h = Double(size.height)
            for k in 0..<3 {
                let q = min(max(p - Double(k) * 0.15, 0), 1)
                guard q > 0 else { continue }
                let rw = w * (0.2 + 0.8 * q), rh = h * (0.25 + 0.6 * q)
                let rect = CGRect(x: (w - rw) / 2, y: (h - rh) / 2, width: rw, height: rh)
                context.stroke(Path(ellipseIn: rect), with: .color(Palette.ink.opacity(0.35 * (1 - q))), lineWidth: 0.6)
            }
        }
    }
}

/// The drawing: pencil line work with soft watercolor fills.
struct Mermaid: View, Equatable {
    let tail: Color
    let hair: Color

    var body: some View {
        Canvas { context, size in
            let sx = Double(size.width) / 100, sy = Double(size.height) / 120
            func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * sx, y: y * sy) }
            let ink = Palette.ink.opacity(0.75)
            let line = StrokeStyle(lineWidth: 0.75, lineCap: .round, lineJoin: .round)
            var wash = context
            wash.addFilter(.blur(radius: 1.2))

            // her face stays see-through: hair is cut away around the head
            let head = Path(ellipseIn: CGRect(x: 35.5 * sx, y: 20 * sy - 8.5 * sx, width: 17 * sx, height: 17 * sx))
            var behindHead = context
            behindHead.clip(to: head, options: .inverse)
            var hairWash = behindHead
            hairWash.addFilter(.blur(radius: 1.2))

            // hair behind the head, falling over the shoulder
            var hairShape = Path()
            hairShape.move(to: p(44, 11))
            hairShape.addCurve(to: p(27, 28), control1: p(32, 8), control2: p(26, 18))
            hairShape.addCurve(to: p(24, 54), control1: p(27, 38), control2: p(22, 46))
            hairShape.addCurve(to: p(34, 34), control1: p(30, 50), control2: p(33, 42))
            hairShape.addCurve(to: p(50, 20), control1: p(36, 26), control2: p(42, 22))
            hairShape.addCurve(to: p(44, 11), control1: p(50, 14), control2: p(48, 12))
            hairShape.closeSubpath()
            hairWash.fill(hairShape, with: .color(hair.opacity(0.6)))
            var strands = Path()
            strands.move(to: p(45, 11))
            strands.addCurve(to: p(27, 29), control1: p(33, 8), control2: p(26, 18))
            strands.addCurve(to: p(24, 54), control1: p(27, 38), control2: p(22, 46))
            strands.move(to: p(40, 13))
            strands.addCurve(to: p(31, 36), control1: p(33, 18), control2: p(33, 28))
            strands.addCurve(to: p(27, 50), control1: p(30, 42), control2: p(28, 47))
            behindHead.stroke(strands, with: .color(ink), style: line)

            // tail: soft fill, with the two sides drawn (no line across the waist)
            var tailShape = Path()
            tailShape.move(to: p(40, 56))
            tailShape.addCurve(to: p(66, 94), control1: p(38, 72), control2: p(50, 86))
            tailShape.addCurve(to: p(74, 91), control1: p(70, 95), control2: p(73, 93))
            tailShape.addCurve(to: p(56, 56), control1: p(66, 84), control2: p(58, 72))
            tailShape.closeSubpath()
            wash.fill(tailShape, with: .color(tail.opacity(0.55)))
            var tailSides = Path()
            tailSides.move(to: p(40, 56)); tailSides.addCurve(to: p(66, 94), control1: p(38, 72), control2: p(50, 86))
            tailSides.move(to: p(56, 56)); tailSides.addCurve(to: p(74, 91), control1: p(58, 72), control2: p(66, 84))
            context.stroke(tailSides, with: .color(ink), style: line)

            // fluke: two lobes
            var lobeA = Path()
            lobeA.move(to: p(70, 93))
            lobeA.addCurve(to: p(72, 112), control1: p(66, 100), control2: p(66, 108))
            lobeA.addCurve(to: p(70, 93), control1: p(74, 106), control2: p(76, 100))
            lobeA.closeSubpath()
            var lobeB = Path()
            lobeB.move(to: p(70, 93))
            lobeB.addCurve(to: p(92, 103), control1: p(78, 92), control2: p(88, 96))
            lobeB.addCurve(to: p(70, 93), control1: p(84, 102), control2: p(77, 99))
            lobeB.closeSubpath()
            for lobe in [lobeA, lobeB] {
                wash.fill(lobe, with: .color(tail.opacity(0.5)))
                context.stroke(lobe, with: .color(ink), style: line)
            }

            // scales
            for (x, y) in [(47.0, 66.0), (53.0, 72.0), (50.0, 79.0), (58.0, 82.0), (63.0, 88.0)] {
                var arc = Path()
                arc.addArc(center: p(x, y), radius: 2 * sx, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
                context.stroke(arc, with: .color(ink.opacity(0.45)), lineWidth: 0.55)
            }

            // head: just a line, the painting shows through
            context.stroke(head, with: .color(ink), style: line)
            var face = Path()
            face.move(to: p(45.5, 20)); face.addQuadCurve(to: p(49.5, 20), control: p(47.5, 22))   // closed, content eye
            face.move(to: p(46, 25)); face.addQuadCurve(to: p(49, 25), control: p(47.5, 26.5))     // smile
            context.stroke(face, with: .color(ink), lineWidth: 0.6)
            var blush = Path()
            blush.move(to: p(50, 23)); blush.addQuadCurve(to: p(50, 24.4), control: p(51.2, 23.6))
            context.stroke(blush, with: .color(Color(hex: 0xD97F7F).opacity(0.6)), lineWidth: 0.8)

            // body and a little shell top
            var torso = Path()
            torso.move(to: p(40, 29)); torso.addCurve(to: p(40, 56), control1: p(37, 38), control2: p(37, 48))
            torso.move(to: p(48, 28)); torso.addCurve(to: p(56, 56), control1: p(54, 36), control2: p(57, 46))
            context.stroke(torso, with: .color(ink), style: line)
            var shells = Path()
            shells.addArc(center: p(45, 38), radius: 3 * sx, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
            shells.move(to: p(48, 38))
            shells.addArc(center: p(51, 38), radius: 3 * sx, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
            context.stroke(shells, with: .color(ink), lineWidth: 0.6)

            // arm reaching up for a star
            var arm = Path()
            arm.move(to: p(50, 32)); arm.addCurve(to: p(68, 22), control1: p(58, 32), control2: p(64, 28))
            context.stroke(arm, with: .color(ink), style: line)
            var star = Path()
            star.move(to: p(73, 13)); star.addLine(to: p(73, 22))
            star.move(to: p(68.5, 17.5)); star.addLine(to: p(77.5, 17.5))
            context.stroke(star, with: .color(Color(hex: 0xE2AE52)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))
        }
    }
}

/// Tiny bubbles drifting up from her.
struct Bubbles: View {
    let t: Double
    /// 0–1: extra bubbles as she dives.
    var burst: Double = 0

    var body: some View {
        Canvas { context, size in
            let h = Double(size.height), w = Double(size.width)
            let count = 4 + Int(burst * 6)
            for i in 0..<count {
                let phase = (t * (0.35 + burst * 0.5) + Double(i) / Double(count)).truncatingRemainder(dividingBy: 1)
                let y = h * (1 - phase)
                let x = w * 0.5 + sin(t * 1.3 + Double(i) * 2) * 5
                let r = 1.6 + Double(i % 2) * 1.2
                let fade = phase < 0.15 ? phase / 0.15 : (1 - phase)
                context.stroke(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                               with: .color(Palette.ink.opacity(0.4 * fade)), lineWidth: 0.55)
            }
        }
    }
}
