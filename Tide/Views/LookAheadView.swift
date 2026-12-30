import SwiftUI

/// Looking ahead, right on the home page. The moon grows and comes to the
/// middle, and the ring around it turns: drag to any day of the next lap and
/// the page becomes that day, sky and all.
///
/// It's a layer over the home page, not a new layout for it, so the page
/// underneath keeps its place and its painting.
struct LookAheadLayer: View {
    @EnvironmentObject private var store: CycleStore
    @Environment(\.colorScheme) private var colorScheme

    let today: Date
    /// Where the home page's moon is on the screen, asked for when it's needed.
    let homeMoon: () -> CGPoint
    let onClosed: () -> Void

    /// How many days from today is showing.
    @State private var offset = 0
    /// The day that's painted. Follows a moment after your finger settles.
    @State private var paintedOffset = 0
    /// Goes up with each new painting, so the newest one is on top.
    @State private var paintings = 0
    @State private var isOpen = false
    @State private var isClosing = false
    @State private var clock = ClockScroll()
    @State private var scroll = ScrollSpot()
    @State private var selected: Suggestion?
    @State private var showPhase = false

    private static let sky: CGFloat = 560
    private static let moonY: CGFloat = 332
    private static let paintingHeight: CGFloat = 2200

    /// Kept outside the view's state, so scrolling doesn't redraw the page.
    private final class ScrollSpot { var y: CGFloat = 0 }

    var body: some View {
        let ahead = LookAhead(calendar: store.cycle, today: today, habits: store.habits)
        // the cycle can change underneath, when a period comes in from Health
        let shown = clamped(offset, in: ahead)
        let page = ahead.page(offset: shown)
        let sky = ahead.page(offset: clamped(paintedOffset, in: ahead)).painting
        let deepSky = sky.lightText || colorScheme == .dark

        ZStack(alignment: .top) {
            Palette.paper.ignoresSafeArea()
                .opacity(isOpen ? 1 : 0)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    GeometryReader { geo in
                        let width = geo.size.width
                        ZStack(alignment: .top) {
                            title(page, ahead: ahead, offset: shown,
                                  color: deepSky ? Color(hex: 0xFBF4EA) : Color(hex: 0x2A2420))
                                .opacity(isOpen ? 1 : 0)
                            dial(page, ahead: ahead, offset: shown, deepSky: deepSky)
                                .modifier(MoonFlight(isOpen: isOpen, away: flight(width: width)))
                                .position(x: width / 2, y: Self.moonY)
                        }
                    }
                    .frame(height: Self.moonY + MoonDial.reach * MoonSpot.grown + 22)

                    words(page, ahead: ahead, offset: shown)
                        .opacity(isOpen ? 1 : 0)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 80)
                }
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.frame(in: .named("lookAhead")).minY
                } action: { y in
                    scroll.y = y
                    let past = y < -4
                    if past != clock.past { withAnimation(.easeInOut(duration: 0.25)) { clock.past = past } }
                }
                .background(alignment: .top) {
                    painting(sky).opacity(isOpen ? 1 : 0)
                }
            }
            .coordinateSpace(name: "lookAhead")
            .ignoresSafeArea()

            ScrolledClockFade(scroll: clock).opacity(isOpen ? 1 : 0)
        }
        .popUp(item: $selected) { item in
            SupportSheet(suggestion: item, moment: page.moment).environmentObject(store)
        }
        .phasePopUp(isPresented: $showPhase, phase: page.phase, today: ahead.todayDay)
        .task(id: offset) {
            guard offset != paintedOffset else { return }
            // paint once the finger rests, not for every day it passes
            try? await Task.sleep(for: .milliseconds(180))
            guard !Task.isCancelled, !isClosing else { return }
            withAnimation(.easeInOut(duration: 0.45)) {
                paintings += 1
                paintedOffset = offset
            }
            SheetPaint.state = ahead.page(offset: clamped(offset, in: ahead)).painting
        }
        .onAppear {
            withAnimation(.spring(duration: 0.6, bounce: 0)) { isOpen = true }
        }
        .onDisappear { SheetPaint.state = store.page(for: today).painting }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { close() }
    }

    private func clamped(_ offset: Int, in ahead: LookAhead) -> Int {
        ahead.isWaiting ? 0 : min(max(offset, 0), ahead.length - 1)
    }

    /// How far the moon has to go to be back where the home page has it.
    private func flight(width: CGFloat) -> CGSize {
        let home = homeMoon()
        return CGSize(width: home.x - width / 2, height: home.y - Self.moonY - scroll.y)
    }

    private func close() {
        guard !isClosing else { return }
        isClosing = true
        withAnimation(.spring(duration: 0.5, bounce: 0)) {
            offset = 0
            isOpen = false
        } completion: { onClosed() }
    }

    // MARK: the sky

    private func painting(_ sky: PaintingState) -> some View {
        ZStack(alignment: .top) {
            GeometryReader { geo in
                WatercolorPage(state: sky, skyHeight: Self.sky, night: colorScheme == .dark,
                               moon: .init(center: CGPoint(x: geo.size.width / 2, y: Self.moonY),
                                           radius: MoonSpot.radius * MoonSpot.grown))
                    .equatable()
            }
            .id(paintings)
            .zIndex(Double(paintings))
            // the new one comes in over the old one, so there's never a gap
            .transition(.asymmetric(insertion: .opacity,
                                    removal: .opacity.animation(.linear(duration: 0.2).delay(0.7))))
        }
        .frame(height: Self.paintingHeight)
    }

    private func title(_ page: DayPage, ahead: LookAhead, offset: Int, color: Color) -> some View {
        let date = ahead.date(offset: offset).formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        return ZStack(alignment: .top) {
            VStack(spacing: 8) {
                Text("\(ahead.distance(offset: offset)) · \(date)".lowercased())
                    .font(TideFont.label(11))
                    .tracking(1.6)
                    .foregroundStyle(color.opacity(0.88))
                Text(page.moment.name)
                    .font(TideFont.display(46))
                    .italic()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .foregroundStyle(color)
                // past the next period it would be a guess about a guess
                if !ahead.isEstimate(offset: offset) {
                    Text(page.periodLine)
                        .font(TideFont.label(11))
                        .tracking(1.2)
                        .foregroundStyle(color.opacity(0.8))
                }
            }
            .padding(.top, 84)
            .padding(.horizontal, 24)

            HStack {
                Spacer()
                Button(action: close) {
                    Text("close")
                        .font(TideFont.label(11))
                        .tracking(1.2)
                        .foregroundStyle(color.opacity(0.8))
                        .padding(10)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 50)
            .padding(.horizontal, 12)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: the ring

    private func dial(_ page: DayPage, ahead: LookAhead, offset: Int, deepSky: Bool) -> some View {
        let scale = MoonSpot.grown
        let side = MoonDial.reach * scale * 2
        let now = MoonDial.point(turn: (Double(ahead.wheelDay(offset: 0)) - 0.5) / Double(ahead.length),
                                 center: .zero, radius: MoonSpot.ring * scale + 26)
        return ZStack {
            MoonDial(ahead: ahead, offset: offset, state: page.painting, deepSky: deepSky, scale: scale)
                .allowsHitTesting(false)

            if offset != 0 {
                Text("today")
                    .font(TideFont.label(11))
                    .tracking(1.6)
                    .foregroundStyle((deepSky ? Color(hex: 0xFBF4EA) : Color(hex: 0x2A2420)).opacity(0.8))
                    .offset(x: now.x, y: now.y)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }

            Color.clear
                .frame(width: side + 24, height: side + 24)
                // only the ring turns, so the page still scrolls around it
                .contentShape(RingBand(thickness: 58), eoFill: true)
                .highPriorityGesture(
                    DragGesture(minimumDistance: 0).onChanged { touch in
                        turn(to: touch.location, side: side + 24, ahead: ahead)
                    }
                )
                .accessibilityElement()
                .accessibilityLabel("look ahead")
                .accessibilityValue("\(ahead.date(offset: offset).formatted(.dateTime.weekday(.wide).month(.wide).day())), \(ahead.distance(offset: offset)), \(page.moment.name)")
                .accessibilityAdjustableAction { direction in
                    guard !ahead.isWaiting else { return }
                    switch direction {
                    case .increment: self.offset = min(offset + 1, ahead.length - 1)
                    case .decrement: self.offset = max(offset - 1, 0)
                    @unknown default: break
                    }
                }

            Button(action: close) {
                Circle().fill(Color.clear).contentShape(Circle())
            }
            .buttonStyle(.plain)
            .frame(width: MoonSpot.radius * scale * 2, height: MoonSpot.radius * scale * 2)
            .accessibilityLabel("back to today")
        }
        .frame(width: side, height: side)
        .sensoryFeedback(.selection, trigger: offset)
    }

    private func turn(to point: CGPoint, side: CGFloat, ahead: LookAhead) {
        guard isOpen, !isClosing, !ahead.isWaiting else { return }
        let angle: Double = atan2(Double(point.y - side / 2), Double(point.x - side / 2))
        let around = (angle + Double.pi / 2) / (2 * Double.pi)
        let next = ahead.offset(forDay: ahead.day(at: around))
        if next != offset { offset = next }
    }

    // MARK: the day

    private func words(_ page: DayPage, ahead: LookAhead, offset: Int) -> some View {
        VStack(spacing: 40) {
            hint(ahead: ahead, offset: offset)

            VStack(spacing: 6) {
                small("energy")
                Text(page.readings.energyLabel)
                    .font(TideFont.display(26))
                    .italic()
                    .foregroundStyle(Palette.ink)
                Text(page.readings.energyWhy)
                    .font(TideFont.body(16))
                    .italic()
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Palette.ink.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 12)
            .background { PaperGlow() }

            if page.support.count == 4 {
                SupportRow(art: .eat, title: "eat", pick: page.support[0]) { selected = $0 }
                SupportRow(art: .sip, title: "sip", pick: page.support[1]) { selected = $0 }
                SupportRow(art: .move, title: "move", pick: page.support[2]) { selected = $0 }
                SupportRow(art: .task, title: "do", pick: page.support[3]) { selected = $0 }
            }

            VStack(spacing: 6) {
                small("feel")
                Text(page.detail.expect.prefix(3).joined(separator: " · "))
                    .font(TideFont.body(17))
                    .italic()
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 12)
            .background { PaperGlow() }

            VStack(spacing: 22) {
                InkLink(title: "more on the \(page.phase.name) phase") { showPhase = true }
                if !ahead.isWaiting {
                    Text("days ahead are estimates. they update when you log a period.")
                        .font(TideFont.body(14))
                        .italic()
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Palette.ink.opacity(0.7))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func hint(ahead: LookAhead, offset: Int) -> some View {
        if offset == 0 {
            Text(ahead.isWaiting
                 ? "the days ahead are on hold until your period starts. log it and they'll come back."
                 : "drag around the moon to look ahead")
                .font(TideFont.body(16))
                .italic()
                .multilineTextAlignment(.center)
                .foregroundStyle(Palette.ink.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 8)
                .background { PaperGlow() }
        } else {
            Button(action: close) {
                Text("← back to today")
                    .font(TideFont.label(12))
                    .tracking(1.4)
                    .foregroundStyle(Palette.ink.opacity(0.85))
                    .padding(.vertical, 10)
                    .padding(.horizontal, 14)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .background { PaperGlow() }
        }
    }

    private func small(_ text: String) -> some View {
        Text(text)
            .font(TideFont.label(11))
            .tracking(2.2)
            .foregroundStyle(Palette.ink.opacity(0.72))
    }
}

/// The moon's trip between its spot on the home page and the middle.
private struct MoonFlight: ViewModifier {
    let isOpen: Bool
    let away: CGSize

    func body(content: Content) -> some View {
        content
            .scaleEffect(isOpen ? 1 : 1 / MoonSpot.grown)
            .offset(isOpen ? .zero : away)
    }
}

/// The part of the ring that can be touched: a band around the edge.
private struct RingBand: Shape {
    let thickness: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path(ellipseIn: rect)
        path.addEllipse(in: rect.insetBy(dx: thickness, dy: thickness))
        return path
    }
}

/// Whether a page has scrolled. Only the fade under the clock watches it, so
/// starting to scroll doesn't work out the whole page again.
final class ClockScroll: ObservableObject {
    @Published var past = false
}

struct ScrolledClockFade: View {
    @ObservedObject var scroll: ClockScroll

    var body: some View {
        ClockFade().opacity(scroll.past ? 1 : 0)
    }
}

/// Keeps words from sitting sharply under the clock once a page scrolls. One
/// soft piece: solid behind the clock, then a long, even fade into the
/// painting, so there's no edge.
struct ClockFade: View {
    var body: some View {
        GeometryReader { geo in
            let top = geo.safeAreaInsets.top
            let fade: CGFloat = 40
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(Palette.paper.opacity(0.35))
                .frame(height: top + fade)
                .mask(
                    LinearGradient(stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black, location: top / (top + fade) * 0.85),
                        .init(color: .black.opacity(0.5), location: (top / (top + fade) + 1) / 2),
                        .init(color: .clear, location: 1)
                    ], startPoint: .top, endPoint: .bottom)
                )
                .offset(y: -top)
        }
        .allowsHitTesting(false)
    }
}
