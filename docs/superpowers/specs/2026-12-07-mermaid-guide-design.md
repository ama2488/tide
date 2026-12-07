# The mermaid's swim: first-visit guide and easier rituals

## Why

The current first-visit guide is a pop-up card with three pages. It tells
people what they can do instead of showing them, and it covers the painting.
Getting to "add your own ritual" also takes digging: settings → your rituals →
a blank form. The goal is for the home page itself to teach what's tappable
and for adding a ritual to feel obvious, without losing the calm, art-first
page.

## Goals

- On the first visit, show (not tell) that things on the page can be tapped.
- Make "add your own ritual" easy to find from the home page.
- Make adding a ritual feel easy: offer ideas instead of a blank form.

## Non-goals

- Changing the first-launch setup (welcome, last period, cycle length, bleed
  days, Apple Health). That stays as it is.
- Glow or highlights on everything tappable. Rejected: it overwhelms the page.

## Anti-goals

- Anything that reads as a pop-up, card or wizard over the painting.
- Ritual ideas that duplicate what tidaily already suggests.

## Approaches considered

1. **Light gliding across the water**, with tappable words catching it.
   Sketched; it read as decoration and gave no sense that anything could be
   tapped. Dropped.
2. **A touch ripple** on each tappable item in turn: a fingertip press plus
   rings spreading on the water. Sketched; it read as "tap here", and the
   person liked it, but on its own it's a little mechanical.
3. **The mermaid swims the page** (picked). She already lives at the bottom
   and is the way into "dive deeper". She swims down the page, touching two
   things with the ripple from option 2, and settles into her spot. This gives
   her a real job, keeps the tide imagery, and needs no card.

For the parts of the page below the first screen, two options were weighed:
the page glides down with her (picked), or she waits until the person
scrolls. Picked the glide: the swim is short and should always be seen whole.

## What happens (decided with the person)

First time the home page appears after setup:

1. The mermaid swims in across the painting.
2. She hovers over **today's eat pick** and touches it: a soft fingertip press
   and rings spreading out, like the sketch.
3. The page glides down with her to the **"add your own ritual"** link, and
   she touches it the same way.
4. She settles into her usual spot at the bottom, beside "dive deeper".

The ripple appears in only those two places.

- **No interrupting.** The swim is short (about 6–8 seconds), so it always
  plays to the end. Taps during it are ignored; nothing opens partway.
- **It plays once.** "Start over" in settings resets it, as now.
- **The old guide goes completely:** the pop-up (`MermaidTour`) and the
  settings button "show the mermaid's guide again".

## Rituals

- **A new link on the home page:** "add your own ritual", in the footer stack
  with "see your whole cycle" and "log a period".
- It opens **the rituals page directly** (the same page as settings → your
  rituals), not the top of settings.
- That page gets **"ideas to start with"**, grouped by when they'd show. Tapping
  one opens the ritual editor already filled in (name, kind, when), to tweak or
  just save. Ideas you've added drop off the list.
- **Only things tidaily doesn't already suggest.** Each idea is also checked
  against tidaily's own suggestions in code, so one can't slip in later as a
  duplicate.
- Fix the out-of-date empty-page line ("in place of its own suggestion"):
  rituals now show alongside tidaily's pick.

### Ritual ideas (approved: one per window, kept short)

| when | idea | kind |
|---|---|---|
| your period | cozy socks & a favorite movie | do |
| after your period | try a new recipe | eat |
| mid-cycle | a date night | do |
| after ovulation | a walk at golden hour | move |
| the 5 days before | a face mask & an early night | do |

None of these carry health claims; they're personal rituals.

## Builder's calls (my proposals, open to change)

- **Words near her:** at each stop a few quiet words fade in near her and out
  as she swims on: "tap anything for why", then "add your own", then
  "dive deeper". Small, italic, no card or background beyond the existing paper
  glow.
- **Timing:** about 1.2 s after the page appears (as the old guide did), so the
  painting lands first.
- **Her look:** the same mermaid drawing, colors and bob as the footer
  mermaid. During the swim she's drawn in an overlay above the page. When she
  arrives, the footer mermaid takes over seamlessly, so there's one mermaid on
  screen at a time (the footer one is hidden during the swim).
- **Where she ends:** the page stays scrolled to the bottom when she lands.
- **Dark mode:** the ripple rings use the paper colour, so they read on the
  night painting too.
- **Accessibility:** with Reduce Motion on, skip the swim and mark the tour
  done. VoiceOver users get no swim; the controls are already labeled.
- **Storage (decided):** a new flag, `tide.seenSwim`, so everyone sees the
  swim once, including people who saw the old guide (the testers' feedback
  matters). The old `tide.seenTour` flag is no longer read.

## Constraints

- SwiftUI, iOS 17, iPhone portrait. No Swift toolchain in the build
  environment, so the code is written without compiling; the person builds in
  Xcode.
- The home page is one `ScrollView`; programmatic scrolling uses
  `ScrollViewReader` / `scrollTo` with anchors on the eat row, the rituals
  link and the footer.
- The ripple position comes from the targets' frames in the scroll view's
  named coordinate space (`todayScroll`).

## Revision after testing (replaces the swim)

The swim tested choppy (she was cut off while moving) and the words felt
like being told. Replaced with:

- **Glow + lift** (sketched and picked over glow + lift + ripple): a soft
  paper-coloured glow swells behind the item and it lifts slightly.
- **Only three items:** today's eat pick, the mermaid, and "add your own
  rituals" (renamed from "ritual"). One glows at a time, chosen at random,
  every 2–4.5 s, only when on screen; never the same one twice in a row.
- **Stops for good on the first tap anywhere** (`tide.seenGlow`). Reduce
  Motion: no glow. Debug builds: settings → "replay the glow (debug)".
- **Meal ideas link:** no underline; a quiet italic line, "meal ideas for
  today →".
- **"see your whole cycle"** moves from the home footer into dive deeper,
  beside "the whole <phase> phase". The footer keeps "log a period" and
  "add your own rituals".

## Second revision: the mermaid's guide returns

After living with the glow, the person missed the mermaid's charm: the glow
shows what's tappable but says nothing. The original guide (card, three
pages, her dive) is restored, with:

- her bob and sway made smaller and clear water (10 pt) between her and the
  card, drawn above it, so she no longer overlaps it oddly;
- "add one now" opening the rituals page (with ideas) directly;
- page 3 no longer says "in settings";
- a fresh flag, `tide.seenGuide`, so everyone sees it once;
- the glow removed. Debug builds: settings → "replay the mermaid's guide
  (debug)".

The quiet meal link, "add your own rituals" in the footer, ritual ideas and
"see your whole cycle" in dive deeper all stay.
