import SwiftUI

// Hand-drawn pencil illustrations with watercolor painted inside the lines,
// one for each answer on the day's page: eat, sip, move, do, ease off.

enum CategoryArtKind {
    case eat, sip, move, task, easeOff

    var color: Color {
        switch self {
        case .eat: Color(hex: 0xC2654C)
        case .sip: Color(hex: 0xE2AE52)
        case .move: Color(hex: 0x8FA37A)
        case .task: Color(hex: 0x9A6B88)
        case .easeOff: Color(hex: 0x8E9AAF)
        }
    }
}

struct CategoryArt: View {
    let kind: CategoryArtKind
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let s = Double(min(size.width, size.height)) / 100
                let ox = (Double(size.width) - 100 * s) / 2, oy = (Double(size.height) - 100 * s) / 2
                func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: ox + x * s, y: oy + y * s) }
                let ink = Palette.ink.opacity(0.72)
                let line = StrokeStyle(lineWidth: 0.75, lineCap: .round, lineJoin: .round)
                var wash = context
                wash.addFilter(.blur(radius: 1.6))
                let color = kind.color

                switch kind {
                case .eat:
                    // a bowl, steam curling up, a little sprig
                    var bowl = Path()
                    bowl.move(to: p(14, 54))
                    bowl.addCurve(to: p(86, 54), control1: p(16, 92), control2: p(84, 92))
                    bowl.closeSubpath()
                    wash.fill(bowl, with: .color(color.opacity(0.45)))
                    context.stroke(bowl, with: .color(ink), style: line)
                    var rim = Path()
                    rim.addEllipse(in: CGRect(x: ox + 14 * s, y: oy + 49 * s, width: 72 * s, height: 10 * s))
                    context.stroke(rim, with: .color(ink), style: line)
                    for (i, x) in [40.0, 52.0, 63.0].enumerated() {
                        let lift = sin(t * 0.9 + Double(i)) * 1.5
                        var steam = Path()
                        steam.move(to: p(x, 44))
                        steam.addCurve(to: p(x, 18 + lift), control1: p(x - 7, 36), control2: p(x + 7, 26))
                        context.stroke(steam, with: .color(ink.opacity(0.45)), style: line)
                    }
                    var sprig = Path()
                    sprig.move(to: p(70, 52)); sprig.addCurve(to: p(84, 36), control1: p(74, 46), control2: p(80, 40))
                    var leaf = Path()
                    leaf.move(to: p(78, 42)); leaf.addQuadCurve(to: p(90, 38), control: p(86, 44)); leaf.addQuadCurve(to: p(78, 42), control: p(82, 34))
                    wash.fill(leaf, with: .color(Color(hex: 0x8FA37A).opacity(0.6)))
                    context.stroke(sprig, with: .color(ink), style: line)
                    context.stroke(leaf, with: .color(ink), style: line)

                case .sip:
                    // a teacup on its saucer, steam, a floating leaf
                    var cup = Path()
                    cup.move(to: p(24, 46))
                    cup.addLine(to: p(70, 46))
                    cup.addCurve(to: p(28, 80), control1: p(70, 70), control2: p(60, 82))
                    cup.addCurve(to: p(24, 46), control1: p(22, 74), control2: p(22, 60))
                    cup.closeSubpath()
                    wash.fill(cup, with: .color(color.opacity(0.5)))
                    context.stroke(cup, with: .color(ink), style: line)
                    var handle = Path()
                    handle.move(to: p(69, 52)); handle.addCurve(to: p(66, 68), control1: p(84, 52), control2: p(82, 68))
                    context.stroke(handle, with: .color(ink), style: line)
                    var saucer = Path()
                    saucer.addEllipse(in: CGRect(x: ox + 12 * s, y: oy + 80 * s, width: 70 * s, height: 9 * s))
                    wash.fill(saucer, with: .color(color.opacity(0.2)))
                    context.stroke(saucer, with: .color(ink), style: line)
                    for (i, x) in [38.0, 52.0].enumerated() {
                        let lift = sin(t * 0.8 + Double(i) * 1.7) * 1.5
                        var steam = Path()
                        steam.move(to: p(x, 40))
                        steam.addCurve(to: p(x + 2, 14 + lift), control1: p(x - 8, 32), control2: p(x + 8, 22))
                        context.stroke(steam, with: .color(ink.opacity(0.45)), style: line)
                    }
                    var leaf = Path()
                    leaf.move(to: p(40, 50)); leaf.addQuadCurve(to: p(52, 49), control: p(47, 55)); leaf.addQuadCurve(to: p(40, 50), control: p(45, 44))
                    wash.fill(leaf, with: .color(Color(hex: 0x8FA37A).opacity(0.7)))

                case .move:
                    // a figure mid-dance on a sweeping brushstroke
                    var ribbon = Path()
                    ribbon.move(to: p(8, 82))
                    ribbon.addCurve(to: p(92, 70), control1: p(30, 64), control2: p(64, 92))
                    ribbon.addCurve(to: p(8, 82), control1: p(64, 100), control2: p(30, 74))
                    ribbon.closeSubpath()
                    wash.fill(ribbon, with: .color(color.opacity(0.45)))
                    let sway = sin(t * 1.2) * 3
                    let head = CGRect(x: ox + (47 + sway * 0.3) * s, y: oy + 12 * s, width: 10 * s, height: 10 * s)
                    context.stroke(Path(ellipseIn: head), with: .color(ink), style: line)
                    var figure = Path()
                    figure.move(to: p(52 + sway * 0.3, 22)); figure.addCurve(to: p(50, 50), control1: p(54, 32), control2: p(50, 40))
                    figure.move(to: p(52, 28)); figure.addCurve(to: p(30, 12 + sway), control1: p(44, 24), control2: p(36, 18))
                    figure.move(to: p(52, 28)); figure.addCurve(to: p(74, 18 - sway), control1: p(60, 26), control2: p(68, 22))
                    figure.move(to: p(50, 50)); figure.addCurve(to: p(40, 76), control1: p(46, 58), control2: p(42, 68))
                    figure.move(to: p(50, 50)); figure.addCurve(to: p(72, 60), control1: p(58, 56), control2: p(66, 62))
                    context.stroke(figure, with: .color(ink), style: line)
                    // a little skirt of color
                    var skirt = Path()
                    skirt.move(to: p(50, 46)); skirt.addQuadCurve(to: p(40, 58), control: p(42, 50))
                    skirt.addQuadCurve(to: p(62, 56), control: p(50, 62)); skirt.addQuadCurve(to: p(50, 46), control: p(58, 50))
                    wash.fill(skirt, with: .color(Color(hex: 0xC2654C).opacity(0.45)))

                case .task:
                    // a candle, its flame breathing, a few sparks
                    var candle = Path()
                    candle.addRoundedRect(in: CGRect(x: ox + 38 * s, y: oy + 44 * s, width: 24 * s, height: 44 * s),
                                          cornerSize: CGSize(width: 3 * s, height: 3 * s))
                    wash.fill(candle, with: .color(color.opacity(0.45)))
                    context.stroke(candle, with: .color(ink), style: line)
                    var drip = Path()
                    drip.move(to: p(44, 44)); drip.addQuadCurve(to: p(46, 54), control: p(43, 50))
                    context.stroke(drip, with: .color(ink.opacity(0.6)), style: line)
                    var wick = Path()
                    wick.move(to: p(50, 44)); wick.addLine(to: p(50, 38))
                    context.stroke(wick, with: .color(ink), style: line)
                    let f = 1 + sin(t * 3.1) * 0.06
                    var flame = Path()
                    flame.move(to: p(50, 38))
                    flame.addCurve(to: p(50, 38 - 20 * f), control1: p(40, 32), control2: p(46, 24))
                    flame.addCurve(to: p(50, 38), control1: p(56, 24), control2: p(60, 32))
                    wash.fill(flame, with: .color(Color(hex: 0xE2AE52).opacity(0.75)))
                    context.stroke(flame, with: .color(ink), style: line)
                    for (x, y) in [(28.0, 22.0), (72.0, 28.0), (66.0, 12.0)] {
                        let tw = 0.5 + 0.5 * sin(t * 1.4 + x)
                        var spark = Path()
                        spark.move(to: p(x - 3, y)); spark.addLine(to: p(x + 3, y))
                        spark.move(to: p(x, y - 3)); spark.addLine(to: p(x, y + 3))
                        context.stroke(spark, with: .color(Color(hex: 0xE2AE52).opacity(0.5 + 0.5 * tw)), lineWidth: 0.7)
                    }

                case .easeOff:
                    // a sleepy crescent moon with tiny stars
                    var moon = Path()
                    moon.move(to: p(56, 14))
                    moon.addCurve(to: p(56, 86), control1: p(20, 18), control2: p(20, 82))
                    moon.addCurve(to: p(56, 14), control1: p(38, 72), control2: p(38, 28))
                    moon.closeSubpath()
                    wash.fill(moon, with: .color(color.opacity(0.5)))
                    context.stroke(moon, with: .color(ink), style: line)
                    var eye = Path()
                    eye.move(to: p(36, 48)); eye.addQuadCurve(to: p(44, 48), control: p(40, 52))
                    context.stroke(eye, with: .color(ink), lineWidth: 0.6)
                    for (x, y) in [(70.0, 26.0), (80.0, 50.0), (68.0, 72.0)] {
                        let tw = 0.5 + 0.5 * sin(t * 1.1 + y)
                        var star = Path()
                        star.move(to: p(x - 3, y)); star.addLine(to: p(x + 3, y))
                        star.move(to: p(x, y - 3)); star.addLine(to: p(x, y + 3))
                        context.stroke(star, with: .color(ink.opacity(0.3 + 0.4 * tw)), lineWidth: 0.65)
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// One answer on the day's page, lettered quietly onto the painting:
/// the category, today's pick and how, then any of your own. Tap for the why.
/// A quiet link under a support row.
struct RowLink: Identifiable {
    let title: String
    let action: () -> Void
    var id: String { title }
}

struct SupportRow: View {
    let art: CategoryArtKind
    let title: String
    let pick: Suggestion?
    var corner: String? = nil
    var detail: String? = nil
    /// Other good picks for today, each with what it's best for.
    var options: [Suggestion] = []
    var extras: [Suggestion] = []
    var plain: String? = nil
    /// Optional quiet links under the row, e.g. today's meal ideas.
    var links: [RowLink] = []
    let onSelect: (Suggestion) -> Void

    /// The corner note (e.g. today's intensity) and the detail, as one line.
    private var detailLine: String? {
        let parts = [corner, detail].compactMap { $0 }.filter { !$0.isEmpty }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(spacing: 6) {
            Text(title)
                .font(TideFont.label(11))
                .tracking(2.2)
                .foregroundStyle(Palette.ink.opacity(0.72))

            if let pick {
                Button { onSelect(pick) } label: {
                    VStack(spacing: 4) {
                        Text(pick.name)
                            .font(TideFont.display(26))
                            .italic()
                            .foregroundStyle(Palette.ink)
                        Text(pick.action)
                            .font(TideFont.body(16))
                            .italic()
                            .foregroundStyle(Palette.ink.opacity(0.8))
                    }
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
            }

            if let plain {
                Text(plain)
                    .font(TideFont.display(22))
                    .italic()
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
            }

            if let detailLine {
                Text(detailLine)
                    .font(TideFont.body(15))
                    .italic()
                    .foregroundStyle(Palette.ink.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }

            // the other options, one quiet line each: name, then what it's for
            if !options.isEmpty {
                VStack(spacing: 5) {
                    Text("or, by need")
                        .font(TideFont.label(10))
                        .tracking(1.8)
                        .foregroundStyle(Palette.ink.opacity(0.6))
                        .padding(.bottom, 2)
                    ForEach(options) { option in
                        Button { onSelect(option) } label: {
                            (Text(option.name)
                                .font(TideFont.body(16))
                                .foregroundStyle(Palette.ink)
                             + Text("  for \(option.need ?? "")")
                                .font(TideFont.body(14))
                                .italic()
                                .foregroundStyle(Palette.ink.opacity(0.62)))
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressStyle())
                    }
                }
                .padding(.top, 14)
            }

            // your rituals and seeds, each on its own quiet line
            ForEach(extras) { extra in
                Button { onSelect(extra) } label: {
                    // set off on its own: a small label naming it yours (or seed
                    // cycling), then the name, then what's in it
                    VStack(spacing: 3) {
                        Text(extraLabel(extra))
                            .font(TideFont.label(10))
                            .tracking(1.8)
                            .foregroundStyle(Palette.ink.opacity(0.68))
                        Text(extra.name)
                            .font(TideFont.body(18))
                            .foregroundStyle(Palette.ink)
                        if !extra.details.isEmpty {
                            Text(extra.details.map { $0.lowercased() }.joined(separator: " · "))
                                .font(TideFont.body(15))
                                .italic()
                                .foregroundStyle(Palette.ink.opacity(0.78))
                        }
                    }
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .padding(.top, 12)
            }

            // a quiet way out to more, closing off the row
            if !links.isEmpty {
                VStack(spacing: 8) {
                    ForEach(links) { link in
                        Button(action: link.action) {
                            Text("\(link.title) →")
                                .font(TideFont.body(15))
                                .italic()
                                .foregroundStyle(Palette.ink.opacity(0.75))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(PressStyle())
                    }
                }
                .padding(.top, 14)
            }
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity)
        .background { PaperGlow() }
    }
}

/// The paper left a little lighter behind lettering, so words read on the paint.
struct PaperGlow: View {
    var body: some View {
        SoftPaper(opacity: 0.5, blur: 22)
            .padding(.horizontal, -10)
            .padding(.vertical, -14)
    }
}

/// A blurred patch of paper, worked out once as a small picture and stretched.
/// Scrolling only slides the picture along: there's no blur and no drawing to
/// do again on each frame, and the home page has about ten of these.
struct SoftPaper: View {
    let opacity: Double
    let blur: CGFloat

    var body: some View {
        GeometryReader { geo in
            let room = SoftOval.room * blur
            Image(uiImage: SoftOval.picture(size: geo.size, blur: blur))
                .resizable()
                .renderingMode(.template)
                .foregroundStyle(Palette.paper.opacity(opacity))
                .frame(width: geo.size.width + room * 2, height: geo.size.height + room * 2)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// An oval, blurred. It's so soft that a few dozen dots across is plenty.
enum SoftOval {
    /// How far past the oval the picture goes, in blurs.
    static let room: CGFloat = 3.25
    /// The blur, in dots of the small picture.
    private static let soft = 2.75
    private static let made = NSCache<NSString, UIImage>()

    static func picture(size: CGSize, blur: CGFloat) -> UIImage {
        // close sizes share one, as it's stretched to fit anyway
        let w = max((size.width / 4).rounded() * 4, 4), h = max((size.height / 4).rounded() * 4, 4)
        let key = "\(Int(w)) \(Int(h)) \(Int(blur * 10))" as NSString
        if let kept = made.object(forKey: key) { return kept }
        let small = soft / Double(blur)
        let pad = Double(room) * soft
        let across = Int((Double(w) * small + pad * 2).rounded()), down = Int((Double(h) * small + pad * 2).rounded())
        let image = draw(dots(across: across, down: down, pad: pad), across: across, down: down) ?? UIImage()
        made.setObject(image, forKey: key)
        return image
    }

    /// How solid each dot is, 0 to 1.
    static func dots(across: Int, down: Int, pad: Double) -> [Double] {
        let cx = Double(across) / 2, cy = Double(down) / 2
        let rx = max(cx - pad, 0.5), ry = max(cy - pad, 0.5)
        var sharp = [Double](repeating: 0, count: across * down)
        for y in 0..<down {
            for x in 0..<across {
                let u = (Double(x) + 0.5 - cx) / rx, v = (Double(y) + 0.5 - cy) / ry
                let out = hypot(u, v)
                // roughly how many dots inside the edge this is
                let steep = max(hypot(u / rx, v / ry) / max(out, 1e-6), 1e-6)
                sharp[y * across + x] = min(max(0.5 + (1 - out) / steep, 0), 1)
            }
        }
        let reach = Int((soft * 3).rounded(.up))
        var brush = (-reach...reach).map { exp(-Double($0 * $0) / (2 * soft * soft)) }
        let total = brush.reduce(0, +)
        brush = brush.map { $0 / total }

        var wide = sharp, both = sharp
        for y in 0..<down {
            for x in 0..<across {
                var sum = 0.0
                for k in max(-reach, -x)...min(reach, across - 1 - x) { sum += sharp[y * across + x + k] * brush[k + reach] }
                wide[y * across + x] = sum
            }
        }
        for y in 0..<down {
            for x in 0..<across {
                var sum = 0.0
                for k in max(-reach, -y)...min(reach, down - 1 - y) { sum += wide[(y + k) * across + x] * brush[k + reach] }
                both[y * across + x] = sum
            }
        }
        return both
    }

    private static func draw(_ dots: [Double], across: Int, down: Int) -> UIImage? {
        var bytes = [UInt8](repeating: 0, count: dots.count * 4)
        for (i, dot) in dots.enumerated() {
            let a = UInt8(min(max(dot * 255, 0), 255).rounded())
            for c in 0..<4 { bytes[i * 4 + c] = a }          // premultiplied white
        }
        let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        guard let provider = CGDataProvider(data: Data(bytes) as CFData),
              let image = CGImage(width: across, height: down, bitsPerComponent: 8, bitsPerPixel: 32,
                                  bytesPerRow: across * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: info,
                                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        else { return nil }
        return UIImage(cgImage: image)
    }
}

/// A small, fine basket: a slim handle, a flat rim and a few lines of weave.
struct BasketIcon: Shape {
    func path(in rect: CGRect) -> Path {
        // drawn on a 34 x 30 grid
        let sx = rect.width / 34, sy = rect.height / 30
        func p(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }
        var path = Path()
        // handle
        path.move(to: p(8.5, 12.5))
        path.addQuadCurve(to: p(17, 3.5), control: p(9, 4))
        path.addQuadCurve(to: p(25.5, 12.5), control: p(25, 4))
        // rim
        path.move(to: p(4, 12.8))
        path.addQuadCurve(to: p(30, 12.6), control: p(17, 11.6))
        // body
        path.move(to: p(5.2, 13.2))
        path.addQuadCurve(to: p(8.6, 26.2), control: p(7, 21))
        path.addQuadCurve(to: p(25.4, 26.2), control: p(17, 27.4))
        path.addQuadCurve(to: p(28.8, 13.2), control: p(27, 21))
        // weave
        path.move(to: p(12, 14.5)); path.addLine(to: p(12.6, 24.8))
        path.move(to: p(17, 14.2)); path.addLine(to: p(17, 25.2))
        path.move(to: p(22, 14.5)); path.addLine(to: p(21.4, 24.8))
        return path
    }
}
