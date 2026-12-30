# Partner mode

## Intent

Let someone who loves you see where you are in your cycle and how to be there for you:
what is happening in your body, how it can feel, what to cook, what to plan. A tester asked
for it. The approved mock-up shows the partner's home page, their groceries, your
sharing settings and their first screen.

## Goals

- One invite, sent once. After that, logging a period or checking in updates the
  partner's page.
- No accounts, and nothing to install for the partner. One scrambled record is stored per
  couple, and neither the server nor the developer can read it.
- The sharer decides what is shared and can stop at any time.
- The same tidaily look: painting, plain lowercase voice, one line a day. The paint is the partner page’s
  own: earthier than the app’s, with angled edges. Phase and hormone colors match the app.

## Non-goals and anti-goals

- No fertile days, conception or cervical fluid for the partner. The app can't predict the
  first two safely. Libido is shown as a typical pattern, with what's behind it.
- No location, messages, reminders to the sharer, or read receipts.
- No live shared grocery ticks in this version. The partner's browser keeps its own.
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

## Approaches

1. **A web page for the partner, fed by one scrambled record (picked by the owner).** One
   link, then automatic updates, check-ins included. Works on any phone. It needs a
   small server and new privacy wording, and it isn't inside the app, which the owner
   accepts but doesn't love.
2. **iCloud sharing inside the app.** Picked first, then dropped: App Review Guideline
   5.1.3(ii) says apps "may not store personal health information in iCloud."
3. **A new link each time, with the dates inside it.** Nothing is stored, but every period
   and check-in would need a new link.

## How it travels

- Turning it on makes a random id, a random 256-bit key and a random write token.
- The invite is `https://tidaily.netlify.app/partner/#<id>.<key>`. Browsers don't send the
  part after `#` to the server.
- The app encrypts the record (AES-GCM) and sends id, write token and ciphertext. The
  server keeps the ciphertext, a hash of the token and the time, replaced each time.
- The page fetches the ciphertext by id and decrypts it in the browser.
- The ciphertext is always the same length, so its size says nothing about feelings.
- Whoever has the link can read the page. "New link" replaces it and kills the old one.
- Records untouched for 120 days are deleted. The app refreshes its record weekly while
  it's being opened.
- The page has no third-party code, analytics or cookies.

**Where it lives (Claude's call):** the owner's existing Netlify site, which already serves
the privacy page. One place for page and record, no cross-site calls. Supabase's free plan
pauses a project after a quiet week, which would break every partner's page. Netlify's
free plan has a monthly credit limit instead, and deploys use credits.

## What is shared

One small record, replaced each time, never added to:

| field | notes |
|---|---|
| name | what the partner calls them, typed by the sharer |
| pronouns | she, he or they; picked by the sharer, "she" if missing |
| period start | the latest one only |
| cycle length, period length | the effective ones, so app and page show the same day |
| late grace | so a late period reads the same in both |
| today's feelings and their day | only while "how you feel" is on; shown only on that day |
| playbook | up to four short answers in the sharer's own words; the two that go with a check-in are left out when "how you feel" is off |
| updated at | so an old record can say so |

Never shared: flow, past periods, patterns, rituals, groceries, Apple Health data as such.
A period start that came from Apple Health does count as the latest start, so the
sharing screen says so when Health is connected.

## Screens

- **Partner home** (redesigned 2026-12-23): angled painting with a headline for the
  moment; her check-in or ask if there is one today; "your one move" with a "give me another idea" button that swaps it
  that stays on his phone; how she may be doing (energy, attention, hormones); coming up;
  groceries as a small link, plus a "stock the house" nudge once in some phases; the hero.
- **Later than expected:** from the day after the period was due, the page says "her own timing" until a
  new start arrives: no day count, no phase, no body readings, and the painting stays on the last day.
- **How to show up this week:** opened by "show me other ways to help" or the hero. What you might
  notice, three ways to show up, say this not that, coming up, why this happens. "tell me more"
  unfolds the science and the charts in place.
- **Asks:** the page understands `ask` (hold, space, load, listen, nothing) with `askedOn` in the
  record, and lets it pick the day's move. Picked at the end of the check-in, one at a time, with or
  without feelings. Kept apart from check-ins on the phone, and never backed up.
- **Playbook:** upset, energy, please don't say, comfort foods. One is asked at the end of the check-in
  every three days until it's answered or turned down; all four live in the partner settings. On the page,
  upset or energy takes the tip's place in the check-in card (an ask still wins), "please don't say" sits
  on top of say this, not that, and comfort foods top the grocery list. Answers are at most 100 characters
  so every record stays the same size.
- **The hero:** the mermaid's equivalent. Bobs, cape flutters, colored from the day's
  painting. Tapping: crouch, puff of cloud, up and away with gold stars, then more
  about the phase opens. Label: "look closer" (Claude's call; "swoop in" suggests a rescue). With Reduce Motion on, it only fades.
- **Your settings:** a "partner" row, off by default. Name, "how you feel" on or off, send
  the invite, new link, stop sharing. When Apple Health is connected it says that a period
  start from Health is shared too.

## Rules

- Home shows one be there, one plan and one good to know a day. "Look closer" shows the
  whole set for the moment.
- Partner lines rotate the way daily lines do. Text is approved in the "tidaily partner
  lines" doc before it goes in.
- Cook uses the dinner ideas for that moment, on the same rotation as the sharer's page.
- Check-in notes follow the same priority as daily lines: low, anxious or irritable,
  tired or slept badly, achy, then foggy, then good.
- An update that can't be sent is kept and retried when the app is next opened.
- If sharing stops, the record is deleted and the page says "this page isn't being shared
  right now", with no reason given. A replaced link says the same.
- When a cycle plus the grace days have passed with no new period, the page says it may
  be out of date.
- "Start over" also stops sharing. Turning partner mode off removes the record.
- An invite isn't part of a backup file. On a new phone, the sharer sends a new one.

## Words that must change

- Settings: "everything stays on your phone unless you share with a partner. then it's
  scrambled before it leaves, and only their link can open it. tidaily has no account."
- Settings, onboarding and the system Health prompt all say nothing leaves the phone.
- The privacy policy, the App Store description, the privacy answers and the review notes.

## Needs the owner

- The Netlify site connected to the repo, once.
- A build on their phone, and one other phone (any kind) to open the link.
- The App Store privacy answers, before release.
