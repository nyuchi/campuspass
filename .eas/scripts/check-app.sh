#!/bin/bash
# Looks inside a build downloaded from Expo for the two things a tester would
# miss: the pass certificate and the permission to read a card's chip. Use it on
# the first build, and after any change to signing:
#   .eas/scripts/check-app.sh <app.ipa>
set -euo pipefail
fail() { echo "ERROR: $1" >&2; exit 1; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unzip -q "$1" -d "$work"
app="$work/Payload/CampusPass.app"

[ -s "$app/NyuchiPassIdentity.p12" ] && [ -s "$app/NyuchiPassIdentity.password" ] ||
  fail "The app has no pass certificate, so it can't make a Wallet pass."
# The app's signature and its Apple profile must both allow reading a chip.
for file in CampusPass embedded.mobileprovision; do
  grep -aqF com.apple.developer.nfc.readersession.formats "$app/$file" ||
    fail "$file doesn't allow reading a card's chip. Turn on NFC Tag Reading for com.nyuchi.campuspass at developer.apple.com, then run ./setup-expo.sh again."
done
echo "The app holds the pass certificate and may read a card's chip."
