import SwiftUI

/// One page per day, made as a piece of art and a quick reference for how to
/// support your hormones today. The detail lives one tap away, in "today in depth".
struct TodayView: View {
    @EnvironmentObject private var store: CycleStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var today = Date()
    @State private var sheet: TodaySheet?
    @State private var scrolledPastArt = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    /// The mermaid's one-time swim down the page.
    @AppStorage("tide.seenSwim") private var seenSwim = false
    @State private var swimming = false
    @State private var swimTargets = SwimTargets()

    enum Reading: String { case energy, attention, hormones }

    enum TodaySheet: Identifiable {
        case depth, cycle, settings, logStart, logEnd, logToday
        case reading(Reading)
        case support(Suggestion)
        case signal(BodySignal)
        case hormones
        case meals
        case rituals

        var id: String {
            switch self {
            case .depth: "depth"
            case .cycle: "cycle"
            case .settings: "settings"
            case .logStart: "logStart"
            case .logEnd: "logEnd"
            case .logToday: "logToday"
            case .reading(let r): "reading.\(r.rawValue)"
            case .support(let s): "support.\(s.id)"
            case .signal(let b): "signal.\(b.rawValue)"
            case .hormones: "hormones"
            case .meals: "meals"
            case .rituals: "rituals"
            }
        }
    }

    private let artHeight: CGFloat = 430

    var body: some View {
        let page = store.page(for: today)
        let accent = page.painting.colors[1]

        ScrollViewReader { proxy in
        ZStack(alignment: .top) {
            Palette.paper.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    header(page)
                        .id("top")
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
                        footer(page)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, -20)
                    .padding(.bottom, 64)
                }
                // the whole page is one painting, scrolling with you from sky to sea
                .background(alignment: .top) {
                    GeometryReader { geo in
                        WatercolorPage(state: page.painting, skyHeight: artHeight, night: colorScheme == .dark)
                            .equatable()
                            .frame(width: geo.size.width, height: geo.size.height + 400)
                    }
                }
            }
            .coordinateSpace(name: "todayScroll")
            .scrollDisabled(swimming)
            .ignoresSafeArea()

            // once you scroll, keep text from sitting sharply under the clock
            // one soft piece: solid behind the clock, then a long, even fade
            // into the painting, so there's no edge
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
            .opacity(scrolledPastArt ? 1 : 0)
            .allowsHitTesting(false)

            if swimming {
                MermaidSwim(
                    tail: Color(hex: 0x7FA3A8),
                    hair: page.painting.colors[1],
                    targets: swimTargets,
                    scrollTo: { stop in
                        let id = stop == .rituals ? "ritualsLink" : (stop == .home ? "homeMermaid" : "top")
                        withAnimation(.easeInOut(duration: 1.4)) {
                            proxy.scrollTo(id, anchor: .center)
                        }
                    },
                    onDone: {
                        seenSwim = true
                        swimming = false
                    }
                )
                .zIndex(2)
            }
        }
        .task {
            // let the painting land first, then she swims down the page once
            try? await Task.sleep(for: .seconds(1.2))
            startSwim(proxy)
        }
        .onChange(of: seenSwim) { _, seen in
            // reset (e.g. the debug replay in settings): swim once the sheet is gone
            guard !seen else { return }
            Task {
                try? await Task.sleep(for: .seconds(0.8))
                startSwim(proxy)
            }
        }
        }
        .sheet(item: $sheet) { which in
            sheetContent(which, page: page)
                .environmentObject(store)
                .presentationBackground(Palette.paper)
                .presentationCornerRadius(28)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                today = Date()
                Task { await store.syncHealth() }
            } else if swimming {
                // leaving mid-swim: stop cleanly; she swims again next time
                swimming = false
            }
        }
        .task { await store.syncHealth() }
        .task(id: page.cycleDay) { SheetPaint.state = page.painting }
    }

    // MARK: - Painting and title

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
                Text(page.words)
                    .font(TideFont.body(17))
                    .italic()
                    .foregroundStyle(titleColor)
                    .padding(.top, 8)
            }
            .padding(.top, 78)
            .padding(.horizontal, 24)
            .multilineTextAlignment(.center)

            HStack {
                Spacer()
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

    // MARK: - Overview, painted

    private func overview(_ page: DayPage, accent: Color) -> some View {
        let r = page.content.readings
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
                               linkTitle: s.mealsLink ? "meal ideas for today" : nil,
                               onLink: { sheet = .meals }) { sheet = .support($0) }
                        .background {
                            if s.title == "eat" { Color.clear.swimTarget(.eat, in: swimTargets) }
                        }
                }
                let easeOff = easeOffItems(page)
                if !easeOff.isEmpty {
                    SupportRow(art: .easeOff, title: "ease off", pick: nil,
                               plain: easeOff.joined(separator: "\n"),
                               onSelect: { sheet = .support($0) })
                }
            }
        }
        .padding(.bottom, 40)
    }

    private func startSwim(_ proxy: ScrollViewProxy) {
        guard !seenSwim, !swimming, sheet == nil else { return }
        if reduceMotion || voiceOver {
            seenSwim = true
            return
        }
        withAnimation(.easeInOut(duration: 0.6)) { proxy.scrollTo("top", anchor: .top) }
        swimming = true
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
        return [
            Swatch(art: .eat, title: "eat", pick: page.support[0],
                   chips: detail.nutrients.map(\.name),
                   extras: (page.content.daily.map { [$0] } ?? []) + (page.seeds.map { [$0] } ?? []) + mine(.nourish),
                   mealsLink: true),
            Swatch(art: .sip, title: "sip", pick: page.support[1],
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
                .id("homeMermaid")
                .swimTarget(.home, in: swimTargets)
                // one mermaid at a time: this one waits while she swims down
                .opacity(swimming ? 0 : 1)
            VStack(spacing: 14) {
                InkLink(title: "see your whole cycle") { sheet = .cycle }
                InkLink(title: "log a period") { sheet = .logToday }
                InkLink(title: "add your own ritual") { sheet = .rituals }
                    .id("ritualsLink")
                    .swimTarget(.rituals, in: swimTargets)
            }
            .padding(.top, 18)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 20)
    }

    // MARK: - Sheets

    @ViewBuilder
    private func sheetContent(_ which: TodaySheet, page: DayPage) -> some View {
        let r = page.content.readings
        let accent = page.painting.colors[1]
        switch which {
        case .depth:
            TodayDepthView(page: page)
        case .cycle:
            CycleView(today: today)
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
        case .rituals:
            NavigationStack { RitualsView(showsClose: true) }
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

