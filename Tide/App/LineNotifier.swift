import Foundation
import UserNotifications

/// The optional morning line, scheduled on the phone: no server, at most one a
/// day. The next 14 days are kept scheduled and refreshed when the app opens.
enum LineNotifier {
    static let prefix = "tide.line."
    static let days = 14

    struct Entry: Equatable {
        let id: String
        let fire: DateComponents
        let body: String
    }

    /// What to schedule: one entry a day from `from`, skipping today if its time
    /// has passed.
    static func plan(from now: Date, days: Int = days, minutes: Int, calendar: CycleCalendar,
                     cycleNumber: Int, checkIns: [CheckIn], cal: Calendar = .current) -> [Entry] {
        let today = cal.startOfDay(for: now)
        let todayFire = cal.date(byAdding: .minute, value: minutes, to: today) ?? today
        let start = todayFire > now ? 0 : 1
        let f = DateFormatter()
        f.calendar = cal
        f.timeZone = cal.timeZone
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return (start..<(start + days)).compactMap { offset in
            guard let day = cal.date(byAdding: .day, value: offset, to: today) else { return nil }
            var fire = cal.dateComponents([.year, .month, .day], from: day)
            fire.hour = minutes / 60
            fire.minute = minutes % 60
            let body = DailyLines.line(on: day, calendar: calendar, cycleNumber: cycleNumber, checkIns: checkIns, cal: cal)
            return Entry(id: prefix + f.string(from: day), fire: fire, body: body)
        }
    }

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Clears tidaily's lines and, when the setting is on, schedules the next 14.
    @MainActor
    static func reschedule(store: CycleStore) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(prefix) })
        guard store.lineNotifications else { return }
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
        for entry in plan(from: Date(), minutes: store.lineMinutes, calendar: store.cycle,
                          cycleNumber: store.cycleNumber, checkIns: store.checkIns) {
            let content = UNMutableNotificationContent()
            content.title = "tidaily"
            content.body = entry.body
            let trigger = UNCalendarNotificationTrigger(dateMatching: entry.fire, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: entry.id, content: content, trigger: trigger))
        }
    }
}
