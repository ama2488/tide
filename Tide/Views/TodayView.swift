import SwiftUI

/// One page per day, made as a piece of art and a quick reference for how to
/// support your hormones today. The detail lives one tap away, in "today in depth".
struct TodayView: View {
    @EnvironmentObject private var store: CycleStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var today = Date()
    @State private var sheet: TodaySheet?
    @State private var scrolledPastArt = false

    enum Reading: String { case energy, attention, hormones }

    enum TodaySheet: Identifiable {
        case depth, cycle, settings, logStart, logEnd, logToday
        case reading(Reading)
        case support(Suggestion)
        case signal(BodySignal)
        case hormones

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
            }
        }
    }

    private let artHeight: CGFloat = 500

    var body: some View {
        let page = store.page(for: today)
        let accent = page.painting.colors[1]

        ZStack(alignment: .top) {
            Palette.paper.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    header(page)
                        .onGeometryChange(for: Bool.self) { proxy in
                            proxy.frame(in: .global).maxY < 110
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
            }
            .ignoresSafeArea(edges: .top)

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
            .padding(.top, 84)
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
                    .font(TideFont.body(15))
                    .italic()
                    .foregroundStyle(Palette.soft)
            }
            .padding(.horizontal, 8)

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

            SignalBlooms(page: page) { sheet = .signal($0) }
        }
        .padding(.bottom, 44)
    }

    // MARK: - How to support today

    private func support(_ page: DayPage) -> some View {
        VStack(spacing: 22) {
            VStack(spacing: 8) {
                WobblyLine(seed: 61, amplitude: 1.2)
                    .stroke(Palette.faint, lineWidth: 1)
                    .frame(width: 110, height: 5)
                Text("how to support today")
                    .font(TideFont.display(26))
                    .italic()
                    .foregroundStyle(Palette.ink)
            }
            VStack(spacing: 26) {
                ForEach(swatches(page), id: \.title) { s in
                    SupportRow(art: s.art, title: s.title, pick: s.pick, corner: s.note,
                               detail: s.chips.isEmpty ? nil : s.chips.joined(separator: " · "),
                               extras: s.extras) { sheet = .support($0) }
                    divider
                }
                if !page.detail.easeOff.isEmpty {
                    SupportRow(art: .easeOff, title: "ease off", pick: nil,
                               plain: page.detail.easeOff.joined(separator: " · "),
                               onSelect: { sheet = .support($0) },
                               onPlain: { sheet = .depth })
                }
            }
        }
        .padding(.bottom, 40)
    }

    private var divider: some View {
        HStack(spacing: 7) {
            ForEach(0..<3, id: \.self) { _ in
                Circle().fill(Palette.faint).frame(width: 3, height: 3)
            }
        }
    }

    private struct Swatch {
        let art: CategoryArtKind
        let title: String
        let pick: Suggestion
        var note: String? = nil
        var chips: [String] = []
        var extras: [Suggestion] = []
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
                   extras: (page.seeds.map { [$0] } ?? []) + mine(.nourish)),
            Swatch(art: .sip, title: "sip", pick: page.support[1], extras: mine(.steep)),
            Swatch(art: .move, title: "move", pick: page.support[2],
                   note: MomentDetail.intensityWord(detail.intensity),
                   chips: detail.bestFor,
                   extras: mine(.move)),
            Swatch(art: .task, title: "do", pick: page.support[3],
                   note: page.content.focus,
                   extras: mine(.tend)),
        ]
    }

    /// A little mermaid swimming over a painted wave: tap her to dive deeper.
    private func footer(_ page: DayPage) -> some View {
        VStack(spacing: 6) {
            MermaidButton(tail: Color(hex: 0x7FA3A8), hair: page.painting.colors[1]) { sheet = .depth }
            WaveFooter(color: Color(hex: 0x7FA3A8))
                .frame(height: 26)
                .padding(.horizontal, -20)
            HStack(spacing: 26) {
                InkLink(title: "see your whole cycle") { sheet = .cycle }
                InkLink(title: "log a period") { sheet = .logToday }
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

