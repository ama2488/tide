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
            var wash = context
            wash.addFilter(.blur(radius: 1.2))

            // hair behind the head, falling over the shoulder
            var hairShape = Path()
            hairShape.move(to: p(44, 11))
            hairShape.addCurve(to: p(27, 28), control1: p(32, 8), control2: p(26, 18))
            hairShape.addCurve(to: p(24, 54), control1: p(27, 38), control2: p(22, 46))
            hairShape.addCurve(to: p(34, 34), control1: p(30, 50), control2: p(33, 42))
            hairShape.addCurve(to: p(50, 20), control1: p(36, 26), control2: p(42, 22))
            hairShape.addCurve(to: p(44, 11), control1: p(50, 14), control2: p(48, 12))
            hairShape.closeSubpath()
            wash.fill(hairShape, with: .color(hair.opacity(0.6)))
            var strands = Path()
            strands.move(to: p(45, 11))
            strands.addCurve(to: p(27, 29), control1: p(33, 8), control2: p(26, 18))
            strands.addCurve(to: p(24, 54), control1: p(27, 38), control2: p(22, 46))
            strands.move(to: p(40, 13))
            strands.addCurve(to: p(31, 36), control1: p(33, 18), control2: p(33, 28))
            strands.addCurve(to: p(27, 50), control1: p(30, 42), control2: p(28, 47))
            context.stroke(strands, with: .color(ink), style: line)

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
                context.stroke(arc, with: .color(ink.opacity(0.45)), lineWidth: 0.8)
            }

            // head, over the hair
            let head = Path(ellipseIn: CGRect(x: 35.5 * sx, y: 20 * sy - 8.5 * sx, width: 17 * sx, height: 17 * sx))
            context.fill(head, with: .color(Palette.paper))
            context.stroke(head, with: .color(ink), style: line)
            var face = Path()
            face.move(to: p(45.5, 20)); face.addQuadCurve(to: p(49.5, 20), control: p(47.5, 22))   // closed, content eye
            face.move(to: p(46, 25)); face.addQuadCurve(to: p(49, 25), control: p(47.5, 26.5))     // smile
            context.stroke(face, with: .color(ink), lineWidth: 0.9)
            var blush = Path()
            blush.move(to: p(50, 23)); blush.addQuadCurve(to: p(50, 24.4), control: p(51.2, 23.6))
            context.stroke(blush, with: .color(Color(hex: 0xD97F7F).opacity(0.6)), lineWidth: 1)

            // body and a little shell top
            var torso = Path()
            torso.move(to: p(40, 29)); torso.addCurve(to: p(40, 56), control1: p(37, 38), control2: p(37, 48))
            torso.move(to: p(48, 28)); torso.addCurve(to: p(56, 56), control1: p(54, 36), control2: p(57, 46))
            context.stroke(torso, with: .color(ink), style: line)
            var shells = Path()
            shells.addArc(center: p(45, 38), radius: 3 * sx, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
            shells.move(to: p(48, 38))
            shells.addArc(center: p(51, 38), radius: 3 * sx, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
            context.stroke(shells, with: .color(ink), lineWidth: 0.9)

            // arm reaching up for a star
            var arm = Path()
            arm.move(to: p(50, 32)); arm.addCurve(to: p(68, 22), control1: p(58, 32), control2: p(64, 28))
            context.stroke(arm, with: .color(ink), style: line)
            var star = Path()
            star.move(to: p(73, 13)); star.addLine(to: p(73, 22))
            star.move(to: p(68.5, 17.5)); star.addLine(to: p(77.5, 17.5))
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
