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

/// One curated recommendation, as a painted card. Tap to read the reasoning.
struct SupportTile: View {
    let suggestion: Suggestion
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    KindIcon(kind: suggestion.kind, size: 44)
                    Spacer()
                    Text("why")
                        .font(TideFont.label(10))
                        .tracking(1)
                        .foregroundStyle(Palette.soft)
                        .padding(.top, 4)
                }
                .padding(.bottom, 2)
                Eyebrow(suggestion.kind.label)
                Text(suggestion.name)
                    .font(TideFont.body(18))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text(suggestion.action)
                    .font(TideFont.body(13.5))
                    .italic()
                    .foregroundStyle(Palette.soft)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 190, alignment: .topLeading)
            .background {
                let card = WobblyCapsule(seed: UInt64(suggestion.kind.rawValue.count * 13), amount: 1.2, cornerRadius: 24)
                ZStack(alignment: .bottomTrailing) {
                    Palette.paper
                    // a soft wash of the kind's color pooling in one corner
                    WobblyCircle(seed: UInt64(suggestion.name.count), wobble: 0.14, closed: true)
                        .fill(RadialGradient(colors: [suggestion.kind.color.opacity(0.3), suggestion.kind.color.opacity(0)],
                                             center: .center, startRadius: 0, endRadius: 120))
                        .frame(width: 220, height: 200)
                        .offset(x: 60, y: 60)
                        .blur(radius: 6)
                }
                .clipShape(card)
                .overlay(card.stroke(Palette.ink.opacity(0.18), lineWidth: 1))
                .shadow(color: Color.black.opacity(0.06), radius: 12, y: 6)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }
}

/// The reasoning behind one recommendation.
struct SupportSheet: View {
    @EnvironmentObject private var store: CycleStore
    @Environment(\.dismiss) private var dismiss

    let suggestion: Suggestion
    let moment: Moment
    @State private var editingRitual: Ritual?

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
