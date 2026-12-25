#!/bin/bash
OUT=$1; UDID=$2; ID=com.nyuchi.campuspass; mkdir -p "$OUT"; S="xcrun simctl"
pic() { $S io "$UDID" screenshot "$OUT/$1.png" >/dev/null 2>&1; }
xcodebuild -quiet -project CampusPass.xcodeproj -scheme CampusPass -configuration Debug -destination "id=$UDID" -derivedDataPath /tmp/dd build CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|warning:.*[Ii]con"
APP=$(find /tmp/dd/Build/Products -maxdepth 2 -name '*.app' | head -1)
echo "ASSETS"; xcrun assetutil --info "$APP/Assets.car" | python3 -c "
import json,sys
for a in json.load(sys.stdin):
    if 'AppIcon' in str(a.get('Name','')): print({k:a.get(k) for k in('Name','AssetType','Appearance','PixelWidth','Opaque','Idiom')})"
$S bootstatus "$UDID" -b >/dev/null; $S status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100
$S install "$UDID" "$APP"; sleep 4; pic icon-light
$S launch "$UDID" com.apple.springboard >/dev/null 2>&1
echo "KEYS"; $S spawn "$UDID" defaults read com.apple.springboard 2>/dev/null | grep -i "icon\|style\|appear" | head -30
D=$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Library; find "$D/SpringBoard" "$D/Preferences" -iname "*icon*" -o -iname "*springboard*" -o -iname "*homescreen*" 2>/dev/null | sed "s#$D##" | head -20
strings -a "$(xcrun --sdk iphonesimulator --show-sdk-path 2>/dev/null)/../../../../../../Library/none" 2>/dev/null | head -1
for n in Dark dark 1 2; do :; done
$S ui "$UDID" appearance dark; sleep 3; pic icon-dark-mode
