# Partner mode

## Intent

Let someone who loves you see where you are in your cycle and how to be there for you:
what is happening in your body, how it can feel, what to cook, what to plan. A tester asked
for it. The approved mock-up shows the partner's home page, their groceries, your
sharing settings and their first screen.

## Goals

- One invite, sent once. After that, logging a period or checking in updates the
  partner's phone.
- No tidaily server and no account. Shared data lives in the sharer's own iCloud, and
  the developer can't read it.
- The sharer decides what is shared and can stop at any time.
- The same tidaily look: painting, plain lowercase voice, one line a day.

## Non-goals and anti-goals

- No fertile days, conception or libido for the partner. The app can't predict the
  first two safely, and the third could read as pressure.
- No location, messages, reminders to the sharer, or read receipts.
- No live shared grocery ticks in this version. Each phone keeps its own.
- It must never feel like being watched. Nothing about partners shows unless the
  sharer turns it on.

- No jokes at the sharer's expense, no "free pass", no hint that they are fragile,
  difficult or in need of rescue. The writing explains what is happening in the body and
  treats every phase as having its own strengths. Experiences vary, so it says "can" and
  "some people".
- Warm and plain, with a little dry humor (one or two light lines a moment, never on the
  emotional notes). Treats and date nights sit inside be there and plan, each
  with a useful detail instead of a punchline.
- Good to know leads with what the phase can be like emotionally, then the body.

## Open: the iCloud approach conflicts with an App Store rule

Found 2026-12-22, after iCloud was picked. App Review Guideline 5.1.3(ii): apps "may not
store personal health information in iCloud." Cycle dates and feelings very likely
count, and nothing found says encryption is an exception. Other period apps advertise
iCloud sharing, so review may not always enforce it. The build waits for the owner to
choose again:

- **A private relay (recommended).** The sharer's phone encrypts the one small record; a
  small server holds only the scrambled copy; the key travels in the invite link, so
  the server can't read it. Automatic updates, no accounts, no iCloud setup. It means
  running a server and changing the "sends nothing anywhere" promise and privacy labels.
- **iCloud anyway.** As designed below, with a real chance of rejection.
- **A new link each time.** Nothing stored anywhere, nothing automatic.

## Approaches

1. **iCloud sharing with CloudKit (picked).** One invite link, then automatic updates.
   It needs iCloud on both phones, and updates can lag.
2. **A new link each time, with the dates inside it.** Nothing is stored, but
   check-ins would need a link a day, a missed link leaves the partner out of date,
   and tappable links need a website.
3. **A code typed in or scanned.** The simplest, and the same staleness as 2.

## What is shared

One small record, replaced each time, never added to:

| field | notes |
|---|---|
| name | what the partner calls them, typed by the sharer |
| period start | the latest one only |
| cycle length, period length | the effective ones, so both phones show the same day |
| late grace | so a late period reads the same on both phones |
| today's feelings and their day | only while "how you feel" is on; shown only on that day |
| updated at | so an old record can say so |

Never shared: flow, past periods, patterns, rituals, groceries, Apple Health data as such.
A period start that came from Apple Health does count as the latest start, so the
sharing screen says so when Health is connected.

## Screens

- **First screen:** "who's this for?" with "me. this is my cycle" and "someone i love".
  Choosing the second explains that they need an invite. Tapping an invite skips it.
- **Partner home:** painting, "name · day 21 of 28", the moment, days to the period, the
  line; the check-in note if there is one today; what's happening and how it can feel; energy, mood and
  company; be there, cook, plan, good to know; the hero; groceries.
- **The hero:** the mermaid's equivalent. Bobs, cape flutters, colored from the day's
  painting. Tapping: crouch, puff of cloud, up and away with gold stars, then more
  about the phase opens. Label to be settled: "swoop in" suggests a rescue; "look closer" is proposed. With Reduce Motion on, it only fades.
- **Your settings:** a "partner" row, off by default. Name, "how you feel" on or off, send
  the invite, stop sharing.

## Rules

- Partner lines rotate the way daily lines do. Text is approved in the "tidaily partner
  lines" doc before it goes in.
- Cook uses the dinner ideas for that moment, on the same rotation as the sharer's page.
- Check-in notes follow the same priority as daily lines: low, anxious or irritable,
  tired or slept badly, achy, then foggy, then good.
- An update that can't be sent is kept and retried when the app is next opened.
- If sharing stops, the partner's phone clears what it holds the next time it connects
  and says "[name] isn't sharing right now", with no reason given.
- If the record hasn't changed for longer than a cycle plus the grace days, the page
  says it may be out of date instead of guessing.
- "Start over" also stops sharing. Turning partner mode off removes the record.
- A phone can be a partner or a sharer, not both, in this version (Claude's call).

## Words that must change

"everything stays on your phone. tidaily has no account and sends nothing anywhere."
becomes true only with sharing off. Proposed: "everything stays on your phone unless you
share it with a partner, and then it goes through your own icloud. tidaily has no
account, and we never see any of it." The Apple Health permission text ("Nothing leaves
your phone") and the App Store privacy answers need the same check before release.

## Needs the owner

- The iCloud capability, with CloudKit and a container, turned on in Xcode.
- The CloudKit schema deployed to production before a TestFlight build can share.
- Two phones on two Apple accounts to test. It can't be tested in this environment.
