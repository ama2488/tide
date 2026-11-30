import SwiftUI

/// One page per day, built as a quick, beautiful reference:
/// the painting, four recommendations, and the "why" tucked away until you want it.
struct TodayView: View {
    @EnvironmentObject private var store: CycleStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var today = Date()
    @State private var sheet: TodaySheet?
    @State private var scrolledPastArt = false
    @State private var showDetail = false
    @State private var detailTab: DetailTab = .body

    enum DetailTab: String, CaseIterable { case body, hormones, food, movement }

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

    private let artHeight: CGFloat = 460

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
                        prompt
                        // what to do today: the heart of the page
                        recommendations(page)
                        // the why, closed until you want it
                        detailToggle
                        if showDetail {
                            detailTabs
                            detailPanel(page, accent: accent)
                                .transition(.opacity)
                        }
                        footer
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, -20)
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
                    .frame(height: 140)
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
                Text(page.words)
                    .font(TideFont.body(16))
                    .italic()
                    .foregroundStyle(titleColor.opacity(0.85))
                    .padding(.top, 8)
            }
            .padding(.top, 96)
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

    /// The four painted recommendations. Seeds ride along with nourish, and
    /// your own rituals ride along with their kind, so nothing floats on its own.
    private func recommendations(_ page: DayPage) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .top),
                            GridItem(.flexible(), spacing: 14, alignment: .top)],
                  alignment: .leading, spacing: 18) {
            ForEach(page.support) { item in
                SupportTile(
                    suggestion: item,
                    extras: extras(for: item, page: page),
                    action: { sheet = .support(item) },
                    onExtra: { sheet = .support($0) }
                )
            }
        }
        .padding(.bottom, 34)
    }

    private func extras(for item: Suggestion, page: DayPage) -> [Suggestion] {
        var list: [Suggestion] = []
        if item.kind == .nourish, let seeds = page.seeds { list.append(seeds) }
        list += page.rituals.filter { $0.kind == item.kind }.map(\.suggestion)
        return list
    }

    // MARK: - The why, on request

    private var detailToggle: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.35)) { showDetail.toggle() }
        } label: {
            VStack(spacing: 8) {
                WobblyLine(seed: 61, amplitude: 1.2)
                    .stroke(Palette.faint, lineWidth: 1)
                    .frame(width: 120, height: 5)
                Text(showDetail ? "close ↑" : "why today looks like this ↓")
                    .font(TideFont.body(16))
                    .italic()
                    .foregroundStyle(Palette.ink)
                if !showDetail {
                    Eyebrow("body · hormones · food · movement")
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .padding(.bottom, showDetail ? 22 : 40)
    }

    private var detailTabs: some View {
        HStack(spacing: 22) {
            ForEach(DetailTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.25)) { detailTab = tab }
                } label: {
                    Text(tab.rawValue)
                        .font(TideFont.label(12))
                        .tracking(1.2)
                        .foregroundStyle(detailTab == tab ? Palette.ink : Palette.soft)
                        .padding(.bottom, 6)
                        .overlay(alignment: .bottom) {
                            if detailTab == tab {
                                WobblyLine(seed: UInt64(tab.rawValue.count), amplitude: 0.8)
                                    .stroke(Palette.ink.opacity(0.6), lineWidth: 1)
                                    .frame(height: 3)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 30)
    }

    @ViewBuilder
    private func detailPanel(_ page: DayPage, accent: Color) -> some View {
        switch detailTab {
        case .body:
            VStack(spacing: 0) {
                intro(page)
                readings(page, accent: accent)
                VStack(alignment: .leading, spacing: 18) {
                    SectionTitle(title: "your body today", subtitle: "tap any one to see it across your cycle")
                    BodyForecastGrid(page: page) { sheet = .signal($0) }
                }
                .padding(.bottom, 40)
            }
        case .hormones:
            VStack(alignment: .leading, spacing: 18) {
                SectionTitle(title: "hormones", subtitle: "where each one is today, and which way it's heading")
                HormonePanel(model: HormoneModel(calendar: store.cycle), day: page.cycleDay) { sheet = .hormones }
            }
            .padding(.bottom, 40)
        case .food:
            PlateCard(detail: page.detail)
                .padding(.bottom, 40)
        case .movement:
            VStack(alignment: .leading, spacing: 0) {
                MovementCard(detail: page.detail)
                    .padding(.bottom, 32)
                VStack(alignment: .leading, spacing: 14) {
                    SectionTitle(title: "what you might notice", subtitle: "common around this point in the cycle")
                    ChipCloud(items: page.detail.expect, color: page.phase.color)
                }
                .padding(.bottom, 40)
            }
        }
    }

    private func intro(_ page: DayPage) -> some View {
        VStack(spacing: 14) {
            Text(page.content.body)
                .font(TideFont.body(18))
                .lineSpacing(4)
                .multilineTextAlignment(.center)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(page.content.focus)
                .font(TideFont.body(15))
                .italic()
                .foregroundStyle(Palette.soft)
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 32)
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
        .padding(.bottom, 40)
    }

    private var footer: some View {
        HStack(spacing: 26) {
            InkLink(title: "about this phase") { sheet = .phase }
            InkLink(title: "your cycle") { sheet = .cycle }
        }
        .frame(maxWidth: .infinity)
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
