# Nyuchi Pass — Marketing Site & App Store Brief

**Product:** Nyuchi Pass (Tools · Workspace Tools)
**Audience of this brief:** whoever builds the nyuchi.com/pass page and the App Store listing
**Status:** app feature-complete in `nyuchi/campuspass`; real Apple Pass Type ID certificate obtained and the full signing path is PassKit-verified; TestFlight builds uploading (build 3+ carry card photos + prepaid + the native app shell). Public listing still needs the privacy-policy URL page.

---

## 1. Product snapshot

**One-liner:** Nyuchi Pass, by Nyuchi Africa, turns the access card of any school, college, university, company, estate, complex or hotel into a signed Apple Wallet pass, entirely on the phone — scan the card's barcode, tap its NFC chip, pick a theme, add to Wallet.

**Tagline options (pick one, use everywhere):**

- "Your access card, in Apple Wallet."
- "Scan your card. Keep it in Wallet."
- "The access card you can't forget at home."

**What it actually does (truth list — marketing may not exceed this):**

1. Scans the printed barcode on an access or ID card (QR, PDF417, Code 128, Aztec) with the camera — or type the details manually.
2. Reads the card's NFC chip type and chip ID by tap (iPhone 7+; entitlement-gated).
3. Builds a **cryptographically signed** pass (real PassKit signing: CMS/PKCS#7, Apple WWDR chain) and adds it to Apple Wallet — or exports a `.pkpass` to share.
4. Seven pass themes from the Mzizi heritage palette (Savanna, Baobab, Indigo Dusk, Sunset, River, Kalahari, Hematite); the pass carries the same barcode, so optical readers accept it.
5. **Card photos:** photograph the physical card's front and back — the front photo is rendered on the face of the Wallet pass as its strip image, both photos are embedded in the signed pass file, and both are viewable (pinch-to-zoom) in the app.
6. **Prepaid cards:** if the card doubles as a stored-value card, a user-maintained balance shows as a PREPAID field on the pass (balance can't auto-update — the app is offline by design; say so plainly).
7. Everything stays on device: no accounts, no servers, zero network requests.

**The honesty pillar (differentiator — make it marketing, not fine print):**
Contactless door taps cannot be cloned into Wallet by _any_ app — that credential is issued by the card's owner (a university, employer or building) through Apple's official program. Nyuchi Pass says this plainly in-app ("How far this pass goes") and the site should too. The promise is: _your barcode and your ID, in Wallet, private by design._ Never imply door-access cloning.

## 2. Positioning

- **Category:** personal utility / education life, sold on **privacy + craft** (real signing engine, Mzizi design system, Nyuchi gold brand).
- **Who it is for (owner, 5 Dec 2026):** Nyuchi Pass is by **Nyuchi Africa**, for anyone with an access card, at any campus or property: schools, colleges, universities, companies, estates, complexes and hotels. It is not tied to education; schools are where we deploy and market first.
- **Where it fits:** part of Nyuchi Africa's sovereign identity infrastructure, beside Mukoko Identity, in the same domain and release train. The card and its details stay on the device, under the holder's control.
- **Primary users:** people who forget or damage their cards: students, staff and employees, residents and members.
- **Secondary:** parents buying a solution for a student; card issuers (campus ID offices, facilities and building managers) evaluating a stopgap before an official Wallet programme.
- **Voice:** Nyuchi = _technical, reliable, industrious_. Short declaratives. No exclamation marks. African grounding, not African cliché.
- **Enemy:** "just photograph your card" (loses barcode scanning, looks fake, no Wallet integration) and sketchy pass makers that upload your ID to a server.

## 3. Marketing site — `nyuchi.com/pass`

### Structure (single page + two thin pages)

| #   | Section                | Content                                                                                                                                                                                                                                                                                                                                  |
| --- | ---------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1   | Hero                   | Nyuchi mark + "Nyuchi Pass" wordmark, tagline, one-line sub: "Scan your card. Theme your pass. Add to Wallet. Nothing leaves your iPhone." CTA pill: **Get it on TestFlight** (until App Review) → later App Store badge. Hero right/under: the pass preview card in Savanna + Indigo Dusk side by side (real screenshots, not mockups). |
| 2   | How it works           | 3 steps, Lucide icons: _Scan_ (camera/barcode) → _Style_ (theme pills + card photo) → _Add_ (wallet.pass). Each ≤ 12 words.                                                                                                                                                                                                              |
| 3   | Privacy                | The zero-network claim, stated as an architecture fact: "No servers. No accounts. Zero network requests — the app literally contains no networking code." Lock glyph, hematite accent.                                                                                                                                                   |
| 4   | Themes                 | Horizontal strip of the seven heritage-themed passes (reuse the in-app pill components on web). Name + meaning one-liner each (Savanna — sun-dried gold…).                                                                                                                                                                               |
| 5   | How far this pass goes | Two columns: **Works** (dining, library, printing, events — any barcode reader or visual check) / **Not possible for anyone** (contactless door cloning — issuer-only). This honesty section is the brand.                                                                                                                               |
| 6   | For schools            | One paragraph: "Running an official Apple Wallet ID program? Talk to Nyuchi" → contact. Positions us as credible, not circumventing.                                                                                                                                                                                                     |
| 7   | Footer                 | Nyuchi Tools · Workspace Tools · Mzizi design system · repo link (public? keep private → omit).                                                                                                                                                                                                                                          |
| —   | `/campuspass/support`  | FAQ (5 items: Why can't doors open? Which iPhones? What about my photo? Is my ID uploaded? Does it cost anything?) + contact.                                                                                                                                                                                                            |
| —   | `/campuspass/privacy`  | Short, plain: collects nothing; App Store privacy label = "Data Not Collected".                                                                                                                                                                                                                                                          |

### Design rules (Mzizi doctrine — non-negotiable)

- Tokens from the Mzizi registry only (N1): Nyuchi **gold** chrome (`#5D4037` / container `#FFF8E1` / `#FFD740`), hairline `#E7E5E0`, full light+dark. Pass-theme showcase uses the heritage tokens verbatim from `palette.canonical.json`.
- Buttons are **pills**; body 17px, captions 14px, 49px hit regions, spacing floor (14px inset / 7px gaps) — the Bundu floor.
- H1–H3 Noto Serif, body Noto Sans (wordmark "Nyuchi Pass" as a product name, brand lowercase `nyuchi` in running text).
- Rings over shadows, no gradients/glass; screenshots framed `ring-1` of border.
- Build on the Discover/`@bundu/ui` components if available, else tokens + Tailwind from `tokens-update.css`.
- **N11 discovery (required):** OG image (already generated — see assets), Twitter card, `SoftwareApplication` JSON-LD, canonical, sitemap entry, llms.txt mention, favicon/app-icon set from the 1024 icon.

### Copy blocks to reuse verbatim

- Hero sub: "Scan your card. Theme your pass. Add to Wallet. Nothing leaves your iPhone."
- Privacy: "No servers. No accounts. Zero network requests."
- Honesty: "The most any app can legitimately do — and Nyuchi Pass does it properly: a real, signed Apple Wallet pass carrying your card's barcode and your ID."

## 4. App Store presence

| Field               | Value                                                                                                              |
| ------------------- | ------------------------------------------------------------------------------------------------------------------ |
| Name (30)           | **Nyuchi Pass**                                                                                                    |
| Subtitle (30)       | **Access cards → Apple Wallet**                                                                                    |
| Bundle ID           | com.nyuchi.campuspass (set)                                                                                        |
| Primary category    | **Utilities** (secondary: Education): the audience is no longer students only                                      |
| Age rating          | **4+** — but **not** Made for Kids; see the warning below                                                          |
| Privacy label       | **Data Not Collected** — matches the zero-network codebase exactly; do not claim less                              |
| Keywords (100)      | `access card, id card, wallet pass, student card, staff id, campus card, badge, pkpass, barcode, nfc`              |
| Requires            | iOS 17.0+, iPhone only                                                                                             |
| Support URL         | **<https://support.nyuchi.com>**                                                                                   |
| Marketing URL       | nyuchi.com/pass                                                                                                    |
| Age Suitability URL | **<https://www.nyuchi.com/pass/age-suitability>** — the optional ASC field; states 4+, audience, kids questions No |

**Age rating — never select Made for Kids (irreversible).** Nyuchi Pass is built
for students and adults who carry access cards on any campus or property, and
it can be used from daycare up: for a young child, a parent adds the card on
their own iPhone. That is what **4+** means. "Made for Kids" is something else:
a Kids Category designation that would bind every future update. In the App Store Connect age-rating
questionnaire, answer **No** to "Made for Ages 5 and under" / the Kids
questions, and leave the calculated rating at **4+**. Once a Made for Kids app
is approved, the app **and every subsequent update** are bound to the Kids
Category guidelines and the app cannot ship on visionOS — the only way out is a
new app record, losing the listing's history. If the form currently shows
"Ages 4+, Made for Ages 5 and under", correct it **before submitting for
review**: App Store Connect → the app → App Store tab → Age Rating → Edit →
set the kids question to No, keep 4+.

**Description skeleton** (first 3 lines render before "more" — lead with the outcome):

```
Your access card, in Apple Wallet.

For any student or adult whose campus, office or building uses access cards.
Scan your card's barcode, tap its chip, choose a theme — and add a real,
signed pass to Apple Wallet. Everything happens on your iPhone: no account,
no upload, no servers. Nyuchi Pass contains zero networking code.

WHY IT'S DIFFERENT
• A real Wallet pass — cryptographically signed, updates in place, carries
  your card's barcode (PDF417 / QR / Code 128 / Aztec)
• Your card's face on the pass — photograph the front and back; the front
  photo renders on the Wallet pass itself, both live in the signed file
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

(Signing, owner, 5 December 2026: Nyuchi signs every pass with its own Pass Type ID certificate, bundled with release builds by `release-testflight.sh`. A user may still import their own in Signing & Setup. Builds before this change needed a per-user certificate.)

**Promotional text (170, editable anytime):** "Now in beta: scan, theme and add your campus, office or building access card to Apple Wallet. For any student or adult. Nothing leaves your phone."

### Screenshots (6.9" — captured Nov 6 2026, `store-assets/screenshots/`)

1. `01-scan.png` — Scan tab: app shell, Add your card actions (light)
2. `02-card-details.png` — Card Details form: fields, theme grid, card photo slots, prepaid
3. `03-pass-savanna.png` — Savanna pass with strip photo + PREPAID (light)
4. `04-add-to-wallet.png` — Apple's real Add-Pass sheet over a **real signed pass** (shot with the actual Apple-issued certificate)
5. `05-pass-indigo-dark.png` — Indigo Dusk pass, dark mode — the wow shot
6. `06-nfc.png` — NFC reader sheet

Production: real simulator captures at 6.9" (1320×2868, iPhone 18 Pro Max); add device-framing + captions (Noto Sans 14px+, gold accent underline) at listing time. A mid-scan camera shot (barcode framed) can replace 01 once shot on a real device.

## 5. Asset inventory

**Have (in repo / hosted):**

- Nyuchi mark dark+light PNG (`CampusPass/Resources/nyuchi-mark-*.png`)
- App icon 1024 flat pass-card glyph (approved, in `Assets.xcassets`)
- OG share card, 1200×630, hosted: **<https://tools.nyuchi.dev/images/campuspass/2026-11/og-card.png>**
- Seven pass theme definitions (colors verbatim for web)

**Need:**

- [ ] 6 App Store screenshots (1290×2796) — 2 gated on signing
- [ ] Favicon + apple-touch-icon set derived from icon1024
- [ ] Hero image: two passes (Savanna light + Indigo Dusk dark) at 2×
- [ ] Site favicon/svg of the pass-card glyph (can be generated from the same recipe)
- [ ] Optional 15s capture video (App Store / hero autoplay)

## 6. Launch sequence

1. Signing unblocks → TestFlight internal (Nyuchi team) → shoot gated screenshots
2. Product page: nyuchi.com/pass (TestFlight CTA)
3. External TestFlight group (first Beta App Review — submit with the honesty copy above)
4. App Store submit (same copy; Education/Utilities, 4+, Data Not Collected)
5. Launch: Product Page Optimization A/B on subtitle variants ("Access cards → Apple Wallet" vs "Your card, in Wallet")
6. Post-launch: school-issuer conversation page (the "For schools" CTA graduates to a real program pitch)

## 7. Out of scope (deliberate)

Android, school-issuer integration, pass web service (push updates), payments, any analytics on device or site trackers (site analytics, if ever, must be self-hosted and cookieless to match the claim).
