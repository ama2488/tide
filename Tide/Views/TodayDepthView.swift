import SwiftUI

/// Everything behind today's page, in one place: what's happening and why,
/// hormones, energy and attention, food, movement, what you might notice, and
/// the phase this day belongs to.
struct TodayDepthView: View {
    @EnvironmentObject private var store: CycleStore
    @Environment(\.dismiss) private var dismiss

    let page: DayPage

    @State private var showHormones = false
    @State private var showPhase = false
    @State private var selectedSignal: BodySignal?

    var body: some View {
        let calendar = store.cycle
        let r = page.content.readings
        let phase = page.phase.content

        ZStack {
            PaperBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 40) {
                    SheetHeader(title: "today in depth") { dismiss() }

                    VStack(alignment: .leading, spacing: 8) {
                        Text(page.moment.name)
                            .font(TideFont.display(38))
                            .italic()
                        Eyebrow(page.eyebrow)
                    }

                    Prose(title: "what's happening", text: "\(page.content.body) \(r.hormoneWhy)")

                    VStack(alignment: .leading, spacing: 18) {
                        SectionTitle(title: "hormones", subtitle: "where each one is today, and which way it's heading")
                        HormonePanel(model: HormoneModel(calendar: calendar), day: page.cycleDay) { showHormones = true }
                    }

                    VStack(alignment: .leading, spacing: 18) {
                        SectionTitle(title: "your body today", subtitle: "tap one to see it across your cycle")
                        BodyForecastGrid(page: page) { selectedSignal = $0 }
                    }

                    HStack(alignment: .top, spacing: 18) {
                        VStack(alignment: .leading, spacing: 10) {
                            EnergyOrb(level: r.energy).frame(width: 64, height: 64)
                            Eyebrow("energy · \(r.energyLabel)")
                            Text(r.energyWhy)
                                .font(TideFont.body(14))
                                .lineSpacing(2)
                                .foregroundStyle(Palette.soft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        VStack(alignment: .leading, spacing: 10) {
                            AttentionOrb(value: r.attention, color: page.painting.colors[1]).frame(width: 64, height: 64)
                            Eyebrow("attention · \(r.attentionLabel)")
                            Text(r.attentionWhy)
                                .font(TideFont.body(14))
                                .lineSpacing(2)
                                .foregroundStyle(Palette.soft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    VStack(alignment: .leading, spacing: 18) {
                        SectionTitle(title: "today's plate", subtitle: "what to lean on, and what to ease off")
                        PlateCard(detail: page.detail)
                    }

                    VStack(alignment: .leading, spacing: 18) {
                        SectionTitle(title: "movement")
                        MovementCard(detail: page.detail)
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        SectionTitle(title: "what you might notice", subtitle: "common around this point in the cycle")
                        ChipCloud(items: page.detail.expect, color: page.phase.color)
                    }

                    VStack(alignment: .leading, spacing: 18) {
                        SectionTitle(title: "this phase · \(page.phase.name)", subtitle: phase.tagline)
                        Text(phase.feel)
                            .font(TideFont.body(16))
                            .lineSpacing(4)
                            .foregroundStyle(Palette.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        InkLink(title: "the whole \(page.phase.name) phase") { showPhase = true }
                    }
                }
                .padding(28)
            }
        }
        .sheet(isPresented: $showHormones) {
            HormoneSheet(model: HormoneModel(calendar: calendar), day: page.cycleDay)
        }
        .sheet(isPresented: $showPhase) {
            PhaseDetailView(phase: page.phase, calendar: calendar, today: page.cycleDay)
                .environmentObject(store)
                .presentationBackground(Palette.paper)
        }
        .sheet(item: $selectedSignal) { signal in
            SignalSheet(signal: signal, page: page, calendar: calendar)
        }
        .presentationDetents([.large])
        .presentationBackground(Palette.paper)
        .presentationCornerRadius(28)
    }
}
