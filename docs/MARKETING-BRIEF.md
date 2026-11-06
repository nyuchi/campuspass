# CampusPass — Marketing Site & App Store Brief

**Product:** CampusPass by Nyuchi (Tools · Workspace Tools)
**Audience of this brief:** whoever builds the nyuchi.com/campuspass page and the App Store listing
**Status:** app feature-complete in `nyuchi/campuspass`; TestFlight pending the Nyuchi Africa team's signing-cert access (role/membership), which blocks the public listing but nothing below.

---

## 1. Product snapshot

**One-liner:** CampusPass turns a physical student ID into a signed Apple Wallet pass, entirely on the phone — scan the card's barcode, tap its NFC chip, pick a theme, add to Wallet.

**Tagline options (pick one, use everywhere):**
- "Your student ID, in Apple Wallet."
- "Scan your card. Keep it in Wallet."
- "The student ID you can't forget at home."

**What it actually does (truth list — marketing may not exceed this):**
1. Scans the printed barcode on a student ID (QR, PDF417, Code 128, Aztec) with the camera.
2. Reads the card's NFC chip type and chip ID by tap (iPhone 7+; entitlement-gated).
3. Builds a **cryptographically signed** pass (real PassKit signing: CMS/PKCS#7, Apple WWDR chain) and adds it to Apple Wallet — or exports a `.pkpass` to share.
4. Seven pass themes from the Mzizi heritage palette (Savanna, Baobab, Indigo Dusk, Sunset, River, Kalahari, Hematite); the pass carries the same barcode, so optical readers accept it.
5. Everything stays on device: no accounts, no servers, zero network requests.

**The honesty pillar (differentiator — make it marketing, not fine print):**
Contactless door taps cannot be cloned into Wallet by *any* app — that credential is issued by schools through Apple's official program. CampusPass says this plainly in-app ("How far this pass goes") and the site should too. The promise is: *your barcode and your ID, in Wallet, private by design.* Never imply door-access cloning.

## 2. Positioning

- **Category:** personal utility / education life, sold on **privacy + craft** (real signing engine, Mzizi design system, Nyuchi gold brand).
- **Primary user:** university/college students (17–24) who forget or damage cards.
- **Secondary:** parents buying a solution for a student; school admins evaluating a stopgap before an official issuer program.
- **Voice:** Nyuchi = *technical, reliable, industrious*. Short declaratives. No exclamation marks. African grounding, not African cliché.
- **Enemy:** "just photograph your card" (loses barcode scanning, looks fake, no Wallet integration) and sketchy pass makers that upload your ID to a server.

## 3. Marketing site — `nyuchi.com/campuspass`

### Structure (single page + two thin pages)

| # | Section | Content |
|---|---------|---------|
| 1 | Hero | Nyuchi mark + "CampusPass" wordmark, tagline, one-line sub: "Scan your card. Theme your pass. Add to Wallet. Nothing leaves your iPhone." CTA pill: **Get it on TestFlight** (until App Review) → later App Store badge. Hero right/under: the pass preview card in Savanna + Indigo Dusk side by side (real screenshots, not mockups). |
| 2 | How it works | 3 steps, Lucide icons: *Scan* (camera/barcode) → *Style* (theme pills) → *Add* (wallet.pass). Each ≤ 12 words. |
| 3 | Privacy | The zero-network claim, stated as an architecture fact: "No servers. No accounts. Zero network requests — the app literally contains no networking code." Lock glyph, hematite accent. |
| 4 | Themes | Horizontal strip of the seven heritage-themed passes (reuse the in-app pill components on web). Name + meaning one-liner each (Savanna — sun-dried gold…). |
| 5 | How far this pass goes | Two columns: **Works** (dining, library, printing, events — any barcode reader or visual check) / **Not possible for anyone** (contactless door cloning — issuer-only). This honesty section is the brand. |
| 6 | For schools | One paragraph: "Running an official Apple Wallet ID program? Talk to Nyuchi" → contact. Positions us as credible, not circumventing. |
| 7 | Footer | Nyuchi Tools · Workspace Tools · Mzizi design system · repo link (public? keep private → omit). |
| — | `/campuspass/support` | FAQ (5 items: Why can't doors open? Which iPhones? What about my photo? Is my ID uploaded? Does it cost anything?) + contact. |
| — | `/campuspass/privacy` | Short, plain: collects nothing; App Store privacy label = "Data Not Collected". |

### Design rules (Mzizi doctrine — non-negotiable)

- Tokens from the Mzizi registry only (N1): Nyuchi **gold** chrome (`#5D4037` / container `#FFF8E1` / `#FFD740`), hairline `#E7E5E0`, full light+dark. Pass-theme showcase uses the heritage tokens verbatim from `palette.canonical.json`.
- Buttons are **pills**; body 17px, captions 14px, 49px hit regions, spacing floor (14px inset / 7px gaps) — the Bundu floor.
- H1–H3 Noto Serif, body Noto Sans (wordmark "CampusPass" as a product name, brand lowercase `nyuchi` in running text).
- Rings over shadows, no gradients/glass; screenshots framed `ring-1` of border.
- Build on the Discover/`@bundu/ui` components if available, else tokens + Tailwind from `tokens-update.css`.
- **N11 discovery (required):** OG image (already generated — see assets), Twitter card, `SoftwareApplication` JSON-LD, canonical, sitemap entry, llms.txt mention, favicon/app-icon set from the 1024 icon.

### Copy blocks to reuse verbatim

- Hero sub: "Scan your card. Theme your pass. Add to Wallet. Nothing leaves your iPhone."
- Privacy: "No servers. No accounts. Zero network requests."
- Honesty: "The most any app can legitimately do — and CampusPass does it properly: a real, signed Apple Wallet pass carrying your card's barcode and your ID."

## 4. App Store presence

| Field | Value |
|---|---|
| Name (30) | **CampusPass by Nyuchi** |
| Subtitle (30) | **Student ID → Apple Wallet** |
| Bundle ID | com.nyuchi.campuspass (set) |
| Primary category | **Education** (secondary: Utilities) |
| Age rating | 4+ (no data, no user content) |
| Privacy label | **Data Not Collected** — matches the zero-network codebase exactly; do not claim less |
| Keywords (100) | `student id, wallet pass, student card, campus card, pkpass, id card, barcode, college, university, nfc` |
| Requires | iOS 17.0+, iPhone only |
| Support URL | **https://support.nyuchi.com** |
| Marketing URL | nyuchi.com/campuspass |

**Description skeleton** (first 3 lines render before "more" — lead with the outcome):
```
Your student ID, in Apple Wallet.

Scan your card's barcode, tap its chip, choose a theme — and add a real,
signed pass to Apple Wallet. Everything happens on your iPhone: no account,
no upload, no servers. CampusPass contains zero networking code.

WHY IT'S DIFFERENT
• A real Wallet pass — cryptographically signed, updates in place, carries
  your card's barcode (PDF417 / QR / Code 128 / Aztec)
• Private by design — no data collection, nothing to leak
• Seven heritage themes from the Mzizi design system
• NFC tap reads your card's chip ID to identify the exact card
• Works anywhere your card's barcode is scanned: dining, library, printing

AN HONEST NOTE
No app can clone contactless door access — that credential is issued by your
school through Apple's official program. CampusPass gives you the next best
thing done right: your barcode and your ID, always in Wallet.

REQUIREMENTS
iPhone, iOS 17 or later. Adding passes to Wallet requires a one-time
Pass Type ID certificate from your Apple Developer account (guided in-app).
```
(Note for TestFlight phase: certificate step is per-user; when Nyuchi publishes with its own pass certificate the certificate line changes — confirm before App Review.)

**Promotional text (170, editable anytime):** "Now in beta — scan, theme, and add your student ID to Apple Wallet. Nothing leaves your phone."

### Screenshots (6.9"/6.5" + iPad if we ever enable it — plan 6)

1. Scan screen mid-scan with the barcode framed (device photo overlay)
2. Theme pills strip with Savanna pass above (light mode)
3. Indigo Dusk pass, dark mode — the wow shot
4. Add-to-Wallet sheet (needs a real signed pass — gate this asset on the signing cert)
5. Privacy panel ("Everything stays on this iPhone")
6. NFC tap result card (needs entitlement-enabled build)

Production: real simulator/device captures at 1290×2796, captions in Noto Sans 14px+, gold accent underline. Asset 4 and 6 depend on the paid-team build — shoot them the day signing lands.

## 5. Asset inventory

**Have (in repo / hosted):**
- Nyuchi mark dark+light PNG (`CampusPass/Resources/nyuchi-mark-*.png`)
- App icon 1024 flat pass-card glyph (approved, in `Assets.xcassets`)
- OG share card, 1200×630, hosted: **https://tools.nyuchi.dev/images/campuspass/2026-11/og-card.png**
- Seven pass theme definitions (colors verbatim for web)

**Need:**
- [ ] 6 App Store screenshots (1290×2796) — 2 gated on signing
- [ ] Favicon + apple-touch-icon set derived from icon1024
- [ ] Hero image: two passes (Savanna light + Indigo Dusk dark) at 2×
- [ ] Site favicon/svg of the pass-card glyph (can be generated from the same recipe)
- [ ] Optional 15s capture video (App Store / hero autoplay)

## 6. Launch sequence

1. Signing unblocks → TestFlight internal (Nyuchi team) → shoot gated screenshots
2. Product page: nyuchi.com/campuspass (TestFlight CTA)
3. External TestFlight group (first Beta App Review — submit with the honesty copy above)
4. App Store submit (same copy; Education/Utilities, 4+, Data Not Collected)
5. Launch: Product Page Optimization A/B on subtitle variants ("Student ID → Apple Wallet" vs "Your card, in Wallet")
6. Post-launch: school-issuer conversation page (the "For schools" CTA graduates to a real program pitch)

## 7. Out of scope (deliberate)

Android, school-issuer integration, pass web service (push updates), payments, any analytics on device or site trackers (site analytics, if ever, must be self-hosted and cookieless to match the claim).
