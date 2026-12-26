# Nyuchi Pass — by Nyuchi Tools

Turn any access card (campus, office, building, gym or club) into an Apple
Wallet pass, **signed entirely on-device**. Formerly CampusPass; renamed
because an unrelated "campusPass" app is already on the App Store. The bundle
ID (`com.nyuchi.campuspass`), the Xcode project and this repository keep the
old name.

Nyuchi Pass scans the card's printed barcode with the camera, optionally reads
the card's NFC chip type and chip ID, photographs the front and back of the
card, and builds a properly **signed `.pkpass`** you can add to Apple Wallet.
Built with the [Mzizi design system](https://mzizi.dev) — Nyuchi branding
(Workspace Tools), pass themes drawn from the **Mzizi heritage palette**, and
a native iOS app shell: large-title navigation over inset-grouped form
sections with the Nyuchi accent as the single tint.

## What it does

- **Several cards, each its own pass**: add, name, edit and remove as many
  cards as you carry. Each one keeps its own serial number, so editing one
  updates that pass in Wallet and leaves the rest alone. Wallet may show
  passes from the same certificate as one stack.
- **Scan** the card's barcode (QR, PDF417, Code 128, Aztec) with the camera —
  or tap the card's NFC chip, or type the details manually.
- **A pass that reads like an ID card**: the organisation once beside the
  Nyuchi mark, the ID top right, the holder's name beside their photo (or
  initials), then validity and balance only when the card states them.
  Each theme colours the whole pass.
- **Your card as the pass**: photograph the front and back, or pick photos you
  have, and they become the two sides of the pass in the app. The card is found,
  straightened and cut to its edges on the phone. A barcode in the photo fills
  an empty barcode field, and the app always draws a real barcode under the
  photo. Or keep a theme: every card has the choice.
- **The photo in Apple Wallet**: on iOS 27 and later the front photo is the
  artwork of a poster pass (`posterGeneric`), with the barcode under it. Older
  versions show the theme with a small picture. The back of a Wallet pass holds
  only text, so the back photo stays in the app. The holder is asked before a
  photo goes into Wallet, because Wallet can sync passes through iCloud.
- **Prepaid cards**: if the card doubles as a stored-value card, a
  user-maintained balance shows as a `PREPAID` field on the pass.
- **Seven heritage pass themes** (Savanna, Baobab, Indigo Dusk,
  Sunset, River, Kalahari, Hematite), full light/dark
  mode, real Nyuchi mark on every pass.
- **Honest about NFC**: the tap reads chip type/ID for identification.
  Contactless door-access credentials cannot be cloned by any app — they are
  issued cryptographically by whoever owns the card, through Apple's official
  program. The pass carries the barcode and visual ID instead.

## What's in here

```
CampusPass.xcodeproj        Xcode project (file-system-synchronized, iPhone target)
CampusPass/
  CardStore, CardFiles      the cards: one JSON file each in Documents/cards,
                           photos beside them in cards/photos, out of backups
  App shell (Views/AppShell.swift)  one global screen layout for every tab:
                           large-title NavigationStack over inset-grouped
                           Form sections; pages contribute sections only
  Support/                  Mzizi tokens (generated: replace
                           MziziTokens.swift, never edit it), floor, icons
  Pass/                     The signing engine: DER, CMS, ZIP, manifest,
                           pass.json builder, images, themes, assembler
  Security/                 PKCS#12 identity store + keychain
  Views/                    Scanner (camera), NFC reader, form, settings, preview
  Resources/                Apple WWDR G4/G5/G6 intermediates (bundled)
CampusPassTests/            XCTests incl. a real-certificate PassKit gate
SigningTest/                macOS harness proving the engine with OpenSSL
release-testflight.sh       tests → unsigned archive → distribution-signed
                           export → App Store Connect upload (proven path)
setup-release-keys.sh       stores the keys for the GitHub release (once)
run-on-device.sh            Personal-Team sideload fallback
store-assets/screenshots/   App Store screenshots (6.9" iPhone 18 Pro Max)
docs/APP-STORE-LISTING.md   paste-ready App Store Connect listing
```

## Requirements

- Xcode with an iOS simulator (built and tested with Xcode on iOS 26
  simulators; this Mac needs `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`
  if `xcode-select` points at Command Line Tools).
- To **add passes to Wallet**: a Pass Type ID certificate. Wallet
  cryptographically verifies every pass against Apple's chain. Release builds
  bundle **Nyuchi's** certificate, so people using the app need nothing; a
  build without it asks the user to import their own (see below).
- To **run on a real iPhone**: any signing team in Xcode (free teams work for
  the app itself; only the pass certificate needs the paid program).

## Running it

1. Open `CampusPass.xcodeproj` in Xcode, pick an iPhone simulator, run.
2. In the simulator, tap **Load sample card** (no camera/NFC there).
3. On a real iPhone: scan the barcode, tap NFC, fill the fields, pick a
   theme, add card photos.

### Tests

```zsh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
xcodebuild -project CampusPass.xcodeproj -scheme CampusPass \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test
```

The tests cover: CRC-32 vector, ZIP structure, DER encoding, manifest encodings
(base64 + hex SHA-1), pass.json contents, Apple-style certificate parsing,
CMS sign→verify round trip, and — when `TEST_RUNNER_REAL_P12_PATH` /
`TEST_RUNNER_REAL_P12_PASSWORD` point at your real `.p12` — an end-to-end
**PassKit acceptance test** that signs a photo-bearing pass with your real
Apple certificate and asserts iOS PassKit accepts it.

## Sending a build to TestFlight

On GitHub, open **Actions**, **Release to TestFlight**, **Run workflow**. It
tests the app, builds it, signs it and sends it to TestFlight. It never sends
anything to the App Store or to Apple's review, and no push or merge starts it.
Untick the upload for a practice run, which needs no keys.

The version is the newest `v` tag, which the org's release bot adds to every
merge. TestFlight already has 1.0, so builds stay 1.0 until the tags pass it.

It needs five keys, once. Run `./setup-release-keys.sh` on a Mac, which asks
for what it needs and stores them as secrets of the `testflight` environment.
Only the `main` branch can use that environment.

| Secret                     | What it is                                                                                      |
| -------------------------- | ----------------------------------------------------------------------------------------------- |
| `ASC_KEY_ID`               | The App Store Connect key's ID                                                                  |
| `ASC_ISSUER_ID`            | The issuer ID, from the same page                                                               |
| `ASC_KEY_P8`               | The key itself: the text of `AuthKey_….p8`. It needs the Admin role, so that Apple signs for it |
| `NYUCHI_PASS_P12`          | Nyuchi's pass certificate, as base64                                                            |
| `NYUCHI_PASS_P12_PASSWORD` | That certificate's password                                                                     |

Apple holds the certificate that signs the app, so none is stored on GitHub.
`release-testflight.sh` still does the same from a Mac.

## Nyuchi signs every pass (release builds)

`release-testflight.sh` bundles Nyuchi's pass identity from outside the
repository and removes it again after the archive:

```zsh
NYUCHI_PASS_P12=~/secure/NyuchiPass.p12 NYUCHI_PASS_P12_PASSWORD=... ./release-testflight.sh
```

It is copied to `CampusPass/Resources/NyuchiPassIdentity.p12` (plus a
`.password` file), both git-ignored. Without `NYUCHI_PASS_P12` the script
stops, unless `ALLOW_NO_NYUCHI_PASS=1`. The trade-off (the key ships inside
the app) is in `docs/SECURITY-REVIEW.md`. Make the `.p12` with the steps
below, using a Pass Type ID dedicated to Nyuchi Pass.

## Setting up real pass signing (one time)

1. Generate a key + CSR:
   `openssl req -new -newkey rsa:2048 -nodes -keyout campuspass.key -out campuspass.csr -subj "/CN=Pass Type ID: pass.com.yourname.studentid/O=Your Org/C=ZW"`
2. developer.apple.com → (team switcher!) → Certificates, Identifiers &
   Profiles → **Identifiers** → + → **Pass Type IDs** → register
   `pass.com.yourname.studentid` → open it → **Create Certificate** →
   upload the CSR → download the `.cer`.
3. Package the identity:
   `openssl pkcs12 -export -out campuspass.p12 -inkey campuspass.key -in <downloaded>.cer`
4. In Nyuchi Pass: Wallet Pass tab → key icon → **Import signing identity**.
   Team ID and Pass Type Identifier are derived from the certificate
   automatically (WWDR G4/G5/G6 are already bundled).
5. **Add to Apple Wallet** now presents Apple's real add-pass sheet.

### Signing notes (hard-won)

- The CMS `signedAttrs` must include **signingTime** — PassKit rejects
  signatures without a signing date even though OpenSSL accepts them.
- The iOS 26 PassKit build compares manifest values against **hex-string
  SHA-1** and rejects both classic base64 forms; older runtimes expect
  base64. Nyuchi Pass therefore **negotiates**: it builds both manifest
  encodings, validates each with `PKPass(data:)`, and ships whichever the
  local OS accepts.
- The signature has been verified externally with
  `openssl smime -verify` against the full Apple chain
  (pass cert → WWDR G4 → Apple Root CA).

## Privacy

No servers, no accounts, zero network requests. Card details, photos, and
the signing identity live only in the app sandbox (complete file protection)
and the keychain (`WhenUnlockedThisDeviceOnly`). Photos of the card are kept
out of iCloud and computer backups, lose the original's location data, and
never go into a shared pass file. One reaches Apple Wallet only when the
holder says so. The App Store privacy label
is **Data Not Collected** — contract-level; never add networking without
updating it.

## Sending a build to testers with Expo

Expo builds this Swift app on its own Macs, from the Xcode project here, and
uploads it to TestFlight. Nothing about the app itself is Expo's.

1. On GitHub, open **Actions**, **Send to testers**, **Run workflow**. It tags
   main `testers-N`, if main passed its tests.
2. The tag starts `.eas/workflows/testers.yml` on Expo, which adds the pass
   certificate, builds the app and sends it to TestFlight.

Each run is a paid Expo build once the month's credit is used. A merge or a
version tag starts nothing, and nothing goes to Apple's review. Expo counts the
build number up from the one in the project. `.eas/scripts/check-app.sh` says
whether a build downloaded from Expo holds the pass certificate and may read a
chip.

`./setup-expo.sh` sets this up, once, on a Mac. Expo then holds the Apple
certificate and profile, the App Store Connect key, and the pass certificate
(`NYUCHI_PASS_P12` and `NYUCHI_PASS_P12_PASSWORD`, secrets that only builds can
read). `app.json`, `eas.json` and `package.json` are only there for Expo.

### If the pass certificate's .p12 is lost

Make a new one for the same pass type. **Don't revoke the old one**: Apple says
passes stop working when their certificate is revoked. Passes already in Wallet
keep working beside the new certificate.

1. `openssl req -new -newkey rsa:2048 -nodes -keyout campuspass.key -out campuspass.csr -subj "/CN=Nyuchi Pass/O=Nyuchi Africa/C=ZW"`
2. developer.apple.com, team Nyuchi Africa, **Identifiers**, **Pass Type IDs**,
   `pass.com.nyuchi.campuspass`, **Create Certificate**. Upload the `.csr` and
   download `pass.cer`.
3. `openssl x509 -inform der -in pass.cer -out pass.pem && openssl pkcs12 -export -out NyuchiPass.p12 -inkey campuspass.key -in pass.pem`
4. Keep `NyuchiPass.p12` and its password in a password manager, delete
   `campuspass.key`, and run `./setup-expo.sh` again.

## TestFlight release from a Mac

```zsh
TEAM_ID=<your team> ./release-testflight.sh
```

Runs the test suite, archives unsigned, re-signs with Apple Distribution at
export (`ExportOptions-Upload.plist` carries the `teamID`), and uploads via
the Xcode account session. App Store profiles need no registered devices;
never fall back to the old archive path.

### Releasing from another Mac

The repo is everything you need — no build artifacts travel through git.

1. Clone `git@github.com:nyuchi/campuspass.git` (or `gh repo clone`), open
   `CampusPass.xcodeproj`, and let Xcode sign in (Settings → Accounts) with
   an Apple ID on team `JR69YNVYL6`.
2. Either run the script above (`TEAM_ID=JR69YNVYL6 ./release-testflight.sh`),
   or from Xcode: scheme **CampusPass**, destination _Any iOS Device_,
   **Product → Archive**, then **Organizer → Distribute App → App Store
   Connect → Upload** (team _Nyuchi Africa (private)limited_, defaults).
3. Apple processes for a few minutes; the build then appears in App Store
   Connect → TestFlight.

Current release state (Nov 8 2026): version **1.0 (7)** — the app of
1.0 (4) (native shell + Mzizi brand card, card photos, prepaid balance,
real-cert signing) plus the Bundu floor layout enforcement (build 6)
and the NFC entitlement wired in (build 7): on-device NFC tag reading
now works on real devices. Builds 2–6 are live in TestFlight.

## NFC entitlement

CoreNFC tag reading requires the `com.apple.developer.nfc.readersession.formats`
entitlement and a paid developer team. Wired in since build 7:
`CODE_SIGN_ENTITLEMENTS = Nyuchi Pass-NFC.entitlements` (NDEF + TAG), the
App ID has NFC Tag Reading enabled in the portal, and the distribution
profile regenerated by `-allowProvisioningUpdates` carries it. The
Simulator has no NFC; the NFC sheet says so.
