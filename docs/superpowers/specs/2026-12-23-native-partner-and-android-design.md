# tidaily: native partner mode, and tidaily for Android

December 23, 2026. A plan to review. Nothing here is built or approved yet.

## The short version

1. **Partner mode inside the iPhone app.** The invite link opens tidaily if the partner has it, and
   the web page if they don't. The app adds what the page can't do: reminders and nudges.
2. **Nudges.** When you ask for something, their phone gets a quiet note. The server can't read it.
3. **tidaily for Android.** Partner mode first, because it's small. Then the full app.

The scrambled one-way sync stays as it is. Every step works on its own, so you can stop after any of them.

## What stays the same

- One small record, scrambled on your phone, replaced each time. The key is only in the link.
- One way: nothing a partner does comes back to you.
- The web page stays, so nobody has to download anything.
- No accounts, analytics or ads.

## Part 1: partner mode on iPhone

**One app, two ways in.** The first screen asks "this is my cycle" or "i'm the partner." Someone who
opens an invite link goes straight to partner mode. A person can use both, and switch in settings.

**The partner page moves into the app.** The app carries its own copy of the page's files and shows them
full screen. Today's paintings, words, charts and superhero come along without being drawn twice, and
one set of lines feeds the web, iPhone and Android. The parts around it are native: the link, the key,
reminders and settings.

*The other way:* redraw every partner screen in SwiftUI. It could feel slightly smoother, but it means
building the same page a second time, a third for Android, and keeping them all matched.

**The key** goes from the link into the phone's secure storage. "stop following" erases it.

**Reminders, scheduled on their phone.** No server change is needed.

| When | Lock screen | After opening |
|---|---|---|
| 2 to 3 days before late luteal | "good day to stock the house." | the grocery list |
| Once or twice a week, mid-afternoon | "tonight's move: dinner's on you." | today's move |

Rules:
- At most three a week. They choose the time and can turn reminders off.
- The lock screen shows what to do, never why. No period, cycle, phase, hormone or mood words.
- Nothing is sent once a period is due, or while it's late.
- You can turn their reminders off from your side. That setting travels in the record.

**The catch:** reminders use the last record their phone opened. If your period comes early and they
haven't opened the app, one could be out of step. That's why each has to be good advice on any day.

## Part 2: nudges

What happens when you pick "give me space":

1. Your phone sends the scrambled record as it does now, plus one plain "nudge" flag.
2. The server asks Apple to notify the phones following that record. The message holds no words of yours.
3. Their phone fetches the record, unscrambles it and shows "june sent you a note."
4. Opening it shows what you asked for. The lock screen never does.

If step 3 fails, for example with no signal, it says "there's a note for you."

Rules:
- One nudge when you close the check-in, not one per tap. Clearing an ask sends nothing.
- A daily limit, and a switch on your side to turn nudges off.
- During their quiet hours a nudge arrives without sound. The server isn't told the hours.

**What this costs in privacy**

| Who | Learns | Doesn't learn |
|---|---|---|
| Our server | an address for their phone, and when you sent a nudge | what it says, your name, your dates |
| Apple or Google | that their phone got a tidaily notification | what you asked for |

Deleting the record deletes the phone addresses. The privacy page and App Store answers change before
this ships.

## Part 3: tidaily for Android

### Step A: partner mode

The same page files, link, reminders and nudges, in a small Android app. It's useful on its own for
couples with one iPhone and one Android phone, and it proves the link, the store setup and the
notifications before the big work starts. Google delivers the nudges.

### Step B: the full app

| Piece | Today | On Android |
|---|---|---|
| Cycle math, words, groceries, insights | about 3,900 lines of Swift | rewritten in Kotlin, checked against the iPhone app's own answers |
| Paintings, mermaid, icons | about 3,200 lines of drawing code | redrawn with Android's canvas, using the same random numbers so each day's painting matches |
| Screens | about 3,700 lines | rebuilt with Jetpack Compose |
| Apple Health | reads period days | left out at first. Health Connect is the likely match |
| Backups | a file you save | the same file, so people can move between iPhone and Android |

**How the two stay matched.** The words live in one shared file made from the app's sources, as the
partner page does now. A test file holds the right answers for hundreds of days, and both apps must match it.

**Ways to build it**

| Way | Good | Not so good |
|---|---|---|
| **Kotlin and Jetpack Compose (my pick)** | Android's own tools; its canvas suits the hand-drawn art; no middle layer that could break | two apps to change for each new feature |
| Skip, which turns SwiftUI into Android screens | reuses the most code | I couldn't confirm it handles our drawing code, and that's the heart of the app |
| Swift's Android SDK, for the math only | one copy of the math | official since March 2026, but guides disagree on how ready it is. Screens still need building |
| Start over in Flutter or React Native | one app for both | throws away a finished iPhone app |

**Order for the full app:** math and words, then the painting, home page, check-in and periods, dive
deeper and the mermaid, groceries and rituals, settings and backup, and sharing with a partner last.

## Order, and what to test first

| Step | What you get | Test before building |
|---|---|---|
| 0 | Publish what's waiting and finish this iPhone release | the partner link on real phones |
| 1 | iPhone partner mode with reminders | that the link reaches the app with its private part intact |
| 2 | Nudges on iPhone | that our Netlify server can send through Apple, and that the phone can unscramble in time |
| 3 | Android partner mode | the same link test on Android, and sending through Google |
| 4 | Full Android app | one painting and the mermaid, side by side with the iPhone |

If the link test fails, the app can ask them to paste the link once. If Netlify can't send to Apple, a
small separate sender can, and it would know no more than the server does.

## What we'd need from you

**iPhone:** the app's real ID and Apple team ID (the link needs both, and they'd be public on the
website), and a notification key from your Apple developer account. The key goes in Netlify's settings,
never in the code or in chat.

**Android:**
- A Google Play developer account. For a new *personal* account, Google requires a closed test with at
  least 12 people for 14 days in a row before an app can go public. Organization accounts are reported
  to be exempt.
- Google's health apps form, which covers period tracking and applies to test versions too.
- A real Android phone for final checks. An emulator covers most of the rest.
- Android Studio on your Mac, and permission for this workspace to reach `dl.google.com`, which has
  Android's build tools and is blocked today.

## Decisions for you

1. **The partner page inside the app:** reuse the web page (my pick), or redraw it natively?
2. **Android order:** partner mode first (my pick), or straight to the full app?
3. **Google Play account:** personal or organization? Matching your Apple account is simplest.

## Left out on purpose

Replies or read receipts from a partner, "did anything help?", chat, Apple Watch and widgets,
postpartum and trying-to-conceive modes. Any of these can come later.

---

## Notes for building

**Link.** Universal link on `/partner/*` through `web/public/.well-known/apple-app-site-association`, and
`assetlinks.json` for Android. Both are public. Apple's newer format can match on the `#` part, which
suggests the system sees it, but its delivery to the app is unconfirmed. Test with iOS Messages first.
Links opened from inside some apps go to their own browser, so the web page must keep working.

**Page in the app.** Bundle `web/public/partner/` and load it locally in a web view with no network
access. Native code fetches the ciphertext and hands it to the page with the key from the Keychain. The
page needs an entry point besides `location.hash`, and its fetch made replaceable. Keep the CSP. The
bundled copy comes from the same `npm run content`, and a test compares the two.

**Reminders.** `UNUserNotificationCenter`, rebuilt from the record whenever the app opens, and by
background refresh, which iOS doesn't guarantee. Schedule only through the day before the next expected
start. Add `quiet` flags to the record. It must still fit the fixed 1,024 bytes next to a full playbook;
extend `testSizeSaysNothing`.

**Relay.**
- `listen {id, reader, device, platform}` and `unlisten`. `reader` is derived from the link's key, so
  only someone holding the link can register. Your phone sends its hash with each put.
- `put` takes `nudge: true`. Server-side daily limit, and at most five devices per record.
- Devices are stored apart from the blob, deleted with the record and by the daily sweep, and dropped
  when Apple or Google says the address is dead. Nothing is logged.
- An older app's `put`, without a reader hash, must keep working.

**Apple.** Token-based APNs over HTTP/2 from a Netlify function. The alert carries `mutable-content: 1`
and generic text. A notification service extension, sharing a Keychain group with the app, has about 30
seconds to fetch, decrypt and set the text.

**Google.** FCM, which adds a Google library to the Android app. Say so in the Android privacy text: the
current policy says there's no third-party tracking code, so confirm that stays true with FCM's settings.

**Android app.** Kotlin, Compose, Canvas. Package in `android/` in this repository. AES-GCM through the
platform. Port `SeededRandom` first, then `PaintingState`, both already checked by
`partner-golden.json`. Extend the golden file to daily lines, groceries, insights and backups. Netlify
ignores changes outside `web/`, so Android work doesn't publish the site.

**Checked while writing this:** `maven.google.com`, the Gradle plugin site and `fcm.googleapis.com` answer
from this workspace; `dl.google.com` doesn't. The repository's bundle ID is a placeholder. Nothing here
has been tried on a device.

## Sources

- [Google Play: testing rules for new personal accounts](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)
- [Google Play: health apps declaration](https://support.google.com/googleplay/android-developer/answer/14738291)
- [Apple: changing a notification when it arrives](https://developer.apple.com/documentation/usernotifications/unnotificationserviceextension)
- [Apple: token-based connection to APNs](https://developer.apple.com/documentation/usernotifications/establishing-a-token-based-connection-to-apns)
- [Apple: universal links](https://developer.apple.com/documentation/xcode/supporting-associated-domains)
- [Android: website associations](https://developer.android.com/training/app-links/configure-assetlinks)
- [Skip: Android support in Swift 6.3](https://skip.dev/blog/swift-63-android-support/)
