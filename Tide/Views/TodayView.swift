import SwiftUI

/// One page per day, made as a piece of art and a quick reference for how to
/// support your hormones today. The detail lives one tap away, in "today in depth".
struct TodayView: View {
    @EnvironmentObject private var store: CycleStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var today = Date()
    @State private var sheet: TodaySheet?
    @State private var scrolledPastArt = false
    @State private var test = ScrollTest.asIs
    @Environment(\.colorScheme) private var colorScheme
    /// The mermaid's little first-visit guide.
    @AppStorage("tide.seenGuide") private var seenGuide = false
    @State private var showGuide = false
    @State private var lookingAhead = false
    @State private var moonPlace = MoonPlace()

    /// Where the moon is on the screen right now. Kept outside the view's
    /// state, so scrolling doesn't redraw the page.
    private final class MoonPlace { var center = CGPoint.zero }
    @ObservedObject private var quick = QuickActions.shared

    enum Reading: String { case energy, attention, hormones }

    enum TodaySheet: Identifiable {
        case depth, settings, logStart, logEnd, logToday
        case reading(Reading)
        case support(Suggestion)
        case signal(BodySignal)
        case hormones
        case meals
        case groceries
        case checkIn
        case rituals
        case habits

        /// Comes partway up the screen, over the day, instead of filling it.
        var isPopUp: Bool {
            switch self {
            case .reading, .support, .signal, .habits: true
            default: false
            }
        }

        var id: String {
            switch self {
            case .depth: "depth"
            case .settings: "settings"
            case .logStart: "logStart"
            case .logEnd: "logEnd"
            case .logToday: "logToday"
            case .reading(let r): "reading.\(r.rawValue)"
            case .support(let s): "support.\(s.id)"
            case .signal(let b): "signal.\(b.rawValue)"
            case .hormones: "hormones"
            case .meals: "meals"
            case .groceries: "groceries"
            case .checkIn: "checkIn"
            case .rituals: "rituals"
            case .habits: "habits"
            }
        }
    }

    /// Tall enough for the words, then the moon and its ring underneath.
    private let artHeight: CGFloat = 476

    var body: some View {
        let page = store.page(for: today)
        let accent = page.painting.colors[1]

        ZStack(alignment: .top) {
            Palette.paper.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    header(page)
                        .onGeometryChange(for: Bool.self) { proxy in
                            // as soon as the page moves, soften the strip under the clock.
                            // measured within the scroll view, so a sheet sliding over
                            // the page doesn't count as scrolling
                            proxy.frame(in: .named("todayScroll")).minY < -4
                        } action: { past in
                            withAnimation(.easeInOut(duration: 0.25)) { scrolledPastArt = past }
                        }

                    VStack(spacing: 0) {
                        prompt
                        overview(page, accent: accent)
                        support(page)
                        comingUp
                        footer(page)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, -20)
                    .padding(.bottom, 64)
                }
                // the whole page is one painting, scrolling with you from sky to sea
                .background(alignment: .top) {
                    GeometryReader { geo in
                        if test != .noPainting { painted(page, size: geo.size) }
                    }
                }
            }
            .coordinateSpace(name: "todayScroll")
            .ignoresSafeArea()

            // once you scroll, keep text from sitting sharply under the clock
            if test != .noFade { ClockFade().opacity(scrolledPastArt ? 1 : 0) }

            if lookingAhead {
                LookAheadLayer(today: today, homeMoon: { moonPlace.center }) { lookingAhead = false }
                    .zIndex(1)
            }

            if showGuide {
                MermaidTour(
                    tail: Color(hex: 0x7FA3A8),
                    hair: page.painting.colors[1],
                    onAddRitual: { finishGuide(); sheet = .rituals },
                    onDone: { finishGuide() }
                )
                .transition(.opacity)
                .zIndex(2)
            }
        }
        .environment(\.scrollTest, test)
        #if DEBUG
        .overlay(alignment: .bottom) {
            if sheet == nil, !lookingAhead { ScrollTestButton(test: $test) }
        }
        #endif
        .onChange(of: quick.pending, initial: true) { _, type in
            guard type == QuickActions.groceries else { return }
            quick.pending = nil
            if showGuide { finishGuide() }
            sheet = .groceries
        }
        .task(id: seenGuide) {
            // let the painting land first, then she swims up (also after a
            // reset, e.g. the debug replay in settings)
            guard !seenGuide, !showGuide else { return }
            try? await Task.sleep(for: .seconds(1.2))
            guard !Task.isCancelled, !seenGuide, sheet == nil else { return }
            withAnimation(.easeInOut(duration: 0.4)) { showGuide = true }
        }
        .sheet(item: fullPage) { which in
            sheetContent(which, page: page)
                .environmentObject(store)
                .presentationBackground(Palette.paper)
                .presentationCornerRadius(28)
        }
        // these bring their own paper, with the tide along the top
        .popUp(item: partway, height: sheet?.id == TodaySheet.habits.id ? DailyHabitsPicker.height : .half) { which in
            sheetContent(which, page: page).environmentObject(store)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                today = Date()
                Task {
                    await store.syncHealth()
                    await LineNotifier.reschedule(store: store)
                }
            }
        }
        // a check-in or a logged period can change the coming lines
        .onChange(of: sheet == nil) { _, closed in
            if closed { Task { await LineNotifier.reschedule(store: store) } }
        }
        .task {
            await store.syncHealth()
            await LineNotifier.reschedule(store: store)
        }
        .task(id: page.cycleDay) { SheetPaint.state = page.painting }
    }

    /// What's open, when it fills the screen.
    private var fullPage: Binding<TodaySheet?> {
        Binding(get: { sheet.flatMap { $0.isPopUp ? nil : $0 } }, set: { sheet = $0 })
    }

    /// What's open, when it only comes partway up.
    private var partway: Binding<TodaySheet?> {
        Binding(get: { sheet.flatMap { $0.isPopUp ? $0 : nil } }, set: { sheet = $0 })
    }

    // MARK: - Painting and title

    private func painted(_ page: DayPage, size: CGSize) -> some View {
        let center = MoonSpot.home(width: size.width, sky: artHeight, phase: page.painting.moonPhase)
        return WatercolorPage(state: page.painting, skyHeight: artHeight, night: colorScheme == .dark,
                              moon: .init(center: center, radius: MoonSpot.radius),
                              inPieces: test == .paintingInPieces)
            .equatable()
            .frame(width: size.width, height: size.height + 400)
    }

    private func header(_ page: DayPage) -> some View {
        let painting = page.painting
        let titleColor: Color = painting.lightText || colorScheme == .dark ? Color(hex: 0xFBF4EA) : Color(hex: 0x2A2420)

        return ZStack(alignment: .top) {
            VStack(spacing: 8) {
                Text(page.eyebrow.lowercased())
                    .font(TideFont.label(11))
                    .tracking(1.6)
                    .foregroundStyle(titleColor.opacity(0.88))
                Text(page.moment.name)
                    .font(TideFont.display(46))
                    .italic()
                    .foregroundStyle(titleColor)
                Text(page.periodLine)
                    .font(TideFont.label(11))
                    .tracking(1.2)
                    .foregroundStyle(titleColor.opacity(0.8))
                Text(store.dailyLine(on: today))
                    .font(TideFont.body(17))
                    .italic()
                    .foregroundStyle(titleColor)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 8)
            }
            .padding(.top, 78)
            .padding(.horizontal, 24)
            .multilineTextAlignment(.center)

            HStack {
                // how you feel, asked quietly in the corner opposite settings
                Button { sheet = .checkIn } label: {
                    HStack(spacing: 7) {
                        // a small painted dot, so it doesn't read as another menu item
                        // an open ring until you've checked in today, then filled in
                        // in the same ink as the words, so it shows on every painting
                        ZStack {
                            Circle()
                                .fill(titleColor.opacity(checkedIn ? 0.7 : 0))
                            Circle()
                                .stroke(titleColor.opacity(0.7), lineWidth: 1)
                        }
                        .frame(width: 8, height: 8)
                        Text("how ya feelin?")
                            .font(TideFont.label(11))
                            .tracking(1.2)
                            .lineLimit(1)
                            .foregroundStyle(titleColor.opacity(0.7))
                    }
                    .padding(10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Spacer(minLength: 12)
                Button { sheet = .settings } label: {
                    Text("settings")
                        .font(TideFont.label(11))
                        .tracking(1.2)
                        .foregroundStyle(titleColor.opacity(0.7))
                        .padding(10)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 50)
            .padding(.horizontal, 12)
        }
        .frame(maxWidth: .infinity)
        .frame(height: artHeight, alignment: .top)
        .overlay {
            GeometryReader { geo in
                if test != .noMoon {
                    moon(page)
                        .position(MoonSpot.home(width: geo.size.width, sky: artHeight, phase: painting.moonPhase))
                }
            }
        }
    }

    /// The moon, with your cycle around it. Tap it to look ahead.
    private func moon(_ page: DayPage) -> some View {
        let ahead = LookAhead(calendar: store.cycle, today: today)
        return Button { lookingAhead = true } label: {
            MoonDial(ahead: ahead, offset: 0, state: page.painting,
                     deepSky: page.painting.lightText || colorScheme == .dark)
                .onGeometryChange(for: CGPoint.self) { proxy in
                    let frame = proxy.frame(in: .global)
                    return CGPoint(x: frame.midX, y: frame.midY)
                } action: { moonPlace.center = $0 }
                // while you look ahead, this moon is the big one
                .opacity(lookingAhead ? 0 : 1)
                .overlay(alignment: .bottom) {
                    Text("look ahead")
                        .font(TideFont.label(11))
                        .tracking(1.2)
                        .fixedSize()
                        .foregroundStyle(Palette.ink.opacity(0.7))
                        .offset(y: 13)
                }
                .contentShape(Circle().inset(by: -8))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("look ahead")
        .accessibilityHint("see the days to come")
    }

    // MARK: - The quick reference

    @ViewBuilder
    private var prompt: some View {
        if let prompt = store.prompt(on: today) {
            PeriodPromptCard(
                prompt: prompt,
                onToday: {
                    withAnimation(.easeInOut(duration: 0.4)) {
                        switch prompt {
                        case .started: store.logPeriodStart(on: today)
                        case .ended: store.logPeriodEnd(on: today)
                        }
                    }
                },
                onEarlier: { sheet = prompt == .started ? .logStart : .logEnd },
                onNotYet: { withAnimation(.easeInOut(duration: 0.3)) { store.dismiss(prompt, on: today) } }
            )
            .padding(.bottom, 24)
            .transition(.opacity.combined(with: .scale(scale: 0.97)))
        }
    }

    // MARK: - How you feel

    /// Whether there's a check-in for today.
    private var checkedIn: Bool {
        !(store.checkIn(on: today)?.feelings.isEmpty ?? true)
    }

    // MARK: - Overview, painted

    private func overview(_ page: DayPage, accent: Color) -> some View {
        let r = page.readings
        return VStack(spacing: 30) {
            VStack(spacing: 12) {
                Text(page.content.body)
                    .font(TideFont.body(18))
                    .lineSpacing(5)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(page.content.focus)
                    .font(TideFont.body(16))
                    .italic()
                    .foregroundStyle(Palette.ink.opacity(0.75))
            }
            .padding(.horizontal, 8)
            .background { PaperGlow() }

            HStack(alignment: .top, spacing: 8) {
                PaintedReading(title: "energy", value: r.energyLabel, action: { sheet = .reading(.energy) }) {
                    EnergyOrb(level: r.energy)
                }
                PaintedReading(title: "attention", value: r.attentionLabel, action: { sheet = .reading(.attention) }) {
                    AttentionOrb(value: r.attention, color: accent)
                }
                PaintedReading(title: "hormones", value: r.hormoneLabel, action: { sheet = .reading(.hormones) }) {
                    HormoneWisp(calendar: store.cycle, day: page.cycleDay)
                }
            }


        }
        .padding(.bottom, 44)
    }

    // MARK: - How to support today

    private func support(_ page: DayPage) -> some View {
        VStack(spacing: 22) {
            Text("how to support today")
                .font(TideFont.display(22))
                .italic()
                .foregroundStyle(Palette.ink.opacity(0.85))
            VStack(spacing: 52) {
                ForEach(swatches(page), id: \.title) { s in
                    SupportRow(art: s.art, title: s.title, pick: s.pick, corner: s.note,
                               detail: s.chips.isEmpty ? nil : s.chips.joined(separator: " · "),
                               options: s.options,
                               extras: s.extras,
                               links: s.mealsLink ? [RowLink(title: "meal ideas for today") { sheet = .meals }] : []) { sheet = .support($0) }
                }
                let easeOff = easeOffItems(page)
                if !easeOff.isEmpty {
                    SupportRow(art: .easeOff, title: "ease off", pick: nil,
                               plain: easeOff.joined(separator: "\n"),
                               onSelect: { sheet = .support($0) })
                }
                if !store.habits.isEmpty {
                    DailyHabitsRow(habits: store.habits) { sheet = .habits }
                }
            }
        }
        .padding(.bottom, 40)
    }

    // MARK: - Coming up

    /// The next change in the cycle, and the way to every day after it.
    private var comingUp: some View {
        Button { lookingAhead = true } label: {
            VStack(spacing: 6) {
                Eyebrow("coming up")
                Text(LookAhead(calendar: store.cycle, today: today).comingUp)
                    .font(TideFont.display(24))
                    .italic()
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text("look ahead →")
                    .font(TideFont.body(15))
                    .italic()
                    .foregroundStyle(Palette.ink.opacity(0.7))
            }
            .padding(.vertical, 8)
            .background { PaperGlow() }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .padding(.bottom, 36)
    }

    private func finishGuide() {
        withAnimation(.easeInOut(duration: 0.4)) { showGuide = false }
        seenGuide = true
    }

    /// What to ease off on, minus anything today's picks already say.
    private func easeOffItems(_ page: DayPage) -> [String] {
        let picks = page.support.map { ($0.name + " " + $0.action).lowercased() }
        return page.detail.easeOff.filter { item in
            !picks.contains { $0.contains(item.lowercased()) }
        }
    }

    private struct Swatch {
        let art: CategoryArtKind
        let title: String
        let pick: Suggestion
        var note: String? = nil
        var chips: [String] = []
        var options: [Suggestion] = []
        var extras: [Suggestion] = []
        var mealsLink = false
    }

    /// The day's one-stop answer: eat, sip, move, do. Each holds tide's pick
    /// for this exact day, a little supporting detail, and your own rituals.
    private func swatches(_ page: DayPage) -> [Swatch] {
        guard page.support.count == 4 else { return [] }
        let mine: (SuggestionKind) -> [Suggestion] = { kind in
            page.rituals.filter { $0.kind == kind }.map(\.suggestion)
        }
        let detail = page.detail
        // the sip that answers how you told us you feel today, if one does
        let felt = store.checkIn(on: page.date)?.feelings ?? []
        let sip = CheckIn.bestSip(for: felt, in: page.content.steep, usual: page.support[1])
        return [
            Swatch(art: .eat, title: "eat", pick: page.support[0],
                   extras: (page.daily.map { [$0] } ?? []) + (page.seeds.map { [$0] } ?? []) + mine(.nourish),
                   mealsLink: true),
            Swatch(art: .sip, title: "sip", pick: sip ?? page.support[1],
                   note: sip == nil ? nil : "for how you feel today",
                   extras: mine(.steep)),
            Swatch(art: .move, title: "move", pick: page.support[2],
                   note: MomentDetail.intensityWord(detail.intensity),
                   chips: detail.bestFor,
                   extras: mine(.move)),
            Swatch(art: .task, title: "do", pick: page.support[3],
                   extras: mine(.tend)),
        ]
    }

    /// A little mermaid swimming over a painted wave: tap her to dive deeper.
    private func footer(_ page: DayPage) -> some View {
        VStack(spacing: 6) {
            MermaidButton(tail: Color(hex: 0x7FA3A8), hair: page.painting.colors[1]) { sheet = .depth }
            VStack(spacing: 10) {
                Button { sheet = .groceries } label: {
                    HStack(spacing: 12) {
                        BasketIcon()
                            .stroke(Palette.ink.opacity(0.7), style: StrokeStyle(lineWidth: 1, lineCap: .round, lineJoin: .round))
                            .frame(width: 26, height: 22)
                        Text("groceries")
                            .font(TideFont.body(15))
                            .italic()
                            .foregroundStyle(Palette.ink.opacity(0.7))
                    }
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())

                // the two smaller ones share a line where they fit
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 34) {
                        footerLink("log a period") { sheet = .logToday }
                        footerLink("add your own rituals") { sheet = .rituals }
                    }
                    VStack(spacing: 4) {
                        footerLink("log a period") { sheet = .logToday }
                        footerLink("add your own rituals") { sheet = .rituals }
                    }
                }
            }
            .padding(.top, 18)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 20)
    }

    private func footerLink(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(TideFont.body(15))
                .italic()
                .foregroundStyle(Palette.ink.opacity(0.7))
                .padding(.vertical, 8)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
    }

    // MARK: - Sheets

    @ViewBuilder
    private func sheetContent(_ which: TodaySheet, page: DayPage) -> some View {
        let r = page.readings
        let accent = page.painting.colors[1]
        switch which {
        case .depth:
            TodayDepthView(page: page) { lookingAhead = true }
        case .settings:
            SettingsView()
        case .logStart:
            LogPeriodSheet(existing: nil,
                           suggestedStart: Calendar.current.date(byAdding: .day, value: -1, to: today) ?? today)
        case .logEnd:
            LogPeriodSheet(existing: store.latestPeriod, endedByDefault: true)
        case .logToday:
            LogPeriodSheet(existing: nil, suggestedStart: today)
        case .support(let item):
            SupportSheet(suggestion: item, moment: page.moment)
        case .signal(let signal):
            SignalSheet(signal: signal, page: page, calendar: store.cycle)
        case .meals:
            MealsSheet(page: page)
        case .checkIn:
            CheckInSheet(page: page)
        case .groceries:
            GroceriesSheet(calendar: store.cycle, seedCycling: store.seedCycling, today: page.date)
        case .rituals:
            NavigationStack { RitualsView(showsClose: true) }
        case .habits:
            DailyHabitsPicker()
        case .hormones:
            HormoneSheet(model: HormoneModel(calendar: store.cycle), day: page.cycleDay)
        case .reading(.energy):
            ReadingSheet(title: "energy", value: r.energyLabel, explanation: r.energyWhy,
                         scale: "low tide → high tide over the cycle", accent: accent) {
                EnergyOrb(level: r.energy)
            }
        case .reading(.attention):
            ReadingSheet(title: "attention", value: r.attentionLabel, explanation: r.attentionWhy,
                         scale: "a wide halo when outward · a dense core when inward", accent: accent) {
                AttentionOrb(value: r.attention, color: accent)
            }
        case .reading(.hormones):
            ReadingSheet(title: "hormones", value: r.hormoneLabel, explanation: r.hormoneWhy,
                         scale: "estrogen — gold · progesterone — plum", accent: accent) {
                HormoneWisp(calendar: store.cycle, day: page.cycleDay)
            }
        }
    }
}

