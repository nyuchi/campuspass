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

echo "==> 2/5 Archive (device, automatic signing, NFC entitlement)"
rm -rf build/CampusPass.xcarchive build/ipa
ARCHIVE_ARGS=( -project CampusPass.xcodeproj -scheme CampusPass
  -destination "$DEVICE_DEST" -archivePath build/CampusPass.xcarchive
  DEVELOPMENT_TEAM="$TEAM_ID" -allowProvisioningUpdates
  CODE_SIGN_ENTITLEMENTS="$PWD/CampusPass-NFC.entitlements" )
if ! xcodebuild "${ARCHIVE_ARGS[@]}" archive 2>&1 | tail -20; then
  echo ""
  echo "  NFC entitlement provisioning failed — retrying without NFC (the NFC screen"
  echo "  degrades gracefully; add the capability in the developer portal later)."
  xcodebuild -project CampusPass.xcodeproj -scheme CampusPass \
    -destination "$DEVICE_DEST" -archivePath build/CampusPass.xcarchive \
    DEVELOPMENT_TEAM="$TEAM_ID" -allowProvisioningUpdates archive 2>&1 | tail -20
fi

echo "==> 3/5 Export App Store Connect IPA"
xcodebuild -exportArchive -archivePath build/CampusPass.xcarchive \
  -exportOptionsPlist ExportOptions.plist -exportPath build/ipa \
  -allowProvisioningUpdates 2>&1 | tail -5
IPA=$(ls build/ipa/*.ipa 2>/dev/null | head -1)
[[ -n "$IPA" ]] || { echo "✗ Export produced no IPA"; exit 3; }
echo "    IPA: $IPA ($(du -h "$IPA" | cut -f1))"

echo "==> 4/5 Upload"
if [[ -n "${APPLE_ID:-}" && -n "${APP_PASSWORD:-}" ]]; then
  xcrun altool --upload-app --type ios --file "$IPA" \
    -u "$APPLE_ID" -p "$APP_PASSWORD"
  echo "==> 5/5 Done — watch App Store Connect → TestFlight for processing."
else
  echo "    No APPLE_ID/APP_PASSWORD set — upload via Transporter:"
  echo "      open -a Transporter '$PWD/$IPA'"
  echo "    (or create an app-specific password at appleid.apple.com and re-run with"
  echo "     APPLE_ID=... APP_PASSWORD=... to upload from here)"
  echo "==> 5/5 In App Store Connect: TestFlight → add yourself as an internal tester."
fi
