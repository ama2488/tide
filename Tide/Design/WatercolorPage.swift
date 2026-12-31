import SwiftUI
import CoreGraphics

// The whole day page is one watercolor painting, laid down the way a painter
// would: many thin, slightly shifted glazes of pigment, some bleeding wet into
// wet, some drying with a darker edge, on cold-press paper.
//
// It is painted from the cycle:
// - the sky is today's palette, drifting from day to day
// - the moon is in your cycle's phase: dark as you bleed, full near ovulation,
//   left as bare paper the way watercolorists paint a moon
// - the tide rises toward ovulation and ebbs toward your period: the horizon
//   climbs and the waves grow fuller, then the sea settles and flattens
// - the water takes today's colors, deepening as you scroll down

struct WatercolorPage: View, Equatable {
    enum Style { case page, sheet }

    let state: PaintingState
    /// Height of the sky. The horizon sits near the bottom of it, higher at high tide.
    var skyHeight: CGFloat = 430
    /// `.page` is the whole painting; `.sheet` is just a wash of today's sky
    /// across the top, fading into paper, for the pages that open over it.
    var style: Style = .page
    /// Dark mode: the same day painted as night, on deep paper, with stars.
    var night: Bool = false
    /// Where the moon hangs, for the pages where it's a `MoonDial` of its own.
    /// The painting leaves it out, and keeps its bloom and its light on the water.
    var moon: Moon? = nil
    /// For pages that scroll: hung as a few short sheets, the same painting.
    /// One tall sheet gets painted again and again as it scrolls, and the page
    /// freezes for a fifth of a second each time (measured on a phone).
    var inPieces = false

    struct Moon: Equatable {
        let center: CGPoint
        let radius: CGFloat
    }

    static func == (a: WatercolorPage, b: WatercolorPage) -> Bool {
        a.state.seed == b.state.seed && a.state.hexes == b.state.hexes
            && a.state.moonPhase == b.state.moonPhase && a.skyHeight == b.skyHeight
            && a.style == b.style && a.night == b.night && a.moon == b.moon && a.inPieces == b.inPieces
    }

    var body: some View {
        painting
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var painting: some View {
        if inPieces {
            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    ForEach(Self.sheets(height: geo.size.height), id: \.lowerBound) { sheet in
                        PaintedSheet(subject: PaintingSubject(state: state, skyHeight: skyHeight, night: night,
                                                              moon: moon, size: geo.size),
                                     sheet: sheet)
                            .equatable()
                            .frame(width: geo.size.width, height: sheet.upperBound - sheet.lowerBound)
                            .offset(y: sheet.lowerBound)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            }
        } else {
            Canvas(rendersAsynchronously: true) { context, size in
                let brush = Brush()
                var painter = WatercolorPainter(state: state, skyHeight: Double(skyHeight), night: night)
                switch style {
                case .page: painter.paint(in: brush, size: size, moon: moon)
                case .sheet: painter.paintSheet(in: brush, size: size)
                }
                for mark in brush.marks { mark.draw(in: context) }
            }
        }
    }

    static let sheetHeight: CGFloat = 900

    /// The page from top to bottom, in pieces that each run a little under the
    /// next, so no line shows where they meet.
    static func sheets(height: CGFloat) -> [ClosedRange<CGFloat>] {
        guard height > 0 else { return [] }
        return stride(from: 0, to: height, by: sheetHeight).map { top in
            top...min(top + sheetHeight + 2, height)
        }
    }
}

/// One piece of the page's painting. Compared by what's on it, so it's only
/// painted again when the day, the size or the light changes.
private struct PaintedSheet: View, Equatable {
    let subject: PaintingSubject
    let sheet: ClosedRange<CGFloat>

    static func == (a: PaintedSheet, b: PaintedSheet) -> Bool {
        a.subject == b.subject && a.sheet == b.sheet
    }

    var body: some View {
        Canvas(rendersAsynchronously: true) { context, _ in
            context.translateBy(x: 0, y: -sheet.lowerBound)
            for mark in PaintingMarks.of(subject)
            where mark.bounds.maxY >= sheet.lowerBound - 1 && mark.bounds.minY <= sheet.upperBound + 1 {
                mark.draw(in: context)
            }
        }
    }
}

// MARK: - The marks

/// Everything that decides how a page's painting comes out.
struct PaintingSubject: Equatable {
    let state: PaintingState
    let skyHeight: CGFloat
    let night: Bool
    let moon: WatercolorPage.Moon?
    let size: CGSize

    static func == (a: PaintingSubject, b: PaintingSubject) -> Bool {
        a.state.seed == b.state.seed && a.state.hexes == b.state.hexes && a.state.moonPhase == b.state.moonPhase
            && a.state.weatherAmount == b.state.weatherAmount
            && a.skyHeight == b.skyHeight && a.night == b.night && a.moon == b.moon && a.size == b.size
    }
}

/// Working out where every mark goes is slow, so the pieces of a painting
/// share it, and it can be done in the background before the painting is hung.
enum PaintingMarks {
    private static let lock = NSLock()
    private static var kept: [(subject: PaintingSubject, marks: [Mark])] = []

    fileprivate static func of(_ subject: PaintingSubject) -> [Mark] {
        lock.lock()
        defer { lock.unlock() }
        if let made = kept.first(where: { $0.subject == subject }) { return made.marks }
        let brush = Brush()
        var painter = WatercolorPainter(state: subject.state, skyHeight: Double(subject.skyHeight), night: subject.night)
        painter.paint(in: brush, size: subject.size, moon: subject.moon)
        kept.append((subject: subject, marks: brush.marks))
        // the home page's, and the last couple of days you looked ahead to
        if kept.count > 3 { kept.removeFirst() }
        return brush.marks
    }

    static func prepare(_ subject: PaintingSubject) async {
        await Task.detached(priority: .userInitiated) { _ = of(subject) }.value
    }
}

/// One touch of the brush.
private struct Mark {
    enum Kind {
        case fill
        case stroke(width: CGFloat)
        /// Strongest in the middle, gone by `radius`.
        case glow(center: CGPoint, radius: CGFloat)
        /// From nothing at the top of the shape to full at the bottom.
        case fade
        /// The paper's grain, inside this shape.
        case grain(within: Path?)
    }

    let path: Path
    let color: RGB
    let alpha: Double
    let kind: Kind
    let bounds: CGRect

    func draw(in context: GraphicsContext) {
        switch kind {
        case .fill:
            context.fill(path, with: .color(color.color(alpha)))
        case .stroke(let width):
            context.stroke(path, with: .color(color.color(alpha)), lineWidth: width)
        case .glow(let center, let radius):
            context.fill(path, with: .radialGradient(Gradient(colors: [color.color(alpha), color.color(0)]),
                                                     center: center, startRadius: 0, endRadius: radius))
        case .fade:
            context.fill(path, with: .linearGradient(Gradient(colors: [color.color(0), color.color(alpha)]),
                                                     startPoint: CGPoint(x: 0, y: bounds.minY),
                                                     endPoint: CGPoint(x: 0, y: bounds.maxY)))
        case .grain(let shape):
            var paper = context
            if let shape { paper.clip(to: shape) }
            paper.fill(path, with: .tiledImage(PaperGrain.image, sourceRect: CGRect(x: 0, y: 0, width: 1, height: 1), scale: 1))
        }
    }
}

/// Keeps every mark the painter makes, in order.
private final class Brush {
    private(set) var marks: [Mark] = []
    /// Lifted off the paper: the hand still moves, but nothing's painted.
    var isLifted = false

    func fill(_ path: Path, _ color: RGB, _ alpha: Double) {
        add(path, color, alpha, .fill)
    }

    func stroke(_ path: Path, _ color: RGB, _ alpha: Double, width: CGFloat) {
        add(path, color, alpha, .stroke(width: width))
    }

    func glow(_ path: Path, _ color: RGB, _ alpha: Double, center: CGPoint, radius: CGFloat) {
        add(path, color, alpha, .glow(center: center, radius: radius))
    }

    func fade(_ rect: CGRect, _ color: RGB) {
        add(Path(rect), color, 1, .fade)
    }

    func grain(_ size: CGSize, within shape: Path? = nil) {
        add(Path(CGRect(origin: .zero, size: size)), RGB(0, 0, 0), 1, .grain(within: shape))
    }

    private func add(_ path: Path, _ color: RGB, _ alpha: Double, _ kind: Mark.Kind) {
        guard !isLifted else { return }
        marks.append(Mark(path: path, color: color, alpha: alpha, kind: kind, bounds: path.boundingRect))
    }
}

/// The moon by itself, in your cycle's phase, painted like the rest.
struct PaintedMoon: View, Equatable {
    let state: PaintingState
    let radius: CGFloat
    let night: Bool

    /// Room for the moon and its uneven edge.
    static func side(_ radius: CGFloat) -> CGFloat { radius * 2.4 }

    static func == (a: PaintedMoon, b: PaintedMoon) -> Bool {
        a.state.hexes == b.state.hexes && a.state.moonPhase == b.state.moonPhase
            && a.radius == b.radius && a.night == b.night
    }

    var body: some View {
        Canvas { context, size in
            let brush = Brush()
            var painter = WatercolorPainter(state: state, skyHeight: 0, night: night)
            painter.paintMoonAlone(in: brush, size: size, radius: Double(radius))
            for mark in brush.marks { mark.draw(in: context) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Color

private struct RGB {
    var r: Double, g: Double, b: Double

    init(_ r: Double, _ g: Double, _ b: Double) { self.r = r; self.g = g; self.b = b }
    init(hex: UInt32) {
        r = Double((hex >> 16) & 0xFF); g = Double((hex >> 8) & 0xFF); b = Double(hex & 0xFF)
    }

    func mix(_ o: RGB, _ t: Double) -> RGB {
        RGB(r + (o.r - r) * t, g + (o.g - g) * t, b + (o.b - b) * t)
    }

    func color(_ alpha: Double) -> Color {
        Color(.sRGB, red: r / 255, green: g / 255, blue: b / 255, opacity: alpha)
    }
}

// MARK: - The painter

private struct WatercolorPainter {
    let state: PaintingState
    let skyHeight: Double
    let night: Bool
    /// The paper itself: warm white by day, deep ink-dark at night.
    let paper: RGB
    var rng: SeededRandom

    init(state: PaintingState, skyHeight: Double, night: Bool = false) {
        self.state = state
        self.skyHeight = skyHeight
        self.night = night
        paper = night ? Self.nightPaper : Self.dayPaper
        rng = SeededRandom(seed: UInt64(max(state.seed, 0)) &* 7919 &+ 13)
    }

    private struct Point { var x: Double, y: Double, v: Double }

    static let dayPaper = RGB(hex: 0xF6F1E7)
    static let nightPaper = RGB(hex: 0x141210)
    /// What pigment sinks toward at night: a deep blue-violet.
    static let nightPigment = RGB(hex: 0x24203A)
    static let sea = RGB(hex: 0x86A2B4)
    static let moonWhite = RGB(252, 247, 238)
    static let moonGlow = RGB(hex: 0xF8EBD2)

    mutating func unit() -> Double { rng.unit() }

    /// A bell-curve random number, clamped so no edge shoots off.
    mutating func gauss() -> Double {
        let u = max(unit(), 1e-9), v = unit()
        return min(max(sqrt(-2 * log(u)) * cos(2 * .pi * v), -2.2), 2.2)
    }

    /// Splits every edge and nudges the new point out or in: the classic way
    /// to grow a soft, organic watercolor edge from a simple polygon.
    private mutating func deform(_ points: [Point], depth: Int, variance: Double, squash: Double = 1) -> [Point] {
        var pts = points
        for _ in 0..<depth {
            var out: [Point] = []
            out.reserveCapacity(pts.count * 2)
            for i in pts.indices {
                let a = pts[i], b = pts[(i + 1) % pts.count]
                out.append(a)
                let len = hypot(b.x - a.x, b.y - a.y)
                let v = (a.v + b.v) / 2
                out.append(Point(x: (a.x + b.x) / 2 + gauss() * len * v * variance,
                                 y: (a.y + b.y) / 2 + gauss() * len * v * variance * squash,
                                 v: v * (0.7 + unit() * 0.5)))
            }
            pts = out
        }
        return pts
    }

    private func path(_ pts: [Point]) -> Path {
        var p = Path()
        guard let first = pts.first else { return p }
        p.move(to: CGPoint(x: first.x, y: first.y))
        for q in pts.dropFirst() { p.addLine(to: CGPoint(x: q.x, y: q.y)) }
        p.closeSubpath()
        return p
    }

    /// One wash: a soft shape built from many faint glazes.
    /// Wet washes bleed out softly; dry ones keep a crisper, darker edge.
    /// A melting one is glazed at slightly different sizes, small to large, so
    /// its edges never stack up into one hard line.
    private mutating func wash(_ brush: Brush,
                               x cx: Double, y cy: Double, rx: Double, ry: Double,
                               color: RGB, alpha: Double,
                               layers: Int = 22, wet: Bool? = nil, sides: Int = 10, squash: Double = 1, melts: Bool = false) {
        let coin = unit() < 0.5
        let isWet = wet ?? coin
        let color = night ? color.mix(Self.nightPigment, 0.28) : color
        var base: [Point] = []
        for i in 0..<sides {
            let t = Double(i) / Double(sides) * 2 * .pi + unit() * 0.3
            base.append(Point(x: cx + cos(t) * rx, y: cy + sin(t) * ry, v: 0.4 + unit() * 0.6))
        }
        base = deform(base, depth: 3, variance: 0.4, squash: squash)
        let edge = color.mix(RGB(40, 30, 30), 0.15)
        for layer in 0..<layers {
            var start = base
            if melts {
                let size = 0.9 + 0.2 * (Double(layer) + 0.5) / Double(layers)
                start = base.map { Point(x: cx + ($0.x - cx) * size, y: cy + ($0.y - cy) * size, v: $0.v) }
            }
            let shape = path(deform(start, depth: isWet ? 3 : 2, variance: isWet ? 0.5 : 0.3, squash: squash))
            brush.fill(shape, color, alpha)
            if !isWet && layer % 8 == 0 {
                brush.stroke(shape, edge, 0.06, width: 0.7)
            }
        }
    }

    // MARK: paint

    mutating func paint(in brush: Brush, size: CGSize, moon: WatercolorPage.Moon? = nil) {
        let w = Double(size.width), h = Double(size.height)
        guard w > 0, h > 0 else { return }

        brush.fill(Path(CGRect(origin: .zero, size: size)), paper, 1)

        let p = state.hexes.map { RGB(hex: $0) }   // deepest first
        guard p.count >= 4 else { return }
        let phase = state.moonPhase
        let tide = sin(.pi * phase)                  // low as you bleed, high near ovulation
        let horizon = Double(MoonSpot.horizon(sky: CGFloat(skyHeight), phase: phase))

        // --- sky: deepest at the top, glowing toward the horizon
        wash(brush, x: w * 0.3, y: 40, rx: 300, ry: 150, color: p[0].mix(paper, 0.15), alpha: 0.05)
        wash(brush, x: w * 0.8, y: 90, rx: 260, ry: 140, color: p[1].mix(paper, 0.15), alpha: 0.05)
        wash(brush, x: w * 0.5, y: horizon * 0.55, rx: 320, ry: 120, color: p[2].mix(paper, 0.1), alpha: 0.05)
        wash(brush, x: w * 0.2, y: horizon - 60, rx: 260, ry: 90, color: p[3].mix(paper, 0.05), alpha: 0.06)
        wash(brush, x: w * 0.8, y: horizon - 40, rx: 240, ry: 70, color: p[3].mix(paper, 0.05), alpha: 0.05)

        // --- at night, the sky is full of stars
        if night { paintStars(brush, width: w, bottom: horizon) }

        // --- the moon, in your cycle's phase
        let lit = 0.5 - 0.5 * cos(2 * .pi * phase)
        let mr = 40.0
        let mx = Double(MoonSpot.x(width: size.width, phase: phase)), my = horizon - 72
        if let moon {
            // only the bloom of paint it sits in: the moon itself is a
            // `MoonDial` on top, so it can grow and move
            paintBloom(brush, x: Double(moon.center.x), y: Double(moon.center.y), r: Double(moon.radius),
                       lit: lit, palette: p)
            // still worked out, just not shown: the brush shakes the same way
            // after it, so the sea is the same as when the moon is painted in
            brush.isLifted = true
            paintDisc(brush, x: mx, y: my, r: mr, phase: phase, palette: p)
            brush.isLifted = false
        } else {
            paintBloom(brush, x: mx, y: my, r: mr, lit: lit, palette: p)
            paintDisc(brush, x: mx, y: my, r: mr, phase: phase, palette: p)
        }

        // --- the sea: long horizontal strokes, deepening, fuller at high tide
        let order = [3, 2, 1, 2, 0, 1]
        let rows = Int(ceil((h - horizon) / 100)) + 1
        for i in 0..<max(rows, 1) {
            let f = rows > 1 ? Double(i) / Double(rows - 1) : 0
            let color = p[order[i % order.count]].mix(Self.sea, 0.2 + 0.45 * f).mix(paper, 0.3)
            wash(brush, x: w * (0.5 + (unit() - 0.5) * 0.4), y: horizon + 30 + Double(i) * 100,
                 rx: 420, ry: 34 + 26 * tide + 14 * f, color: color, alpha: 0.03, sides: 14, squash: 0.35)
            wash(brush, x: w * (0.5 + (unit() - 0.5) * 0.8), y: horizon + 80 + Double(i) * 100,
                 rx: 260, ry: 16 + 10 * tide, color: color.mix(Self.sea, 0.3), alpha: 0.026,
                 wet: false, sides: 12, squash: 0.3)
        }

        // --- moonlight on the water: broken strokes of bare paper
        paintReflection(brush, x: moon.map { Double($0.center.x) } ?? mx, horizon: horizon, lit: lit, scale: mr / 24)

        // --- a flick of the brush: pigment drops
        for i in 0..<Int(30 + 30 * state.weatherAmount) {
            let x = unit() * w, y = unit() * h
            let r = unit() < 0.85 ? unit() * 1.4 + 0.4 : unit() * 3 + 1.5
            let c = night || i % 3 == 0 ? Self.moonGlow : p[i % 4]
            brush.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), c, 0.35)
        }

        // --- cold-press paper
        brush.grain(size)
    }

    /// A wash of today's sky across the top of a page that opens over the
    /// painting, fading into bare paper where the words begin.
    mutating func paintSheet(in brush: Brush, size: CGSize) {
        let w = Double(size.width), h = Double(size.height)
        guard w > 0, h > 0 else { return }
        brush.fill(Path(CGRect(origin: .zero, size: size)), paper, 1)

        let p = state.hexes.map { RGB(hex: $0) }
        guard p.count >= 4 else { return }
        // the lighter colors of the day, so the words on top stay easy to read
        wash(brush, x: w * 0.25, y: 30, rx: 260, ry: 110, color: p[2].mix(paper, 0.3), alpha: 0.045)
        wash(brush, x: w * 0.8, y: 60, rx: 240, ry: 100, color: p[1].mix(paper, 0.4), alpha: 0.04)
        wash(brush, x: w * 0.5, y: 150, rx: 320, ry: 70, color: p[3].mix(paper, 0.2), alpha: 0.05)
        wash(brush, x: w * 0.6, y: 210, rx: 300, ry: 40, color: p[2].mix(paper, 0.45), alpha: 0.03,
             sides: 12, squash: 0.4)

        if night { paintStars(brush, width: w, bottom: 220, count: 30) }

        // melt into paper
        let fade = CGRect(x: 0, y: 150, width: w, height: 190)
        brush.fade(fade, paper)
        brush.fill(Path(CGRect(x: 0, y: fade.maxY, width: w, height: max(h - fade.maxY, 0))), paper, 1)

        for i in 0..<14 {
            let x = unit() * w, y = unit() * 240
            let r = unit() * 1.3 + 0.4
            brush.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), p[i % 4], 0.3)
        }

        brush.grain(size)
    }

    /// Stars dotted in with the tip of a brush, a few with a soft halo.
    private mutating func paintStars(_ brush: Brush, width w: Double, bottom: Double, count: Int = 70) {
        let star = Self.moonWhite
        for i in 0..<count {
            let x = unit() * w
            let y = pow(unit(), 1.4) * bottom      // thicker toward the top
            let r = 0.4 + unit() * 1.0
            brush.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), star, 0.35 + unit() * 0.55)
            if i % 12 == 0 {
                let g = r * 6
                brush.glow(Path(ellipseIn: CGRect(x: x - g, y: y - g, width: g * 2, height: g * 2)), star, 0.25,
                           center: CGPoint(x: x, y: y), radius: g)
            }
        }
    }

    /// A soft darker sky around the moon, so the bare paper reads as light.
    private mutating func paintBloom(_ brush: Brush, x mx: Double, y my: Double, r mr: Double,
                                     lit: Double, palette p: [RGB]) {
        // a big moon's bloom is stretched, so its edges need to melt a little
        let isBig = mr > 40
        let layers = isBig ? 26 : 18, thin = 18 / Double(layers)
        if night {
            wash(brush, x: mx, y: my, rx: mr * 2.6, ry: mr * 2.4, color: Self.moonGlow,
                 alpha: (0.012 + 0.02 * lit) * thin, layers: layers, wet: true, melts: isBig)
        } else {
            wash(brush, x: mx, y: my, rx: mr * 2.2, ry: mr * 2.0, color: p[1].mix(p[0], 0.3),
                 alpha: 0.014 * thin, layers: layers, wet: true, melts: isBig)
        }
        wash(brush, x: mx, y: my, rx: mr * 3, ry: mr * 2.6, color: Self.moonGlow.mix(p[3], 0.4),
             alpha: 0.025 * lit, layers: 16, wet: true)
    }

    /// Only the moon, for a `PaintedMoon`, on the same paper as the page.
    mutating func paintMoonAlone(in brush: Brush, size: CGSize, radius: Double) {
        let p = state.hexes.map { RGB(hex: $0) }
        guard p.count >= 4 else { return }
        rng = SeededRandom(seed: 71)                 // steady, so it doesn't shiver as the days turn
        let mx = Double(size.width) / 2, my = Double(size.height) / 2
        paintDisc(brush, x: mx, y: my, r: radius, phase: state.moonPhase, palette: p)
        brush.grain(size, within: Path(ellipseIn: CGRect(x: mx - radius, y: my - radius, width: radius * 2, height: radius * 2)))
    }

    private mutating func paintDisc(_ brush: Brush, x mx: Double, y my: Double, r mr: Double,
                                    phase: Double, palette p: [RGB]) {
        // few enough corners that it looks cut by hand, not drawn with a compass
        let corners = 16, steps = 14
        // the disc, left nearly as bare paper, with pigment pooled at its rim
        var disc: [Point] = []
        for i in 0..<corners {
            let t = Double(i) / Double(corners) * 2 * .pi
            disc.append(Point(x: mx + cos(t) * mr, y: my + sin(t) * mr, v: 0.12))
        }
        let rim = RGB(210, 170, 120)
        for layer in 0..<18 {
            let shape = path(deform(disc, depth: 3, variance: 0.12))
            brush.fill(shape, Self.moonWhite, 0.16)
            if layer % 6 == 0 { brush.stroke(shape, rim, 0.18, width: 0.8) }
        }

        // the shadowed part, glazed in the deep sky color
        let waxing = phase < 0.5
        let side: Double = waxing ? 1 : -1
        let k = waxing ? cos(2 * .pi * phase) : -cos(2 * .pi * (phase - 0.5))
        var shadow: [Point] = []
        for i in 0...steps {
            let a = -Double.pi / 2 + Double.pi * Double(i) / Double(steps)
            shadow.append(Point(x: mx - side * mr * cos(a) * 1.02, y: my + mr * sin(a) * 1.02, v: 0.1))
        }
        for i in stride(from: steps, through: 0, by: -1) {
            let a = -Double.pi / 2 + Double.pi * Double(i) / Double(steps)
            shadow.append(Point(x: mx + side * mr * cos(a) * k, y: my + mr * sin(a), v: 0.08))
        }
        let shade = night ? Self.nightPaper.mix(p[0], 0.3) : p[1].mix(p[0], 0.4)
        for _ in 0..<14 {
            brush.fill(path(deform(shadow, depth: 3, variance: 0.1)), shade, night ? 0.09 : 0.05)
        }
    }

    private mutating func paintReflection(_ brush: Brush, x mx: Double, horizon: Double, lit: Double, scale: Double) {
        for j in 0..<7 {
            let jj = Double(j)
            let y = horizon + 14 + jj * 14 + jj * jj * 2
            let half = (36 - jj * 4) * (0.4 + lit) * scale
            if half < 4 { break }
            for _ in 0..<6 {
                var stroke: [Point] = []
                let dx = (unit() - 0.5) * 8
                for i in 0..<8 {
                    let t = Double(i) / 8 * 2 * .pi
                    stroke.append(Point(x: mx + dx + cos(t) * half, y: y + sin(t) * 2.6, v: 0.3))
                }
                brush.fill(path(deform(stroke, depth: 2, variance: 0.25)), Self.moonGlow, 0.12 * (1 - jj / 8))
            }
        }
    }
}

// MARK: - Paper

/// A small tile of cold-press grain: faint dark and light flecks.
private enum PaperGrain {
    static let image: Image = {
        let size = 128
        var bytes = [UInt8](repeating: 0, count: size * size * 4)
        var rng = SeededRandom(seed: 42)
        for i in 0..<(size * size) {
            let n = rng.unit()
            let a: UInt8
            if n < 0.5 {
                // dark fleck (premultiplied black)
                a = UInt8(rng.unit() * 16)
                bytes[i * 4 + 3] = a
            } else {
                // light fleck (premultiplied white)
                a = UInt8(rng.unit() * 14)
                bytes[i * 4] = a; bytes[i * 4 + 1] = a; bytes[i * 4 + 2] = a; bytes[i * 4 + 3] = a
            }
        }
        let space = CGColorSpaceCreateDeviceRGB()
        let info = CGImageAlphaInfo.premultipliedLast.rawValue
        guard let provider = CGDataProvider(data: Data(bytes) as CFData),
              let cg = CGImage(width: size, height: size, bitsPerComponent: 8, bitsPerPixel: 32,
                               bytesPerRow: size * 4, space: space, bitmapInfo: CGBitmapInfo(rawValue: info),
                               provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
        else { return Image(systemName: "circle") }
        return Image(decorative: cg, scale: 1)
    }()
}

// MARK: - Today's painting, for the pages that open over it

/// The painting of the day that's open, so every sheet can carry a wash of
/// the same sky. Set by the day page whenever the day changes.
enum SheetPaint {
    static var state: PaintingState?
}
