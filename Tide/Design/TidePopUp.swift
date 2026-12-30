import SwiftUI

// The pop-ups come in like the tide: three waves of watercolor along the top
// of the paper, in the day's colors. They're painted the way the skies are:
// flat, see-through washes with a slightly unsteady edge, darker where they
// cross, watery in some places and full of pigment in others. No blur, no
// outlines, and they hold still, because a painting does.

/// Every brush mark of the waves, worked out from the day so it's always the
/// same painting. Measured in points from the top left of the pop-up.
struct TidePainting {
    struct Mark {
        let path: Path
        let alpha: Double
    }

    /// One wave. `body` is laid down again and again, then `lifts` take paint
    /// off, `pools` add more, and `specks` let the paper's tooth show.
    struct Wash {
        let outline: Path
        var body: [Mark] = []
        var lifts: [Mark] = []
        var pools: [Mark] = []
        var specks: [Mark] = []
    }

    /// Where the words start. The waves are above this, and thin out below it.
    static let band: Double = 58
    /// Where the close button's tap area starts, so the word itself sits
    /// below the lowest wave.
    static let dry: Double = 90
    /// The torn top of the paper stays above this line.
    static let edgeDepth: Double = 60
    /// How far down any paint reaches.
    static let depth: Double = 150

    /// The top edge of the paper, before the brush shakes.
    private(set) var top: [CGPoint] = []
    private(set) var edge: [Mark] = []
    /// A quieter stretch of paper for the waves to sit on.
    private(set) var bare: [Mark] = []
    /// Back to front.
    private(set) var washes: [Wash] = []

    private let width: Double
    private var rng: SeededRandom

    init(seed: Int, width: Double) {
        self.width = max(width, 1)
        rng = SeededRandom(seed: UInt64(max(seed, 0)) &* 6361 &+ 41)

        top = wobble(line(level: 27, height: 7.5, waves: 1.35), by: 0.04)
        for _ in 0..<16 {
            let bottom = [CGPoint(x: -24, y: Self.edgeDepth + 40), CGPoint(x: self.width + 24, y: Self.edgeDepth + 40)]
            edge.append(Mark(path: Self.shape(shake(top, 1.6), bottom), alpha: 0.2))
        }
        for k in 0..<12 {
            let above = [CGPoint(x: -24, y: -5), CGPoint(x: self.width + 24, y: -5)]
            let below = line(level: 64 + Double(k) * 2.6, height: 5, waves: 1.1, start: 1)
            bare.append(Mark(path: Self.shape(above, below), alpha: 0.14))
        }
        let first = top.map { CGPoint(x: $0.x, y: $0.y - 0.6) }
        washes.append(wash(along: first, depth: 24))
        let second = wobble(line(level: 43, height: 6.5, waves: 1.6), by: 0.04)
        washes.append(wash(along: second, depth: 23))
        let third = wobble(line(level: 59, height: 5.5, waves: 1.35), by: 0.04)
        washes.append(wash(along: third, depth: 24))
    }

    // MARK: the hand

    /// A bell-curve random number, clamped so no edge shoots off.
    private mutating func gauss() -> Double {
        let u = max(rng.unit(), 1e-9), v = rng.unit()
        return min(max(sqrt(-2 * log(u)) * cos(2 * Double.pi * v), -2), 2)
    }

    /// A wave, running a little past both sides of the page.
    private mutating func line(level: Double, height: Double, waves: Double, start: Double? = nil) -> [CGPoint] {
        let begin: Double
        if let start { begin = start } else { begin = rng.unit() * 2 * Double.pi }
        var points: [CGPoint] = []
        for i in 0..<15 {
            let along = Double(i) / 14
            let t = along * waves * 2 * Double.pi + begin
            let roll = sin(t) + 0.3 * sin(t * 0.5 + begin)
            let y = level - height * roll + gauss() * 0.7
            points.append(CGPoint(x: -24 + along * (width + 48), y: y))
        }
        return points
    }

    /// Adds a point between every two, nudged a little off the line.
    private mutating func wobble(_ points: [CGPoint], by amount: Double) -> [CGPoint] {
        var out: [CGPoint] = []
        for i in points.indices {
            let a = points[i]
            out.append(a)
            guard i + 1 < points.count else { break }
            let b = points[i + 1]
            let reach = Double(hypot(b.x - a.x, b.y - a.y)) * amount
            let x = Double(a.x + b.x) / 2 + gauss() * reach * 0.5
            let y = Double(a.y + b.y) / 2 + gauss() * reach
            out.append(CGPoint(x: x, y: y))
        }
        return out
    }

    /// One more pass of the brush: the whole line drifts a little, and bends a little.
    private mutating func shake(_ points: [CGPoint], _ size: Double) -> [CGPoint] {
        let drift = gauss() * size * 0.6
        let bend = gauss() * size * 0.6
        let from = rng.unit() * 2 * Double.pi
        let bends = 1 + rng.unit() * 2.5
        var out: [CGPoint] = []
        for p in points {
            let curve = bend * sin(Double(p.x) / width * 2 * Double.pi * bends + from)
            let y = Double(p.y) + drift + curve + gauss() * size * 0.14
            out.append(CGPoint(x: Double(p.x), y: y))
        }
        return out
    }

    // MARK: the paint

    private mutating func wash(along upper: [CGPoint], depth: Double) -> Wash {
        let from = -0.2 + rng.unit() * 0.3
        let length = 0.85 + rng.unit() * 0.5
        var lower: [CGPoint] = []
        for i in stride(from: 0, to: upper.count, by: 4) {
            let p = upper[i]
            let along = min(max((Double(p.x) / width - from) / length, 0), 1)
            let reach = depth * (0.55 + 0.45 * sin(Double.pi * along))
            lower.append(CGPoint(x: Double(p.x), y: Double(p.y) + reach + gauss() * depth * 0.07))
        }
        lower = wobble(lower, by: 0.06)

        var wash = Wash(outline: Self.shape(upper, lower))
        for _ in 0..<14 {
            let over = shake(upper, 1.6)
            let under = shake(lower, 3.4)
            wash.body.append(Mark(path: Self.shape(over, under), alpha: 0.075))
        }
        for _ in 0..<4 {
            wash.lifts += blot(near: upper, down: depth * 0.35, spread: depth * 0.6, alpha: 0.045)
        }
        for _ in 0..<3 {
            // fainter than the lifts, as it only lands where there's paint already
            wash.pools += blot(near: upper, down: depth * 0.3, spread: depth * 0.3, alpha: 0.024)
        }
        wash.specks = specks(along: upper, depth: depth)
        return wash
    }

    /// The wave's height at a place from 0 to 1 along it.
    private func point(on points: [CGPoint], at place: Double) -> CGPoint {
        points[min(Int(place * Double(points.count - 1)), points.count - 1)]
    }

    /// A long, soft-cornered puddle, in a few passes that don't quite line up.
    private mutating func blot(near upper: [CGPoint], down: Double, spread: Double, alpha: Double) -> [Mark] {
        let p = point(on: upper, at: rng.unit())
        let cx = Double(p.x)
        let cy = Double(p.y) + down + rng.unit() * spread
        let rx = 44 + rng.unit() * 60
        let ry = 4 + rng.unit() * 6
        let turn = rng.unit() * 2 * Double.pi
        var marks: [Mark] = []
        for _ in 0..<9 {
            let grow = 0.82 + rng.unit() * 0.36
            var ring: [CGPoint] = []
            for i in 0..<14 {
                let t = Double(i) / 14 * 2 * Double.pi
                let lump = 1 + 0.22 * sin(2 * t + turn) + 0.12 * sin(3 * t + 2 * turn)
                let x = cx + cos(t) * rx * lump * grow + gauss() * 1.2
                let y = cy + sin(t) * ry * lump * grow + gauss() * 0.5
                ring.append(CGPoint(x: x, y: y))
            }
            marks.append(Mark(path: Self.puddle(ring), alpha: alpha))
        }
        return marks
    }

    /// Tiny flecks where pigment skipped the paper, gathered by strength so
    /// thousands of them are only a few shapes to draw.
    private mutating func specks(along upper: [CGPoint], depth: Double) -> [Mark] {
        let shades = 5
        var paths = [Path](repeating: Path(), count: shades)
        for _ in 0..<2600 {
            let x = rng.unit() * width
            let shade = min(Int(rng.unit() * Double(shades)), shades - 1)
            let y = Double(point(on: upper, at: min(x / width, 0.999)).y) - 3 + rng.unit() * depth * 1.2
            let r = 0.3 + rng.unit() * 0.55
            paths[shade].addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
        }
        return paths.enumerated().map { shade, path in
            Mark(path: path, alpha: 0.04 + (Double(shade) + 0.5) / Double(shades) * 0.13)
        }
    }

    // MARK: shapes

    private static func middle(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
        CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
    }

    /// Curves through the points, so no line has corners in it.
    private static func curve(_ path: inout Path, _ points: [CGPoint]) {
        if points.count > 2 {
            for i in 1..<(points.count - 1) {
                path.addQuadCurve(to: middle(points[i], points[i + 1]), control: points[i])
            }
        }
        if let last = points.last { path.addLine(to: last) }
    }

    /// Everything between two lines that both run left to right.
    private static func shape(_ upper: [CGPoint], _ lower: [CGPoint]) -> Path {
        var path = Path()
        let back = Array(lower.reversed())
        guard let first = upper.first, let corner = back.first else { return path }
        path.move(to: first)
        curve(&path, upper)
        path.addLine(to: corner)
        curve(&path, back)
        path.closeSubpath()
        return path
    }

    private static func puddle(_ ring: [CGPoint]) -> Path {
        var path = Path()
        let n = ring.count
        guard n > 2 else { return path }
        path.move(to: middle(ring[0], ring[1]))
        for i in 1...n {
            path.addQuadCurve(to: middle(ring[i % n], ring[(i + 1) % n]), control: ring[i % n])
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Drawing it

/// The paper with its painted top. Only redrawn when the day, the width or
/// the time of day changes, never while the pop-up is being dragged.
private struct TideArt: View, Equatable {
    let state: PaintingState?
    let width: Double
    let night: Bool

    static func == (a: TideArt, b: TideArt) -> Bool {
        a.state?.seed == b.state?.seed && a.state?.hexes == b.state?.hexes
            && a.width == b.width && a.night == b.night
    }

    var body: some View {
        let art = TidePainting(seed: state?.seed ?? 0, width: width)
        ZStack(alignment: .top) {
            ZStack(alignment: .top) {
                PaperBackground()
                if state != nil { quietPaper(art) }
            }
            .mask {
                VStack(spacing: 0) {
                    Canvas { context, _ in Self.lay(art.edge, in: context) }
                        .frame(height: CGFloat(TidePainting.edgeDepth))
                    Color.black
                }
            }
            if let state {
                // paint on white paper darkens what's under it; at night it sits on top
                waves(art, colors: state.waves(night: night))
                    .blendMode(night ? .normal : .multiply)
            }
        }
        .compositingGroup()
    }

    private func quietPaper(_ art: TidePainting) -> some View {
        let paper = Color(hex: PaintingState.paper(night: night)).opacity(night ? 0.3 : 0.5)
        return Canvas { context, size in
            context.drawLayer { layer in
                Self.lay(art.bare, in: layer)
                Self.tint(paper, in: layer, size: size)
            }
        }
        .frame(height: CGFloat(TidePainting.depth))
    }

    private func waves(_ art: TidePainting, colors: [UInt32]) -> some View {
        let strength = night ? [0.75, 0.675, 0.525] : [0.8, 0.72, 0.56]
        let blend: GraphicsContext.BlendMode = night ? .normal : .multiply
        return Canvas { context, size in
            var page = context
            page.blendMode = blend
            for (i, wash) in art.washes.enumerated() {
                let color = Color(hex: colors[i]).opacity(strength[i])
                page.drawLayer { layer in
                    // how much paint there is, first; then all of it takes the color at once
                    layer.blendMode = .normal
                    Self.lay(wash.body, in: layer)
                    layer.blendMode = .destinationOut
                    Self.lay(wash.lifts, in: layer)
                    var inside = layer
                    inside.blendMode = .normal
                    inside.clip(to: wash.outline)
                    Self.lay(wash.pools, in: inside)
                    Self.lay(wash.specks, in: layer)
                    Self.tint(color, in: layer, size: size)
                }
            }
        }
        .frame(height: CGFloat(TidePainting.depth))
    }

    private static func lay(_ marks: [TidePainting.Mark], in context: GraphicsContext) {
        for mark in marks {
            context.fill(mark.path, with: .color(Color.black.opacity(mark.alpha)))
        }
    }

    private static func tint(_ color: Color, in context: GraphicsContext, size: CGSize) {
        var over = context
        over.blendMode = .sourceIn
        over.fill(Path(CGRect(origin: .zero, size: size)), with: .color(color))
    }
}

/// The whole background of a pop-up.
private struct TidePaper: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { page in
            TideArt(state: SheetPaint.state, width: Double(page.size.width), night: colorScheme == .dark)
                .equatable()
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The pop-up's name and its close button. Pinned under the waves, so the
/// words scroll away beneath it and it never does.
private struct PopUpHeader: View {
    @Environment(\.popUp) private var popUp
    let title: String

    var body: some View {
        HStack(spacing: 12) {
            Eyebrow(title)
            Spacer(minLength: 0)
            Button { popUp.close() } label: {
                Text("close")
                    .font(TideFont.label(12))
                    .tracking(1.2)
                    .foregroundStyle(Palette.ink)
                    .padding(.vertical, 14)
                    .padding(.leading, 24)
                    .padding(.trailing, 8)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 28)
    }
}

/// The space around a pop-up's words, and word of how far they've scrolled.
private struct PopUpWords: ViewModifier {
    @Environment(\.popUp) private var popUp

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 28)
            .padding(.top, 14)
            .padding(.bottom, 28)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.frame(in: .named(PopUpSpace.name)).minY
            } action: { popUp.wordsMoved($0) }
    }
}

extension View {
    /// Goes on what's inside a pop-up's scroll view.
    func popUpWords() -> some View { modifier(PopUpWords()) }

    /// The paper of a pop-up, with the tide along its top edge and the close
    /// button under it. The waves draw the paper too, so the page itself needs
    /// no background. Show the result with `popUp(item:)`.
    func tidePopUp(title: String) -> some View {
        VStack(spacing: 0) {
            PopUpHeader(title: title)
            self.frame(maxWidth: .infinity, maxHeight: .infinity)
                // words fade out as they reach the button, rather than being cut
                .mask {
                    VStack(spacing: 0) {
                        LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                            .frame(height: 14)
                        Color.black.ignoresSafeArea(edges: .bottom)
                    }
                }
        }
        .padding(.top, CGFloat(TidePainting.dry))
        .background { TidePaper() }
    }

    /// The same paper for a short question that has its own buttons.
    func tidePopUp() -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.top, CGFloat(TidePainting.band))
            .background { TidePaper() }
    }
}
