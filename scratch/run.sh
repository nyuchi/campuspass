#!/bin/bash
# Runs the real app on the simulator with made-up cards and takes pictures.
OUT=$1; UDID=$2; ID=com.nyuchi.campuspass; mkdir -p "$OUT"
S="xcrun simctl"
build() { xcodebuild -quiet -project CampusPass.xcodeproj -scheme CampusPass -configuration Debug -destination "id=$UDID" -derivedDataPath /tmp/dd build CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:" ; APP=$(find /tmp/dd/Build/Products -maxdepth 2 -name '*.app' | head -1); }
pic() { $S io "$UDID" screenshot "$OUT/$1.png" >/dev/null 2>&1; }
$S bootstatus "$UDID" -b >/dev/null
$S status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100
build; $S uninstall "$UDID" $ID; $S install "$UDID" "$APP"
D=$($S get_app_container "$UDID" $ID data)
echo '{"fullName":"Rudo Ncube","schoolName":"Springfield University","studentID":"77001122","validThrough":"05/2027","barcodeMessage":"SPU77001122","barcodeKind":"code128","themeID":"river","serialNumber":"NYU-6F9619FF-8B86-D011-B42D-00C04FC964FF"}' > "$D/Documents/card.json"
echo "before update:"; ls "$D/Documents"
$S launch "$UDID" $ID >/dev/null; sleep 6; pic r1-updated-from-build9
echo "after update:"; ls -R "$D/Documents"
$S terminate "$UDID" $ID; $S launch "$UDID" $ID -loadSample >/dev/null; sleep 4; pic r2-two-cards
$S terminate "$UDID" $ID; $S launch "$UDID" $ID -loadSample -openTab pass >/dev/null; sleep 4; pic r3-pass
echo "cards on disk: $(ls "$D/Documents/cards" | wc -l)"
$S terminate "$UDID" $ID; $S launch "$UDID" $ID -loadSample -openAddPass >/dev/null; sleep 4; pic r4-add-without-certificate
$S terminate "$UDID" $ID; sleep 2; pic home-0
for n in 1 2 3; do
  cp scratch/icon-$n.png CampusPass/Resources/Assets.xcassets/AppIcon.appiconset/icon1024.png
  build; $S uninstall "$UDID" $ID; $S install "$UDID" "$APP"; $S launch "$UDID" $ID >/dev/null; sleep 3; $S terminate "$UDID" $ID; sleep 3
  $S ui "$UDID" appearance light; sleep 2; pic home-$n-light
  $S ui "$UDID" appearance dark; sleep 2; pic home-$n-dark
done
$S ui "$UDID" appearance light
