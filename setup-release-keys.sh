#!/bin/bash
# Stores the keys behind the "Release to TestFlight" button on GitHub. Run it
# once, on your Mac, after `gh auth login`:
#
#   ./setup-release-keys.sh
#
# It asks for two files and the pass certificate's password:
# - an App Store Connect key, AuthKey_XXXXXXXXXX.p8, with the Admin role, which
#   Apple requires before it signs an app for a key: App Store Connect, Users
#   and Access, Integrations, App Store Connect API, Team Keys, +
# - Nyuchi's pass certificate, the .p12 that release-testflight.sh uses.
#
# They go straight to GitHub, into an environment that only the main branch can
# use. Nothing is printed or kept in this folder. Run it again to replace a key.
set -euo pipefail

repo=nyuchi/campuspass
environment=testflight

# Dragging a file into Terminal types its path, with a backslash before spaces.
ask_file() {
  local path
  read -r -p "$1: " path
  path=$(xargs <<<"$path")
  path="${path/#\~/$HOME}"
  [ -f "$path" ] || { echo "There is no file at $path" >&2; return 1; }
  printf '%s' "$path"
}

gh auth status >/dev/null 2>&1 || { echo "Run 'gh auth login' first."; exit 1; }

p8=$(ask_file "Drag the App Store Connect key (AuthKey_....p8) here")
grep -q 'BEGIN PRIVATE KEY' "$p8" || { echo "That isn't an App Store Connect key."; exit 1; }
key_id=$(basename "$p8" .p8)
key_id=${key_id#AuthKey_}
[[ "$key_id" =~ ^[A-Z0-9]{10}$ ]] || read -r -p "Key ID, from the same page: " key_id
read -r -p "Issuer ID, from the top of that page: " issuer
[[ "$issuer" =~ ^[0-9a-f-]{36}$ ]] || { echo "An issuer ID looks like 1a2b3c4d-...."; exit 1; }

p12=$(ask_file "Drag the pass certificate (.p12) here")
read -r -s -p "Its password (nothing shows as you type): " password
echo
PASSWORD="$password" /usr/bin/openssl pkcs12 -in "$p12" -passin env:PASSWORD \
  -nokeys -clcerts 2>/dev/null | /usr/bin/openssl x509 -noout -subject 2>/dev/null |
  grep -q 'Pass Type ID' || { echo "That password doesn't open it, or it isn't a pass certificate."; exit 1; }

# The lock goes on before the keys go in.
settings="repos/$repo/environments/$environment"
if [ "$(gh api "$settings" --jq .deployment_branch_policy.custom_branch_policies 2>/dev/null)" != true ]; then
  gh api -X PUT "$settings" --silent --input - <<'JSON'
{"deployment_branch_policy": {"protected_branches": false, "custom_branch_policies": true}}
JSON
fi
branches="$settings/deployment-branch-policies"
gh api "$branches" --jq '.branch_policies[].name' | grep -qx main ||
  gh api -X POST "$branches" -f name=main --silent

store() { gh secret set "$1" --repo "$repo" --env "$environment"; }
printf '%s' "$key_id" | store ASC_KEY_ID
printf '%s' "$issuer" | store ASC_ISSUER_ID
store ASC_KEY_P8 <"$p8"
base64 <"$p12" | store NYUCHI_PASS_P12
printf '%s' "$password" | store NYUCHI_PASS_P12_PASSWORD

echo
echo "Done. Now press Run workflow: https://github.com/$repo/actions/workflows/release.yml"
