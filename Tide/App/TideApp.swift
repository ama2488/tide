import SwiftUI

@main
struct TideApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = CycleStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(Palette.ink)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: CycleStore
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var partner = PartnerSync(transport: PartnerRelay(), keychain: PartnerKeychain())

    var body: some View {
        ZStack {
            if store.hasOnboarded {
                TodayView()
                    .transition(.opacity)
            } else {
                OnboardingView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.6), value: store.hasOnboarded)
        .environmentObject(partner)
        // a period, a check-in, a health sync, a restore, a setting: whatever
        // changed what a partner would see, it's caught here
        .onChange(of: partner.work(for: store, now: Date())) { sendToPartner() }
        .onChange(of: scenePhase, initial: true) { if scenePhase == .active { sendToPartner() } }
    }

    private func sendToPartner() {
        let time = BackgroundTime()
        Task { @MainActor in
            await partner.sync(store: store)
            time.end()
        }
    }
}

/// Asks for a little time to finish after the app is closed, since people often
/// check in and leave.
@MainActor
private final class BackgroundTime {
    private var id = UIBackgroundTaskIdentifier.invalid

    init() {
        id = UIApplication.shared.beginBackgroundTask { [weak self] in
            Task { @MainActor in self?.end() }
        }
    }

    func end() {
        guard id != .invalid else { return }
        UIApplication.shared.endBackgroundTask(id)
        id = .invalid
    }
}
