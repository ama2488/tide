# Daily lines and a morning notification

## Intent

A short, original line each day, matched to where you are in your cycle and, when
your recent check-ins lean one way, to how you've been feeling. It's meant to feel
like a quiet note from tidaily, not an affirmation app. The words were written in the
spirit of Abraham Hicks, Joe Dispenza, Kahlil Gibran, Rumi, Louise Hay and Michael
Singer. None is a quote, so nothing needs attribution. Amanda reviewed and edited all
108 lines in the "tidaily daily lines" doc, and that text is final.

## Goals

- One line a day on the home page, under the day's words in the header.
- An optional notification each morning with the same line. It's off by default, and
  the time is set in settings.
- No line repeats within about three cycles of a 28-day cycle.

## Non-goals and anti-goals

- No real quotes or names in the app.
- No nudges to check in, no streaks, nothing guilt-y, never more than one
  notification a day.
- No server: notifications are scheduled on the phone.

## The lines (108)

| list | lines | days in a 28/5 cycle |
|---|---|---|
| your period | 15 | 5 |
| after your period | 21 | 7 |
| mid-cycle | 9 | 3 |
| after ovulation | 24 | 8 |
| the days before your period | 15 | 5 |
| low / tired / anxious or irritable / achy | 5 each | — |
| feeling good | 4 | — |

## Approaches considered

1. **Rotate by the day of the year.** This is simple, but a part of the cycle recurs
   every 28 days, so lines repeat early.
2. **Rotate by cycle day.** The same line falls on the same day every cycle.
3. **Rotate by the number of logged periods × the days in that part, plus the day in
   that part (picked).** Each cycle continues where the last one stopped in that list,
   so three cycles pass before a repeat. Logged periods are a stable counter, while the
   last-period date resets every cycle.

## Rules (builder's calls, marked as Claude's)

- **Which list (Claude's call):** use the latest check-in from today or the 2 days
  before. If it has a matching feeling, use that feeling's list. The priority is low >
  anxious or irritable > tired or slept badly > achy (cramps, achy, headache, bloated)
  > feeling good (any good word). Foggy alone, or no recent check-in, uses the cycle
  list.
- **Feeling lists** rotate by the day count, since they're short and come up
  irregularly.
- **Home placement:** one italic line under the day's words in the header, in the
  header's ink.
- **Notification (Claude's call):** a settings row, "a line each morning", with a time
  picker that defaults to 8:00. Permission is asked when it's turned on. tidaily
  schedules the next 14 days and reschedules when the app opens, after a check-in, and
  when the setting or time changes. The title is "tidaily" and the body is the line.
  Tapping it opens the app.
- The setting is stored in UserDefaults and cleared by "start over".
