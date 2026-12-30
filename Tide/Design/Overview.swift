import SwiftUI

// The overview at the top of the day, painted rather than charted:
// energy as a pool, attention as a bloom, hormones as two flowing strokes,
// and the nine body signals as blooms that swell with their level.

/// Tells what's inside whether it's scrolled into view, so moving art can
/// rest while nobody can see it.
struct WhileSeen<Content: View>: View {
    @ViewBuilder let content: (Bool) -> Content
    @State private var seen = true

    var body: some View {
        content(seen)
            .onGeometryChange(for: Bool.self) { proxy in
                guard let view = proxy.bounds(of: .scrollView) else { return true }
                return view.intersects(CGRect(origin: .zero, size: proxy.size))
            } action: { seen = $0 }
    }
}

/// Energy as a soft watercolor pool, gently moving.
struct EnergyOrb: View {
    let level: Double
    var color: Color = Color(hex: 0x5E8C95)

    var body: some View {
        WhileSeen { seen in art(moving: seen) }
    }

    private func art(moving: Bool) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: !moving)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let d = Double(min(size.width, size.height))
                let rect = CGRect(x: (Double(size.width) - d) / 2, y: (Double(size.height) - d) / 2, width: d, height: d)
                let blob = WobblyCircle(seed: 12, wobble: 0.06, closed: true).path(in: rect)
                context.fill(blob, with: .color(color.opacity(0.16)))

                var water = Path()
                let x0 = Double(rect.minX), bottom = Double(rect.maxY)
                let top = bottom - level * d * 0.9 - d * 0.05
                water.move(to: CGPoint(x: x0, y: bottom))
                for i in 0...30 {
                    let x = x0 + d * Double(i) / 30
                    water.addLine(to: CGPoint(x: x, y: top + 3 * sin(Double(i) / 30 * 2 * .pi * 1.3 + t * 1.4)))
                }
                water.addLine(to: CGPoint(x: x0 + d, y: bottom))
                water.closeSubpath()

                var pool = context
                pool.clip(to: blob)
                pool.addFilter(.blur(radius: 1))
                pool.fill(water, with: .color(color.opacity(0.72)))

                context.stroke(WobblyCircle(seed: 13, wobble: 0.06).path(in: rect),
                               with: .color(color.opacity(0.6)), lineWidth: 0.8)
            }
        }
    }
}

/// Attention as a bloom: a dense core when you're turned inward, a wide soft
/// halo when you're turned outward.
struct AttentionOrb: View {
    /// 0 = outward, 1 = inward
    let value: Double
    let color: Color

    var body: some View {
        Canvas { context, size in
            let d = Double(min(size.width, size.height))
            let cx = Double(size.width) / 2, cy = Double(size.height) / 2
            func rect(_ r: Double) -> CGRect { CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2) }

            let halo = d * 0.5 * (0.62 + 0.38 * (1 - value))
            var soft = context
            soft.addFilter(.blur(radius: 2))
            soft.fill(WobblyCircle(seed: 4, wobble: 0.12, closed: true).path(in: rect(halo)),
                      with: .color(color.opacity(0.22 + 0.2 * (1 - value))))

            let core = d * 0.5 * (0.16 + 0.42 * value)
            var dense = context
            dense.addFilter(.blur(radius: 0.8))
            dense.fill(WobblyCircle(seed: 5, wobble: 0.14, closed: true).path(in: rect(core)),
                       with: .color(color.opacity(0.85)))
        }
    }
}

/// Estrogen (gold) and progesterone (plum) as flowing painted strokes across
/// the cycle, with a fine line marking today.
struct HormoneWisp: View {
    let calendar: CycleCalendar
    let day: Int

    var body: some View {
        Canvas { context, size in
            let model = HormoneModel(calendar: calendar)
            let w = Double(size.width), h = Double(size.height)
            let left = 2.0, right = w - 2, top = h * 0.12, bottom = h * 0.88

            func stroke(_ base: GraphicsContext, _ hormone: HormoneModel.Hormone, _ color: Color) {
                var path = Path()
                for i in 0...60 {
                    let x = Double(i) / 60
                    let p = CGPoint(x: left + x * (right - left), y: bottom - model.level(hormone, at: x) * (bottom - top))
                    if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
                }
                var paint = base
                paint.addFilter(.blur(radius: 0.5))
                paint.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
            }
            stroke(context, .estrogen, HormoneModel.Hormone.estrogen.color)
            stroke(context, .progesterone, HormoneModel.Hormone.progesterone.color)

            let x = (Double(min(day, calendar.cycleLength)) - 0.5) / Double(calendar.cycleLength)
            // today: one dainty line through both curves
            let tx = left + x * (right - left)
            var today = Path()
            today.move(to: CGPoint(x: tx, y: top - 4))
            today.addLine(to: CGPoint(x: tx, y: bottom + 4))
            context.stroke(today, with: .color(Palette.ink.opacity(0.45)), lineWidth: 0.6)
        }
    }
}

/// One painted reading with its word and name. Tap for the explanation.
struct PaintedReading<Art: View>: View {
    let title: String
    let value: String
    let action: () -> Void
    @ViewBuilder let art: Art

    var body: some View {
        Button(action: action) {
            // the name sits right under the art, so names line up across
            // the row; the reading below can wrap as long as it needs
            VStack(spacing: 6) {
                art.frame(width: 84, height: 84)
                    .background {
                        SoftPaper(shape: Circle(), opacity: 0.55, blur: 10)
                            .frame(width: 96, height: 96)
                    }
                Eyebrow(title)
                Text(value)
                    .font(TideFont.body(15))
                    .italic()
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }
}

/// The nine body signals as blooms that swell with their level.
struct SignalBlooms: View {
    let page: DayPage
    let onSelect: (BodySignal) -> Void

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: 3),
                  spacing: 22) {
            ForEach(BodySignal.allCases) { signal in
                let v = page.value(signal)
                let seed = UInt64(signal.rawValue.count * 11)
                Button { onSelect(signal) } label: {
                    VStack(spacing: 6) {
                        ZStack {
                            WobblyCircle(seed: seed, wobble: 0.14, closed: true)
                                .fill(signal.color.opacity(0.12))
                                .frame(width: 46, height: 46)
                            WobblyCircle(seed: seed &+ 1, wobble: 0.16, closed: true)
                                .fill(signal.color.opacity(0.6))
                                .frame(width: 12 + 32 * v, height: 12 + 32 * v)
                                .blur(radius: 0.8)
                        }
                        .frame(height: 48)
                        Eyebrow(signal.label)
                        Text(signal.word(for: v))
                            .font(TideFont.body(14))
                            .italic()
                            .foregroundStyle(Palette.ink)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
            }
        }
    }
}

// MARK: - The support mosaic

enum MosaicItem: Identifiable {
    case pick(Suggestion)
    case easeOff([String])

    var id: String {
        switch self {
        case .pick(let s): s.id
        case .easeOff: "easeOff"
        }
    }
}

/// The small label for a line riding along in a swatch: seeds, or your own ritual.
func extraLabel(_ extra: Suggestion) -> String {
    if let tag = extra.tag { return tag }
    if extra.kind == .seeds {
        return extra.action.hasPrefix("time to switch") || extra.action.hasPrefix("new cycle") ? "seed cycling · switch today" : "seed cycling"
    }
    return "your ritual"
}

/// One answer to "what do I do today?": a full-width watercolor swatch with
/// tide's pick for the day, a little supporting detail, and your own rituals.
struct CategorySwatch: View {
    let title: String
    let kind: SuggestionKind
    let pick: Suggestion
    var note: String? = nil
    var chips: [String] = []
    var extras: [Suggestion] = []
    let onSelect: (Suggestion) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 10) {
                KindGlyph(kind: kind)
                    .stroke(Palette.ink.opacity(0.75), style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))
                    .frame(width: 24, height: 24)
                Text(title)
                    .font(TideFont.display(28))
                    .italic()
                    .foregroundStyle(Palette.ink)
                Spacer()
                if let note { Eyebrow(note) }
            }

            Button { onSelect(pick) } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(pick.name)
                        .font(TideFont.body(20))
                        .foregroundStyle(Palette.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(pick.action)
                        .font(TideFont.body(14.5))
                        .italic()
                        .foregroundStyle(Palette.soft)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("why →")
                        .font(TideFont.label(10))
                        .tracking(1)
                        .foregroundStyle(Palette.soft)
                        .padding(.top, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())

            if !chips.isEmpty {
                ChipCloud(items: chips, color: kind.color)
            }

            if !extras.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    WobblyLine(seed: UInt64(title.count + 5), amplitude: 0.6)
                        .stroke(kind.color.opacity(0.45), lineWidth: 1)
                        .frame(width: 48, height: 3)
                    ForEach(extras) { extra in
                        Button { onSelect(extra) } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Eyebrow(extraLabel(extra))
                                    Text(extra.kind == .seeds ? extra.name : extra.name)
                                        .font(TideFont.body(16))
                                        .foregroundStyle(Palette.ink)
                                        .multilineTextAlignment(.leading)
                                    if !extra.details.isEmpty {
                                        Text(extra.details.joined(separator: " · "))
                                            .font(TideFont.body(13.5))
                                            .italic()
                                            .foregroundStyle(Palette.soft)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                                Spacer()
                                Text("→").font(TideFont.body(15)).foregroundStyle(Palette.soft)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressStyle())
                    }
                }
            }
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(WatercolorBloom(color: kind.color, seed: UInt64(title.count * 13 + 7)))
    }
}

/// What to go easy on today, as a soft grey swatch.
struct EaseOffSwatch: View {
    let items: [String]
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Text("ease off")
                    .font(TideFont.display(24))
                    .italic()
                    .foregroundStyle(Palette.ink)
                Text(items.joined(separator: "  ·  "))
                    .font(TideFont.body(15))
                    .lineSpacing(3)
                    .foregroundStyle(Palette.soft)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 20)
            .padding(.horizontal, 22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(WatercolorBloom(color: Color(hex: 0x9C9088), seed: 77))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }
}
