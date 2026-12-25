#!/bin/bash
# Run once, on a Mac, so that Expo can build, sign and upload the iPhone app:
#
#   ./setup-expo.sh
#
# You sign in to Expo and to Apple yourself, in this window. It then
# 1. makes the project on Expo, or finds it,
# 2. gives it an App Store profile for com.nyuchi.campuspass that allows chip
#    reading, with the distribution certificate Expo already holds if that one
#    belongs to team JR69YNVYL6, or a new one,
# 3. stores Nyuchi's pass certificate as a secret that only builds can read,
# 4. chooses the App Store Connect key that uploads to TestFlight.
# It builds nothing, uploads nothing and costs nothing. Run it again to change
# any of these.
set -euo pipefail
cd "$(dirname "$0")"
repo=$PWD
cli=eas-cli@28.5.0
export EAS_NO_VCS=1
eas() { npx --yes "$cli" "$@"; }
command -v npx >/dev/null || { echo "Install Node first: https://nodejs.org"; exit 1; }

# It downloads about 400 MB of Expo's tools, and deletes them at the end.
free=$(df -Pm "${TMPDIR:-/tmp}" | awk 'NR == 2 { print $4 }')
[ "$free" -gt 800 ] || {
  echo "This computer has $free MB free. Free up 1 GB first, then run this again."
  exit 1
}

# Expo's tool needs one of Expo's packages to read the app's settings, which
# this Swift app doesn't have, so this happens in a folder that is thrown away.
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export npm_config_cache="$work/npm" npm_config_loglevel=error
cp app.json eas.json package.json "$work"
cd "$work"
npm install --silent --no-audit --no-fund expo-modules-autolinking@57

eas whoami >/dev/null 2>&1 || eas login

echo; echo "1 of 4: the project on Expo"
eas init --account nyuchi-web-services --no-icon
cmp -s app.json "$repo/app.json" || {
  cp app.json "$repo/app.json"
  echo "app.json now names the Expo project. Commit that change."
}

echo; echo "2 of 4: Apple's signing"
eas credentials:configure-build --platform ios --profile production

echo; echo "3 of 4: Nyuchi's pass certificate, for $(node -p 'require("./app.json").expo.ios.bundleIdentifier')"
# Dragging a file into Terminal types its path, with a backslash before spaces.
read -r -p "Drag the .p12 file here, or press Return to leave it as it is: " p12
if [ -n "$p12" ]; then
  p12=$(xargs <<<"$p12")
  p12="${p12/#\~/$HOME}"
  read -r -s -p "Its password (nothing shows as you type): " password; echo
  NYUCHI_PASS_P12="$p12" NYUCHI_PASS_P12_PASSWORD="$password" \
    bash "$repo/.eas/scripts/add-pass-certificate.sh" --check
  eas env:set production --name NYUCHI_PASS_P12 --type file --value "$p12" \
    --visibility secret --scope project --non-interactive
  eas env:set production --name NYUCHI_PASS_P12_PASSWORD --type string --value "$password" \
    --visibility secret --scope project --non-interactive
fi

echo; echo "4 of 4: the key that uploads to TestFlight"
echo "Choose: production, App Store Connect: Manage your API Key, Set up your project to use an API Key. Then Exit."
eas credentials --platform ios

echo
echo "Project ID, not a secret: $(node -p 'require("./app.json").expo.extra.eas.projectId')"
if eas env:list production 2>/dev/null | grep -q NYUCHI_PASS_P12_PASSWORD; then
  echo "Pass certificate: stored."
else
  echo "Pass certificate: MISSING. A build stops without it."
fi
cat <<'DONE'

Done. The last step is on Expo's website: link this repository to the project.
https://expo.dev/accounts/nyuchi-web-services/projects/nyuchi-pass-iphone/github
DONE
