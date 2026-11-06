# CampusPass — by Nyuchi Tools

Turn a physical student ID card into an Apple Wallet pass, entirely on-device.

**CampusPass** scans the card's printed barcode with the camera, optionally reads the
card's NFC chip type and chip ID, and builds a properly **signed `.pkpass`** you can add
to Apple Wallet. Built with the [Mzizi design system](https://mzizi.dev) — Nyuchi gold
branding (Workspace Tools), pass themes drawn from the Mzizi mineral families.

## What's in here

```
CampusPass.xcodeproj        Xcode 16+ project (file-system-synchronized, iPhone target)
CampusPass/                 App sources
  Pass/                     The signing engine + pass builder + themes
  Security/                 PKCS#12 identity store + keychain
  Views/                    Scanner (camera), NFC reader, settings, preview
  Resources/                Apple WWDR G4/G5/G6 intermediates (bundled)
SigningTest/                macOS harness that proves the signing engine with OpenSSL
README.md                   This file
```

## Requirements

- Xcode 16+ (built and tested with Xcode 27.2, iOS 27.2 simulator) — this Mac started
  with only Command Line Tools; full Xcode is required.
- To **add passes to Wallet**: an Apple Developer Program membership (US$99/yr).
  Wallet cryptographically verifies every pass against Apple's chain — there is no way
  around this, by design.
- To **install on a real iPhone**: a signing team in Xcode (free teams work for the app
  itself; only the *pass certificate* needs the paid program).

## Running it

1. Open `CampusPass.xcodeproj` in Xcode, pick an iPhone simulator, hit **Run**.
2. In the simulator, tap **Load sample card** (no camera/NFC there).
3. On a real iPhone: scan the barcode, tap NFC, fill the fields, pick a theme.

The signing engine (DER → manifest → CMS signature → zip) is verified independently on
your Mac:

```zsh
cd SigningTest
./make-test-cert.sh          # generates a throwaway test certificate
./sign_test test-identity.p12 test out/test.pkpass
./verify.sh                  # OpenSSL verifies the CMS signature + manifest hashes
```

`openssl cms -verify` passing means the signature Wallet checks is mathematically
correct; with your real Apple-issued certificate, Wallet accepts it.

## Setting up real pass signing (one time)

1. developer.apple.com → Certificates, Identifiers & Profiles → **Identifiers** → +
   → **Pass Type IDs** → register e.g. `pass.com.yourname.studentid`.
2. **Certificates** → + → **Pass Type ID Certificate** → select the identifier →
   download the `.cer`.
3. Double-click the `.cer` (adds to Keychain Access), select it, **File → Export Items**
   as **.p12** with a password.
4. In CampusPass: key icon → **Import Pass Type ID certificate (.p12)**. Team ID and
   Pass Type Identifier are derived from the certificate automatically (WWDR G4/G5/G6
   are already bundled).
5. **Add to Apple Wallet** now presents Apple's real add-pass sheet.

## Honesty about NFC and door access

- The **NFC tap** reads the card's chip type and chip ID for identification. It cannot
  copy the access credential — campus cards (MIFARE DESFire etc.) hold it under the
  school's cryptographic keys, and Apple additionally requires the issuer's program for
  any contactless Wallet ID.
- The **pass carries your barcode** (PDF417/QR/Code128/Azteca) and visual ID. Any reader
  that optically scans your card — dining, library, printing, events — will scan the
  Wallet pass the same way.
- A pass re-added with the same serial number **updates in place** (the card keeps a
  stable serial), so editing fields won't flood Wallet with duplicates.

## Privacy

No servers, no accounts, zero network requests. Card details, photo, and the signing
identity live only in the app sandbox and the keychain. Nothing is collected or sent
anywhere.

## NFC entitlement (optional)

CoreNFC tag reading requires the `com.apple.developer.nfc.readersession.formats`
entitlement, which needs a paid developer team. A template is provided at
`CampusPass-NFC.entitlements` — wire it in Signing & Capabilities (NFC Tag Reading)
when you have one. Without it, everything else works; the NFC screen explains what's
missing.
