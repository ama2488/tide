import SwiftUI

/// A small hand-drawn mermaid who swims at the bottom of each day's painting.
/// Tap her to dive into "today in depth".
struct MermaidButton: View {
    /// Colors for her tail and hair, taken from today's painting.
    let tail: Color
    let hair: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    ZStack {
                        Bubbles(t: t)
                            .frame(width: 30, height: 60)
                            .offset(x: -6, y: -46)
                        Mermaid(tail: tail, hair: hair)
                            .frame(width: 74, height: 88)
                            .rotationEffect(.degrees(sin(t * 0.8) * 5), anchor: .top)
                            .offset(y: sin(t * 1.1) * 4)
                    }
                    .frame(width: 84, height: 100)
                }
                Text("dive deeper")
                    .font(TideFont.label(9))
                    .tracking(1.2)
                    .foregroundStyle(Palette.soft)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("today in depth")
        .accessibilityHint("opens the detail behind today")
    }
}

/// The drawing: pencil line work with soft watercolor fills.
private struct Mermaid: View {
    let tail: Color
    let hair: Color

    var body: some View {
        Canvas { context, size in
            let sx = Double(size.width) / 100, sy = Double(size.height) / 120
            func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * sx, y: y * sy) }
            let ink = Palette.ink.opacity(0.75)
            let line = StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round)

            // tail, filled softly
            var tailShape = Path()
            tailShape.move(to: p(42, 58))
            tailShape.addCurve(to: p(70, 97), control1: p(38, 78), control2: p(52, 93))
            tailShape.addCurve(to: p(76, 88), control1: p(73, 95), control2: p(75, 91))
            tailShape.addCurve(to: p(56, 58), control1: p(64, 82), control2: p(57, 72))
            tailShape.closeSubpath()
            var wash = context
            wash.addFilter(.blur(radius: 1.2))
            wash.fill(tailShape, with: .color(tail.opacity(0.55)))

            // fluke
            var fluke = Path()
            fluke.move(to: p(70, 97))
            fluke.addCurve(to: p(97, 93), control1: p(80, 108), control2: p(94, 106))
            fluke.addCurve(to: p(76, 88), control1: p(96, 82), control2: p(84, 80))
            fluke.closeSubpath()
            wash.fill(fluke, with: .color(tail.opacity(0.45)))
            context.stroke(tailShape, with: .color(ink), style: line)
            context.stroke(fluke, with: .color(ink), style: line)

            // little scales: a few tiny arcs
            for (x, y) in [(47.0, 70.0), (53.0, 76.0), (50.0, 84.0), (58.0, 86.0), (62.0, 92.0)] {
                var arc = Path()
                arc.addArc(center: p(x, y), radius: 2.2 * sx, startAngle: .degrees(20), endAngle: .degrees(160), clockwise: false)
                context.stroke(arc, with: .color(ink.opacity(0.5)), lineWidth: 0.8)
            }

            // hair, flowing back
            var hairShape = Path()
            hairShape.move(to: p(34, 14))
            hairShape.addCurve(to: p(16, 48), control1: p(18, 14), control2: p(10, 34))
            hairShape.addCurve(to: p(32, 30), control1: p(24, 44), control2: p(28, 36))
            hairShape.addCurve(to: p(34, 14), control1: p(34, 24), control2: p(30, 18))
            hairShape.closeSubpath()
            wash.fill(hairShape, with: .color(hair.opacity(0.6)))
            var strands = Path()
            strands.move(to: p(36, 12)); strands.addCurve(to: p(14, 44), control1: p(20, 8), control2: p(10, 28))
            strands.move(to: p(33, 17)); strands.addCurve(to: p(22, 50), control1: p(22, 22), control2: p(18, 40))
            context.stroke(strands, with: .color(ink), style: line)

            // head
            context.stroke(Path(ellipseIn: CGRect(x: 32 * sx, y: 12 * sy, width: 18 * sx, height: 18 * sx)),
                           with: .color(ink), style: line)
            // a closed, content eye and a little smile
            var face = Path()
            face.move(to: p(43, 21)); face.addQuadCurve(to: p(47, 21), control: p(45, 23))
            face.move(to: p(43, 26)); face.addQuadCurve(to: p(46, 26), control: p(44.5, 27.5))
            context.stroke(face, with: .color(ink), lineWidth: 0.9)

            // body
            var torso = Path()
            torso.move(to: p(38, 31)); torso.addCurve(to: p(42, 58), control1: p(34, 42), control2: p(36, 52))
            torso.move(to: p(46, 30)); torso.addCurve(to: p(56, 58), control1: p(54, 40), control2: p(57, 50))
            context.stroke(torso, with: .color(ink), style: line)

            // arm reaching for a star
            var arm = Path()
            arm.move(to: p(48, 38)); arm.addCurve(to: p(70, 34), control1: p(56, 44), control2: p(64, 42))
            context.stroke(arm, with: .color(ink), style: line)
            var star = Path()
            star.move(to: p(76, 24)); star.addLine(to: p(76, 34))
            star.move(to: p(71, 29)); star.addLine(to: p(81, 29))
            context.stroke(star, with: .color(Color(hex: 0xE2AE52)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
        }
    }
}

/// Tiny bubbles drifting up from her.
private struct Bubbles: View {
    let t: Double

    var body: some View {
        Canvas { context, size in
            let h = Double(size.height), w = Double(size.width)
            for i in 0..<4 {
                let phase = (t * 0.35 + Double(i) * 0.25).truncatingRemainder(dividingBy: 1)
                let y = h * (1 - phase)
                let x = w * 0.5 + sin(t * 1.3 + Double(i) * 2) * 5
                let r = 1.6 + Double(i % 2) * 1.2
                let fade = phase < 0.15 ? phase / 0.15 : (1 - phase)
                context.stroke(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                               with: .color(Palette.ink.opacity(0.4 * fade)), lineWidth: 0.8)
            }
        }
    }
}
