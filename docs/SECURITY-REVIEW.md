# Security review — Nyuchi Pass (2026-11-08, build 7)

Scope: app code, signing/identity storage, on-disk data, export paths,
entitlements, committed files. Method: line review of `CampusPass/`
(Security, Pass, Views, CardStore) plus repository greps.

## Verdict: pass, no findings requiring code change

## Confirmed controls

- **Zero networking code.** No URLSession, URLRequest, NWConnection,
  WKWebView or openURL anywhere in the app target — the "zero network
  requests" App Store claim is literal. NFC + camera only, both with
  usage descriptions.
- **Keychain**: the P12 password is stored as a generic password with
  `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` — device-only, never
  synced (`Security/KeychainStore.swift`).
- **File protection**: card data, the imported P12, extra WWDR certs and
  config all written with `.completeFileProtection`
  (`CardStore.swift:62`, `CertificateStore.swift:49,116,145`).
- **No logging of secrets**: no `print`/`NSLog` in the app target at all.
- **Entitlement surface is minimal**: NFC reader formats only. No app
  groups, no push, no network entitlements, no IAP code.
- **Exports are user-initiated only**: the `.pkpass` share writes to the
  sandboxed temp directory and goes through the system share sheet.
- **Committed certificates are public Apple WWDR intermediates** (G4/G5/G6)
  — required for pass-signature chain validation, no private material.

## Notes (accepted, no action)

- `CampusPassTests/test-identity.p12` + `cert.der` are committed test
  fixtures: a throwaway self-signed identity (password "test", documented
  in the test file) used to prove the sign→verify loop. It cannot sign
  Wallet-acceptable passes and has no production value.
- The imported `.p12` file persists in the app container (protected) —
  required, because the identity is re-imported from it at launch rather
  than kept as a keychain identity; the password stays in the keychain.
- `SecItemAdd`/`SecItemDelete` return codes are unchecked in
  `KeychainStore` — benign (the read path surfaces failures), noted for
  polish only.

## Nyuchi's bundled signing identity (owner decision, 2026-12-05)

Release builds now carry Nyuchi's Pass Type ID identity
(`NyuchiPassIdentity.p12` and its password) so anyone can add a pass with
no Apple Developer account. Accepted trade-off:

- The key ships inside every copy of the app, so a determined person can
  extract it and sign passes that Wallet shows as Nyuchi's. The password
  file adds no protection and is not meant to.
- Mitigations: the identity can only sign Wallet passes (a Pass Type ID
  certificate, not code signing or TLS); it is never committed (git-ignored,
  copied in by `release-testflight.sh` and removed after the archive); if it
  is abused, Apple revokes the certificate and the next build ships a new
  one. Use a Pass Type ID dedicated to Nyuchi Pass, never one shared with
  other Nyuchi passes.
- A user-imported identity always takes precedence.

## Releases from GitHub (2026-12-25)

This repository is public, so the release keys are secrets of the `testflight`
environment, which only `main` can use. Pull requests and forks can't reach
them. The job that runs the project's code builds an unsigned app without any
key, and a second job signs and uploads it. Anyone who can merge to `main` can
still change that second job, so treat write access as access to the keys.

- `ASC_KEY_P8` is the strongest of them: Apple signs for a key only when it has
  the Admin role, which covers the whole App Store Connect team. If it leaks,
  revoke it in App Store Connect under Users and Access.
- `NYUCHI_PASS_P12` already ships inside every copy of the app (above), so
  storing it here adds little to what a determined person can get today.

## Guard added

`CampusPassTests/NFCWiringTests.swift` fails the build if the NFC
entitlement wiring (file, all four target configurations, usage
description) is ever removed again.
