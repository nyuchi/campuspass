#!/bin/bash
# Drives the real app: picks a photo from the library, cuts it, looks at the pass.
OUT=$1; UDID=$2; mkdir -p "$OUT"
gem list xcodeproj | grep -q xcodeproj || sudo gem install xcodeproj -N >/dev/null
ruby scratch/add-ui-tests.rb
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100
xcrun simctl addmedia "$UDID" scratch/table-back.jpg; sleep 2; xcrun simctl addmedia "$UDID" scratch/table-front.jpg
sleep 5
xcodebuild -project CampusPass.xcodeproj -scheme UI -destination "id=$UDID" -derivedDataPath /tmp/ddu -resultBundlePath /tmp/ui.xcresult test CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO > /tmp/ui.log 2>&1
grep -E "error|failed|passed|STEP" /tmp/ui.log | tail -40
xcrun xcresulttool export attachments --path /tmp/ui.xcresult --output-path /tmp/att >/dev/null 2>&1
python3 - "$OUT" <<'P'
import json,shutil,sys
for t in json.load(open('/tmp/att/manifest.json')):
    for a in t['attachments']:
        n=a['suggestedHumanReadableName'].split('_')[0]
        if a['exportedFileName'].endswith('.png'): shutil.copy('/tmp/att/'+a['exportedFileName'], f"{sys.argv[1]}/{n}.png")
P
D=$(xcrun simctl get_app_container "$UDID" com.nyuchi.campuspass data); ls -lR "$D/Documents"; xattr -l "$D/Documents/cards/photos"
