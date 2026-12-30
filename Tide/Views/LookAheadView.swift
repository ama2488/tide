import SwiftUI

/// The whole cycle as a wheel you can turn: drag to any day of the next lap and
/// that day shows underneath.
struct LookAheadView: View {
    @EnvironmentObject private var store: CycleStore
    @Environment(\.dismiss) private var dismiss

    let today: Date
    /// How many days from today is showing.
    @State private var offset = 0
    @State private var selected: Suggestion?
    @State private var showPhase = false

    var body: some View {
        let ahead = LookAhead(calendar: store.cycle, today: today, habits: store.habits)
        // the cycle can change underneath, when a period comes in from Health
        let shown = ahead.isWaiting ? 0 : min(offset, ahead.length - 1)
        let page = ahead.page(offset: shown)

        ZStack {
            PaperBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 30) {
                    SheetHeader(title: "look ahead") { dismiss() }

                    CycleWheel(ahead: ahead, offset: Binding(get: { shown }, set: { offset = $0 }))
                        .frame(maxWidth: 300)
                        .frame(maxWidth: .infinity)

                    day(page, ahead: ahead, offset: shown)

                    InkLink(title: "more on the \(page.phase.name) phase") { showPhase = true }

                    Text(ahead.isWaiting
                         ? "the days ahead are on hold until your period starts. log it and they'll come back."
                         : "days ahead are estimates. they update when you log a period.")
                        .font(TideFont.body(14))
                        .italic()
                        .foregroundStyle(Palette.soft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(28)
            }
        }
        .popUp(item: $selected) { item in
            SupportSheet(suggestion: item, moment: page.moment).environmentObject(store)
        }
        .sheet(isPresented: $showPhase) {
            PhaseDetailView(phase: page.phase, calendar: store.cycle, today: ahead.todayDay)
                .environmentObject(store)
                .presentationBackground(Palette.paper)
        }
        .presentationDetents([.large])
        .presentationBackground(Palette.paper)
        .presentationCornerRadius(28)
    }

    private func day(_ page: DayPage, ahead: LookAhead, offset: Int) -> some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 6) {
                Eyebrow(ahead.caption(offset: offset))
                Text("\(page.moment.name), \(page.readings.energyLabel)")
                    .font(TideFont.display(30))
                    .italic()
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(page.readings.energyWhy)
                    .font(TideFont.body(17))
                    .lineSpacing(3)
                    .foregroundStyle(Palette.ink.opacity(0.78))
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 18) {
                ForEach(Array(zip(["eat", "sip", "move", "do"], page.support)), id: \.0) { title, pick in
                    Button { selected = pick } label: {
                        row(title) {
                            Text(pick.name)
                                .font(TideFont.body(18))
                                .foregroundStyle(Palette.ink)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressStyle())
                }
                row("feel") {
                    Text(page.detail.expect.prefix(3).joined(separator: ", "))
                        .font(TideFont.body(16))
                        .foregroundStyle(Palette.ink.opacity(0.75))
                }
            }
        }
    }

    private func row(_ title: String, @ViewBuilder words: () -> some View) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Eyebrow(title).frame(width: 46, alignment: .leading)
            words()
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

// MARK: - The wheel

/// The cycle as a hand-drawn ring of four colored arcs, a small dot for each
/// day, and a big one to drag.
struct CycleWheel: View {
    let ahead: LookAhead
    @Binding var offset: Int

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let radius = side / 2 - 18

            ZStack {
                ForEach(Phase.allCases) { phase in
                    let b = ahead.calendar.bounds(of: phase), length = Double(ahead.length)
                    if b.end >= b.start {
                        WobblyArc(start: Double(b.start - 1) / length + 0.018, end: Double(b.end) / length - 0.018, seed: phase.seed)
                            .stroke(phase.color, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                            .padding(18)
                    }
                }

                ForEach(1...ahead.length, id: \.self) { day in
                    Circle()
                        .fill(Palette.paper.opacity(0.75))
                        .frame(width: 3, height: 3)
                        .offset(place(day, radius))
                }

                let now = ahead.wheelDay(offset: 0), shown = ahead.wheelDay(offset: offset)
                if offset != 0 {
                    WobblyCircle(seed: 6, wobble: 0.06, closed: true)
                        .fill(Palette.paper)
                        .overlay(WobblyCircle(seed: 6, wobble: 0.06).stroke(Palette.ink, lineWidth: 1.5))
                        .frame(width: 12, height: 12)
                        .offset(place(now, radius))
                    Eyebrow("today").offset(place(now, radius - 38))
                }
                WobblyCircle(seed: 5, wobble: 0.05, closed: true)
                    .fill(Palette.ink)
                    .overlay(WobblyCircle(seed: 5, wobble: 0.05).stroke(Palette.paper, lineWidth: 3))
                    .frame(width: 27, height: 27)
                    .offset(place(shown, radius))

                center
            }
            .frame(width: geo.size.width, height: geo.size.height)
            // only the ring turns the wheel, so the page still scrolls from the middle
            .contentShape(Ring(thickness: 60), eoFill: true)
            .highPriorityGesture(
                DragGesture(minimumDistance: 0).onChanged { touch in
                    turn(to: touch.location, in: geo.size)
                }
            )
        }
        .aspectRatio(1, contentMode: .fit)
        .sensoryFeedback(.selection, trigger: offset)
        .accessibilityElement()
        .accessibilityLabel("look ahead")
        .accessibilityValue("\(ahead.date(offset: offset).formatted(.dateTime.weekday(.wide).month(.wide).day())), \(ahead.caption(offset: offset))")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: step(1)
            case .decrement: step(-1)
            @unknown default: break
            }
        }
    }

    private var center: some View {
        let date = ahead.date(offset: offset)
        return VStack(spacing: 2) {
            Eyebrow(ahead.isEstimate(offset: offset) ? "around" : date.formatted(.dateTime.weekday(.abbreviated)))
            Text(date.formatted(.dateTime.day()))
                .font(TideFont.display(56))
                .monospacedDigit()
                .foregroundStyle(Palette.ink)
            Eyebrow(date.formatted(.dateTime.month(.abbreviated)))
        }
    }

    private func place(_ day: Int, _ radius: CGFloat) -> CGSize {
        let angle: Double = (Double(day) - 0.5) / Double(ahead.length) * 2 * Double.pi - Double.pi / 2
        let r = Double(radius)
        return CGSize(width: cos(angle) * r, height: sin(angle) * r)
    }

    private func turn(to point: CGPoint, in size: CGSize) {
        guard !ahead.isWaiting else { return }
        let angle: Double = atan2(Double(point.y - size.height / 2), Double(point.x - size.width / 2))
        let around = (angle + Double.pi / 2) / (2 * Double.pi)
        let next = ahead.offset(forDay: ahead.day(at: around))
        if next != offset { offset = next }
    }

    private func step(_ by: Int) {
        guard !ahead.isWaiting else { return }
        offset = min(max(offset + by, 0), ahead.length - 1)
    }
}

/// The part of the wheel that can be touched: a band around the edge.
private struct Ring: Shape {
    let thickness: CGFloat

    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let outer = CGRect(x: rect.midX - side / 2, y: rect.midY - side / 2, width: side, height: side)
        var path = Path(ellipseIn: outer.insetBy(dx: -8, dy: -8))
        path.addEllipse(in: outer.insetBy(dx: thickness, dy: thickness))
        return path
    }
}
