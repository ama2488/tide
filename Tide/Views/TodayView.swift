import SwiftUI

/// One page per day: a painting of this moment in the cycle, three readings,
/// four curated kinds of support, and your own rituals. Nothing to check off;
/// tap anything to see why.
struct TodayView: View {
    @EnvironmentObject private var store: CycleStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var today = Date()
    @State private var sheet: TodaySheet?
    @State private var scrolledPastArt = false

    enum Reading: String { case energy, attention, hormones }

    enum TodaySheet: Identifiable {
        case phase, cycle, settings, logStart, logEnd
        case reading(Reading)
        case support(Suggestion)
        case signal(BodySignal)
        case hormones

        var id: String {
            switch self {
            case .phase: "phase"
            case .cycle: "cycle"
            case .settings: "settings"
            case .logStart: "logStart"
            case .logEnd: "logEnd"
            case .reading(let r): "reading.\(r.rawValue)"
            case .support(let s): "support.\(s.id)"
            case .signal(let b): "signal.\(b.rawValue)"
            case .hormones: "hormones"
            }
        }
    }

    private let artHeight: CGFloat = 470

    var body: some View {
        let page = store.page(for: today)
        let accent = page.painting.colors[1]

        ZStack(alignment: .top) {
            Palette.paper.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    header(page)
                        .background(
                            GeometryReader { geo in
                                Color.clear.preference(key: ArtOffsetKey.self, value: geo.frame(in: .named("today")).maxY)
                            }
                        )

                    VStack(spacing: 0) {
                        // what to do today: the heart of the page
                        support(page)
                        prompt
                        rituals(page)
                        words(page, accent: accent)

                        // why today looks like this: the supporting detail
                        whyHeader(page)
                        intro(page)
                        readings(page, accent: accent)
                        forecast(page)
                        hormones(page)
                        plate(page)
                        movement(page)
                        expect(page)
                        footer
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, -96)   // recommendations tuck up into the painting
                    .padding(.bottom, 64)
                }
            }
            .coordinateSpace(name: "today")
            .ignoresSafeArea(edges: .top)
            .onPreferenceChange(ArtOffsetKey.self) { maxY in
                let past = maxY < 90
                if past != scrolledPastArt { withAnimation(.easeInOut(duration: 0.25)) { scrolledPastArt = past } }
            }

            // once the painting scrolls away, keep text from sitting under the clock
            VStack(spacing: 0) {
                Palette.paper.frame(height: 0).ignoresSafeArea(edges: .top)
                LinearGradient(colors: [Palette.paper, Palette.paper.opacity(0)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 18)
            }
            .opacity(scrolledPastArt ? 1 : 0)
            .allowsHitTesting(false)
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
            }
        }
        .task { await store.syncHealth() }
    }

    // MARK: - Painting and title

    private func header(_ page: DayPage) -> some View {
        let painting = page.painting
        let titleColor: Color = painting.lightText ? Color(hex: 0xFBF4EA) : Color(hex: 0x2A2420)

        return ZStack(alignment: .top) {
            DayPainting(state: painting)
                .id(page.cycleDay)

            // melt the painting into the page
            VStack {
                Spacer()
                LinearGradient(colors: [Palette.paper.opacity(0), Palette.paper], startPoint: .top, endPoint: .bottom)
                    .frame(height: 150)
            }

            VStack(spacing: 8) {
                Text(page.eyebrow.lowercased())
                    .font(TideFont.label(11))
                    .tracking(1.6)
                    .foregroundStyle(titleColor.opacity(0.75))
                Text(page.moment.name)
                    .font(TideFont.display(46))
                    .italic()
                    .foregroundStyle(titleColor)
                Text(page.periodLine)
                    .font(TideFont.label(10))
                    .tracking(1.2)
                    .foregroundStyle(titleColor.opacity(0.6))
            }
            .padding(.top, 74)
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
        .frame(height: artHeight)
    }

    // MARK: - Sections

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
            .padding(.bottom, 32)
            .transition(.opacity.combined(with: .scale(scale: 0.97)))
        }
    }

    private func intro(_ page: DayPage) -> some View {
        VStack(spacing: 18) {
            Text(page.content.body)
                .font(TideFont.body(19))
                .lineSpacing(4)
                .multilineTextAlignment(.center)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(page.content.focus)
                .font(TideFont.body(16))
                .italic()
                .foregroundStyle(Palette.soft)
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 36)
    }

    private func readings(_ page: DayPage, accent: Color) -> some View {
        let r = page.content.readings
        return HStack(alignment: .top, spacing: 6) {
            ReadingTile(title: "energy", value: r.energyLabel, action: { sheet = .reading(.energy) }) {
                TideGauge(level: r.energy)
            }
            ReadingTile(title: "attention", value: r.attentionLabel, action: { sheet = .reading(.attention) }) {
                AttentionDial(value: r.attention, color: accent)
            }
            ReadingTile(title: "hormones", value: r.hormoneLabel, action: { sheet = .reading(.hormones) }) {
                HormoneMini(calendar: store.cycle, day: page.cycleDay, color: accent)
            }
        }
        .padding(.bottom, 44)
    }

    private func divider(_ seed: UInt64) -> some View {
        WobblyLine(seed: seed, amplitude: 1)
            .stroke(Palette.faint, lineWidth: 1)
            .frame(height: 4)
            .padding(.bottom, 32)
    }

    private func forecast(_ page: DayPage) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            SectionTitle(title: "your body today", subtitle: "tap any one to see it across your cycle")
            BodyForecastGrid(page: page) { sheet = .signal($0) }
        }
        .padding(.bottom, 40)
    }

    private func hormones(_ page: DayPage) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            SectionTitle(title: "hormones", subtitle: "where each one is today, and which way it's heading")
            HormonePanel(model: HormoneModel(calendar: store.cycle), day: page.cycleDay) { sheet = .hormones }
        }
        .padding(.bottom, 44)
    }

    private func plate(_ page: DayPage) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            divider(31)
            SectionTitle(title: "today's plate", subtitle: "what to lean on, and what to ease off")
            PlateCard(detail: page.detail)
        }
        .padding(.bottom, 40)
    }

    private func movement(_ page: DayPage) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            SectionTitle(title: "movement")
            MovementCard(detail: page.detail)
        }
        .padding(.bottom, 40)
    }

    private func expect(_ page: DayPage) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(title: "what you might notice", subtitle: "common around this point in the cycle")
            ChipCloud(items: page.detail.expect, color: page.phase.color)
        }
        .padding(.bottom, 44)
    }

    private func support(_ page: DayPage) -> some View {
        VStack(spacing: 16) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12, alignment: .top),
                                GridItem(.flexible(), spacing: 12, alignment: .top)],
                      alignment: .leading, spacing: 12) {
                ForEach(page.support) { item in
                    SupportTile(suggestion: item) { sheet = .support(item) }
                }
            }

            if let seeds = page.seeds {
                Button { sheet = .support(seeds) } label: {
                    HStack(spacing: 12) {
                        KindIcon(kind: .seeds, size: 34)
                        VStack(alignment: .leading, spacing: 2) {
                            Eyebrow("seeds today")
                            Text(seeds.action)
                                .font(TideFont.body(15))
                                .foregroundStyle(Palette.ink)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer(minLength: 8)
                        Text("why →")
                            .font(TideFont.label(10))
                            .foregroundStyle(SuggestionKind.seeds.color)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .padding(.horizontal, 6)
                .padding(.top, 4)
            }
        }
        .padding(.bottom, 36)
    }

    /// Divides the quick reference from the detail beneath it.
    private func whyHeader(_ page: DayPage) -> some View {
        VStack(spacing: 10) {
            WobblyLine(seed: 61, amplitude: 1.2)
                .stroke(Palette.faint, lineWidth: 1)
                .frame(width: 120, height: 5)
            Eyebrow("why today looks like this")
            Text("the hormones, body signals and food behind today's picks")
                .font(TideFont.body(14))
                .italic()
                .foregroundStyle(Palette.soft)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
        .padding(.bottom, 30)
    }

    private func words(_ page: DayPage, accent: Color) -> some View {
        Text(page.words)
            .font(TideFont.display(26))
            .italic()
            .multilineTextAlignment(.center)
            .foregroundStyle(Palette.ink)
            .padding(.vertical, 34)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity)
            .background {
                WobblyCircle(seed: UInt64(page.cycleDay), wobble: 0.12, closed: true)
                    .fill(RadialGradient(colors: [accent.opacity(0.32), accent.opacity(0)],
                                         center: .center, startRadius: 0, endRadius: 170))
                    .blur(radius: 8)
            }
            .padding(.bottom, 36)
    }

    @ViewBuilder
    private func rituals(_ page: DayPage) -> some View {
        if !page.rituals.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "yours today")
                ForEach(page.rituals) { ritual in
                    RitualCard(ritual: ritual) { sheet = .support(ritual.suggestion) }
                }
            }
            .padding(.bottom, 40)
        }
    }

    private var footer: some View {
        VStack(spacing: 20) {
            InkLink(title: "about this phase") { sheet = .phase }
            InkLink(title: "see your whole cycle") { sheet = .cycle }
        }
        .padding(.top, 8)
    }

    // MARK: - Sheets

    @ViewBuilder
    private func sheetContent(_ which: TodaySheet, page: DayPage) -> some View {
        let r = page.content.readings
        let accent = page.painting.colors[1]
        switch which {
        case .phase:
            PhaseDetailView(phase: page.phase, calendar: store.cycle, today: page.cycleDay)
        case .cycle:
            CycleView(today: today)
        case .settings:
            SettingsView()
        case .logStart:
            LogPeriodSheet(existing: nil,
                           suggestedStart: Calendar.current.date(byAdding: .day, value: -1, to: today) ?? today)
        case .logEnd:
            LogPeriodSheet(existing: store.latestPeriod, endedByDefault: true)
        case .support(let item):
            SupportSheet(suggestion: item, moment: page.moment)
        case .signal(let signal):
            SignalSheet(signal: signal, page: page, calendar: store.cycle)
        case .hormones:
            HormoneSheet(model: HormoneModel(calendar: store.cycle), day: page.cycleDay)
        case .reading(.energy):
            ReadingSheet(title: "energy", value: r.energyLabel, explanation: r.energyWhy,
                         scale: "low tide → high tide over the cycle", accent: accent) {
                TideGauge(level: r.energy)
            }
        case .reading(.attention):
            ReadingSheet(title: "attention", value: r.attentionLabel, explanation: r.attentionWhy,
                         scale: "outward ↔ inward", accent: accent) {
                AttentionDial(value: r.attention, color: accent)
            }
        case .reading(.hormones):
            ReadingSheet(title: "hormones", value: r.hormoneLabel, explanation: r.hormoneWhy,
                         scale: "estrogen — solid · progesterone — dashed", accent: accent) {
                HormoneMini(calendar: store.cycle, day: page.cycleDay, color: accent)
            }
        }
    }
}

private struct ArtOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = .infinity
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}
