# Groceries for the Week Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A tick-off grocery list for the next 7 days, built from where you'll be in your cycle each day, reachable from under today's meal ideas and from a home-screen quick action.

**Architecture:** A hand-written list per `CycleWindow` lives in the model. `WeekGroceries.make` walks today + 6 days, maps each day to its window (and seed half), merges the lists, and marks items that start later with their first day. Ticks are a small Codable value saved in UserDefaults. A new `GroceriesSheet` shows it. The quick action uses an app/scene delegate that hands a pending action to `TodayView`.

**Tech Stack:** SwiftUI, iOS 17, XCTest. No Swift toolchain in the build environment: code is written without compiling; the person builds and runs tests in Xcode (⌘U).

**Spec:** `docs/superpowers/specs/2026-12-14-weekly-groceries-design.md`

## Global Constraints

- SwiftUI, iOS 17, iPhone portrait. Synchronized folders: new files are picked up automatically.
- Voice: lowercase, plain, a few words of why, no health claims beyond what the app already says.
- No adding your own items, no quantities, no meal planning.
- Ticks are stored on the phone only (UserDefaults key `tide.groceryTicks`), not in the backup, and clear 3 days after they were made.
- Seed items appear only when `store.seedCycling` is on.
- Aisles, in order: produce, protein, fridge, pantry.

## Review Focus

1. A week that runs into your period (late luteal → menstrual): two spans, period items marked from the day it's due. Test in Task 1.
2. A period running late (`lateGrace`): days past the cycle length stay "the 5 days before", not a surprise "your period". Test in Task 1.
3. A short cycle where "after your period" has no days: that part is skipped, not shown empty. Test in Task 1.
4. Reopening the list mid-trip keeps your ticks; three days later they're gone. Test in Task 2.
5. The quick action used before setup is finished: nothing opens and nothing crashes; after setup it opens the list. Manual check in Task 4.

---

### Task 1: The lists and the week

**Files:**
- Create: `Tide/Model/Groceries.swift`
- Test: `TideTests/GroceryTests.swift`

**Interfaces:**
- Produces:
  - `enum Aisle: String, CaseIterable { case produce, protein, fridge, pantry }`
  - `struct GroceryItem: Hashable { let name: String; let aisle: Aisle; let why: String }`
  - `enum GroceryLibrary { static func items(for window: CycleWindow) -> [GroceryItem]; static func seeds(_ half: Library.SeedHalf) -> GroceryItem }`
  - `struct WeekGroceries { let spans: [Span]; let aisles: [AisleGroup]; var headerLine: String; static func make(from today: Date, calendar: CycleCalendar, seedCycling: Bool) -> WeekGroceries }`
  - `WeekGroceries.Span { let window: CycleWindow; let start: Date; let end: Date }`
  - `WeekGroceries.Line: Identifiable { let item: GroceryItem; let from: Date? ; var id: String { item.name } }` (`from` nil = needed from today)
  - `WeekGroceries.AisleGroup: Identifiable { let aisle: Aisle; let lines: [Line]; var id: Aisle }`

- [ ] **Step 1: Write the failing tests** in `TideTests/GroceryTests.swift`. Use the UTC gregorian calendar helper from `CycleCalendarTests`; base calendar `CycleCalendar(lastPeriodStart: Nov 1 2026, cycleLength: 28, periodLength: 5, calendar: cal)`. With 28/5: your period days 1–5, after your period 6–12, mid-cycle 13–15, after ovulation 16–23, the 5 days before 24–28; ovulation day 14. Nov 1 2026 is a Sunday.

```swift
func testEveryWindowHasAShortRealList() {
    for w in CycleWindow.allCases {
        let items = GroceryLibrary.items(for: w)
        XCTAssertTrue((8...11).contains(items.count), "\(w)")
        XCTAssertEqual(Set(items.map(\.name)).count, items.count, "duplicate in \(w)")
        XCTAssertFalse(items.contains { $0.why.isEmpty || $0.name != $0.name.lowercased() })
    }
}
func testWeekInsideOnePart() {            // Nov 17–23, all after ovulation
    let w = WeekGroceries.make(from: date(2026,11,17), calendar: make(), seedCycling: false)
    XCTAssertEqual(w.spans.map(\.window), [.earlyLuteal])
    XCTAssertTrue(w.aisles.flatMap(\.lines).allSatisfy { $0.from == nil })
}
func testWeekCrossingIntoTheFiveDaysBefore() {   // Fri Nov 20 – Thu Nov 26
    let w = WeekGroceries.make(from: date(2026,11,20), calendar: make(), seedCycling: false)
    XCTAssertEqual(w.spans.map(\.window), [.earlyLuteal, .lateLuteal])
    XCTAssertEqual(w.headerLine, "fri–mon after ovulation · tue–thu the 5 days before")
    let lines = Dictionary(uniqueKeysWithValues: w.aisles.flatMap(\.lines).map { ($0.item.name, $0) })
    XCTAssertEqual(lines["dark chocolate"]?.from.map { cal.startOfDay(for: $0) }, cal.startOfDay(for: date(2026,11,24)))
    XCTAssertNil(lines["sweet potatoes, squash"]?.from)   // in both lists, so from today
}
func testTodaysItemsComeFirstInEachAisle() {
    let w = WeekGroceries.make(from: date(2026,11,20), calendar: make(), seedCycling: false)
    for group in w.aisles {
        let firstLater = group.lines.firstIndex { $0.from != nil } ?? group.lines.count
        XCTAssertTrue(group.lines[firstLater...].allSatisfy { $0.from != nil })
    }
    XCTAssertEqual(w.aisles.map(\.aisle), Aisle.allCases.filter { a in w.aisles.contains { $0.aisle == a } })
}
func testWeekIntoYourPeriod() {           // Thu Nov 26 – Wed Dec 2
    let w = WeekGroceries.make(from: date(2026,11,26), calendar: make(), seedCycling: false)
    XCTAssertEqual(w.spans.map(\.window), [.lateLuteal, .menstrual])
    XCTAssertEqual(w.headerLine, "thu–sat the 5 days before · sun–wed your period")
}
func testLatePeriodStaysTheFiveDaysBefore() {
    var c = make(); c.lateGrace = 7
    let w = WeekGroceries.make(from: date(2026,11,27), calendar: c, seedCycling: false)
    XCTAssertEqual(w.spans.map(\.window), [.lateLuteal])
}
func testShortCycleSkipsAPartWithNoDays() {   // 21/7: no "after your period" days
    let c = CycleCalendar(lastPeriodStart: date(2026,11,1), cycleLength: 21, periodLength: 7, calendar: cal)
    let w = WeekGroceries.make(from: date(2026,11,6), calendar: c, seedCycling: false)
    XCTAssertFalse(w.spans.contains { $0.window == .follicular })
}
func testSeedsFollowTheSwitchAndTheSetting() {   // Nov 12–18 crosses ovulation (day 14)
    let on = WeekGroceries.make(from: date(2026,11,12), calendar: make(), seedCycling: true)
    let pantry = on.aisles.first { $0.aisle == .pantry }!.lines
    XCTAssertNil(pantry.first { $0.item.name == "flax & pumpkin seeds" }!.from)
    XCTAssertEqual(pantry.first { $0.item.name == "sunflower & sesame seeds" }!.from.map { cal.startOfDay(for: $0) },
                   cal.startOfDay(for: date(2026,11,15)))
    let off = WeekGroceries.make(from: date(2026,11,12), calendar: make(), seedCycling: false)
    XCTAssertFalse(off.aisles.flatMap(\.lines).contains { $0.item.why == "seed cycling" })
}
```

- [ ] **Step 2: Note they fail to compile** (no toolchain here; the person runs ⌘U after Task 1 lands).

- [ ] **Step 3: Write `Tide/Model/Groceries.swift`.**
  - Lists (name · why), grounded in each part's foods to lean on (`MomentDetails.swift`). Flax, pumpkin, sunflower and sesame stay out of the lists; seed cycling adds them.
    - **menstrual** — produce: spinach · iron; lemons · help iron absorb; fresh ginger · warmth for cramps; beets · iron & folate. protein: beef or lamb · iron; lentils · iron & fiber; salmon or sardines · omega-3s, easier cramps; chicken for soup · warmth. fridge: eggs · b12. pantry: dark chocolate · magnesium; bone broth · warmth.
    - **follicular** — produce: berries · fiber & vitamin c; bell peppers · vitamin c; sprouts · fresh, light fiber; leafy greens · b vitamins. protein: fish · lean protein; beans · protein & fiber. fridge: eggs · protein & b vitamins; yogurt · probiotics; kimchi or sauerkraut · probiotics. pantry: oats · fiber.
    - **ovulatory** — produce: broccoli, cauliflower · help clear estrogen; arugula or radicchio · bitter greens; berries · antioxidants; fresh ginger · calms inflammation. protein: salmon or sardines · omega-3s; beans · fiber. fridge: coconut water · fluids. pantry: quinoa · fiber & steady carbs; chia · omega-3s; hibiscus tea · fluids.
    - **earlyLuteal** — produce: sweet potatoes, squash · steady energy; bananas · b6; leafy greens · magnesium. protein: turkey · b6; chickpeas · b6 & fiber; salmon or sardines · omega-3s. fridge: eggs · protein; greek yogurt · protein. pantry: brown rice · steady carbs; oats · fiber; walnuts · omega-3s.
    - **lateLuteal** — produce: spinach · magnesium; beets · nitrates, for headaches; pomegranate · nitrates; fresh ginger · bloating; sweet potatoes, squash · steady blood sugar. protein: salmon or sardines · omega-3s. fridge: yogurt or kefir · calcium. pantry: dark chocolate · magnesium; almonds · magnesium; walnuts · omega-3s; chamomile tea · a calmer night.
    - **seeds** — `.first`: "flax & pumpkin seeds"; `.second`: "sunflower & sesame seeds"; aisle pantry, why "seed cycling".
  - `make`: for offset 0…6, `day = calendar.cycleDay(on:)`, window `calendar.window(forDay:)`, seed half `Library.seedHalf(forDay:ovulationDay:)`. Spans group consecutive days with the same window. For each item, keep the first date it's needed; `from = nil` when that's today. Within an aisle: today's items first, then by `from`, each group keeping list order. Omit empty aisles. Dates via `calendar.calendar`.
  - `headerLine`: per span, `"<start>–<end> <window.hint>"` (or `"<start> <hint>"` for a one-day span), joined by `" · "`. Weekday names from a fixed `["sun","mon","tue","wed","thu","fri","sat"]` using `calendar.calendar.component(.weekday, from:)`, not the locale.

- [ ] **Step 4: Check brace balance and that every name in the Interfaces block exists** (`grep`), since it can't compile here.

- [ ] **Step 5: Commit** `Tide/Model/Groceries.swift TideTests/GroceryTests.swift` — "Groceries: a list for each part of the cycle and the week ahead".

### Task 2: Ticks that clear themselves

**Files:**
- Modify: `Tide/Model/Groceries.swift`
- Modify: `Tide/Model/CycleStore.swift` (`reset()` removes `tide.groceryTicks`)
- Test: `TideTests/GroceryTests.swift`

**Interfaces:**
- Produces: `struct GroceryTicks: Codable, Equatable { var ticked: [String: Date]; func isTicked(_ name: String, now: Date) -> Bool; mutating func toggle(_ name: String, now: Date); static let lifetime: TimeInterval = 3 * 86_400; static func load(_ defaults: UserDefaults = .standard) -> GroceryTicks; func save(_ defaults: UserDefaults = .standard) }` — `load` drops expired ticks.

- [ ] **Step 1: Write the failing tests**

```swift
func testTickLastsThreeDays() {
    var t = GroceryTicks(ticked: [:]); let now = date(2026,11,20)
    t.toggle("bananas", now: now)
    XCTAssertTrue(t.isTicked("bananas", now: now.addingTimeInterval(2 * 86_400)))
    XCTAssertFalse(t.isTicked("bananas", now: now.addingTimeInterval(3 * 86_400 + 1)))
}
func testTickTwiceUnticks() {
    var t = GroceryTicks(ticked: [:]); let now = date(2026,11,20)
    t.toggle("bananas", now: now); t.toggle("bananas", now: now)
    XCTAssertFalse(t.isTicked("bananas", now: now))
}
func testTicksSurviveReopening() {
    let d = UserDefaults(suiteName: "GroceryTests")!; d.removePersistentDomain(forName: "GroceryTests")
    var t = GroceryTicks(ticked: [:]); t.toggle("bananas", now: Date()); t.save(d)
    XCTAssertTrue(GroceryTicks.load(d).isTicked("bananas", now: Date()))
}
```

- [ ] **Step 2: Implement** in `Groceries.swift`; JSON-encode `ticked` under `tide.groceryTicks`. Toggling an expired tick ticks it again with the new time.
- [ ] **Step 3: Add** `defaults.removeObject(forKey: "tide.groceryTicks")` to `CycleStore.reset()`.
- [ ] **Step 4: Commit** — "Groceries: ticks that clear after three days".

### Task 3: The list on screen

**Files:**
- Create: `Tide/Views/GroceriesSheet.swift`
- Modify: `Tide/Design/CategoryArt.swift` (`SupportRow` links)
- Modify: `Tide/Views/TodayView.swift`

**Interfaces:**
- Consumes: `WeekGroceries`, `GroceryTicks` (Tasks 1–2).
- Produces: `struct GroceriesSheet: View { let week: WeekGroceries }`; `TodayView.TodaySheet.groceries` (id "groceries"); `struct RowLink: Identifiable { let title: String; let action: () -> Void; var id: String { title } }`.

- [ ] **Step 1: `SupportRow`:** replace `linkTitle`/`onLink` with `var links: [RowLink] = []`, each drawn exactly like today's link (`"\(title) →"`, body 15 italic, ink 0.75, `PressStyle`), stacked with 8 pt between, the stack keeping `.padding(.top, 14)`.
- [ ] **Step 2: `TodayView`:** the eat row passes `[RowLink(title: "meal ideas for today") { sheet = .meals }, RowLink(title: "groceries for the week") { sheet = .groceries }]`; add `.groceries` to `TodaySheet`; `sheetContent` shows `GroceriesSheet(week: .make(from: page.date, calendar: store.cycle, seedCycling: store.seedCycling))`.
- [ ] **Step 3: `GroceriesSheet`**, following `MealsSheet`'s layout (PaperBackground, ScrollView, padding 28, `.presentationDetents([.large])`):
  - `SheetHeader(title: "groceries · the next 7 days")`, then `week.headerLine` in display 20 italic.
  - Per aisle: `Eyebrow(aisle.rawValue)`, then each line as a plain button: a small hand-drawn circle (`WobblyCircle`, stroke ink 0.6, 18 pt) with `CheckMark` inside when ticked; name in body 19; under it the why, plus `" · from <weekday>"` when `from` is set, in body 15 italic ink 0.72. Ticked: name and why at 0.4 opacity with strikethrough; the row stays in place.
  - `@State ticks = GroceryTicks.load()`; tapping toggles with `Date()`, saves, and plays `.sensoryFeedback(.selection, trigger:)`.
- [ ] **Step 4: Grep** that `linkTitle`/`onLink` have no remaining uses; check brace balance.
- [ ] **Step 5: Commit** — "Groceries for the week: a tick-off list under today's meal ideas".

### Task 4: Home-screen shortcut

**Files:**
- Create: `Tide/App/QuickActions.swift`
- Modify: `Tide/App/TideApp.swift`, `Tide/Views/TodayView.swift`

**Interfaces:**
- Produces: `final class QuickActions: ObservableObject { static let shared; @Published var pending: String?; static let groceries = "tide.groceries"; static func install() }`, `final class AppDelegate: NSObject, UIApplicationDelegate`, `final class SceneDelegate: NSObject, UIWindowSceneDelegate`.

- [ ] **Step 1: Write `QuickActions.swift`:**
  - `install()` sets `UIApplication.shared.shortcutItems` to one item: type `tide.groceries`, title "groceries", subtitle "for the week", icon `UIApplicationShortcutIcon(systemImageName: "basket")`.
  - `AppDelegate.application(_:didFinishLaunchingWithOptions:)` calls `install()`; `application(_:configurationForConnecting:options:)` stores `options.shortcutItem?.type` in `pending` (cold launch) and returns a `UISceneConfiguration` with `delegateClass = SceneDelegate.self`.
  - `SceneDelegate.windowScene(_:performActionFor:completionHandler:)` sets `pending` and calls `completionHandler(true)`.
- [ ] **Step 2: `TideApp`:** `@UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate`.
- [ ] **Step 3: `TodayView`:** `@ObservedObject private var quick = QuickActions.shared`; `.onChange(of: quick.pending, initial: true)`: when it's `QuickActions.groceries`, finish the guide if showing, set `sheet = .groceries`, clear `pending`. (Before setup, `TodayView` isn't on screen, so it waits until setup finishes.)
- [ ] **Step 4: Manual check for the person** (in the simulator or on a phone): long-press the icon → "groceries" opens the list, both from a closed app and from the background.
- [ ] **Step 5: Commit** — "Groceries: long-press the app icon to open the list".

---

## Amendment (2026-12-17): teas, supplements, month view

Read with the spec's amendment. Where this conflicts with the tasks above,
this wins.

- **Aisles** become `produce, protein, fridge, pantry, teas, supplements`
  (`Aisle` gains `.teas`, `.supplements`).
- **Rename** `WeekGroceries` → `GroceryPlan`, and give `make` a `days` param:
  `static func make(from today: Date, calendar: CycleCalendar, seedCycling: Bool, days: Int = 7) -> GroceryPlan`.
  `headerLine: String` stays for the week; add `headerLines: [String]` (one per
  span) used by month view. A new `enum GroceryRange { case week, month }`
  with `var days: Int` is not needed: the sheet passes 7 or `cycle.cycleLength`.
- **Teas:** 3–4 per `CycleWindow` in `GroceryLibrary.items(for:)`, aisle
  `.teas`, taken from the sips in `MomentLibrary.swift` for that part's
  moments. List sizes in `testEveryWindowHasAShortRealList` become 11–15.
- **Supplements:** `GroceryLibrary.supplements: [GroceryItem]` =
  "magnesium" (why "250 mg a night") and "omega-3s" (why "1 g a night"),
  aisle `.supplements`. `make` adds them (needed from the first such day)
  when any day in range has `calendar.moment(forDay:).content.daily != nil`.
  They do not depend on the seed-cycling setting.
- **"from" labels:** week view shows a weekday ("from thu"); month view
  shows `"<mon> <d>"` ("from nov 24"), month names from a fixed lowercase
  array, never the locale. `GroceriesSheet` takes `calendar`,
  `seedCycling` and builds the plan itself so the switch can rebuild it.
- **Switch:** `GroceriesSheet` has `@State range: week|month`, shown as two
  quiet italic words under the header (the active one underlined, like
  `InkLink`). Switching rebuilds the plan; ticks are by item name, so they
  carry across.
- **New tests (Task 1):**
  - `testSupplementsOnlyNearThePeriod`: week Nov 10–16 has none; week
    Nov 20–26 (28/5 cycle) has both, `from` = first day with a daily pair.
  - `testMonthCoversEveryPart`: `make(from: Nov 1, days: 28)` has all five
    windows in order and both seed halves when seeds are on.
  - `testMonthFromLabelsAreDates`-style check is a view concern; skip.
