# Partner Page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A private web page, opened from one link, that shows a partner where the sharer is in their cycle, today's check-in and how to be there, and keeps itself up to date.

**Architecture:** The app encrypts one small record and sends it to a Netlify function, which stores only ciphertext. A static page fetches it by id, decrypts it with the key from the link's fragment, and does the cycle math, words and painting in the browser. Content is generated from the Swift sources and the approved doc, and shared test data keeps the Swift and JavaScript math identical.

**Tech Stack:** SwiftUI (iOS 17), CryptoKit, Keychain, XCTest; plain HTML, CSS and ES modules, WebCrypto, Canvas; Netlify Functions and Blobs; `node --test`, Playwright.

**Spec:** docs/superpowers/specs/2026-12-22-partner-mode-design.md

## Global Constraints

- Off by default. Nothing is sent until the sharer turns it on.
- Never shared: flow, past periods, patterns, rituals, groceries.
- The key never appears in a request, log or error message. The id travels in request bodies, never in a URL path or query.
- The page has no build step, framework, third-party code, analytics or cookies.
- Partner words come only from the "tidaily partner lines" doc. They use "them" and the chosen name. Lowercase voice.
- Dates in the record are plain `yyyy-MM-dd`, so time zones can't shift a day.
- There is no Swift toolchain in the container. The owner runs Swift tests with Cmd-U; everything under `web/` is tested here.
- Not verified yet, because Netlify's site can't be reached from here: free-plan limits, scheduled functions and rate limits on that plan. Check them in Task 7 before relying on them.

## Review Focus

- **Stop sharing while offline:** the delete is kept and retried until it succeeds, even after "start over". (Task 5)
- **A late period, or no update for months:** the page matches the app through the grace days, then says it may be out of date. (Tasks 1, 4)
- **Partner in another time zone:** yesterday's feelings never show as today's. (Tasks 1, 4)
- **A name with markup, emoji or 24 long characters:** shows as plain text, and the ciphertext length doesn't change. (Tasks 2, 4)
- **A cut-off, replaced or mistyped link, or no signal:** a calm message, never a blank page or raw error. No signal and "not being shared" are different messages. (Task 4)

## Files

```
netlify.toml                         publish web/public, functions web/functions
web/package.json                     pins @netlify/blobs, @netlify/functions
web/tools/extract.mjs                Swift sources + partner-lines.md -> public/partner/content.json
web/tools/golden.mjs                 -> TideTests/Fixtures/partner-golden.json
web/content/partner-lines.md         the approved doc, exported
web/functions/partner.mjs            put, get, delete
web/functions/partner-sweep.mjs      daily cleanup
web/public/index.html                the privacy policy (moved from AppStore/privacy.html)
web/public/partner/index.html        shell, styles, content security policy
web/public/partner/{cycle,crypto,words,groceries,painting,hero,app}.js
web/test/*.test.mjs, web/test/page.spec.mjs
Tide/Model/PartnerRecord.swift       what is shared, and its encryption
Tide/Model/PartnerShare.swift        id, key and token, the link, Keychain
Tide/App/PartnerSync.swift           sending, stopping, retrying
Tide/Views/PartnerSheet.swift        the settings page
```

---

### Task 1: Content and cycle math

**Files:** Create `web/package.json`, `web/content/partner-lines.md`, `web/tools/extract.mjs`, `web/tools/golden.mjs`, `web/public/partner/content.json`, `cycle.js`, `words.js`, `groceries.js`, `web/test/{content,cycle,words}.test.mjs`, `TideTests/Fixtures/partner-golden.json`, `TideTests/PartnerGoldenTests.swift`.

**Interfaces:**
- `cycle.js`: `makeCycle({start, cycle, period, grace})` -> `{ovulationDay, cycleDay(day), moment(n), window(n), days(moment), daysUntilPeriod(day), periodLine(day), isStale(day)}`. `day` is a `yyyy-MM-dd` string. `today()` gives the browser's local day.
- `words.js`: `pageFor(record, day, content)` -> `{eyebrow, momentName, periodLine, line, checkIn: {words, note} | null, happening, canFeel, energy: {level, label}, mood, company, beThere, cook, plan, goodToKnow, all, stale}`. `{name}` is already filled in.
- `groceries.js`: `weekList(cycle, day, content)` -> `[{aisle, items: [{name, why}]}]`.

- [ ] Read the doc again (it may have changed since rev 99) and export it to `partner-lines.md`, with `[name]` as `{name}`.
- [ ] Tests, content: 13 moments, each with every section filled; six check-in groups; every moment has 4 dinners from `MealIdeas.swift`; running `extract.mjs` again gives the committed file exactly.
- [ ] Tests, cycle: port the cases in `CycleCalendarTests.swift`; day 31 of a 28-day cycle with grace 10 reads "running 2 days long"; day 38 is still in grace; day 39 wraps and `isStale` is true; a daylight saving change doesn't skip or repeat a day.
- [ ] Tests, words: feelings show only when `feltOn` equals `day`; `["foggy","low"]` picks the low group and `["good","tired"]` the tired group; the check-in reads "tired and irritable"; over any moment, no line repeats before its list runs out; an empty cycle count never gives a negative index.
- [ ] Implement. Rotation index = `(cycleIndex * daysInMoment + dayInMoment) mod count`, where `cycleIndex = round(days since 2001-01-01 of the current cycle's start / cycle)`. Cook = the first dinner of `MealPlan.forDay(dayInMoment)`, so it matches the app.
- [ ] `golden.mjs` writes, for 28/5, 21/3, 24/6, 35/7 and 45/10 with grace 0 and 10, every day's moment, window, days until period, day in moment, period line, dinner and painting colors.
- [ ] `PartnerGoldenTests.testAppMatchesThePage` checks each row against `DayPage.make`.
- [ ] Run `node --test web/test/`. Expected: all pass. Commit.

### Task 2: The record and its encryption

**Files:** Create `web/public/partner/crypto.js`, `web/test/crypto.test.mjs`, `Tide/Model/PartnerRecord.swift`, `Tide/Model/PartnerShare.swift`, `TideTests/PartnerRecordTests.swift`. Extend `golden.mjs` with one encrypted example.

**Interfaces:**
- JSON: `{"v":1,"name","start","cycle","period","grace","feelings":[Feeling.rawValue],"feltOn":day|null,"updated":ISO8601}`.
- Plaintext is that JSON padded with spaces to 1024 bytes. Ciphertext is base64url of nonce (12) + ciphertext + tag (16), AES-256-GCM, with the id's UTF-8 as authenticated data.
- `crypto.js`: `parseLink(hash)` -> `{id, key} | null`; `open(blob, {id, key})` -> record, throws `BadRecord`.
- `struct PartnerRecord: Codable, Equatable`; `func sameContent(as: PartnerRecord) -> Bool` (ignores `updated`); `func sealed(with: PartnerShare) throws -> String`.
- `struct PartnerShare: Codable, Equatable { let id, key, token: String; static func make() -> PartnerShare; var link: URL }`. id is 16 random bytes, key and token 32, all base64url.
- `CycleStore.partnerRecord(name: String, includeFeelings: Bool, on: Date) -> PartnerRecord`, built from `store.cycle`.

- [ ] Tests, both languages: the shared example opens to the same record; a changed byte, wrong key or wrong id fails; every ciphertext has the same length for a 1-letter name with no feelings and a 24-emoji name with all 17.
- [ ] Tests, JS: `parseLink` gives null for an empty, cut-off or extra-part link, and accepts one with trailing spaces.
- [ ] Tests, Swift: the encoded record never contains `flow`; feelings are empty and `feltOn` nil when sharing them is off or there's no check-in today; the start is the latest period's local day.
- [ ] Implement, run the JS tests, commit.

### Task 3: The relay

**Files:** Create `netlify.toml`, `web/functions/partner.mjs`, `web/functions/partner-sweep.mjs`, `web/test/relay.test.mjs`.

**Interfaces:** `POST /api/partner` with JSON.
- `{op:"put", id, token, blob}` -> 204; 403 if the id exists with another token; 400 for a wrong shape or size.
- `{op:"get", id}` -> 200 `{blob, at}`; 404 if there's none.
- `{op:"delete", id, token}` -> 204, also when already gone; 403 for the wrong token.
- Export `handle(request, store)` so tests can pass a store.

- [ ] Tests, with the `BlobsServer` that ships in `@netlify/blobs`: each answer above; a second put replaces the first; the stored value holds only blob, token hash and time; a body over 4 KB is refused; two first writes to one id leave one owner; the sweep deletes at 121 days and keeps 119.
- [ ] Implement: strong consistency; `onlyIfNew` for the first write; SHA-256 of the token, compared in constant time; `Cache-Control: no-store`; no logging; a per-address limit of 60 requests a minute through the function's `rateLimit` config; the sweep scheduled daily.
- [ ] `netlify.toml`: base `web`, publish `public`, headers for `/partner/*` (`Content-Security-Policy: default-src 'none'; script-src 'self'; style-src 'self'; font-src 'self'; img-src 'self' data:; connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'`, `Referrer-Policy: no-referrer`, `X-Robots-Tag: noindex`), and an `ignore` rule so only changes in `web/` deploy.
- [ ] Run the tests, commit.

### Task 4: The page

**Files:** Create `web/public/partner/{index.html,style.css,app.js,painting.js,hero.js}`, `web/public/partner/fonts/`, `web/public/partner/icon.png`, `web/test/page.spec.mjs`.

**Interfaces:** `painting.js`: `paint(canvas, {cycle, day, night, skyHeight})`, ported from `PaintingState` and `WatercolorPainter` with the same seeded random numbers, so both people see the same painting. `hero.js`: `mountHero(element, {cape, suit, onLanding, reducedMotion})`, from the approved mock-up drawing.

- [ ] Test: the first 100 `SeededRandom(seed: 13)` values match the shared test data; add them in `golden.mjs`, and check them in `PartnerGoldenTests` too.
- [ ] Layout from the approved mock-up, with good to know in place of skip. On Apple devices `ui-serif` and `ui-monospace` are the app's own fonts; elsewhere, self-hosted Newsreader and IBM Plex Mono.
- [ ] The hero flies, then "look closer" opens every be there, plan and good to know for the moment. With Reduce Motion it only fades.
- [ ] Groceries: the week list. Ticks stay in this browser for three days, and there's one "clear all ticks".
- [ ] Text goes in with `textContent` only. The page fetches on open and when it becomes visible again.
- [ ] Messages: not shared or replaced: "this page isn't being shared right now."; no signal: "can't reach tidaily. check your connection and try again."; bad link: "this link looks incomplete. ask them to send it again."; stale: "this may be out of date."
- [ ] Footer: the app's disclaimer, shortened, and one line about getting help, both shown to the owner before release.
- [ ] Playwright, with the relay faked, at 390 and 360 wide, light and dark: every moment renders with no sideways scroll or console error; a check-in shows today and not when the clock moves a day; `<img onerror>` as a name shows as text; each message above shows; no request contains the key.
- [ ] Send the owner screenshots next to the app's look. Get an OK on the design before Task 6. Commit.

### Task 5: Sending from the app

**Files:** Create `Tide/App/PartnerSync.swift`, `TideTests/PartnerSyncTests.swift`. Modify `Tide/App/TideApp.swift`, `Tide/Model/CycleStore.swift`.

**Interfaces:**
- `protocol PartnerTransport { func put(id: String, token: String, blob: String) async throws; func delete(id: String, token: String) async throws }`, with `RelayTransport` using an ephemeral `URLSession`.
- `protocol SecretStore { func load() -> PartnerSecrets; func save(_: PartnerSecrets) throws }`, with `KeychainSecrets` (this device only, after first unlock). `PartnerSecrets { var share: PartnerShare?; var toDelete: [PartnerShare] }`.
- `@MainActor final class PartnerSync: ObservableObject`: `@Published name: String`, `@Published sharesFeelings: Bool` (default true), `isSharing: Bool`, `link: URL?`, `status: Status` (`idle, sending, sent(Date), waiting`), `func start() throws`, `func newLink() throws`, `func stop()`, `func sync(store: CycleStore, now: Date) async`.

- [ ] Tests, with a fake transport and store: off sends nothing; the same record twice sends once; a changed period, length, name or feeling sends again; the same record is sent again after 7 days; a failure sets `waiting` and the next sync retries; `stop()` offline keeps the delete until it works; `newLink()` deletes the old id and never reuses its key; "start over" stops sharing; two overlapping syncs end with the newest record; secrets left from a deleted install are cleaned up.
- [ ] `RootView` owns it, and syncs when the app becomes active, when the record's contents change and when sharing settings change. That covers the period prompt, period log, check-in, Health sync and restore in one place.
- [ ] Commit.

### Task 6: Settings and wording

**Files:** Create `Tide/Views/PartnerSheet.swift`. Modify `SettingsView.swift`, `OnboardingView.swift`, `TodayView.swift`, `project.pbxproj` (both build configurations), `AppStore/APP_STORE.md`; move `AppStore/privacy.html` to `web/public/index.html` and fix the links in `README.md` and `APP_STORE.md`.

- [ ] A "partner" row in settings opens the page from the mock-up: the toggle, "what they call you" (24 characters; the invite waits until it's filled), "how you feel", "never shared: flow, past periods, your patterns, your rituals.", "send the invite" (a `ShareLink`), "new link", "stop sharing". Stop and new link each ask once.
- [ ] Under the invite: "you send it once. after that their page keeps up when you log a period or check in. it's scrambled before it leaves your phone, and only their link can open it. anyone with the link can see the page."
- [ ] With Apple Health connected: "this includes a period start that came from apple health."
- [ ] After a sync, period and check-in screens show a small "shared with your partner", or "will share when you're back online".
- [ ] Settings privacy text as in the spec. The Health lines end "it only reads, and nothing leaves your phone unless you share your cycle with a partner." The system prompt says the same.
- [ ] Privacy policy: what is sent, that it's encrypted and how, what the host can see (addresses, times), the 120-day limit, how to stop, and a new date. The owner reads it before it goes live.
- [ ] App Store description, privacy answers and review notes: draft against Apple's current definition of "collect". The owner decides.
- [ ] Commit.

### Task 7: Live, with the owner

- [ ] Before connecting: check the plan's limits in the owner's Netlify account, and that the site root still shows the privacy policy in a preview deploy. Then the owner connects the site and picks the branch it publishes from.
- [ ] The owner runs Cmd-U and builds to their phone.
- [ ] On a second phone: send the invite, log a period, check in, turn feelings off, make a new link, stop sharing. Each shows on the page after a refresh.
- [ ] On an iPhone: add the page to the home screen and check that it still opens to their page (the link's `#` part has to survive).
- [ ] Turn on airplane mode, stop sharing, go back online, open the app: the page stops.

## Separate small fix, waiting for the owner's yes

First day energy in the app: level 0.15 to 0.3, label "low tide" to "turning", and the explanation to "hormones are at the bottom, which can feel like a relief. some people feel energy coming back today, while cramps or heavy bleeding keep others on the couch. go by how you feel." The partner page reads the same value, so without this its first day says "low tide" next to a line about energy returning.
