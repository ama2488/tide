import SwiftUI

// The pop-ups come in like the tide: a wavy paper edge with two swells behind
// it, in the colors of the day's painting.

/// One wave line. `level` and `height` are in points from the top of the pop-up.
struct Swell {
    let level: Double
    let height: Double
    /// How many waves fit across the screen.
    let waves: Double
    /// Where along the wave the left edge starts, in radians.
    let start: Double

    static let far = Swell(level: 11, height: 8, waves: 1.7, start: 2.6)
    static let near = Swell(level: 27, height: 8, waves: 1.9, start: 4.9)
    static let paper = Swell(level: 43, height: 7, waves: 2.1, start: 0.4)

    /// The strip along the top that belongs to the waves. Below it, it's all paper.
    static let band: Double = 52

    /// The wave's height at a point, where `x` runs from 0 to 1 across the screen.
    /// The crests lean a little, the way real ones do.
    func y(at x: Double, drift: Double = 0) -> Double {
        let t = x * waves * 2 * Double.pi + start + drift
        let lean = sin(t + 0.38 * sin(t))
        let uneven = 0.22 * sin(t * 0.5 + start)
        return level - height * (lean + uneven)
    }

    func line(width: Double, drift: Double = 0) -> Path {
        var path = Path()
        for i in 0...90 {
            let x = Double(i) / 90
            let point = CGPoint(x: x * width, y: y(at: x, drift: drift))
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }

    /// Everything under the line, down to `bottom`.
    func water(width: Double, bottom: Double, drift: Double = 0) -> Path {
        var path = line(width: width, drift: drift)
        path.addLine(to: CGPoint(x: width, y: bottom))
        path.addLine(to: CGPoint(x: 0, y: bottom))
        path.closeSubpath()
        return path
    }
}

/// A sheet of paper with a wave for a top edge.
private struct PaperEdge: Shape {
    func path(in rect: CGRect) -> Path {
        Swell.paper.water(width: Double(rect.width), bottom: Double(rect.height))
            .offsetBy(dx: rect.minX, dy: rect.minY)
    }
}

/// The two swells behind the paper, drifting slowly.
private struct SwellsBehind: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let far: Color
    let near: Color
    let foam: Color
    let night: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: reduceMotion)) { timeline in
            let t = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let w = Double(size.width), h = Double(size.height)
                context.fill(Swell.far.water(width: w, bottom: h, drift: t * 0.22), with: .color(far))
                context.stroke(Swell.far.line(width: w, drift: t * 0.22),
                               with: .color(foam.opacity(night ? 0.25 : 0.45)), lineWidth: 1.6)
                context.fill(Swell.near.water(width: w, bottom: h, drift: t * 0.32), with: .color(near))
                context.stroke(Swell.near.line(width: w, drift: t * 0.32),
                               with: .color(foam.opacity(night ? 0.3 : 0.6)), lineWidth: 1.6)
            }
        }
        .frame(height: CGFloat(Swell.band))
    }
}

/// The whole background of a pop-up: swells, then paper.
private struct TidePaper: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let night = colorScheme == .dark
        ZStack(alignment: .top) {
            if let state = SheetPaint.state {
                let sea = state.swells(night: night)
                SwellsBehind(far: Color(hex: sea.far), near: Color(hex: sea.near),
                             foam: Color(hex: night ? 0xEFE8DB : 0xFFFDF6), night: night)
            }
            PaperBackground().clipShape(PaperEdge())
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension View {
    /// Shows this sheet as a pop-up with the tide along its top edge. The
    /// waves draw the paper too, so the page itself needs no background.
    func tidePopUp(_ detents: Set<PresentationDetent> = [.medium, .large]) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.top, CGFloat(Swell.band))
            .background { TidePaper() }
            .presentationDetents(detents)
            .presentationBackground(.clear)
            .presentationCornerRadius(0)
            .presentationDragIndicator(.hidden)
    }
}
