# A quiet daily check-in

## Why

tidaily gives everyone the same textbook advice for each part of the cycle.
A personal assistant would also listen: "slept badly", "bloated", "tired",
and answer with what helps today. Over several cycles it could show you your
own pattern. The home page must stay as short and calm as it is.

## Goals

- One tap from home to say how you feel, with words, no sliders.
- Home answers you the same day.
- Entries are kept (on the phone) so patterns can come later.
- A note in the first-time onboarding that tidaily listens.

## Non-goals (this build)

- Patterns across cycles ("your sleep dips 6 days before your period"). That
  needs about 3 cycles of entries; built once there's data, shown in dive
  deeper, not home.
- Tagging foods and movement by need, so that "tired" or "cramps" also change
  eat/move/do. Today only sips carry need tags.
- Notifications or reminders to check in.

## Anti-goals

- A card, banner or pop-up that appears by itself or adds height to home.
- Scales, scores, streaks, or anything that feels like a daily chore.
- Diagnosing. The words are "how you feel", never "you have".

## What you see

- Home: one quiet italic line under the three readings, styled like
  "meal ideas for today →": **"how ya feelin?"** in the top-left corner of the header, opposite settings. Nothing else
  on home changes before you tap it.
- Tapping it opens a short sheet of tappable words, as many as you like:
  *tired · slept badly · bloated · cramps · headache · achy · anxious · low ·
  irritable · foggy · feeling good*. Each tap saves at once. A quiet line shows
  what it changed ("today's sip: ginger tea"). "done" closes it.
- Afterwards the home line reads **"tired and bloated today · change"**, still
  one line. The sip pick becomes the option whose need matches how you feel,
  marked "for how you feel today". If nothing matches, the pick is unchanged.
- "feeling good" changes nothing; it's just recorded.

## How it matches

Each feeling points to words in a sip's existing `need` label: slept badly →
sleep, winding down; bloated → bloating, gas, water retention, digestion;
cramps → cramp, aches; headache and achy → aches, hydration; anxious → anxiety,
stress, tension, winding down; low → mood; irritable → irritab, anxiety;
tired → minerals, warmth; foggy → focus. The sip with the most matches wins;
ties keep the day's usual order.

## Where it lives

On the phone only, in the same place as periods and rituals. One entry per
day (date, the feelings, the cycle day). Included in backups, tolerant of
older backups without it. "Start over" clears it.

## Onboarding note

One short line on the welcome screen: tidaily listens, and shifts its
suggestions when you tell it how you feel.

## Approaches considered

1. **A card on home that appears each day.** Rejected: adds height and
   interrupts, which the person ruled out.
2. **A quiet line that opens a sheet** (picked): zero added weight until it's
   wanted, matches the existing "meal ideas for today →" pattern.
3. **A control tucked in the footer.** Rejected: low discoverability, and the
   whole value depends on being used.
