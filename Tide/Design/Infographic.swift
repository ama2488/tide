import SwiftUI

// Three readings for the day. Each is a small hand-drawn graphic with a label,
// and each opens a fuller explanation when tapped.

/// Energy as a tide gauge: water level rises and falls with the cycle.
struct TideGauge: View {
    let level: Double
    var color: Color = Color(hex: 0x7FA3A8)

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let d = Double(min(size.width, size.height)) - 6
                let rect = CGRect(x: (Double(size.width) - d) / 2, y: (Double(size.height) - d) / 2, width: d, height: d)
                let circle = Path(ellipseIn: rect)

                context.fill(circle, with: .color(color.opacity(0.08)))

                // water with a moving wave
                var water = Path()
                let top = Double(rect.maxY) - level * d
                water.move(to: CGPoint(x: rect.minX, y: rect.maxY))
                for i in 0...40 {
                    let x = Double(rect.minX) + d * Double(i) / 40
                    let y = top + 3.5 * sin(Double(i) / 40 * 2 * .pi * 1.5 + t * 1.6)
                    water.addLine(to: CGPoint(x: x, y: y))
                }
                water.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
                water.closeSubpath()
                var clipped = context
                clipped.clip(to: circle)
                clipped.fill(water, with: .color(color.opacity(0.55)))

                // scale ticks: low, mid, high
                for (i, mark) in [0.0, 0.5, 1.0].enumerated() {
                    let y = Double(rect.maxY) - mark * d * 0.86 - d * 0.07
                    var tick = Path()
                    tick.move(to: CGPoint(x: Double(rect.maxX) - 7, y: y))
                    tick.addLine(to: CGPoint(x: Double(rect.maxX) - (i == 1 ? 2 : 0), y: y))
                    context.stroke(tick, with: .color(Palette.ink.opacity(0.35)), lineWidth: 0.8)
                }

                context.stroke(WobblyCircle(seed: 5, wobble: 0.03).path(in: rect),
                               with: .color(Palette.ink.opacity(0.6)), lineWidth: 1)
            }
        }
        .accessibilityLabel("energy \(Int(level * 100)) percent")
    }
}

/// Attention: a dot on an arc from outward to inward.
struct AttentionDial: View {
    /// 0 = outward, 1 = inward
    let value: Double
    let color: Color

    var body: some View {
        Canvas { context, size in
            let w = Double(size.width), h = Double(size.height)
            let c = CGPoint(x: w / 2, y: h * 0.66)
            let r = w * 0.36

            var arc = Path()
            arc.addArc(center: c, radius: r, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
            context.stroke(arc, with: .color(Palette.ink.opacity(0.3)), style: StrokeStyle(lineWidth: 1, dash: [2, 4]))

            // ticks at the ends and middle
            for a in [180.0, 270.0, 360.0] {
                let rad = a * .pi / 180
                var tick = Path()
                tick.move(to: CGPoint(x: Double(c.x) + cos(rad) * (r - 4), y: Double(c.y) + sin(rad) * (r - 4)))
                tick.addLine(to: CGPoint(x: Double(c.x) + cos(rad) * (r + 4), y: Double(c.y) + sin(rad) * (r + 4)))
                context.stroke(tick, with: .color(Palette.ink.opacity(0.35)), lineWidth: 0.8)
            }

            let a = Double.pi * (1 + value)
            let p = CGPoint(x: Double(c.x) + cos(a) * r, y: Double(c.y) + sin(a) * r)
            let dot = CGRect(x: Double(p.x) - 9, y: Double(p.y) - 9, width: 18, height: 18)
            context.fill(WobblyCircle(seed: 8, wobble: 0.1, closed: true).path(in: dot), with: .color(color.opacity(0.75)))
            context.stroke(WobblyCircle(seed: 9, wobble: 0.1).path(in: dot), with: .color(Palette.ink.opacity(0.55)), lineWidth: 1)

            context.draw(Text("out").font(TideFont.label(9)).foregroundStyle(Palette.soft),
                         at: CGPoint(x: Double(c.x) - r, y: Double(c.y) + 12))
            context.draw(Text("in").font(TideFont.label(9)).foregroundStyle(Palette.soft),
                         at: CGPoint(x: Double(c.x) + r, y: Double(c.y) + 12))
        }
        .accessibilityLabel(value > 0.5 ? "attention turned inward" : "attention turned outward")
    }
}

/// Where today sits on the estrogen (solid) and progesterone (dashed) curves.
struct HormoneMini: View {
    let calendar: CycleCalendar
    let day: Int
    let color: Color

    var body: some View {
        Canvas { context, size in
            let w = Double(size.width), h = Double(size.height)
            let left = 6.0, right = w - 6, top = 10.0, bottom = h - 18
            let length = Double(calendar.cycleLength)
            let ovX = (Double(calendar.ovulationDay) - 0.5) / length
            let lutMid = ovX + (1 - ovX) * 0.5, lutW = (1 - ovX) * 0.26

            func g(_ x: Double, _ m: Double, _ s: Double) -> Double { exp(-((x - m) * (x - m)) / (2 * s * s)) }
            func estrogen(_ x: Double) -> Double { 0.1 + 0.8 * g(x, ovX - 0.03, 0.075) + 0.3 * g(x, lutMid, lutW) }
            func progesterone(_ x: Double) -> Double { 0.05 + 0.8 * g(x, lutMid, lutW) }
            func point(_ x: Double, _ v: Double) -> CGPoint {
                CGPoint(x: left + x * (right - left), y: bottom - v * (bottom - top))
            }
            func curve(_ f: (Double) -> Double) -> Path {
                var p = Path()
                for i in 0...48 {
                    let x = Double(i) / 48
                    if i == 0 { p.move(to: point(x, f(x))) } else { p.addLine(to: point(x, f(x))) }
                }
                return p
            }

            // phase band
            for d in 1...calendar.cycleLength {
                let x0 = left + Double(d - 1) / length * (right - left)
                context.fill(Path(CGRect(x: x0, y: bottom + 6, width: (right - left) / length + 0.4, height: 3)),
                             with: .color(calendar.phase(forDay: d).color.opacity(0.7)))
            }

            context.stroke(curve(estrogen), with: .color(Palette.ink.opacity(0.6)), lineWidth: 1.1)
            context.stroke(curve(progesterone), with: .color(Palette.ink.opacity(0.45)),
                           style: StrokeStyle(lineWidth: 1, dash: [3, 3]))

            let x = (Double(min(day, calendar.cycleLength)) - 0.5) / length
            let v = max(estrogen(x), progesterone(x))
            let p = point(x, v)
            var line = Path()
            line.move(to: CGPoint(x: p.x, y: top - 4))
            line.addLine(to: CGPoint(x: p.x, y: bottom + 4))
            context.stroke(line, with: .color(color.opacity(0.6)), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
            context.fill(Path(ellipseIn: CGRect(x: Double(p.x) - 9, y: Double(p.y) - 9, width: 18, height: 18)),
                         with: .color(color.opacity(0.35)))
            context.fill(Path(ellipseIn: CGRect(x: Double(p.x) - 3.5, y: Double(p.y) - 3.5, width: 7, height: 7)),
                         with: .color(Palette.ink))
        }
        .accessibilityLabel("hormone curve, day \(day)")
    }
}

/// One reading: graphic, today's value, and what it measures. Tap for more.
struct ReadingTile<Graphic: View>: View {
    let title: String
    let value: String
    let action: () -> Void
    @ViewBuilder let graphic: Graphic

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                graphic
                    .frame(width: 92, height: 92)
                Text(value)
                    .font(TideFont.body(15))
                    .italic()
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Eyebrow(title)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }
}

/// A larger look at one reading, with the explanation.
struct ReadingSheet<Graphic: View>: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let value: String
    let explanation: String
    let scale: String
    let accent: Color
    @ViewBuilder let graphic: Graphic

    var body: some View {
        ZStack {
            PaperBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 28) {
                    SheetHeader(title: title) { dismiss() }

                    graphic
                        .frame(width: 180, height: 180)
                        .frame(maxWidth: .infinity)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(value)
                            .font(TideFont.display(32))
                            .italic()
                        Eyebrow(scale)
                    }

                    WobblyLine(seed: 4, amplitude: 1)
                        .stroke(accent, lineWidth: 1.5)
                        .frame(width: 64, height: 4)

                    Prose(title: "today", text: explanation)
                }
                .padding(28)
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Palette.paper)
        .presentationCornerRadius(28)
        .presentationDragIndicator(.visible)
    }
}
