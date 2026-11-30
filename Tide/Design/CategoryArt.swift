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

/// One answer on the day's page, set like a page from an illustrated book:
/// the drawing on one side, the words on the other, alternating down the page.
struct SupportRow: View {
    let art: CategoryArtKind
    let title: String
    let pick: Suggestion?
    var corner: String? = nil
    var detail: String? = nil
    var extras: [Suggestion] = []
    var plain: String? = nil
    let flipped: Bool
    let onSelect: (Suggestion) -> Void
    var onPlain: () -> Void = {}

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            if !flipped { illustration }
            words
            if flipped { illustration }
        }
    }

    /// The corner note (e.g. today's intensity) and the detail, as one line.
    private var detailLine: String? {
        let parts = [corner, detail].compactMap { $0 }.filter { !$0.isEmpty }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var illustration: some View {
        CategoryArt(kind: art)
            .frame(width: 104, height: 104)
            .padding(.top, 4)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(TideFont.display(28))
                .italic()
                .foregroundStyle(Palette.ink)

            if let pick {
                Button { onSelect(pick) } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(pick.name)
                            .font(TideFont.body(18))
                            .foregroundStyle(Palette.ink)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(pick.action)
                            .font(TideFont.body(14))
                            .italic()
                            .foregroundStyle(Palette.soft)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
            }

            if let plain {
                Button(action: onPlain) {
                    Text(plain)
                        .font(TideFont.body(15))
                        .lineSpacing(3)
                        .foregroundStyle(Palette.soft)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
            }

            // every category puts its extra line in the same place: under the pick
            if let detailLine {
                Text(detailLine)
                    .font(TideFont.body(14))
                    .italic()
                    .foregroundStyle(art.color)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ForEach(extras) { extra in
                Button { onSelect(extra) } label: {
                    (Text(extraLabel(extra) + " — ").italic().foregroundColor(Palette.soft)
                     + Text(extra.name).foregroundColor(Palette.ink)
                     + Text(extra.details.isEmpty ? "" : "  (\(extra.details.joined(separator: ", ")))").italic().foregroundColor(Palette.soft))
                        .font(TideFont.body(14.5))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
            }

            if pick != nil {
                Text("why →")
                    .font(TideFont.body(13))
                    .italic()
                    .foregroundStyle(Palette.soft)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
