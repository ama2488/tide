# tidaily

*Formerly "tide". The Xcode project, folders and code still use the internal name `Tide`; everything people see says tidaily.*

A gentle, native iOS guide to living with your menstrual cycle, not against it.

Open the app and you see where you are, one line of encouragement, and four
small things to try today: something to **nourish** you, something to **steep**,
a way to **move** and a way to **tend** to yourself. Check them off as you go.
Tap any of them to see *why it helps right now*. The deeper reading on hormones
and the full menu for each phase is one tap further down.

## App Store

See [`AppStore/APP_STORE.md`](AppStore/APP_STORE.md) for the step-by-step checklist, listing copy and review notes, and [`web/public/index.html`](web/public/index.html) for the privacy policy (tidaily.netlify.app).

## Running it

Requirements: a Mac with **Xcode 16+**, iOS 17+ simulator or device.

1. Open `Tide.xcodeproj`.
2. Choose the **Tide** scheme and an iPhone simulator.
3. ⌘R. (To run on a device, set your team under *Signing & Capabilities*.)
4. ⌘U runs the unit tests for the cycle math and content.

No dependencies and no accounts. Everything is stored on the device in
`UserDefaults`. The one thing that uses the network is partner sharing, which is
off until you turn it on.

### The partner page
`web/` is the page a partner opens, and the small Netlify function that holds the
encrypted record. Its words come from the app's Swift files and
`web/content/partner-lines.md`. After changing either, run `npm run content` in
`web/`, then `npm test`, `npm run test:page` and the app's own tests (⌘U).

The site publishes itself when a push changes `web/`. Add `[skip netlify]` to a
commit message to hold it back; the next commit without it publishes everything
that's been waiting.

### Trying Apple Health in the simulator
The simulator has its own Health app. Open it → *Browse* → *Cycle Tracking* →
log a few periods a month apart. Then in tidaily: *settings → connect apple health*.

## Each day

Every cycle day maps to one of 13 **moments** (first day, menstrual, end of
bleed, into follicular, early follicular, late follicular, into ovulation,
ovulation, into luteal, early luteal, mid luteal, late luteal, before
bleeding), scaled to your own cycle and period length. Each moment has its own
page:

- an abstract watercolor painting in the moment's palette, with a fine-line moon
  in today's phase and a gentle animation
- three readings (energy as a tide gauge, attention inward ↔ outward, where you
  are on the hormone curve), each tappable for an explanation
- four curated recommendations (nourish, steep, move, tend); tap any for the
  reasoning
- seeds for the day, a short line, and your own rituals for this window
- if you add them from the rituals page, the everyday basics: up to four habits
  in one small group that stays the same every day (`DailyHabit.swift`)

Nothing to check off. Content lives in `Tide/Model/MomentLibrary.swift`; the
guidance draws on ideas from *ROAR* (Stacy Sims), *Wild Power* (Alexandra Pope &
Sjanie Hugo Wurlitzer), *The First Forty Days* and *Awakening Fertility* (Heng Ou),
plus Ayurveda and Chinese medicine, named as tradition. Health claims are checked
against studies, and the studies win (`docs/audit/2026-12-28-evidence-audit.md`).
The one disclaimer lives in settings.

## Seed cycling

An optional fifth daily action (on by default; toggle in settings):
**flax + pumpkin** from day 1 through ovulation, then **sunflower + sesame**
until the next period. The action notes the switch days ("time to switch:",
"new cycle, back to:"), and each phase's detail page has a seed-cycling
section. The copy is honest that research on seed cycling itself is thin.

## Period log

Every "my period started / ended" tap is saved. Once there are **two complete
cycles** (three logged starts), tidaily uses the average of your last six cycles
and periods instead of the numbers you entered at setup. Gaps over 45 days are
treated as a missed log and skipped. You can turn learning off in settings.

Around the edges of a period a small card appears on Today: *did your period
start?* (from two days before it's due) or *has your period ended?* (from the
expected last day). A late period reads as a longer luteal phase ("running 3
days long") for up to 10 days, rather than jumping to day 1.

## Apple Health

Read-only. tidaily reads menstrual flow days from HealthKit, whichever app wrote
them (Apple Cycle Tracking, Oura, Natural Cycles…), groups them into periods,
and merges them into the log. A period you logged in tidaily always wins; Health
only fills in its end date. Sync runs when the app opens.

## Structure

```
Tide/
  App/TideApp.swift          entry point + root (onboarding ↔ today)
  Model/
    CycleCalendar.swift      cycle day + phase estimation (pure, tested)
    Moment.swift             the 13 moments and how days map to them
    MomentLibrary.swift      every moment's page: readings, support, art
    DayPage.swift            everything one day's page shows
    CycleStore.swift         persisted settings, period log, check-offs
    PeriodLog.swift          period entries, learned averages, prompts, grouping
    HealthSync.swift         read-only Apple Health import
    Phase.swift              phases, colors, suggestion types
    Library.swift            all copy: foods, herbs, movement, practices, words
  Design/
    Theme.swift              palette, type, buttons, steppers
    TidePopUp.swift          the watercolor waves along the top of every pop-up
    HandDrawn.swift          wobbly circle/line/capsule/arc, paper grain, check
    MoonDial.swift           the home page's moon, with your cycle as a line around it
    PhaseGlyph.swift         moon glyphs, cycle wheel, hormone sketch
    DayArt.swift             the daily watercolor painting
    Infographic.swift        tide gauge, attention dial, hormone marker
  Views/
    TodayView.swift          the day's page
    SupportViews.swift       recommendation tiles, reasoning sheet, ritual cards
    PhaseDetailView.swift    hormones, how you might feel, full lists
    LookAheadView.swift      tap the home page's moon, drag its ring to any coming day
    PeriodViews.swift        Today prompt card, log/edit sheet, history
    SettingsView.swift
    OnboardingView.swift     three questions (+ optional Apple Health)
TideTests/                   cycle math, content, period log tests
```

## Design notes

- **Co–Star:** monochrome base, lowercase voice, tiny monospaced labels, line art,
  a dark mode that goes near-black with cream ink.
- **Nobody Wants This:** warm cream paper, a 70s palette (clay, sage, marigold,
  plum), italic serif headlines, a romantic, slightly wry tone of voice.
- **Headspace:** soft rounded halos, a slow breathing animation on the moon,
  friendly encouragement, one clear next step.
- **Made by hand:** every circle, line, pill and arc is drawn with a seeded wobble
  (same every render, never jittery), plus a faint paper grain.
- **Simplicity over information:** the Today screen shows a phase, one sentence and
  four actions. Explanations only appear when you ask for them.

## How phases are estimated

Day 1 is the first day of bleeding. Ovulation is estimated at
`cycleLength − 14` (the luteal phase is the most consistent part of the cycle):

| phase      | days (28-day cycle, 5-day period) |
|------------|-----------------------------------|
| menstrual  | 1 – period length                 |
| follicular | after the period, until 2 days before ovulation |
| ovulatory  | ovulation day ± 1                 |
| luteal     | the rest                          |

Tap **my period started today** (cycle screen) or answer the prompt on Today to start a new cycle.

## A note on the content

The suggestions are general wellness ideas drawn from nutrition research and
traditional herbalism, and the evidence behind them varies. Where it matters,
the copy says so (for example, chasteberry is framed as "ask your clinician").
Tide is not medical advice and is not a contraceptive or fertility tool.
