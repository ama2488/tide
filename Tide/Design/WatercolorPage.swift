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

    struct Moon: Equatable {
        let center: CGPoint
        let radius: CGFloat
    }

    static func == (a: WatercolorPage, b: WatercolorPage) -> Bool {
        a.state.seed == b.state.seed && a.state.hexes == b.state.hexes
            && a.state.moonPhase == b.state.moonPhase && a.skyHeight == b.skyHeight
            && a.style == b.style && a.night == b.night && a.moon == b.moon
    }

    var body: some View {
        painting
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var painting: some View {
        switch style {
        case .page:
            // the same painting, hung as a few short sheets of paper. As one
            // very tall picture, the phone painted all of it again on every
            // step of a scroll
            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    ForEach(Self.sheets(height: geo.size.height), id: \.lowerBound) { sheet in
                        PaintedSheet(page: self, size: geo.size, sheet: sheet)
                            .equatable()
                            .frame(width: geo.size.width, height: sheet.upperBound - sheet.lowerBound)
                            .offset(y: sheet.lowerBound)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            }
        case .sheet:
            Canvas(rendersAsynchronously: true) { context, size in
                var painter = WatercolorPainter(state: state, skyHeight: Double(skyHeight), night: night)
                painter.paintSheet(in: &context, size: size)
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
    let page: WatercolorPage
    let size: CGSize
    let sheet: ClosedRange<CGFloat>

    static func == (a: PaintedSheet, b: PaintedSheet) -> Bool {
        a.page == b.page && a.size == b.size && a.sheet == b.sheet
    }

    var body: some View {
        Canvas(rendersAsynchronously: true) { context, _ in
            #if DEBUG
            let began = Date()
            #endif
            context.translateBy(x: 0, y: -sheet.lowerBound)
            var painter = WatercolorPainter(state: page.state, skyHeight: Double(page.skyHeight), night: page.night)
            painter.showing = Double(sheet.lowerBound)...Double(sheet.upperBound)
            painter.paint(in: &context, size: size, moon: page.moon)
            #if DEBUG
            // shows in xcode while you run it. it should go quiet once the page is up
            print("tidaily painted \(Int(sheet.lowerBound)) of \(Int(size.height)), \(Int(Date().timeIntervalSince(began) * 1000)) ms")
            #endif
        }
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
            var painter = WatercolorPainter(state: state, skyHeight: 0, night: night)
            painter.paintMoonAlone(in: &context, size: size, radius: Double(radius))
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
    /// The part of the page being painted. The brush still makes every move,
    /// so each part comes out the same, but only lays down paint that shows.
    var showing: ClosedRange<Double>?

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
    private mutating func wash(_ context: inout GraphicsContext,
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
        let edge = color.mix(RGB(40, 30, 30), 0.15).color(0.06)
        for layer in 0..<layers {
            var start = base
            if melts {
                let size = 0.9 + 0.2 * (Double(layer) + 0.5) / Double(layers)
                start = base.map { Point(x: cx + ($0.x - cx) * size, y: cy + ($0.y - cy) * size, v: $0.v) }
            }
            let points = deform(start, depth: isWet ? 3 : 2, variance: isWet ? 0.5 : 0.3, squash: squash)
            guard shows(points) else { continue }
            let shape = path(points)
            context.fill(shape, with: .color(color.color(alpha)))
            if !isWet && layer % 8 == 0 {
                context.stroke(shape, with: .color(edge), lineWidth: 0.7)
            }
        }
    }

    private func shows(_ points: [Point]) -> Bool {
        guard let showing else { return true }
        var top = Double.infinity, bottom = -Double.infinity
        for p in points {
            top = min(top, p.y)
            bottom = max(bottom, p.y)
        }
        return bottom >= showing.lowerBound - 1 && top <= showing.upperBound + 1
    }

    // MARK: paint

    mutating func paint(in context: inout GraphicsContext, size: CGSize, moon: WatercolorPage.Moon? = nil) {
        let w = Double(size.width), h = Double(size.height)
        guard w > 0, h > 0 else { return }

        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(paper.color(1)))

        let p = state.hexes.map { RGB(hex: $0) }   // deepest first
        guard p.count >= 4 else { return }
        let phase = state.moonPhase
        let tide = sin(.pi * phase)                  // low as you bleed, high near ovulation
        let horizon = Double(MoonSpot.horizon(sky: CGFloat(skyHeight), phase: phase))

        // --- sky: deepest at the top, glowing toward the horizon
        wash(&context, x: w * 0.3, y: 40, rx: 300, ry: 150, color: p[0].mix(paper, 0.15), alpha: 0.05)
        wash(&context, x: w * 0.8, y: 90, rx: 260, ry: 140, color: p[1].mix(paper, 0.15), alpha: 0.05)
        wash(&context, x: w * 0.5, y: horizon * 0.55, rx: 320, ry: 120, color: p[2].mix(paper, 0.1), alpha: 0.05)
        wash(&context, x: w * 0.2, y: horizon - 60, rx: 260, ry: 90, color: p[3].mix(paper, 0.05), alpha: 0.06)
        wash(&context, x: w * 0.8, y: horizon - 40, rx: 240, ry: 70, color: p[3].mix(paper, 0.05), alpha: 0.05)

        // --- at night, the sky is full of stars
        if night { paintStars(&context, width: w, bottom: horizon) }

        // --- the moon, in your cycle's phase
        let lit = 0.5 - 0.5 * cos(2 * .pi * phase)
        let mr = 40.0
        let mx = Double(MoonSpot.x(width: size.width, phase: phase)), my = horizon - 72
        if let moon {
            // only the bloom of paint it sits in: the moon itself is a
            // `MoonDial` on top, so it can grow and move
            paintBloom(&context, x: Double(moon.center.x), y: Double(moon.center.y), r: Double(moon.radius),
                       lit: lit, palette: p)
            // still worked out, just not shown: the brush shakes the same way
            // after it, so the sea is the same as when the moon is painted in
            var unseen = context
            unseen.opacity = 0
            paintDisc(&unseen, x: mx, y: my, r: mr, phase: phase, palette: p)
        } else {
            paintBloom(&context, x: mx, y: my, r: mr, lit: lit, palette: p)
            paintDisc(&context, x: mx, y: my, r: mr, phase: phase, palette: p)
        }

        // --- the sea: long horizontal strokes, deepening, fuller at high tide
        let order = [3, 2, 1, 2, 0, 1]
        let rows = Int(ceil((h - horizon) / 100)) + 1
        for i in 0..<max(rows, 1) {
            let f = rows > 1 ? Double(i) / Double(rows - 1) : 0
            let color = p[order[i % order.count]].mix(Self.sea, 0.2 + 0.45 * f).mix(paper, 0.3)
            wash(&context, x: w * (0.5 + (unit() - 0.5) * 0.4), y: horizon + 30 + Double(i) * 100,
                 rx: 420, ry: 34 + 26 * tide + 14 * f, color: color, alpha: 0.03, sides: 14, squash: 0.35)
            wash(&context, x: w * (0.5 + (unit() - 0.5) * 0.8), y: horizon + 80 + Double(i) * 100,
                 rx: 260, ry: 16 + 10 * tide, color: color.mix(Self.sea, 0.3), alpha: 0.026,
                 wet: false, sides: 12, squash: 0.3)
        }

        // --- moonlight on the water: broken strokes of bare paper
        paintReflection(&context, x: moon.map { Double($0.center.x) } ?? mx, horizon: horizon, lit: lit, scale: mr / 24)

        // --- a flick of the brush: pigment drops
        for i in 0..<Int(30 + 30 * state.weatherAmount) {
            let x = unit() * w, y = unit() * h
            let r = unit() < 0.85 ? unit() * 1.4 + 0.4 : unit() * 3 + 1.5
            let c = night || i % 3 == 0 ? Self.moonGlow : p[i % 4]
            context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                         with: .color(c.color(0.35)))
        }

        // --- cold-press paper
        context.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .tiledImage(PaperGrain.image, sourceRect: CGRect(x: 0, y: 0, width: 1, height: 1), scale: 1))
    }

    /// A wash of today's sky across the top of a page that opens over the
    /// painting, fading into bare paper where the words begin.
    mutating func paintSheet(in context: inout GraphicsContext, size: CGSize) {
        let w = Double(size.width), h = Double(size.height)
        guard w > 0, h > 0 else { return }
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(paper.color(1)))

        let p = state.hexes.map { RGB(hex: $0) }
        guard p.count >= 4 else { return }
        // the lighter colors of the day, so the words on top stay easy to read
        wash(&context, x: w * 0.25, y: 30, rx: 260, ry: 110, color: p[2].mix(paper, 0.3), alpha: 0.045)
        wash(&context, x: w * 0.8, y: 60, rx: 240, ry: 100, color: p[1].mix(paper, 0.4), alpha: 0.04)
        wash(&context, x: w * 0.5, y: 150, rx: 320, ry: 70, color: p[3].mix(paper, 0.2), alpha: 0.05)
        wash(&context, x: w * 0.6, y: 210, rx: 300, ry: 40, color: p[2].mix(paper, 0.45), alpha: 0.03,
             sides: 12, squash: 0.4)

        if night { paintStars(&context, width: w, bottom: 220, count: 30) }

        // melt into paper
        let fade = CGRect(x: 0, y: 150, width: w, height: 190)
        context.fill(Path(fade), with: .linearGradient(
            Gradient(colors: [paper.color(0), paper.color(1)]),
            startPoint: CGPoint(x: 0, y: fade.minY), endPoint: CGPoint(x: 0, y: fade.maxY)))
        context.fill(Path(CGRect(x: 0, y: fade.maxY, width: w, height: max(h - fade.maxY, 0))),
                     with: .color(paper.color(1)))

        for i in 0..<14 {
            let x = unit() * w, y = unit() * 240
            let r = unit() * 1.3 + 0.4
            context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                         with: .color(p[i % 4].color(0.3)))
        }

        context.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .tiledImage(PaperGrain.image, sourceRect: CGRect(x: 0, y: 0, width: 1, height: 1), scale: 1))
    }

    /// Stars dotted in with the tip of a brush, a few with a soft halo.
    private mutating func paintStars(_ context: inout GraphicsContext, width w: Double, bottom: Double, count: Int = 70) {
        let star = Self.moonWhite
        for i in 0..<count {
            let x = unit() * w
            let y = pow(unit(), 1.4) * bottom      // thicker toward the top
            let r = 0.4 + unit() * 1.0
            context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                         with: .color(star.color(0.35 + unit() * 0.55)))
            if i % 12 == 0 {
                let g = r * 6
                context.fill(Path(ellipseIn: CGRect(x: x - g, y: y - g, width: g * 2, height: g * 2)),
                             with: .radialGradient(Gradient(colors: [star.color(0.25), star.color(0)]),
                                                   center: CGPoint(x: x, y: y), startRadius: 0, endRadius: g))
            }
        }
    }

    /// A soft darker sky around the moon, so the bare paper reads as light.
    private mutating func paintBloom(_ context: inout GraphicsContext, x mx: Double, y my: Double, r mr: Double,
                                     lit: Double, palette p: [RGB]) {
        // a big moon's bloom is stretched, so its edges need to melt a little
        let isBig = mr > 40
        let layers = isBig ? 26 : 18, thin = 18 / Double(layers)
        if night {
            wash(&context, x: mx, y: my, rx: mr * 2.6, ry: mr * 2.4, color: Self.moonGlow,
                 alpha: (0.012 + 0.02 * lit) * thin, layers: layers, wet: true, melts: isBig)
        } else {
            wash(&context, x: mx, y: my, rx: mr * 2.2, ry: mr * 2.0, color: p[1].mix(p[0], 0.3),
                 alpha: 0.014 * thin, layers: layers, wet: true, melts: isBig)
        }
        wash(&context, x: mx, y: my, rx: mr * 3, ry: mr * 2.6, color: Self.moonGlow.mix(p[3], 0.4),
             alpha: 0.025 * lit, layers: 16, wet: true)
    }

    /// Only the moon, for a `PaintedMoon`, on the same paper as the page.
    mutating func paintMoonAlone(in context: inout GraphicsContext, size: CGSize, radius: Double) {
        let p = state.hexes.map { RGB(hex: $0) }
        guard p.count >= 4 else { return }
        rng = SeededRandom(seed: 71)                 // steady, so it doesn't shiver as the days turn
        let mx = Double(size.width) / 2, my = Double(size.height) / 2
        paintDisc(&context, x: mx, y: my, r: radius, phase: state.moonPhase, palette: p)
        var grain = context
        grain.clip(to: Path(ellipseIn: CGRect(x: mx - radius, y: my - radius, width: radius * 2, height: radius * 2)))
        grain.fill(Path(CGRect(origin: .zero, size: size)),
                   with: .tiledImage(PaperGrain.image, sourceRect: CGRect(x: 0, y: 0, width: 1, height: 1), scale: 1))
    }

    private mutating func paintDisc(_ context: inout GraphicsContext, x mx: Double, y my: Double, r mr: Double,
                                    phase: Double, palette p: [RGB]) {
        // few enough corners that it looks cut by hand, not drawn with a compass
        let corners = 16, steps = 14
        // the disc, left nearly as bare paper, with pigment pooled at its rim
        var disc: [Point] = []
        for i in 0..<corners {
            let t = Double(i) / Double(corners) * 2 * .pi
            disc.append(Point(x: mx + cos(t) * mr, y: my + sin(t) * mr, v: 0.12))
        }
        let rim = RGB(210, 170, 120).color(0.18)
        for layer in 0..<18 {
            let shape = path(deform(disc, depth: 3, variance: 0.12))
            context.fill(shape, with: .color(Self.moonWhite.color(0.16)))
            if layer % 6 == 0 { context.stroke(shape, with: .color(rim), lineWidth: 0.8) }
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
            context.fill(path(deform(shadow, depth: 3, variance: 0.1)), with: .color(shade.color(night ? 0.09 : 0.05)))
        }
    }

    private mutating func paintReflection(_ context: inout GraphicsContext, x mx: Double, horizon: Double, lit: Double, scale: Double) {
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
                context.fill(path(deform(stroke, depth: 2, variance: 0.25)),
                             with: .color(Self.moonGlow.color(0.12 * (1 - jj / 8))))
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
