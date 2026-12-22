import SwiftUI

/// Three questions, one per screen. That's all tide needs.
struct OnboardingView: View {
    @EnvironmentObject private var store: CycleStore

    @State private var step = 0
    /// Nothing picked until they tap a day, so no one lands on a made-up date.
    @State private var start: Date?
    @State private var cycle = 28
    @State private var period = 5

    @State private var connecting = false
    @State private var importing = false
    @Environment(\.colorScheme) private var colorScheme

    /// 0 welcome · 1 last period · 2 cycle · 3 period · 4 apple health (if available)
    private var lastStep: Int { store.healthAvailable ? 4 : 3 }

    /// The moon moves through its phases as you go: full to welcome you, then
    /// around the cycle, one step at a time.
    private var moonPhase: Double { [0.48, 0.06, 0.24, 0.66, 0.84][min(step, 4)] }

    var body: some View {
        ZStack {
            GeometryReader { geo in
                WatercolorPage(state: .onboarding(moonPhase: moonPhase, seed: 300 + step),
                               skyHeight: geo.size.height * 0.46, night: colorScheme == .dark)
                    .equatable()
                    .id(step)
                    .transition(.opacity)
            }
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.8), value: step)

            VStack(spacing: 0) {
                HStack {
                    if step > 0 {
                        Button { withAnimation(.easeInOut(duration: 0.4)) { step -= 1 } } label: {
                            Text("back")
                                .font(TideFont.label(12))
                                .tracking(1.2)
                                .foregroundStyle(Palette.soft)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                    dots
                }
                .frame(height: 36)

                Spacer(minLength: 16)

                Group {
                    switch step {
                    case 0: welcome
                    case 1: lastPeriod
                    case 2: cycleLength
                    case 3: periodLength
                    default: appleHealth
                    }
                }
                .id(step)
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .offset(y: 12)),
                    removal: .opacity
                ))

                Spacer(minLength: 16)

                if step == 4 {
                    VStack(spacing: 18) {
                        InkButton(title: connecting ? "connecting…" : "connect apple health", filled: true, seed: 9) {
                            connecting = true
                            Task {
                                saveAnswers()
                                await store.connectHealth()
                                store.hasOnboarded = true
                            }
                        }
                        .disabled(connecting)
                        InkLink(title: "skip for now") { finish() }
                    }
                } else {
                    let waiting = step == 1 && start == nil
                    InkButton(title: step == 0 ? "begin" : (step == lastStep ? "meet your day" : "next"), filled: true, seed: UInt64(step + 3)) {
                        advance()
                    }
                    .disabled(waiting)
                    .opacity(waiting ? 0.35 : 1)
                    .animation(.easeInOut(duration: 0.2), value: waiting)
                    if step == 0 {
                        Button { importing = true } label: {
                            Text("restore from a backup")
                                .font(TideFont.label(11))
                                .tracking(1)
                                .underline()
                                .foregroundStyle(Palette.ink.opacity(0.7))
                                .padding(.top, 16)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 16)
        }
        .backupImporter(isPresented: $importing)
    }

    // MARK: steps

    private var welcome: some View {
        VStack(spacing: 14) {
            Text("tidaily")
                .font(TideFont.display(68))
                .italic()
            Text("support for every day of your cycle.")
                .font(TideFont.body(19))
                .multilineTextAlignment(.center)
                .foregroundStyle(Palette.ink.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)
            Text("and it listens: tell it how you feel, and today's suggestions shift to fit.")
                .font(TideFont.body(16))
                .italic()
                .multilineTextAlignment(.center)
                .foregroundStyle(Palette.ink.opacity(0.7))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)
        }
        .padding(.vertical, 8)
        .background { PaperGlow() }
        // sit in the water, below the painted moon
        .padding(.top, 220)
    }

    private var lastPeriod: some View {
        VStack(spacing: 24) {
            question("when did your last period begin?", hint: "tap the day. your best guess is fine.")
            PeriodDatePicker(selection: $start)
                .padding(14)
                .background {
                    // a patch of bare paper for the calendar
                    RoundedRectangle(cornerRadius: 28)
                        .fill(Palette.paper.opacity(0.82))
                        .blur(radius: 4)
                }
        }
    }

    private var cycleLength: some View {
        VStack(spacing: 40) {
            question("how long is your cycle, usually?", hint: "first day of one period to the first day of the next. 28 is a fine guess.")
            InkStepper(value: $cycle, range: 21...45, unit: "days")
        }
        .padding(.vertical, 12)
        .background { PaperGlow() }
    }

    private var periodLength: some View {
        VStack(spacing: 40) {
            question("and how many days do you bleed?", hint: "you can change any of this later.")
            InkStepper(value: $period, range: 2...10, unit: "days")
        }
        .padding(.vertical, 12)
        .background { PaperGlow() }
    }

    private var appleHealth: some View {
        VStack(spacing: 32) {
            question("already track your cycle somewhere?",
                     hint: "tidaily can read the period days in apple health — from apple's cycle tracking, oura and other apps. it only reads, and nothing leaves your phone unless you choose to share with a partner.")
        }
        .padding(.vertical, 12)
        .background { PaperGlow() }
        .padding(.top, 160)
    }

    private func question(_ text: String, hint: String) -> some View {
        VStack(spacing: 12) {
            Text(text)
                .font(TideFont.display(30))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text(hint)
                .font(TideFont.label(11))
                .tracking(0.6)
                .lineSpacing(3)
                .multilineTextAlignment(.center)
                .foregroundStyle(Palette.ink.opacity(0.7))
        }
    }

    private var dots: some View {
        HStack(spacing: 8) {
            ForEach(0...lastStep, id: \.self) { i in
                WobblyCircle(seed: UInt64(i + 60), wobble: 0.1, closed: true)
                    .fill(i == step ? Palette.ink : Palette.faint)
                    .frame(width: 7, height: 7)
            }
        }
    }

    private func advance() {
        if step < lastStep {
            withAnimation(.easeInOut(duration: 0.4)) { step += 1 }
        } else {
            finish()
        }
    }

    private func saveAnswers() {
        let start = self.start ?? Date()
        store.lastPeriodStart = Calendar.current.startOfDay(for: start)
        store.cycleLength = cycle
        store.periodLength = period
        store.logPeriodStart(on: start)
    }

    private func finish() {
        saveAnswers()
        store.hasOnboarded = true
    }
}
