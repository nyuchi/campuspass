#!/bin/bash
# Readies an unsigned archive for Apple's signature:
#   prepare-archive.sh <CampusPass.xcarchive>
#
# 1. Puts Nyuchi's pass certificate inside the app (NYUCHI_PASS_P12_FILE and
#    NYUCHI_PASS_P12_PASSWORD), as release-testflight.sh does before it builds.
# 2. Writes the app's entitlements into it. An archive built with no signing
#    holds none, and the export signs with what it finds there, so without
#    this the app would ship unable to read a card's chip.
set -euo pipefail
cd "$(dirname "$0")/../.."
app="$1/Products/Applications/CampusPass.app"
entitlements=CampusPass-NFC.entitlements
nfc=com.apple.developer.nfc.readersession.formats

# LibreSSL reads the older .p12 format that Keychain Access writes.
certificate=$(/usr/bin/openssl pkcs12 -in "$NYUCHI_PASS_P12_FILE" \
  -passin env:NYUCHI_PASS_P12_PASSWORD -nokeys -clcerts 2>/dev/null) || {
  echo "::error::The pass certificate doesn't open with its password."
  exit 1
}
/usr/bin/openssl x509 -checkend 2592000 -noout <<<"$certificate" >/dev/null || {
  echo "::error::The pass certificate has run out, or does so within 30 days."
  exit 1
}

cp "$NYUCHI_PASS_P12_FILE" "$app/NyuchiPassIdentity.p12"
printf '%s' "$NYUCHI_PASS_P12_PASSWORD" > "$app/NyuchiPassIdentity.password"

codesign --force --sign - --entitlements "$entitlements" "$app"
codesign -d --entitlements - --xml "$app" 2>/dev/null | grep -q "$nfc" || {
  echo "::error::The app lost its permission to read a card's chip."
  exit 1
}
echo "The archive holds the pass certificate and the chip-reading permission."
