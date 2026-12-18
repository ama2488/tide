# Groceries for the week

## Why

When you're at the grocery store, you want one calm list of what to buy for
the next 7 days, based on where you'll be in your cycle that week, not just
today. You shop once and have the right things at home all week, with no
day-by-day meal planning.

## Goals

- A list you can open and tick off in the aisle.
- It covers the next 7 days, including a move into a new part of the cycle
  partway through the week.
- Real, shoppable items grouped by aisle, each with a few words on why.
- Quick to reach when you're already at the store.

## Non-goals (decided)

- Adding your own items.
- Quantities.
- Meal planning or recipes (meal ideas for today stay as they are).

## Anti-goals

- A busy, app-like checklist that breaks the calm, painted feel.
- Items that aren't shoppable ("big salads", "water").

## Approaches

1. **Build the list from the foods the app already lists for each part of
   the cycle.** No new writing, but some entries aren't real groceries
   ("lentils with lemon", "big salads"), and it would need cleanup rules.
2. **Pull ingredients out of the meal ideas.** Too many items, and they
   follow the day's meals rather than the hormones.
3. **A short, hand-written shopping list for each of the five parts of the
   cycle** (your period, after your period, mid-cycle, after ovulation, the
   5 days before), checked against the foods to lean on (picked). Every item
   is real and shoppable, and the five parts already match the labels people
   see. Picked because the list has to work in the aisle.

## What it looks like (approved)

- **Where it lives:** a quiet "groceries for the week →" line under today's
  meal ideas, in the same style as "meal ideas for today →".
- **Shortcut:** long-press the app icon → "groceries" opens it straight away.
- **The sheet:** one page on paper, grouped by aisle (produce, protein,
  dairy & eggs, pantry), about 12–15 items, each with a few words on why.
  A line at the top shows which parts of the cycle the week covers:

```
groceries · the next 7 days
mon–wed after ovulation · thu–sun the 5 days before

produce
  ○ sweet potatoes, squash      steady energy
  ○ broccoli, cauliflower
  ○ bananas                     b6 · from thu
protein
  ○ salmon or sardines          omega-3s
  ○ chickpeas
pantry
  ○ sunflower & sesame seeds    seed cycling
  ○ dark chocolate              magnesium · from thu
```

- **Ticking:** tap an item to tick it off. Ticks are remembered and clear on
  their own after a few days.

## Builder's calls (open to change)

- **The week:** today plus the next 6 days. Each day maps to its part of the
  cycle by the existing predictions. An item needed by more than one part
  appears once.
- **"from thu":** an item that's only needed by a part that starts later in
  the week shows the day it starts. Items needed from today show no day.
- **Seed cycling:** the right seeds for the week show only when seed cycling
  is on in settings, under pantry with the word "seed cycling". A week that
  crosses ovulation shows both pairs, with "from <day>".
- **Ticks clear** 3 days after they were made, so the next trip starts
  fresh. They're stored on the phone only, not in the backup.
- **Size:** about 8–10 items per part of the cycle, so a week that crosses
  into a new part stays at about 12–15.
- **Item order:** within each aisle, items needed from today come first.
- **Voice:** lowercase, plain, a few words of why, no health claims beyond
  what the app already says.

## Constraints

- SwiftUI, iOS 17, iPhone portrait. No Swift toolchain in the build
  environment; the person builds in Xcode.
- Content lives in the model with unit tests (one list per part of the
  cycle, no duplicates within a list, the week merge and "from" days).

## Amendment (2026-12-17): teas, supplements, month view

Decided with the person; this overrides anything above that conflicts.

- **Two new aisles after pantry: "teas" and "supplements".**
  - Teas: 3–4 single-ingredient, shoppable teas per part of the cycle,
    taken from the sips tidaily already suggests for that part (ginger,
    chamomile, lemon balm, rooibos, nettle and so on).
  - Supplements: only the two tidaily already suggests, "magnesium" (250 mg a
    night) and "omega-3s" (1 g a night). They appear on any day whose moment
    has the nightly pair (`MomentContent.daily != nil`), i.e. the week before
    your period. No other supplements, so no new health claims.
- **A "this week / this month" switch** at the top of the sheet. Week is
  today plus 6 days (default). Month is `cycleLength` days from today, so it
  covers every part of one full cycle. In month view "from" labels are dates
  ("from nov 24"), not weekdays, and the header lists each part with its date
  range, one per line. Seeds show both halves when the month crosses
  ovulation.
- **Not in this build: the Amazon list.** It needs the person's Associates
  account and product picks, and a disclosure line. The list is built so
  each item can later carry an optional product link; nothing links out yet.

## Amendment 2 (2026-12-18): two lists, and the footer

After using it, the person found the placement (under meal ideas) and the
rolling week/month timing hard to use. This replaces the earlier week/month
design, the "from <day>" labels and the per-part header lines.

- **Lives in the home footer** as "groceries", above "log a period · add your
  own rituals" (the two smaller links share a line where they fit). The eat
  row keeps only "meal ideas for today →". The icon shortcut stays.
- **Two lists with different jobs**, switched at the top of the sheet:
  - **this week**: produce, protein and fridge for the next 7 days, merged
    across the parts of your cycle they cover, with no dates or labels.
  - **stock up**: pantry, teas and supplements (and seeds, when seed
    cycling is on) for one whole cycle. It is also what an Amazon list
    would later carry.
- Ticks, teas, supplements and the lists themselves are unchanged.
