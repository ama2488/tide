# Getting tidaily into the App Store

Everything Apple will ask for, in order. Items in **[BRACKETS]** are yours to fill in.

---

## 1. Before you start

- [ ] **Join the Apple Developer Program** at developer.apple.com/programs ($99/year).
  - *Individual* is quickest, but the App Store lists **your legal name** as the seller.
  - *Organization* (e.g. an LLC) shows the business name instead, but needs a free
    D-U-N-S number and takes longer to approve.
- [ ] **Host the privacy policy** (`web/public/index.html`) at tidaily.netlify.app. The same
  site serves the partner page, so publish it by connecting this repo to Netlify, not by
  dragging the file in. Read it through and check the date first.
- [ ] **Choose the final bundle ID**, e.g. `com.[yourname].tidaily`. It can never change
  after the first upload. Users never see it.
  - Keep the one already on your phone if you want your current data to carry over.
  - Picking a new one is fine too; your phone will treat it as a new app.

## 2. In Xcode

- [ ] **Signing & Capabilities:** set **Team** to your *paid* developer team.
- [ ] **Version:** 1.0 (Build 1) is fine for the first upload. Raise the build number for
  every upload after that (Xcode can do it for you when distributing).
- [ ] **Run the tests** (⌘U) and try the app once more on your phone.
- [ ] Set the run destination to **Any iOS Device (arm64)**, then **Product → Archive**.
- [ ] In the Organizer window: **Distribute App → App Store Connect → Upload**.

Already set in the project: the HealthKit entitlement, the Health permission text, the app
icon, and `ITSAppUsesNonExemptEncryption = NO` (so you won't be asked about export
compliance on each upload).

## 3. In App Store Connect (appstoreconnect.apple.com)

- [ ] **My Apps → + → New App**
  - Platform: iOS
  - Name: **tidaily: cycle rituals** (must be unique on the App Store)
  - Primary language: English (U.S.)
  - Bundle ID: the one from step 1
  - SKU: anything, e.g. `tidaily-ios`
- [ ] **TestFlight first:** add yourself, then friends via a public link. Live with it for
  a week or two before submitting.
- [ ] Fill in the listing (section 4), privacy (section 5) and age rating, add
  screenshots, pick the build, and **Submit for Review**. Reviews usually take 1–2 days.

---

## 4. Listing copy

**Name** (30 max)
> tidaily: cycle rituals

**Subtitle** (30 max)
> your cycle, day by day

**Category**
> Primary: Health & Fitness · Secondary: Lifestyle

**Subtitle** (30 max)
> Cycle syncing, day by day

**Promotional text** (170 max, can be changed anytime without review)
> Know what to eat, drink, and do every day of your cycle. Simple, specific support for your hormones, from your period through ovulation and PMS.

**Description**
> Cycle syncing made simple: open tidaily and know exactly how to support your hormones today.
>
> Every day of your cycle gets its own plan:
> • Eat – the food that helps most right now
> • Sip – an herb or tea for this day
> • Move – the workout your body is ready for
> • Do – one small task that fits your energy
> • Ease off – what to skip today
>
> Tap any suggestion to see why it helps.
>
> GO DEEPER
> See where your estrogen and progesterone are, how you're likely to feel, how your nutrition needs shift, and how hard to train, from your period through the follicular, ovulatory, and luteal phases.
>
> BUILT AROUND YOUR REAL CYCLE
> • Log your periods and tidaily learns your cycle length
> • Import period days from Apple Health
> • Gentler suggestions in the days before your period, when PMS hits
> • Seed cycling guidance, flagged on the day it's time to switch
>
> YOUR RITUALS, INCLUDED
> Add the teas, supplements, and practices you already use, for the phases they belong to. They appear alongside tidaily's pick on the right days.
>
> PRIVATE BY DESIGN
> No account. No ads. Your data stays on your phone unless you choose to share it.
>
> FOR YOUR PARTNER, IF YOU WANT
> Send one private link. They see where you are in your cycle, what's happening in your body and good ways to be there today. It's encrypted, and you can stop any time.
>
> tidaily offers suggestions to support your cycle. It is not medical advice and not a contraceptive or fertility tool.

**Keywords** (100 max, commas, no spaces; don't repeat words already in the name or subtitle)
> period,hormones,luteal,follicular,ovulation,pms,seed,herbal,tea,menstrual,phase,tracker,balance,moon

**Support URL** → https://tidaily.netlify.app/
**Privacy Policy URL** → https://tidaily.netlify.app/
**Copyright** → 2026 [your name or business]

## 5. App Privacy ("nutrition label")

- **Do you or your third-party partners collect data from this app?** → **No**
- Result shown on the App Store: **Data Not Collected**

**Your call to make, since partner sharing sends something.** Apple counts data as collected
when it's sent off the device in a way that lets you or your partners *access* it for longer
than it takes to answer the request. The partner record is encrypted on the phone and the key
never reaches the server, so nobody but the person with the link can read it. On that reading
"Data Not Collected" still holds. The cautious alternative is **Yes → Health**, for *app
functionality*, *not linked to you*, *not used for tracking*. Check Apple's current wording at
developer.apple.com/app-store/app-privacy-details before you submit.

If you ever add analytics, accounts, or sponsors that track, this answer must change.

**Encryption question:** the partner record uses Apple's own CryptoKit, and nothing else in
the app adds encryption.

## 6. Age rating

Answer the questionnaire honestly. The relevant topic is **medical or treatment
information** (general wellness and herbal suggestions): answer *infrequent / mild*.
Everything else is *none*. Apple calculates the rating from your answers.

## 7. Screenshots

Required: **6.9" iPhone** screenshots (1320 × 2868 portrait). Take them in the Simulator
with the largest current *Pro Max* iPhone: press **⌘S** and they save to your Desktop.
3–5 screenshots is plenty:

1. **A day's page**: the painting, readings and recommendations
2. **A "why" sheet**: shows the depth behind each suggestion
3. **Your rituals / a protocol row on Today**
4. **The cycle wheel**
5. **A phase page**: hormones sketch and lists

Tip: capture a few different moments (e.g. first day, late follicular, ovulation, late
luteal) by changing your last period date in settings, so the store shows the range of
paintings. Light mode reads best in the store.

## 8. Notes for App Review

Paste into *App Review Information → Notes*:

> tidaily works offline with no account or login. To review: complete the short
> onboarding (any dates work). The Today screen shows the current cycle phase and daily
> suggestions; tap "why" on any row for details. Apple Health access is optional and
> read-only (menstrual flow days only). It can be tested in Settings → connect apple
> health. Settings →
> share with a partner is optional and off by default. It sends one record (a name, the first
> day of the latest period, cycle and period lengths, what would help today if picked, playbook answers if written, and today's check-in if allowed) to our
> server, encrypted on the device. The key is only in the link the user sends, so we can't
> read it. The app offers general wellness information with a
> clear "not medical advice" disclaimer in settings and on herb details.

No demo account is needed.

## 9. Common reasons apps like this get rejected, and how tidaily already handles them

| Guideline | What Apple checks | tidaily |
|---|---|---|
| 5.1.1 Privacy | Privacy policy link, accurate privacy label | `web/public/index.html`, and see section 5 |
| 5.1.3 Health data | HealthKit data never used for ads or stored in iCloud | read-only, never in iCloud; shared only with a partner the user picks, encrypted |
| 2.5.1 HealthKit | Health integration is clear in the app | "connect apple health" in settings and onboarding, with explanation |
| 1.4.1 Medical | No unproven medical claims | "may", "traditionally used", disclaimers |
| 4.2 Minimum functionality | More than a simple website | native, interactive, personalized |
