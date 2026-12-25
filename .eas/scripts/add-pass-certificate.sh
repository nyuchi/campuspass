#!/bin/bash
# Puts Nyuchi's pass certificate into the app before Expo builds it, as
# release-testflight.sh does on a Mac. Expo gives the job two secrets from its
# "production" environment:
#   NYUCHI_PASS_P12           where Expo put the .p12 file
#   NYUCHI_PASS_P12_PASSWORD  its password
# With --check it only looks at the certificate, for setup-expo.sh.
set -euo pipefail
cd "$(dirname "$0")/../.."
resources=CampusPass/Resources
pass_type=pass.com.nyuchi.campuspass
fail() { echo "ERROR: $1" >&2; exit 1; }

[ -s "${NYUCHI_PASS_P12:-}" ] && [ -n "${NYUCHI_PASS_P12_PASSWORD:-}" ] ||
  fail "Expo holds no pass certificate yet. Run ./setup-expo.sh once on a Mac."

# On a Mac this is LibreSSL, which also reads Keychain Access's older format.
certificate=$(/usr/bin/openssl pkcs12 -in "$NYUCHI_PASS_P12" \
  -passin env:NYUCHI_PASS_P12_PASSWORD -nokeys -clcerts 2>/dev/null) ||
  fail "The pass certificate doesn't open with its password."
/usr/bin/openssl x509 -noout -subject <<<"$certificate" | grep -qF "$pass_type" ||
  fail "The certificate isn't one for $pass_type."
/usr/bin/openssl x509 -noout -checkend 2592000 <<<"$certificate" >/dev/null ||
  fail "The pass certificate has run out, or does so within 30 days."
[ "${1:-}" != --check ] || exit 0

cp "$NYUCHI_PASS_P12" "$resources/NyuchiPassIdentity.p12"
printf '%s' "$NYUCHI_PASS_P12_PASSWORD" > "$resources/NyuchiPassIdentity.password"
echo "The app will hold the pass certificate."
