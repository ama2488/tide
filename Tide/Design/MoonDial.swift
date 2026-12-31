import SwiftUI

// The moon on the home page, with your cycle drawn around it as one fine
// line: a small break where each phase begins, and the phase you're in filled
// with its color, up to today. Small on the home page, and large when you look
// ahead.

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

    /// High enough to leave some sky between its ring and the page's words.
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
                guard let (from, to) = ahead.arc(of: phase) else { continue }
                let stroke = Self.brushstroke(from: from, to: to, center: center, radius: radius, width: 1.4 * scale)
                context.fill(stroke, with: .color(color(phase).opacity(0.6)))
            }

            let day = ahead.wheelDay(offset: offset)
            if let (from, to) = ahead.filled(upTo: day) {
                let paint = GraphicsContext.Shading.color(fillColor(ahead.calendar.phase(forDay: day)))
                let width: CGFloat = scale > 1 ? 5.8 : 3.6
                context.fill(Self.filling(from: from, to: to, center: center, radius: radius, width: width), with: paint)
                // a rounded end, where the brush stopped
                let end = Self.point(turn: to, center: center, radius: radius)
                context.fill(Path(ellipseIn: CGRect(x: end.x - width / 2, y: end.y - width / 2, width: width, height: width)),
                             with: paint)
            }

            // while you're on another day, a fine dash keeps today's
            // place, right where its color ended
            if offset != 0 {
                let turn = ahead.mark(ofDay: ahead.wheelDay(offset: 0))
                var dash = Path()
                dash.move(to: Self.point(turn: turn, center: center, radius: radius - 7))
                dash.addLine(to: Self.point(turn: turn, center: center, radius: radius + 7))
                context.stroke(dash, with: .color(ink.opacity(0.8)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
            }
        }
        .allowsHitTesting(false)
    }

    /// A spot on the ring. 0 is the top, going clockwise to 1.
    static func point(turn: Double, center: CGPoint, radius: CGFloat) -> CGPoint {
        let angle: Double = turn * 2 * Double.pi - Double.pi / 2
        return CGPoint(x: center.x + radius * CGFloat(cos(angle)), y: center.y + radius * CGFloat(sin(angle)))
    }

    /// One stroke of a fine brush: fuller in the middle, thin at both ends.
    static func brushstroke(from: Double, to: Double, center: CGPoint, radius: CGFloat, width: CGFloat) -> Path {
        let steps = max(12, Int((to - from) * 120))
        var outer: [CGPoint] = [], inner: [CGPoint] = []
        for i in 0...steps {
            let along = Double(i) / Double(steps)
            let turn = from + (to - from) * along
            let half = width / 2 * CGFloat(0.5 + 0.6 * sin(Double.pi * along))
            outer.append(point(turn: turn, center: center, radius: radius + half))
            inner.append(point(turn: turn, center: center, radius: radius - half))
        }
        var path = Path()
        path.addLines(outer + inner.reversed())
        path.closeSubpath()
        return path
    }

    /// The color going in: thin where the phase began, full where it's got to.
    static func filling(from: Double, to: Double, center: CGPoint, radius: CGFloat, width: CGFloat) -> Path {
        let steps = max(12, Int((to - from) * 120))
        var outer: [CGPoint] = [], inner: [CGPoint] = []
        for i in 0...steps {
            let along = Double(i) / Double(steps)
            let turn = from + (to - from) * along
            let half = width / 2 * CGFloat(0.25 + 0.75 * sin(Double.pi / 2 * along))
            outer.append(point(turn: turn, center: center, radius: radius + half))
            inner.append(point(turn: turn, center: center, radius: radius - half))
        }
        var path = Path()
        path.addLines(outer + inner.reversed())
        path.closeSubpath()
        return path
    }

    /// How far into the phase you are, in the phase's own color: light on a
    /// deep sky, and muted like the paint around it on a pale one.
    private func fillColor(_ phase: Phase) -> Color {
        switch phase {
        case .menstrual: Color(hex: deepSky ? 0xFCD3C6 : 0xB5746A)
        case .follicular: Color(hex: deepSky ? 0xC9D8B2 : 0x8A9B76)
        case .ovulatory: Color(hex: deepSky ? 0xF3D397 : 0xC79A55)
        // its sky goes from pale to deep partway through, so by day it's one
        // mauve that shows on both
        case .luteal: Color(hex: colorScheme == .dark ? 0xD2BED6 : 0xA588B0)
        }
    }

    private static let moonWhite: UInt32 = 0xFCF7EE

    private var ink: Color { Color(hex: deepSky ? Self.moonWhite : 0x4A3A3E) }

    /// Each phase's color, let down until it's only a hint: moonlit on a deep
    /// sky, a little darker on a pale one so the line still shows.
    private func color(_ phase: Phase) -> Color {
        let quiet = Self.quiet(phase)
        return Color(hex: deepSky ? PaintingState.mix(quiet, Self.moonWhite, 0.62) : PaintingState.mix(quiet, 0x5A3C46, 0.22))
    }

    private static func quiet(_ phase: Phase) -> UInt32 {
        switch phase {
        case .menstrual: 0xC98B80
        case .follicular: 0xA9B49A
        case .ovulatory: 0xE3C48C
        case .luteal: 0xA893B0
        }
    }
}
