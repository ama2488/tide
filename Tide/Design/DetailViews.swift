import SwiftUI

// The richer half of the day's page: body forecast, hormones, plate,
// movement and what you might notice. All hand-drawn, all tappable.

// MARK: - Flow layout for chips

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                y += rowHeight + lineSpacing
                x = 0
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                y += rowHeight + lineSpacing
                x = bounds.minX
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// A soft painted pill.
struct Chip: View {
    let text: String
    var color: Color = Palette.ink
    var faded: Bool = false

    var body: some View {
        Text(text)
            .font(TideFont.body(14))
            .foregroundStyle(faded ? Palette.soft : Palette.ink)
            .padding(.vertical, 6)
            .padding(.horizontal, 12)
            .background {
                WobblyCapsule(seed: UInt64(text.count * 3 + 1), amount: 0.8)
                    .fill(color.opacity(faded ? 0.07 : 0.16))
            }
    }
}

struct ChipCloud: View {
    let items: [String]
    var color: Color = Palette.ink
    var faded: Bool = false

    var body: some View {
        FlowLayout(spacing: 8, lineSpacing: 8) {
            ForEach(items, id: \.self) { Chip(text: $0, color: color, faded: faded) }
        }
    }
}

/// A section heading with a short subtitle.
struct SectionTitle: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Eyebrow(title)
            if let subtitle {
                Text(subtitle)
                    .font(TideFont.body(15))
                    .italic()
                    .foregroundStyle(Palette.soft)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Meters

/// A painted bar filled to a level.
struct PaintedMeter: View {
    let value: Double
    let color: Color
    var height: CGFloat = 10

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                WobblyCapsule(seed: 3, amount: 0.6)
                    .fill(Palette.faint.opacity(0.6))
                WobblyCapsule(seed: 7, amount: 0.6)
                    .fill(color.opacity(0.7))
                    .frame(width: max(height, geo.size.width * CGFloat(min(max(value, 0), 1))))
            }
        }
        .frame(height: height)
    }
}

extension BodySignal {
    var color: Color {
        switch self {
        case .strength, .recovery: Color(hex: 0x8FA37A)
        case .metabolism, .temperature: Color(hex: 0xC98A5A)
        case .sleep, .digestion: Color(hex: 0x7FA3A8)
        case .mood, .focus: Color(hex: 0xE2AE52)
        case .libido: Color(hex: 0xD97F7F)
        }
    }
}

// MARK: - Body forecast

/// Nine small meters for today. Tap one to see it across the whole cycle.
struct BodyForecastGrid: View {
    let page: DayPage
    let onSelect: (BodySignal) -> Void

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16, alignment: .top), count: 3),
                  alignment: .leading, spacing: 20) {
            ForEach(BodySignal.allCases) { signal in
                let v = page.value(signal)
                Button { onSelect(signal) } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Eyebrow(signal.label)
                        PaintedMeter(value: v, color: signal.color)
                        Text(signal.word(for: v))
                            .font(TideFont.body(14))
                            .italic()
                            .foregroundStyle(Palette.ink)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
            }
        }
    }
}

/// One signal across the whole cycle, with today marked.
struct CycleSparkline: View {
    let values: [Double]   // one per cycle day
    let today: Int
    let calendar: CycleCalendar
    let color: Color

    var body: some View {
        Canvas { context, size in
            let w = Double(size.width), h = Double(size.height)
            let left = 4.0, right = w - 4, top = 10.0, bottom = h - 16
            let n = max(values.count, 2)
            func point(_ i: Int) -> CGPoint {
                CGPoint(x: left + Double(i) / Double(n - 1) * (right - left),
                        y: bottom - values[i] * (bottom - top))
            }

            // phase band
            for d in 1...calendar.cycleLength {
                let x0 = left + Double(d - 1) / Double(calendar.cycleLength) * (right - left)
                context.fill(Path(CGRect(x: x0, y: bottom + 8, width: (right - left) / Double(calendar.cycleLength) + 0.4, height: 3)),
                             with: .color(calendar.phase(forDay: d).color.opacity(0.7)))
            }

            // filled area
            var area = Path()
            area.move(to: CGPoint(x: left, y: bottom))
            for i in 0..<values.count { area.addLine(to: point(i)) }
            area.addLine(to: CGPoint(x: right, y: bottom))
            area.closeSubpath()
            context.fill(area, with: .color(color.opacity(0.18)))

            var line = Path()
            for i in 0..<values.count {
                if i == 0 { line.move(to: point(i)) } else { line.addLine(to: point(i)) }
            }
            context.stroke(line, with: .color(Palette.ink.opacity(0.6)), style: StrokeStyle(lineWidth: 1.3, lineJoin: .round))

            let i = min(max(today - 1, 0), values.count - 1)
            let p = point(i)
            context.fill(Path(ellipseIn: CGRect(x: Double(p.x) - 9, y: Double(p.y) - 9, width: 18, height: 18)),
                         with: .color(color.opacity(0.4)))
            context.fill(Path(ellipseIn: CGRect(x: Double(p.x) - 3.5, y: Double(p.y) - 3.5, width: 7, height: 7)),
                         with: .color(Palette.ink))
        }
    }
}

struct SignalSheet: View {
    @Environment(\.dismiss) private var dismiss
    let signal: BodySignal
    let page: DayPage
    let calendar: CycleCalendar

    var body: some View {
        let values = (1...calendar.cycleLength).map { day -> Double in
            let all = CycleBlend.values(day: day, calendar: calendar) { $0.detail.forecast }
            return all[BodySignal.allCases.firstIndex(of: signal) ?? 0]
        }
        let v = page.value(signal)

        ZStack {
            PaperBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 26) {
                    SheetHeader(title: signal.label) { dismiss() }
                    VStack(alignment: .leading, spacing: 6) {
                        Text(signal.word(for: v))
                            .font(TideFont.display(36))
                            .italic()
                        Eyebrow("today · day \(page.cycleDay) · \(page.moment.name)")
                    }
                    CycleSparkline(values: values, today: page.cycleDay, calendar: calendar, color: signal.color)
                        .frame(height: 150)
                    HStack {
                        Eyebrow("day 1")
                        Spacer()
                        Eyebrow("ovulation ~ day \(calendar.ovulationDay)")
                        Spacer()
                        Eyebrow("day \(calendar.cycleLength)")
                    }
                    Prose(title: "across your cycle", text: signal.explanation)
                }
                .padding(28)
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Palette.paper)
        .presentationCornerRadius(28)
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Hormones

extension HormoneModel.Hormone {
    var color: Color {
        switch self {
        case .estrogen: Color(hex: 0xE2AE52)
        case .progesterone: Color(hex: 0x9A6B88)
        case .testosterone: Color(hex: 0xC2654C)
        case .lh: Color(hex: 0x8FA37A)
        case .fsh: Color(hex: 0x7FA3A8)
        }
    }
}

/// Five rows: level, direction and a word for each hormone today.
struct HormonePanel: View {
    let model: HormoneModel
    let day: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 14) {
                ForEach(HormoneModel.Hormone.allCases) { h in
                    let v = model.level(h, day: day)
                    let trend = model.trend(h, day: day)
                    HStack(spacing: 12) {
                        Text(h.name)
                            .font(TideFont.body(16))
                            .foregroundStyle(Palette.ink)
                            .frame(width: 104, alignment: .leading)
                        PaintedMeter(value: v, color: h.color, height: 9)
                        Text(trend.arrow)
                            .font(TideFont.body(16))
                            .foregroundStyle(Palette.soft)
                            .frame(width: 16)
                        Text(HormoneModel.word(v))
                            .font(TideFont.label(10))
                            .foregroundStyle(Palette.soft)
                            .frame(width: 62, alignment: .trailing)
                    }
                }
                HStack {
                    Spacer()
                    Text("the full picture →")
                        .font(TideFont.label(10))
                        .tracking(1)
                        .foregroundStyle(Palette.soft)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }
}

/// All five hormones across the cycle, with today marked, and what each does.
struct HormoneSheet: View {
    @Environment(\.dismiss) private var dismiss
    let model: HormoneModel
    let day: Int

    var body: some View {
        let calendar = model.calendar
        ZStack {
            PaperBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 28) {
                    SheetHeader(title: "hormones · day \(day)") { dismiss() }

                    Canvas { context, size in
                        let w = Double(size.width), h = Double(size.height)
                        let left = 4.0, right = w - 4, top = 8.0, bottom = h - 16
                        for d in 1...calendar.cycleLength {
                            let x0 = left + Double(d - 1) / Double(calendar.cycleLength) * (right - left)
                            context.fill(Path(CGRect(x: x0, y: bottom + 8, width: (right - left) / Double(calendar.cycleLength) + 0.4, height: 3)),
                                         with: .color(calendar.phase(forDay: d).color.opacity(0.7)))
                        }
                        for hormone in HormoneModel.Hormone.allCases {
                            var path = Path()
                            for i in 0...80 {
                                let x = Double(i) / 80
                                let p = CGPoint(x: left + x * (right - left), y: bottom - model.level(hormone, at: x) * (bottom - top))
                                if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
                            }
                            context.stroke(path, with: .color(hormone.color.opacity(0.9)),
                                           style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                        }
                        let tx = left + (Double(min(day, calendar.cycleLength)) - 0.5) / Double(calendar.cycleLength) * (right - left)
                        var marker = Path()
                        marker.move(to: CGPoint(x: tx, y: top - 4))
                        marker.addLine(to: CGPoint(x: tx, y: bottom + 4))
                        context.stroke(marker, with: .color(Palette.ink.opacity(0.5)), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
                    }
                    .frame(height: 190)

                    VStack(alignment: .leading, spacing: 22) {
                        ForEach(HormoneModel.Hormone.allCases) { h in
                            let v = model.level(h, day: day)
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 10) {
                                    WobblyCircle(seed: UInt64(h.rawValue.count), wobble: 0.1, closed: true)
                                        .fill(h.color)
                                        .frame(width: 10, height: 10)
                                    Text(h.name).font(TideFont.body(19))
                                    Spacer()
                                    Eyebrow("\(HormoneModel.word(v)) · \(model.trend(h, day: day).word)")
                                }
                                Text(h.role)
                                    .font(TideFont.body(15))
                                    .lineSpacing(3)
                                    .foregroundStyle(Palette.soft)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    Text("curves are an illustration scaled to your cycle, not lab values.")
                        .font(TideFont.label(10))
                        .foregroundStyle(Palette.soft)
                }
                .padding(28)
            }
        }
        .presentationDetents([.large])
        .presentationBackground(Palette.paper)
        .presentationCornerRadius(28)
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Plate

/// A plate split by how much to lean on carbs, protein and fat today.
struct PlateGraphic: View {
    let carbs: Double
    let protein: Double
    let fat: Double

    static let carbColor = Color(hex: 0xE2AE52)
    static let proteinColor = Color(hex: 0xC2654C)
    static let fatColor = Color(hex: 0x8FA37A)

    var body: some View {
        Canvas { context, size in
            let d = Double(min(size.width, size.height)) - 4
            let c = CGPoint(x: Double(size.width) / 2, y: Double(size.height) / 2)
            let r = d / 2
            let total = max(carbs + protein + fat, 0.01)
            let parts: [(Double, Color)] = [(carbs, Self.carbColor), (protein, Self.proteinColor), (fat, Self.fatColor)]

            var start = -90.0
            for (value, color) in parts {
                let sweep = value / total * 360
                var wedge = Path()
                wedge.move(to: c)
                wedge.addArc(center: c, radius: r * 0.86, startAngle: .degrees(start + 2), endAngle: .degrees(start + sweep - 2), clockwise: false)
                wedge.closeSubpath()
                context.fill(wedge, with: .color(color.opacity(0.55)))
                start += sweep
            }
            // the plate rim
            let rect = CGRect(x: Double(c.x) - r, y: Double(c.y) - r, width: d, height: d)
            context.stroke(WobblyCircle(seed: 21, wobble: 0.025).path(in: rect), with: .color(Palette.ink.opacity(0.55)), lineWidth: 1)
            context.stroke(WobblyCircle(seed: 22, wobble: 0.03).path(in: rect.insetBy(dx: r * 0.1, dy: r * 0.1)),
                           with: .color(Palette.ink.opacity(0.18)), lineWidth: 0.8)
        }
    }
}

struct PlateCard: View {
    let detail: MomentDetail

    private func emphasis(_ v: Double) -> String {
        v >= 0.75 ? "lean in" : v >= 0.55 ? "steady" : "lighter"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .center, spacing: 20) {
                PlateGraphic(carbs: detail.carbs, protein: detail.protein, fat: detail.fat)
                    .frame(width: 120, height: 120)
                VStack(alignment: .leading, spacing: 10) {
                    legend("protein", PlateGraphic.proteinColor, detail.protein)
                    legend("carbs", PlateGraphic.carbColor, detail.carbs)
                    legend("fats", PlateGraphic.fatColor, detail.fat)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Eyebrow("key nutrients")
                ChipCloud(items: detail.nutrients, color: PlateGraphic.proteinColor)
            }
            VStack(alignment: .leading, spacing: 8) {
                Eyebrow("reach for")
                Text(detail.foods.joined(separator: "  ·  "))
                    .font(TideFont.body(16))
                    .lineSpacing(4)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !detail.easeOff.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Eyebrow("ease off")
                    ChipCloud(items: detail.easeOff, color: Palette.ink, faded: true)
                }
            }
        }
    }

    private func legend(_ name: String, _ color: Color, _ v: Double) -> some View {
        HStack(spacing: 10) {
            WobblyCircle(seed: UInt64(name.count), wobble: 0.1, closed: true)
                .fill(color.opacity(0.7))
                .frame(width: 12, height: 12)
            Text(name).font(TideFont.body(16))
            Text(emphasis(v)).font(TideFont.label(10)).foregroundStyle(Palette.soft)
        }
    }
}

// MARK: - Movement

struct MovementCard: View {
    let detail: MomentDetail

    private let steps = ["rest", "gentle", "moderate", "strong", "all out"]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text(MomentDetail.intensityWord(detail.intensity))
                    .font(TideFont.display(28))
                    .italic()
                Spacer()
                Eyebrow("today's intensity")
            }

            // five painted segments from rest to all out
            HStack(spacing: 6) {
                ForEach(0..<5, id: \.self) { i in
                    let threshold = Double(i) / 5 + 0.1
                    WobblyCapsule(seed: UInt64(i + 40), amount: 0.6)
                        .fill(detail.intensity >= threshold ? Color(hex: 0x8FA37A).opacity(0.25 + 0.15 * Double(i)) : Palette.faint.opacity(0.5))
                        .frame(height: 12 + CGFloat(i) * 5)
                }
            }
            .frame(height: 34, alignment: .bottom)
            HStack {
                Eyebrow(steps.first ?? "")
                Spacer()
                Eyebrow(steps.last ?? "")
            }

            VStack(alignment: .leading, spacing: 8) {
                Eyebrow("best for today")
                ChipCloud(items: detail.bestFor, color: Color(hex: 0x8FA37A))
            }
        }
    }
}
