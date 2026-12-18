import SwiftUI

// The day's four curated recommendations, seeds and rituals.
// No checkboxes: tap anything to read the reasoning.

extension SuggestionKind {
    var color: Color {
        switch self {
        case .nourish: Color(hex: 0xC2654C)
        case .steep: Color(hex: 0xE2AE52)
        case .move: Color(hex: 0x8FA37A)
        case .tend: Color(hex: 0x9A6B88)
        case .seeds: Color(hex: 0xB08A5A)
        }
    }
}

/// A painted dot with a little line drawing for each kind.
struct KindIcon: View {
    let kind: SuggestionKind
    var size: CGFloat = 52

    var body: some View {
        ZStack {
            WobblyCircle(seed: UInt64(kind.rawValue.count * 7), wobble: 0.12, closed: true)
                .fill(kind.color.opacity(0.5))
                .blur(radius: 1.2)
            KindGlyph(kind: kind)
                .stroke(Palette.ink, style: StrokeStyle(lineWidth: 1.3, lineCap: .round, lineJoin: .round))
                .padding(size * 0.24)
        }
        .frame(width: size, height: size)
    }
}

/// Line drawings: a bowl, a cup, a figure, a candle, a seed.
struct KindGlyph: Shape {
    let kind: SuggestionKind

    func path(in rect: CGRect) -> Path {
        let w = Double(rect.width), h = Double(rect.height)
        let x0 = Double(rect.minX), y0 = Double(rect.minY)
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x0 + x * w, y: y0 + y * h) }

        var path = Path()
        switch kind {
        case .nourish: // bowl with steam
            path.move(to: p(0.08, 0.55))
            path.addQuadCurve(to: p(0.92, 0.55), control: p(0.5, 1.15))
            path.move(to: p(0.02, 0.55)); path.addLine(to: p(0.98, 0.55))
            path.move(to: p(0.4, 0.42)); path.addQuadCurve(to: p(0.4, 0.08), control: p(0.3, 0.25))
            path.move(to: p(0.6, 0.42)); path.addQuadCurve(to: p(0.6, 0.08), control: p(0.7, 0.25))
        case .steep: // cup with handle
            path.move(to: p(0.12, 0.35)); path.addLine(to: p(0.72, 0.35))
            path.addLine(to: p(0.68, 0.78))
            path.addQuadCurve(to: p(0.16, 0.78), control: p(0.42, 0.98))
            path.closeSubpath()
            path.move(to: p(0.72, 0.45))
            path.addQuadCurve(to: p(0.7, 0.68), control: p(0.98, 0.55))
            path.move(to: p(0.38, 0.25)); path.addQuadCurve(to: p(0.38, 0.02), control: p(0.3, 0.14))
        case .move: // a figure mid-stride
            path.addEllipse(in: CGRect(x: x0 + 0.42 * w, y: y0, width: 0.18 * w, height: 0.18 * h))
            path.move(to: p(0.5, 0.22)); path.addLine(to: p(0.48, 0.58))
            path.move(to: p(0.5, 0.32)); path.addLine(to: p(0.2, 0.22))
            path.move(to: p(0.5, 0.32)); path.addLine(to: p(0.8, 0.46))
            path.move(to: p(0.48, 0.58)); path.addLine(to: p(0.26, 0.98))
            path.move(to: p(0.48, 0.58)); path.addLine(to: p(0.74, 0.96))
        case .tend: // candle
            path.addRect(CGRect(x: x0 + 0.34 * w, y: y0 + 0.42 * h, width: 0.32 * w, height: 0.56 * h))
            path.move(to: p(0.5, 0.42)); path.addLine(to: p(0.5, 0.32))
            path.move(to: p(0.5, 0.02))
            path.addQuadCurve(to: p(0.5, 0.3), control: p(0.66, 0.2))
            path.addQuadCurve(to: p(0.5, 0.02), control: p(0.34, 0.2))
        case .seeds: // a seed
            path.move(to: p(0.5, 0.05))
            path.addQuadCurve(to: p(0.5, 0.95), control: p(0.95, 0.5))
            path.addQuadCurve(to: p(0.5, 0.05), control: p(0.05, 0.5))
            path.move(to: p(0.5, 0.2)); path.addLine(to: p(0.5, 0.8))
        }
        return path
    }
}

/// One curated recommendation on a loose watercolor bloom. Tap to read the reasoning.
/// `extras` (today's seeds, your own rituals of this kind) sit quietly beneath it.
struct SupportTile: View {
    let suggestion: Suggestion
    var extras: [Suggestion] = []
    let action: () -> Void
    var onExtra: (Suggestion) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: action) {
                VStack(alignment: .leading, spacing: 6) {
                    KindGlyph(kind: suggestion.kind)
                        .stroke(Palette.ink.opacity(0.75), style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))
                        .frame(width: 26, height: 26)
                        .padding(.bottom, 6)
                    Eyebrow(suggestion.kind.label)
                    Text(suggestion.name)
                        .font(TideFont.body(19))
                        .foregroundStyle(Palette.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    if let subline {
                        Text(subline)
                            .font(TideFont.body(13.5))
                            .italic()
                            .foregroundStyle(Palette.soft)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Text(suggestion.isRitual ? "open →" : "why →")
                        .font(TideFont.label(10))
                        .tracking(1)
                        .foregroundStyle(Palette.soft)
                        .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())

            if !extras.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    WobblyLine(seed: UInt64(suggestion.name.count), amplitude: 0.6)
                        .stroke(suggestion.kind.color.opacity(0.45), lineWidth: 1)
                        .frame(width: 40, height: 3)
                    ForEach(extras) { extra in
                        Button { onExtra(extra) } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Eyebrow(label(for: extra))
                                Text(extra.name)
                                    .font(TideFont.body(14.5))
                                    .foregroundStyle(Palette.ink)
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressStyle())
                    }
                }
                .padding(.top, 14)
            }
        }
        .padding(.vertical, 22)
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(WatercolorBloom(color: suggestion.kind.color, seed: UInt64(suggestion.name.count * 7 + 3)))
    }

    /// The short line under the name: the action for tide's picks; the
    /// protocol's items (or nothing) for your own rituals.
    private var subline: String? {
        guard suggestion.isRitual else { return suggestion.action }
        return suggestion.details.isEmpty ? nil : suggestion.details.joined(separator: " · ")
    }

    private func label(for extra: Suggestion) -> String {
        if extra.kind == .seeds {
            return extra.action.hasPrefix("time to switch") || extra.action.hasPrefix("new cycle") ? "seeds · switch today" : "seeds"
        }
        return extra.details.isEmpty ? "yours" : "yours · \(extra.details.count) \(extra.kind.itemNoun(extra.details.count))"
    }
}

/// A loose, uneven wash of color that fills the whole swatch, with a second
/// layer where the paint pooled and darker pigment collecting at the rim.
struct WatercolorBloom: View {
    let color: Color
    let seed: UInt64

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                WobblyBlob(seed: seed, wobble: 0.05)
                    .fill(color.opacity(0.17))
                WobblyBlob(seed: seed &+ 9, wobble: 0.1)
                    .fill(color.opacity(0.12))
                    .frame(width: w * 0.6, height: h * 0.55)
                    .offset(x: w * 0.14, y: h * 0.16)
                WobblyBlob(seed: seed, wobble: 0.05)
                    .stroke(color.opacity(0.26), lineWidth: 1.8)
                    .blur(radius: 1)
            }
            .frame(width: w, height: h)
            .blur(radius: 1.5)
        }
        .padding(-4)
        .allowsHitTesting(false)
    }
}

/// The reasoning behind one recommendation.
struct SupportSheet: View {
    @EnvironmentObject private var store: CycleStore
    @Environment(\.dismiss) private var dismiss

    let suggestion: Suggestion
    let moment: Moment
    @State private var editingRitual: Ritual?

    /// Your own history, when it has something to say about this one.
    private var patternNote: String? {
        guard !suggestion.isRitual else { return nil }
        let calendar = store.cycle
        return CycleInsights.make(periods: store.periods, checkIns: store.checkIns, calendar: calendar)
            .note(for: suggestion, moment: moment, calendar: calendar)
    }

    var body: some View {
        ZStack {
            PaperBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 26) {
                    SheetHeader(title: "\(suggestion.label) · \(moment.name)") { dismiss() }

                    KindIcon(kind: suggestion.kind, size: 64)

                    VStack(alignment: .leading, spacing: 10) {
                        Text(suggestion.name)
                            .font(TideFont.display(32))
                            .italic()
                            .foregroundStyle(Palette.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        if !suggestion.isRitual {
                            Text(suggestion.action)
                                .font(TideFont.body(18))
                                .foregroundStyle(Palette.soft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    if !suggestion.details.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Eyebrow("in this protocol")
                            ForEach(Array(suggestion.details.enumerated()), id: \.offset) { index, item in
                                HStack(alignment: .firstTextBaseline, spacing: 12) {
                                    WobblyCircle(seed: UInt64(index + 70), wobble: 0.08, closed: true)
                                        .fill(suggestion.kind.color)
                                        .frame(width: 8, height: 8)
                                    Text(item).font(TideFont.body(18))
                                }
                            }
                        }
                    }

                    WobblyLine(seed: 4, amplitude: 1)
                        .stroke(suggestion.kind.color, lineWidth: 1.5)
                        .frame(width: 64, height: 4)

                    Prose(title: suggestion.isRitual ? "your note" : "why now", text: suggestion.why)

                    if let note = patternNote {
                        Text(note)
                            .font(TideFont.body(16))
                            .italic()
                            .lineSpacing(3)
                            .foregroundStyle(Palette.ink.opacity(0.75))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if let ritual = store.ritual(for: suggestion) {
                        InkLink(title: "edit this ritual") { editingRitual = ritual }
                    }
                }
                .padding(28)
            }
        }
        .sheet(item: $editingRitual) { RitualEditor(existing: $0).environmentObject(store) }
        .presentationDetents([.medium, .large])
        .presentationBackground(Palette.paper)
        .presentationCornerRadius(28)
        .presentationDragIndicator(.visible)
    }
}

/// A ritual of the person's own, shown as a soft painted card.
struct RitualCard: View {
    let ritual: Ritual
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 5) {
                Eyebrow("\(ritual.kind.label) · yours")
                Text(ritual.name)
                    .font(TideFont.body(19))
                    .foregroundStyle(Palette.ink)
                if ritual.isProtocol {
                    Text(ritual.items.joined(separator: "  ·  "))
                        .font(TideFont.body(15))
                        .italic()
                        .foregroundStyle(Palette.soft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !ritual.note.isEmpty {
                    Text(ritual.note)
                        .font(TideFont.body(14))
                        .foregroundStyle(Palette.soft)
                }
            }
            .padding(.vertical, 18)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                WobblyCapsule(seed: UInt64(ritual.name.count + 3), amount: 1.4, cornerRadius: 24)
                    .fill(ritual.kind.color.opacity(0.13))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }
}
