# App Store Connect — paste-ready listing sheet

Everything the App Store version page needs, in the order ASC asks for
it. Source of truth: `docs/MARKETING-BRIEF.md` (truth list — copy may
not exceed it). Fields marked **[build]** come from the build itself
and need no typing.

## App Information (left sidebar → App Information)

| Field                 | Value                                                           |
| --------------------- | --------------------------------------------------------------- |
| Name                  | **CampusPass by Nyuchi**                                        |
| Subtitle              | **Student ID → Apple Wallet**                                   |
| Primary category      | **Education**                                                   |
| Secondary category    | **Utilities**                                                   |
| Bundle ID **[build]** | com.nyuchi.campuspass                                           |
| Content rights        | Contains no third-party content                                 |
| Age rating            | See the questionnaire answers below — **4+, kids questions No** |

## Version page (App Store tab, version 1.0)

| Field                          | Paste this                                                                                                                                                                                                       |
| ------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| What's New (1.0)               | First TestFlight release: scan your card's barcode, tap its NFC chip, photograph the front and back, pick one of seven heritage themes, and add a real, signed pass to Apple Wallet. Nothing leaves your iPhone. |
| Promotional text (170)         | Now in beta — scan, theme, and add your student ID to Apple Wallet. Nothing leaves your phone.                                                                                                                   |
| Description                    | See "Description skeleton" in `MARKETING-BRIEF.md` §4 — paste verbatim (lead with the outcome; the first 3 lines render before "more").                                                                          |
| Keywords (100)                 | the keyword list below this table                                                                                                                                                                                |
| Support URL                    | **<https://support.nyuchi.com>**                                                                                                                                                                                 |
| Marketing URL                  | **<https://www.nyuchi.com/campuspass>**                                                                                                                                                                              |
| Age Suitability URL (optional) | `nyuchi.com/campuspass/age-suitability`                                                                                                                                                                          |
| Copyright                      | **2026 Nyuchi Africa (Pvt) Ltd**                                                                                                                                                                                 |

Keywords (100 characters, paste as one line):

```text
student id, wallet pass, student card, campus card, pkpass, id card, barcode, college, university, nfc
```

### Screenshots (required: 6.9" iPhone; captured in `store-assets/screenshots/`)

1. `01-scan.png` — Scan tab (app shell, add-your-card actions)
2. `02-card-details.png` — Card Details form: fields, theme grid, photo slots
3. `03-pass-savanna.png` — Savanna pass with strip photo + PREPAID
4. `04-add-to-wallet.png` — Apple's real add-pass sheet over a signed pass
5. `05-pass-indigo-dark.png` — Indigo Dusk dark-mode pass
6. `06-nfc.png` — NFC reader sheet

Re-shoot after the build-6 layout pass if any screenshot shows the old
edge insets. Device-framing + captions (Noto Sans 14pt+, gold accent
underline) are added at listing time.

## Age rating questionnaire — answer exactly this

Every content question (cartoon violence, realistic violence, sexual
content, drugs, alcohol, tobacco, gambling, profanity, mature themes,
unrestricted web access, user-generated content): **None / No**.
"Made for Ages 5 and under" and every Kids Category question:
**No.** Calculated rating stays **4+**. Never select Made for Kids —
it is irreversible and wrong for this audience (see #4).

## Privacy (App Privacy tab)

Data collected: **Data Not Collected** — matches the zero-network
codebase exactly; do not claim less. All answers "no": no tracking, no
linked data, no data used for ads, no analytics.

## Pricing & Availability

Price: **Free** while in beta (pricing for release not announced — do
not set a price yet). Availability: all regions default.

## App Review information

- Demo account: not needed — on the review device: tap **Load sample
  card** (Scan tab), fill nothing else, then Wallet Pass tab → **Add to
  Apple Wallet** (requires the Pass Type ID certificate; reviewers
  without it still see the signed-pass flow fail closed with an
  in-app explanation, which is the honest behaviour).
- Notes for review: the app is offline-only; the certificate step is a
  one-time, user-owned Apple Pass Type ID certificate (guided
  in-app); contact: <support@nyuchi.com>.

## Why the icon may look missing

The 1024×1024 App Store icon is compiled into the build (verified in
the archive's `Assets.car`: opaque, sRGB, no alpha). App Store Connect
shows it only once a build finishes **processing** — if the app still
shows the wireframe after Apple's "finished processing" email, re-check
after build 6 processes; if it persists, check for an Apple email
titled "Invalid App Store Icon" (alpha is ruled out on our side).
