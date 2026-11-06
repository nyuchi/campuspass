#!/bin/zsh
# Runs CampusPass on a connected iPhone using the free Personal Team
# (7-day profile — for real TestFlight builds the Program membership must
# be active; see release-testflight.sh).
#
#   DEVICE="iPhone" TEAM_ID=H9H88BRNPU ./run-on-device.sh
set -euo pipefail
cd "$(dirname "$0")"
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}

TEAM_ID=${TEAM_ID:-H9H88BRNPU}
DEVICE=${DEVICE:-$(xcrun devicectl list devices 2>/dev/null | grep -m1 -oE 'iPhone[^,]*' || echo "iPhone")}

echo "==> Device: $DEVICE   Team: $TEAM_ID"
echo "    (If this is the first Personal Team install, Xcode may need to trust"
echo "     the device once: open the project, set the team, press Run once.)"

xcodebuild -project CampusPass.xcodeproj -scheme CampusPass \
  -destination "platform=iOS,id=$(xcrun devicectl list devices | grep -m1 "$DEVICE" | awk '{print $NF}' | grep -oE '[A-F0-9-]{36}' || echo "?')" \
  DEVELOPMENT_TEAM="$TEAM_ID" -allowProvisioningUpdates \
  -derivedDataPath build-device build 2>&1 | tail -5
