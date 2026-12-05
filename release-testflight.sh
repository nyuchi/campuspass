#!/bin/zsh
# CampusPass → TestFlight release. One command, run after your Apple ID
# (paid Apple Developer Program) is added in Xcode → Settings → Accounts.
#
#   ./release-testflight.sh            # auto-detects your team from Xcode
#   TEAM_ID=XXXXXXXXXX ./release-testflight.sh
#
# Optional upload credentials (App Store Connect → app-specific password):
#   APPLE_ID=you@example.com APP_PASSWORD=xxxx-xxxx-xxxx-xxxx ./release-testflight.sh
# Without them the script stops at the signed IPA + Transporter instructions.
set -euo pipefail
cd "$(dirname "$0")"

export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
DEST='platform=iOS Simulator,name=iPhone 18 Pro'
DEVICE_DEST='generic/platform=iOS'

echo "==> 1/5 Checks: unit tests + zero-warning simulator build"
xcodebuild -project CampusPass.xcodeproj -scheme CampusPass \
  -destination "$DEST" -derivedDataPath build2 \
  test CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "Test Suite 'All tests'|TEST (SUCCEEDED|FAILED)|error:"

# --- resolve the team ---
if [[ -z "${TEAM_ID:-}" ]]; then
  TEAM_ID=$(defaults read com.apple.dt.Xcode IDEProvisioningTeams 2>/dev/null \
    | grep -oE '[A-Z0-9]{10}' | head -1 || true)
fi
if [[ -z "$TEAM_ID" ]]; then
  echo ""
  echo "✗ No development team found."
  echo "  Open Xcode → Settings → Accounts → + → add your Apple ID (paid Program),"
  echo "  then run this script again. Or pass it explicitly: TEAM_ID=XXXXXXXXXX $0"
  exit 2
fi
echo "==> Team: $TEAM_ID"

# The proven path (2026-11-06): automatic-signing archives demand a development
# profile, which needs registered team devices. Teams without devices instead:
# archive UNSIGNED, then let -exportArchive sign with the Apple Distribution
# cert (teamID in ExportOptions-Upload.plist) and upload in one step — App
# Store profiles need no devices.
# --- Nyuchi's pass certificate: every pass is signed with it, so anyone can
# add a pass to Wallet with no setup. It comes from outside the repository
# (never committed) and is removed again after the archive.
#   NYUCHI_PASS_P12=~/secure/NyuchiPass.p12 NYUCHI_PASS_P12_PASSWORD=... ./release-testflight.sh
# ALLOW_NO_NYUCHI_PASS=1 builds without it (users then import their own).
RES=CampusPass/Resources
if [[ -n "${NYUCHI_PASS_P12:-}" ]]; then
  [[ -f "$NYUCHI_PASS_P12" ]] || { echo "✗ NYUCHI_PASS_P12 not found: $NYUCHI_PASS_P12"; exit 2; }
  [[ -n "${NYUCHI_PASS_P12_PASSWORD:-}" ]] || { echo "✗ NYUCHI_PASS_P12_PASSWORD is not set"; exit 2; }
  cp "$NYUCHI_PASS_P12" "$RES/NyuchiPassIdentity.p12"
  printf '%s' "$NYUCHI_PASS_P12_PASSWORD" > "$RES/NyuchiPassIdentity.password"
  trap 'rm -f "$RES/NyuchiPassIdentity.p12" "$RES/NyuchiPassIdentity.password"' EXIT
  echo "==> Nyuchi pass certificate bundled"
elif [[ "${ALLOW_NO_NYUCHI_PASS:-}" != "1" ]]; then
  echo "✗ NYUCHI_PASS_P12 is not set. Release builds sign passes with Nyuchi's"
  echo "  certificate; set NYUCHI_PASS_P12 and NYUCHI_PASS_P12_PASSWORD, or"
  echo "  ALLOW_NO_NYUCHI_PASS=1 to build without it."
  exit 2
fi

echo "==> 2/5 Archive (device, unsigned; signing happens at export)"
rm -rf build/CampusPass.xcarchive build/ipa
xcodebuild archive -project CampusPass.xcodeproj -scheme CampusPass \
  -destination "$DEVICE_DEST" -archivePath build/CampusPass.xcarchive \
  DEVELOPMENT_TEAM="$TEAM_ID" CODE_SIGNING_ALLOWED=NO 2>&1 | grep -aE "ARCHIVE (SUCCEEDED|FAILED)|error:"

echo "==> 3/5 + 4/5 Sign with Apple Distribution and upload to App Store Connect"
# Auth, in order of preference:
#   1. App Store Connect API key (ASC_KEY_PATH/ASC_KEY_ID/ASC_ISSUER_ID) —
#      no Xcode account session involved; the robust path. Get the issuer
#      ID from App Store Connect → Users and Access → Integrations.
#   2. The Xcode account session (needs a signed-in Apple ID; breaks with
#      "missing Xcode-Username" when the keychain session record goes
#      stale — re-add the account in Xcode → Settings → Accounts).
AUTH_ARGS=()
if [[ -n "${ASC_KEY_PATH:-}" && -n "${ASC_KEY_ID:-}" && -n "${ASC_ISSUER_ID:-}" ]]; then
  AUTH_ARGS=(-authenticationKeyPath "$ASC_KEY_PATH"
             -authenticationKeyID "$ASC_KEY_ID"
             -authenticationKeyIssuerID "$ASC_ISSUER_ID")
  echo "    auth: App Store Connect API key ${ASC_KEY_ID}"
else
  echo "    auth: Xcode account session (set ASC_KEY_PATH/ASC_KEY_ID/ASC_ISSUER_ID for API-key auth)"
fi
xcodebuild -exportArchive -archivePath build/CampusPass.xcarchive \
  -exportOptionsPlist ExportOptions-Upload.plist \
  "${AUTH_ARGS[@]}" \
  -allowProvisioningUpdates DEVELOPMENT_TEAM="$TEAM_ID" 2>&1 | tail -6

echo "==> 5/5 Done — Apple emails when processing finishes; then App Store Connect → TestFlight."
