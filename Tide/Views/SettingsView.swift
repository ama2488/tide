import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: CycleStore
    @EnvironmentObject private var partner: PartnerSync
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false
    @State private var connecting = false

    var body: some View {
        NavigationStack {
            ZStack {
                PaperBackground()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 44) {
                        SheetHeader(title: "settings") { dismiss() }

                        periodLog
                        ritualsLink
                        partnerLink
                        if store.healthAvailable { appleHealth }
                        lengths

                        VStack(alignment: .leading, spacing: 12) {
                            Eyebrow("daily rituals")
                            Toggle(isOn: $store.seedCycling.animation(.easeInOut(duration: 0.3))) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("seed cycling")
                                        .font(TideFont.body(17))
                                        .foregroundStyle(Palette.ink)
                                    Eyebrow("flax + pumpkin, then sunflower + sesame")
                                }
                            }
                            .tint(Phase.menstrual.color)
                        }

                        morningLine

                        VStack(alignment: .leading, spacing: 20) {
                            Text("everything stays on your phone unless you share your cycle with a partner. what you share is scrambled before it leaves, and only their link can open it. tidaily has no accounts.")
                                .font(TideFont.body(15))
                                .foregroundStyle(Palette.soft)
                                .fixedSize(horizontal: false, vertical: true)
                            Disclaimer()
                        }


                        Button { confirmReset = true } label: {
                            Text("start over")
                                .font(TideFont.label(12))
                                .tracking(1.2)
                                .foregroundStyle(Palette.soft)
                                .underline()
                        }
                        .buttonStyle(.plain)
                        .frame(maxWidth: .infinity)
                    }
                    .padding(28)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .confirmationDialog("start over? this clears your settings and period log.", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("start over", role: .destructive) {
                dismiss()
                partner.reset()
                store.reset()
            }
            Button("cancel", role: .cancel) {}
        }
    }

    // MARK: sections

    /// The optional morning notification: off until turned on, asks the phone
    /// for permission the first time, and turns itself back off if refused.
    private var morningLine: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow("a line each morning")
            Toggle(isOn: Binding(
                get: { store.lineNotifications },
                set: { on in
                    if on {
                        Task { @MainActor in
                            let allowed = await LineNotifier.requestPermission()
                            withAnimation(.easeInOut(duration: 0.3)) { store.lineNotifications = allowed }
                            await LineNotifier.reschedule(store: store)
                        }
                    } else {
                        withAnimation(.easeInOut(duration: 0.3)) { store.lineNotifications = false }
                        Task { await LineNotifier.reschedule(store: store) }
                    }
                }
            )) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("today's line")
                        .font(TideFont.body(17))
                        .foregroundStyle(Palette.ink)
                    Eyebrow("one quiet line, at the time you pick")
                }
            }
            .tint(Phase.menstrual.color)

            if store.lineNotifications {
                DatePicker(selection: Binding(
                    get: {
                        Calendar.current.date(byAdding: .minute, value: store.lineMinutes,
                                              to: Calendar.current.startOfDay(for: Date())) ?? Date()
                    },
                    set: { date in
                        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                        store.lineMinutes = (parts.hour ?? 8) * 60 + (parts.minute ?? 0)
                        Task { await LineNotifier.reschedule(store: store) }
                    }
                ), displayedComponents: .hourAndMinute) {
                    Text("at")
                        .font(TideFont.body(17))
                        .foregroundStyle(Palette.ink)
                }
                .tint(Phase.menstrual.color)
            }
        }
    }

    private var periodLog: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow("your periods")
            NavigationLink { PeriodHistoryView() } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("period history")
                            .font(TideFont.body(20))
                            .foregroundStyle(Palette.ink)
                        Eyebrow("\(store.periods.count) logged")
                    }
                    Spacer()
                    Text("→").font(TideFont.body(17)).foregroundStyle(Palette.soft)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private var ritualsLink: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow("your rituals")
            NavigationLink { RitualsView() } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("teas, foods & practices")
                            .font(TideFont.body(20))
                            .foregroundStyle(Palette.ink)
                        Eyebrow(store.rituals.isEmpty ? "add your own" : "\(store.rituals.count) added")
                    }
                    Spacer()
                    Text("→").font(TideFont.body(17)).foregroundStyle(Palette.soft)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private var partnerLink: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow("your partner")
            NavigationLink { PartnerView() } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("share with a partner")
                            .font(TideFont.body(20))
                            .foregroundStyle(Palette.ink)
                        Eyebrow(partner.isSharing ? "on" : "off")
                    }
                    Spacer()
                    Text("→").font(TideFont.body(17)).foregroundStyle(Palette.soft)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private var appleHealth: some View {
        VStack(alignment: .leading, spacing: 16) {
            Eyebrow("apple health")
            Text("tidaily can read the period days you log in apple health — from apple's cycle tracking, oura, or any app that saves them there. it only reads, and nothing leaves your phone unless you share your cycle with a partner.")
                .font(TideFont.body(15))
                .lineSpacing(3)
                .foregroundStyle(Palette.soft)
                .fixedSize(horizontal: false, vertical: true)

            if store.healthConnected {
                HStack(spacing: 10) {
                    WobblyCircle(seed: 44, wobble: 0.08, closed: true)
                        .fill(Phase.follicular.color)
                        .frame(width: 9, height: 9)
                    Eyebrow(syncedLabel)
                }
                HStack(spacing: 28) {
                    InkLink(title: "sync now") { Task { await store.syncHealth() } }
                    InkLink(title: "disconnect") { store.disconnectHealth() }
                }
                Text("to remove tidaily's access completely: settings → health → data access & devices → tidaily.")
                    .font(TideFont.label(10))
                    .lineSpacing(3)
                    .foregroundStyle(Palette.soft)
            } else {
                InkButton(title: connecting ? "connecting…" : "connect apple health", seed: 41) {
                    connecting = true
                    Task {
                        await store.connectHealth()
                        connecting = false
                    }
                }
                .disabled(connecting)
            }
        }
    }

    private var syncedLabel: String {
        guard let last = store.lastHealthSync else { return "connected" }
        return "connected · synced \(last.formatted(.relative(presentation: .named)))"
    }

    @ViewBuilder
    private var lengths: some View {
        let learnedCycle = store.useHistory ? store.learnedCycleLength : nil
        let learnedPeriod = store.useHistory ? store.learnedPeriodLength : nil
        let canLearn = store.learnedCycleLength != nil || store.learnedPeriodLength != nil

        VStack(spacing: 16) {
            Eyebrow("cycle length")
            if let learnedCycle {
                LearnedValue(value: learnedCycle, note: "days · learned from your last \(store.cyclesLogged) cycles")
            } else {
                InkStepper(value: $store.cycleLength, range: 21...45, unit: "days")
            }
        }
        .frame(maxWidth: .infinity)

        VStack(spacing: 16) {
            Eyebrow("period length")
            if let learnedPeriod {
                LearnedValue(value: learnedPeriod, note: "days · learned from your log")
            } else {
                InkStepper(value: $store.periodLength, range: 2...10, unit: "days")
            }
        }
        .frame(maxWidth: .infinity)

        if canLearn {
            Toggle(isOn: $store.useHistory.animation(.easeInOut(duration: 0.3))) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("learn from my history")
                        .font(TideFont.body(17))
                        .foregroundStyle(Palette.ink)
                    Eyebrow("off: use the numbers you set")
                }
            }
            .tint(Phase.menstrual.color)
        } else {
            Text("once you've logged a few periods, tidaily will learn these for you.")
                .font(TideFont.label(10))
                .lineSpacing(3)
                .foregroundStyle(Palette.soft)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
        }
    }
}
