# App Store Connect — paste-ready listing sheet

Everything the App Store version page needs, in the order ASC asks for
it. Copy here may never claim more than the app does (see README and
`docs/SECURITY-REVIEW.md`). Marketing material (site brief, social
posts) lives in the separate, private marketing repository. Fields marked **[build]** come from the build itself
and need no typing.

## App Information (left sidebar → App Information)

| Field                 | Value                                                                                                                                                  |
| --------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Name                  | **Nyuchi Pass** (was CampusPass by Nyuchi: rename it in App Store Connect → App Information; an unrelated "campusPass" by solidBlau is already listed) |
| Subtitle              | **Access cards → Apple Wallet**                                                                                                                        |
| Primary category      | **Utilities**                                                                                                                                          |
| Secondary category    | **Education**                                                                                                                                          |
| Bundle ID **[build]** | com.nyuchi.campuspass                                                                                                                                  |
| Content rights        | Contains no third-party content                                                                                                                        |
| Age rating            | See the questionnaire answers below — **4+, kids questions No**                                                                                        |

## Version page (App Store tab, version 1.0)

| Field                          | Paste this                                                                                                                                                                                                       |
| ------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| What's New (1.0)               | First TestFlight release: scan your card's barcode, tap its NFC chip, photograph the front and back, pick one of seven heritage themes, and add a real, signed pass to Apple Wallet. Nothing leaves your iPhone. |
| Promotional text (170)         | Now in beta: add the access card from your school, office, estate, complex or hotel to Apple Wallet. For every age. Nothing leaves your phone.                                                                   |
| Description                    | The "Description" block below this table — paste verbatim (the first 3 lines render before "more").                                                                                                              |
| Keywords (100)                 | the keyword list below this table                                                                                                                                                                                |
| Support URL                    | **<https://support.nyuchi.com>**                                                                                                                                                                                 |
| Marketing URL                  | **<https://pass.nyuchi.com>**                                                                                                                                                                                    |
| Privacy Policy URL             | **<https://pass.nyuchi.com/privacy>**                                                                                                                                                                            |
| Age Suitability URL (optional) | `pass.nyuchi.com/age-suitability`                                                                                                                                                                                |
| Copyright                      | **2026 Nyuchi Africa (Pvt) Ltd**                                                                                                                                                                                 |

Keywords (100 characters, paste as one line):

```text
access card, id card, wallet pass, student card, staff id, campus card, badge, pkpass, barcode, nfc
```

### Description

```
Your access card, in Apple Wallet.

For any student or adult whose campus, office or building uses access cards.
Scan your card's barcode, tap its chip, choose a theme — and add a real,
signed pass to Apple Wallet. Everything happens on your iPhone: no account,
no upload, no servers. Nyuchi Pass contains zero networking code.

WHY IT'S DIFFERENT
• A real Wallet pass — cryptographically signed, updates in place, carries
  your card's barcode (PDF417 / QR / Code 128 / Aztec)
• Your card is the pass — photograph the front and back, and they become the
  two sides of the pass in the app; on iOS 27 and later the front photo can
  be on the Wallet pass too
• Prepaid card support — keep a PREPAID balance field on the pass
• Private by design — no data collection, nothing to leak
• Seven heritage themes from the Mzizi design system
• NFC tap reads your card's chip ID to identify the exact card
• Works anywhere your card's barcode is scanned or your card is shown:
  front desks, dining, libraries, printing, gyms, events

AN HONEST NOTE
No app can clone contactless door or gate access — that credential is issued
by whoever owns the card (your university, employer or building) through
Apple's official program. Nyuchi Pass gives you the next best
thing done right: your barcode and your ID, always in Wallet.

REQUIREMENTS
iPhone, iOS 17 or later. No account and no setup: passes are signed on
your iPhone with Nyuchi's certificate.
```

### Screenshots (required: 6.9" iPhone; captured in `store-assets/screenshots/`)

1. `01-scan.png` — Cards tab (your cards, add-a-card actions)
2. `02-card-details.png` — Card details form: fields, theme grid, photo slots
3. `03-pass-savanna.png` — Savanna pass: name beside photo, VALID THROUGH + PREPAID
4. `04-add-to-wallet.png` — Apple's real add-pass sheet over a signed pass
5. `05-pass-indigo-dark.png` — Indigo Dusk dark-mode pass
6. `06-nfc.png` — NFC reader sheet

Re-shoot 03 and 05 after the pass redesign (issue #30): they show the
old white store-card layout. CI's `pass-renders` artifact shows the new
face for every theme. Device-framing + captions (Noto Sans 14pt+, gold accent
underline) are added at listing time.

## Age rating questionnaire — answer exactly this

Every content question (cartoon violence, realistic violence, sexual
content, drugs, alcohol, tobacco, gambling, profanity, mature themes,
unrestricted web access, user-generated content): **None / No**.
"Made for Ages 5 and under" and every Kids Category question:
**No.** Calculated rating stays **4+**, which means suitable for every
age: Nyuchi Pass can be used from daycare up (owner, 5 December 2026); for a
young child, a parent adds the child's card on their own iPhone. Never
select Made for Kids — that is a separate, irreversible Kids Category
designation, not an age statement (see #4).

## Privacy (App Privacy tab)

Data collected: **Data Not Collected** — matches the zero-network
codebase exactly; do not claim less. All answers "no": no tracking, no
linked data, no data used for ads, no analytics.

## Pricing & Availability

Price: **Free** while in beta (pricing for release not announced — do
not set a price yet). Availability: all regions default.

## App Review information

- Demo account: not needed — on the review device: tap **Load sample
  card** (Cards tab), fill nothing else, then Wallet Pass tab → **Add to
  Apple Wallet**. The pass is signed on the device with Nyuchi's own
  Pass Type ID certificate, bundled with the build: no setup needed.
- Notes for review: the app is offline-only and makes no network
  requests. A user may optionally sign with their own Pass Type ID
  certificate (Signing & setup); contact: <support@nyuchi.com>.

## Why the icon may look missing

The 1024×1024 App Store icon is compiled into the build (verified in
the archive's `Assets.car`: opaque, sRGB, no alpha). App Store Connect
shows it only once a build finishes **processing** — if the app still
shows the wireframe after Apple's "finished processing" email, re-check
after build 6 processes; if it persists, check for an Apple email
titled "Invalid App Store Icon" (alpha is ruled out on our side).
