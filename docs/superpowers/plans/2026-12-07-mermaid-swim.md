# The Mermaid's Swim Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the pop-up mermaid guide with a one-time swim down the home page that touches today's eat pick and a new "add your own ritual" link before settling at the bottom, and make adding rituals easy with a short list of ideas.

**Architecture:** A `MermaidSwim` overlay sits above `TodayView`'s scroll view. It reads the live on-screen frames of three targets (eat row, rituals link, footer mermaid), drives the scroll with `ScrollViewReader`, and plays a `TouchRipple` at two stops. Ritual ideas are plain data in the model layer, filtered against tidaily's own suggestions and the person's rituals.

**Tech Stack:** SwiftUI, iOS 17, XCTest. There's no Swift toolchain in the authoring container: write code carefully, and the person builds and runs tests in Xcode (⌘U for tests, ⌘R in the simulator).

**Spec:** `docs/superpowers/specs/2026-12-07-mermaid-guide-design.md`

## Global Constraints

- iOS 17, iPhone portrait, Swift 5 mode. The project uses synchronized folders, so new files under `Tide/` and `TideTests/` are picked up automatically.
- All copy is lowercase, plain, with no therapy-speak.
- Copy, verbatim: link "add your own ritual"; whispers "tap anything for why", "add your own", "dive deeper"; section "ideas to start with".
- Ripples appear only at the eat pick and the rituals link.
- The swim plays once, flag `tide.seenSwim` (new). `tide.seenTour` is no longer read anywhere.
- Taps during the swim are ignored, and it always plays to the end (about 6–8 s total).
- Reduce Motion or VoiceOver on: no swim; mark it seen.
- Ritual ideas (exact):

  | window | name | kind |
  |---|---|---|
  | `.menstrual` | cozy socks & a favorite movie | `.tend` |
  | `.follicular` | try a new recipe | `.nourish` |
  | `.ovulatory` | a date night | `.tend` |
  | `.earlyLuteal` | a walk at golden hour | `.move` |
  | `.lateLuteal` | a face mask & an early night | `.tend` |

## Review Focus

1. **The app goes to the background mid-swim, or is quit.** On the next open the swim plays again from the start. It never sticks halfway, and the page isn't left unscrollable. (Task 5: `swimming` resets on appear; scrolling is only disabled while `swimming`.)
2. **Short pages or tall phones, where the rituals link is already on screen.** `scrollTo` is a no-op, and she still touches it and lands. (Task 5, manual check on an iPhone 16 Pro Max simulator.)
3. **Dark mode.** The rings and fingertip disc must read on the night painting. (Task 5: colors from `Palette.paper` and `Palette.ink`, which are dynamic.)
4. **"start over" in settings.** After setup, the swim plays again. (Task 4: `CycleStore.reset()` clears `tide.seenSwim`.)
5. **The person already added an idea, with different capitalization** (e.g. "A Date Night"). The idea must drop off. (Task 1: case-insensitive, trimmed match; tested.)

---

### Task 1: Ritual ideas model

**Files:**
- Create: `Tide/Model/RitualIdeas.swift`
- Test: `TideTests/RitualIdeaTests.swift`

**Interfaces:**
- Produces: `struct RitualIdea: Identifiable, Hashable { let name: String; let kind: SuggestionKind; let window: CycleWindow; var id: String { name } }`
- Produces: `enum RitualIdeas { static let all: [RitualIdea]; static func available(excluding rituals: [Ritual]) -> [RitualIdea]; static var builtInNames: Set<String> }`

- [ ] **Step 1: Write the failing tests** in `RitualIdeaTests`:
  - `testIdeasAreTheFiveFromTheSpec`: `RitualIdeas.all.map(\.name)` equals the five names in Global Constraints, in window order (menstrual → late luteal), and each `kind`/`window` matches the table.
  - `testNoIdeaDuplicatesABuiltInSuggestion`: for every idea, `RitualIdeas.builtInNames` does not contain `idea.name.lowercased()`.
  - `testAddedIdeaDropsOff`: `available(excluding: [Ritual(name: "  A Date Night ", kind: .tend, windows: [.ovulatory])])` has 4 ideas and none named "a date night".
  - `testAllAddedLeavesNone`: `available(excluding:)`, given a ritual for each idea, is empty.
- [ ] **Step 2: Run the tests in Xcode (⌘U).** Expected: build failure, `RitualIdeas` undefined.
- [ ] **Step 3: Implement** in `RitualIdeas.swift`. `builtInNames` is the lowercased `name` of every `Suggestion` in `Moment.allCases.flatMap { [$0.content.nourish, $0.content.steep, $0.content.move, $0.content.tend].joined() }`, plus each `content.daily?.name`. `available` drops ideas that collide with `builtInNames` (a safety net if content changes later) and ideas whose name matches an existing ritual's name, compared trimmed and lowercased.
- [ ] **Step 4: Run the tests (⌘U).** Expected: all `RitualIdeaTests` pass, existing tests still pass.
- [ ] **Step 5: Commit** with message `Add ritual ideas, filtered against tidaily's own suggestions`.

### Task 2: Ideas on the rituals page

**Files:**
- Modify: `Tide/Views/RitualViews.swift`, covering `RitualEditor.init` (line ~24) and `RitualsView` (line ~272)

**Interfaces:**
- Consumes: `RitualIdeas.available(excluding:)`, `RitualIdea`
- Produces: `RitualEditor(existing: Ritual? = nil, suggestedWindows: Set<CycleWindow> = [], suggestedName: String = "", suggestedKind: SuggestionKind = .steep)`. The existing call sites compile unchanged.
- Produces: `RitualsView(showsClose: Bool = false)`. When `true`, it shows `SheetHeader(title: "your rituals") { dismiss() }` in place of the plain eyebrow, for use as a sheet in Task 3.

- [ ] **Step 1: Extend `RitualEditor.init`** with `suggestedName` and `suggestedKind`, used only when `existing == nil`. The header still reads "add a ritual".
- [ ] **Step 2: Replace the empty-state line** with: "add one and tidaily will show it on the right days, alongside its own suggestion."
- [ ] **Step 3: Add the "ideas to start with" section** below the list and above the "add a ritual" button. Hide it when `available(excluding: store.rituals)` is empty. Each row shows:
  - the idea name, `TideFont.body(18)`
  - an `Eyebrow` with `idea.window.hint` (e.g. "your period")
  - on the right, the home page's word for the kind ("eat", "sip", "move", "do" for `.nourish`, `.steep`, `.move`, `.tend`), via a private helper in `RitualViews.swift`. Not `kind.label`, which reads "tend" or "steep"

  Tapping a row presents `RitualEditor(suggestedWindows: [idea.window], suggestedName: idea.name, suggestedKind: idea.kind)` through a new `@State private var addingIdea: RitualIdea?` and `.sheet(item:)`.
- [ ] **Step 4: Add `showsClose`** as described in Interfaces.
- [ ] **Step 5: Verify in the simulator.** Go to settings → your rituals. You should see five ideas. Tap "a date night": the editor opens filled in, with kind "do" and when "mid-cycle". Save it, and it leaves the ideas and appears in the list.
- [ ] **Step 6: Commit** with message `Rituals page: ideas to start with, prefilled editor`.

### Task 3: "add your own ritual" on the home page

**Files:**
- Modify: `Tide/Views/TodayView.swift`, covering the `TodaySheet` enum (line ~19), `footer(_:)` (line ~331) and `sheetContent` (line ~345)

**Interfaces:**
- Consumes: `RitualsView(showsClose:)`
- Produces: `TodaySheet.rituals` (id `"rituals"`). Produces footer view ids `"ritualsLink"` and `"homeMermaid"` for Task 5.

- [ ] **Step 1: Add `case rituals`** to `TodaySheet`, with id `"rituals"`. In `sheetContent` it presents `NavigationStack { RitualsView(showsClose: true) }`.
- [ ] **Step 2: Add the link** `InkLink(title: "add your own ritual") { sheet = .rituals }` as the third item in the footer's link stack, after "log a period". Give it `.id("ritualsLink")`, and give the `MermaidButton` `.id("homeMermaid")`.
- [ ] **Step 3: Verify in the simulator.** Tap the link: the rituals page opens with a close button, and closing it returns to the home page.
- [ ] **Step 4: Commit** with message `Home: link to add your own ritual`.

### Task 4: Remove the old guide

**Files:**
- Delete: `Tide/Views/MermaidTour.swift`
- Modify: `Tide/Views/TodayView.swift` (the `seenTour`/`showTour` state, the overlay at line ~111, the `.task`/`.onChange` at lines ~137–141, `finishTour()` at line ~284)
- Modify: `Tide/Views/SettingsView.swift` (line 8 `seenTour`, and the "show the mermaid's guide again" button at line ~45)
- Modify: `Tide/Model/CycleStore.swift:280`

**Interfaces:**
- Produces: `CycleStore.reset()` sets `UserDefaults` `"tide.seenSwim"` to `false`.

- [ ] **Step 1: Remove** every `MermaidTour`/`seenTour`/`showTour`/`finishTour` reference and the settings button.
- [ ] **Step 2: Change** `CycleStore.reset()` to clear `"tide.seenSwim"`.
- [ ] **Step 3: Verify.** Running `grep -rn "seenTour\|MermaidTour" Tide` prints nothing. The app builds (⌘B), and the home page opens with no pop-up.
- [ ] **Step 4: Commit** with message `Remove the pop-up mermaid guide`.

### Task 5: The swim

**Files:**
- Create: `Tide/Views/MermaidSwim.swift`
- Modify: `Tide/Views/TodayView.swift`

**Interfaces:**
- Consumes: `Mermaid(tail:hair:)` and `Bubbles(t:burst:)` from `Tide/Design/Mermaid.swift`, the scroll ids from Task 3, and `PaperGlow` from `Tide/Design/CategoryArt.swift`
- Produces: `enum SwimStop: Hashable, CaseIterable { case eat, rituals, home }`
- Produces: `struct TouchRipple: View { let start: Date }`, a 1.6 s Canvas in a TimelineView, behaving like the approved sketch:
  - a fingertip disc of radius 22 → 16, filled `Palette.paper` at 0.5 with an `Palette.ink` 0.28 stroke, visible for the first 42%
  - then three flattened rings (y-scale 0.3) staggered by 0.13, spreading to `width * 0.6 + 60`, in `Palette.paper` with a faint `Palette.ink` 0.35 under-ring, fading quadratically
- Produces: `struct MermaidSwim: View { let tail: Color; let hair: Color; let targets: [SwimStop: CGRect]; let scrollTo: (SwimStop) -> Void; let onDone: () -> Void }`

**Choreography** (times from when the swim starts; `targets` are frames in the `todayScroll` space, which equals screen coordinates):

| t (s) | what happens |
|---|---|
| 0.0–1.4 | she swims in from off-screen left to hover 40 pt above the eat target's top edge, centered |
| 1.4–3.0 | ripple at `(eat.midX, eat.minY + 44)`; whisper "tap anything for why" fades in under her |
| 3.0 | `scrollTo(.rituals)` (animated `easeInOut` 1.4 s, anchor `.center`); she follows the live rituals frame |
| 4.4–6.0 | ripple at the rituals link centre; whisper "add your own" |
| 6.0 | `scrollTo(.home)` (anchor `.bottom`); she glides to the home target's centre and shrinks to the footer mermaid's size |
| 7.0–8.0 | whisper "dive deeper"; at 8.0 `onDone()` |

She follows the live target frame, so she stays on her stop while the page scrolls. Between stops, interpolate with a smoothstep. Bob and bubbles work as in the old tour.

- [ ] **Step 1: Write `TouchRipple`** to the spec above.
- [ ] **Step 2: Write `MermaidSwim`**, choreography as tabled. It's a full-screen `ZStack`, `.ignoresSafeArea()`. A clear layer with `.contentShape(Rectangle())` and an empty `.onTapGesture {}` swallows taps. Whispers use `TideFont.body(15)`, italic, `Palette.ink` 0.8, with `PaperGlow` behind.
- [ ] **Step 3: Wire it into `TodayView`.**
  - Add `@AppStorage("tide.seenSwim") private var seenSwim = false`, `@State private var swimming = false` and `@State private var swimTargets: [SwimStop: CGRect] = [:]`.
  - Wrap the `ScrollView` in `ScrollViewReader { proxy in … }`. `scrollTo` maps `.eat` → `"eat"` (add `.id("eat")` to the eat `SupportRow`), `.rituals` → `"ritualsLink"` and `.home` → `"homeMermaid"`.
  - Record each target with `.onGeometryChange(for: CGRect.self) { $0.frame(in: .named("todayScroll")) } action: { swimTargets[stop] = $0 }`.
  - Show `MermaidSwim` with `zIndex(2)` when `swimming`. Its `onDone` sets `seenSwim = true` and `swimming = false`.
  - The footer `MermaidButton` gets `.opacity(swimming ? 0 : 1)`. The scroll view gets `.scrollDisabled(swimming)`.
  - Start: in `.task`, wait 1.2 s, then if `!seenSwim` and neither `accessibilityReduceMotion` nor `accessibilityVoiceOverEnabled` is on, scroll to top and set `swimming = true`. If either is on, set `seenSwim = true`.
  - On `scenePhase` leaving `.active` mid-swim, set `swimming = false` without marking it seen. That covers Review Focus 1.
- [ ] **Step 4: Verify in the simulator** (delete the app first, or settings → start over):
  - The swim plays as tabled.
  - Tapping during it opens nothing.
  - She lands in place of the footer mermaid with no double.
  - Tapping her afterwards dives as usual.
  - The swim doesn't replay on relaunch.
  - Repeat in dark mode (Review Focus 3), on an iPhone 16 Pro Max (Review Focus 2), and with Reduce Motion on (no swim).
- [ ] **Step 5: Commit** with message `The mermaid's swim: a one-time guide down the home page`.
