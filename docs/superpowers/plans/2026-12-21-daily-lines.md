# Daily Lines Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show one original line a day on the home page, picked by the part of the cycle or by recent check-ins, and offer an optional morning notification with the same line.

**Architecture:** Pure model `DailyLines` holds the 108 approved lines and picks one for a date. `LineNotifier` schedules local notifications for the next 14 days. `CycleStore` holds the two settings. The home header shows the line, and settings gets one row.

**Tech Stack:** SwiftUI, iOS 17, XCTest, UserNotifications.

**Spec:** docs/superpowers/specs/2026-12-21-daily-lines-design.md

## Global Constraints

- The lines are copied exactly from the approved doc, using straight apostrophes. No other copy.
- Lowercase voice. There are never real names or quotes in the app.
- The notification is off by default. The time defaults to 8:00, and there's at most one a day.
- No server. Notifications are scheduled locally.
- No Swift toolchain in the container. The user runs the tests with ⌘U.

## Review Focus

- **No logged periods yet** (a fresh install before onboarding finishes): use cycle number 0, with no crash.
- **A late period** (cycle day past cycle length, during grace): use the late-luteal list and keep rotating.
- **Notification permission denied:** the toggle turns itself back off, and nothing is scheduled.
- **"Start over":** removes pending notifications and resets the setting.
- **A check-in with only foggy:** falls back to the cycle list.

---

### Task 1: The lines and the picker

**Files:**
- Create: `Tide/Model/DailyLines.swift`
- Test: `TideTests/DailyLinesTests.swift`

**Interfaces:**
- Produces: `enum LineMood: CaseIterable { case low, anxious, tired, achy, good }`;
  `enum DailyLines { static func lines(for: CycleWindow) -> [String]; static func lines(for: LineMood) -> [String]; static func mood(from: [CheckIn], on: Date, cal: Calendar) -> LineMood?; static func line(on: Date, calendar: CycleCalendar, cycleNumber: Int, checkIns: [CheckIn], cal: Calendar) -> String }`

- [ ] Tests:
  - counts are 15/21/9/24/15, 5 for each mood and 4 for good, 108 in total;
  - no duplicates, all lowercase;
  - a 28/5 calendar gives no repeat in any window across cycle numbers 0, 1 and 2;
  - the mood order is low > anxious > tired > achy > good;
  - a foggy-only check-in gives nil;
  - a check-in 3 days old gives nil;
  - with a check-in today, the line comes from the mood list;
  - a late cycle day (cycleLength + 2, lateGrace 10) gives a late-luteal line.
- [ ] Implement:
  - window = `calendar.window(forDay: calendar.cycleDay(on: date))`;
  - window length = the count of days 1...cycleLength in that window;
  - day in window = the cycle day minus the window's first day;
  - index = `(cycleNumber * length + dayInWindow) mod count`, kept non-negative;
  - mood lists rotate by days since 2001-01-01, mod count.
- [ ] Commit.

### Task 2: Show it on home

**Files:** Modify `Tide/Model/CycleStore.swift` (add `var cycleNumber: Int { periods.filter { $0.start <= Date() }.count }`) and `Tide/Views/TodayView.swift` (a line under `page.words` in the header: body(15), italic, titleColor opacity 0.85, padding top 6).

- [ ] Build in your head: the header compiles, and the line uses `DailyLines.line(on: today, calendar: store.cycle, cycleNumber: store.cycleNumber, checkIns: store.checkIns, cal: .current)`.
- [ ] Commit.

### Task 3: Morning notification

**Files:**
- Create: `Tide/App/LineNotifier.swift`
- Modify: `CycleStore.swift` (`@Published var lineNotifications: Bool` with key `tide.lineNotify`, default false; `@Published var lineMinutes: Int` with key `tide.lineMinutes`, default 480; both reset in `reset()`), `SettingsView.swift` (a toggle and a time picker), `TodayView.swift` (reschedule on active, after the check-in sheet closes, and when the settings change).
- Test: `TideTests/DailyLinesTests.swift` (the day list for scheduling).

**Interfaces:**
- Produces:
  - `enum LineNotifier { static func plan(from: Date, days: Int, minutes: Int, calendar: CycleCalendar, cycleNumber: Int, checkIns: [CheckIn], cal: Calendar) -> [(id: String, fire: DateComponents, body: String)] }`, which is pure and tested;
  - `static func reschedule(store: CycleStore) async`, which removes the ids with prefix `tide.line.` and adds the plan if the setting is on;
  - `static func requestPermission() async -> Bool`.
- [ ] Tests:
  - a plan starting at 9:00 with minutes 480 begins tomorrow, since today's 8:00 has passed;
  - a plan at 7:00 includes today;
  - 14 entries, with ids `tide.line.yyyy-MM-dd`.
- [ ] Implement:
  - settings row "a line each morning", with an Eyebrow "one quiet line, at the time you pick";
  - the toggle asks for permission and turns off if denied;
  - a DatePicker `.hourAndMinute` bound to minutes.
- [ ] `reset()` calls `UNUserNotificationCenter.current().removeAllPendingNotificationRequests()`.
- [ ] Commit and push.
