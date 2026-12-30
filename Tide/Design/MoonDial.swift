import SwiftUI

// The moon on the home page, with your cycle drawn around it as one fine
// line: a small break where each phase begins, and a pearl on today. Small on
// the home page, and large when you look ahead.

/// Where the moon hangs on the home page, and how big it is.
enum MoonSpot {
    /// The moon's own size on the home page, and the ring's.
    static let radius: CGFloat = 40
    static let ring: CGFloat = 64
    /// How much bigger both are when you look ahead.
    static let grown: CGFloat = 1.8

    /// The horizon climbs toward ovulation, like the tide.
    static func horizon(sky: CGFloat, phase: Double) -> CGFloat {
        sky * 0.97 - 45 * CGFloat(sin(Double.pi * phase))
    }

    /// Drifts left to right through the cycle.
    static func x(width: CGFloat, phase: Double) -> CGFloat {
        width * CGFloat(0.26 + 0.48 * phase)
    }

    /// High enough for "look ahead" to fit underneath, above the page's words.
    static func home(width: CGFloat, sky: CGFloat, phase: Double) -> CGPoint {
        let low = 1 - CGFloat(sin(Double.pi * phase))
        return CGPoint(x: x(width: width, phase: phase),
                       y: horizon(sky: sky, phase: phase) - 96 - 12 * low)
    }
}

struct MoonDial: View {
    let ahead: LookAhead
    let offset: Int
    let state: PaintingState
    /// Whether the sky behind it is deep, so the line should be pale.
    let deepSky: Bool
    /// 1 on the home page, `MoonSpot.grown` when you look ahead.
    var scale: CGFloat = 1

    /// The widest anything on it reaches from the middle, at `scale` 1.
    static let reach: CGFloat = MoonSpot.ring + 8

    var body: some View {
        ZStack {
            PaintedMoon(state: state, radius: MoonSpot.radius * scale, night: colorScheme == .dark)
                .equatable()
                .frame(width: PaintedMoon.side(MoonSpot.radius * scale), height: PaintedMoon.side(MoonSpot.radius * scale))
            ring
        }
        .frame(width: Self.reach * scale * 2, height: Self.reach * scale * 2)
    }

    @Environment(\.colorScheme) private var colorScheme

    private var ring: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = MoonSpot.ring * scale
            for phase in Phase.allCases {
                let b = ahead.calendar.bounds(of: phase)
                guard b.end >= b.start else { continue }
                let from = Double(b.start - 1) / Double(ahead.length) + 0.009
                let to = Double(b.end) / Double(ahead.length) - 0.009
                guard to > from else { continue }
                // a few thin glazes that don't quite line up, like a loaded brush
                for glaze in 0..<3 {
                    let stroke = Self.brushstroke(from: from, to: to, center: center, radius: radius,
                                                  scale: scale, glaze: glaze)
                    context.fill(stroke, with: .color(color(phase).opacity(deepSky ? 0.5 : 0.42)))
                }
                // a little more pigment where the brush lifts
                let lift = Self.point(turn: to - 0.004, center: center, radius: radius)
                context.fill(circle(lift, 1.1 * scale), with: .color(color(phase).opacity(0.65)))
            }

            if offset != 0 {
                pearl(context, at: spot(ahead.wheelDay(offset: 0), center, radius), radius: 2.1 * scale)
            }
            let here = spot(ahead.wheelDay(offset: offset), center, radius)
            context.fill(circle(here, 5 * scale), with: .color(Color(hex: Self.moonWhite).opacity(0.7)))
            context.stroke(circle(here, 4.2 * scale), with: .color(ink.opacity(0.85)), lineWidth: 0.8)
            context.fill(circle(here, 2.4 * scale), with: .color(Color(hex: Self.moonWhite)))
        }
        .allowsHitTesting(false)
    }

    private func pearl(_ context: GraphicsContext, at point: CGPoint, radius: CGFloat) {
        context.fill(circle(point, radius), with: .color(Color(hex: Self.moonWhite)))
        context.stroke(circle(point, radius), with: .color(ink.opacity(0.6)), lineWidth: 0.7)
    }

    private func circle(_ center: CGPoint, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
    }

    private func spot(_ day: Int, _ center: CGPoint, _ radius: CGFloat) -> CGPoint {
        Self.point(turn: (Double(day) - 0.5) / Double(ahead.length), center: center, radius: radius)
    }

    /// A spot on the ring. 0 is the top, going clockwise to 1.
    static func point(turn: Double, center: CGPoint, radius: CGFloat) -> CGPoint {
        let angle: Double = turn * 2 * Double.pi - Double.pi / 2
        return CGPoint(x: center.x + radius * CGFloat(cos(angle)), y: center.y + radius * CGFloat(sin(angle)))
    }

    /// One stroke of a fine brush: thin at both ends, pressed harder in some
    /// places than others, and never quite a perfect circle. Each glaze wanders
    /// its own way, and the same way every time, so the line holds still.
    static func brushstroke(from: Double, to: Double, center: CGPoint, radius: CGFloat,
                            scale: CGFloat, glaze: Int) -> Path {
        let steps = max(12, Int((to - from) * 160))
        let shift = Double(glaze) * 2.1 + from * 9
        var outer: [CGPoint] = [], inner: [CGPoint] = []
        for i in 0...steps {
            let along = Double(i) / Double(steps)
            let turn = from + (to - from) * along
            let angle: Double = turn * 2 * Double.pi
            let slow: Double = sin(angle * 3 + shift) * 0.4
            let quick: Double = sin(angle * 8 + shift * 1.7) * 0.2
            let press: Double = 0.75 + 0.4 * sin(angle * 5 + shift * 2.3) + 0.2 * sin(angle * 17 + shift)
            let taper: Double = 0.3 + 0.8 * pow(max(sin(Double.pi * along), 0), 0.6)
            let drift = CGFloat(slow + quick) * scale
            let half = CGFloat(1.1 * taper * press) * scale
            outer.append(point(turn: turn, center: center, radius: radius + drift + half))
            inner.append(point(turn: turn, center: center, radius: radius + drift - half))
        }
        var path = Path()
        path.addLines(outer + inner.reversed())
        path.closeSubpath()
        return path
    }

    private static let moonWhite: UInt32 = 0xFCF7EE

    private var ink: Color { Color(hex: deepSky ? Self.moonWhite : 0x4A3A3E) }

    /// Each phase's color, let down until it's only a hint: moonlit on a deep
    /// sky, a little darker on a pale one so the line still shows.
    private func color(_ phase: Phase) -> Color {
        let quiet: UInt32 = switch phase {
        case .menstrual: 0xC98B80
        case .follicular: 0xA9B49A
        case .ovulatory: 0xE3C48C
        case .luteal: 0xA893B0
        }
        return Color(hex: deepSky ? PaintingState.mix(quiet, Self.moonWhite, 0.62) : PaintingState.mix(quiet, 0x5A3C46, 0.22))
    }
}
