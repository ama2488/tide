import SwiftUI

// The pop-ups come in like the tide: a soft paper edge with two swells painted
// behind it, in the colors of the day's painting. Each swell is a few sheer
// washes laid a little apart, so the color bleeds and pools like watercolor.

/// One wave line. `level` and `height` are in points from the top of the pop-up.
struct Swell {
    let level: Double
    let height: Double
    /// How many waves fit across the screen.
    let waves: Double
    /// Where along the wave the left edge starts, in radians.
    let start: Double

    static let far = Swell(level: 17, height: 6, waves: 1.45, start: 2.6)
    static let near = Swell(level: 29, height: 6, waves: 1.6, start: 4.9)
    static let paper = Swell(level: 43, height: 5, waves: 1.75, start: 0.4)

    /// The strip along the top that belongs to the waves. Below it, it's all paper.
    static let band: Double = 52
    /// How many washes make up one swell. The middle one sits on the wave itself.
    static let washes = 5

    /// The height of one wash at a point, where `x` runs from 0 to 1 across the screen.
    func y(at x: Double, drift: Double = 0, wash: Int = 2) -> Double {
        let k = Double(wash)
        let t = x * waves * 2 * Double.pi + start + drift + k * 0.22
        let roll = sin(t + 0.25 * sin(t)) + 0.22 * sin(t * 0.5 + start)
        // the small waver of a hand-held brush
        let brush = 0.4 * sin(t * 3.3 + k * 2.1) + 0.14 * sin(t * 9.7 + k * 4.4)
        return level + (k - 2) * 2.3 - height * roll - brush
    }

    /// Runs a little past both sides, so softening the edge doesn't fade the ends.
    func line(width: Double, drift: Double = 0, wash: Int = 2) -> Path {
        var path = Path()
        for i in 0...110 {
            let x = -0.05 + 1.1 * Double(i) / 110
            let point = CGPoint(x: x * width, y: y(at: x, drift: drift, wash: wash))
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }

    /// Everything under the line, and a little past `bottom`.
    func water(width: Double, bottom: Double, drift: Double = 0, wash: Int = 2) -> Path {
        var path = line(width: width, drift: drift, wash: wash)
        path.addLine(to: CGPoint(x: width * 1.05, y: bottom + 40))
        path.addLine(to: CGPoint(x: width * -0.05, y: bottom + 40))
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

    /// How strong the pigment is along a wash: it pools in places and thins in others.
    private static let pigment: [Double] = [0.30, 0.10, 0.24, 0.07, 0.19]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: reduceMotion)) { timeline in
            let t = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                paint(Swell.far, color: far, drift: t * 0.14, in: context, size: size)
                paint(Swell.near, color: near, drift: t * 0.2, in: context, size: size)

                // the tooth of the paper, showing through the paint
                var grain = context
                grain.clip(to: Swell.far.water(width: Double(size.width), bottom: Double(size.height), drift: t * 0.14))
                let all = Path(CGRect(origin: .zero, size: size))
                for _ in 0..<2 {
                    grain.fill(all, with: .tiledImage(PaperGrain.image, sourceRect: CGRect(x: 0, y: 0, width: 1, height: 1), scale: 1))
                }
            }
        }
        // reaches a little under the paper, so its soft edge has paint behind it
        .frame(height: CGFloat(Swell.band) + 14)
    }

    private func paint(_ swell: Swell, color: Color, drift: Double, in context: GraphicsContext, size: CGSize) {
        let w = Double(size.width), h = Double(size.height)
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 3.5))
            for wash in 0..<Swell.washes {
                let colors = (0..<5).map { color.opacity(Self.pigment[($0 * 2 + wash) % 5]) }
                layer.fill(swell.water(width: w, bottom: h, drift: drift, wash: wash),
                           with: .linearGradient(Gradient(colors: colors), startPoint: .zero,
                                                 endPoint: CGPoint(x: w, y: 0)))
            }
        }
    }
}

/// The whole background of a pop-up: swells, then paper.
private struct TidePaper: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack(alignment: .top) {
            if let state = SheetPaint.state {
                let sea = state.swells(night: colorScheme == .dark)
                SwellsBehind(far: Color(hex: sea.far), near: Color(hex: sea.near))
            }
            PaperBackground().mask { PaperEdge().fill(Color.black).blur(radius: 5) }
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
