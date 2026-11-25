#!/usr/bin/env bash
# Finish a local notarization started by scripts/build-macos.sh. Safe to re-run.
#
#   scripts/macos-notary-finish.sh [submission-id]
#
# Waits briefly for Apple, then staples dist/macos and rebuilds the ZIP.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
app="dist/macos/My Little CRM.app"
zip="dist/macos/My Little CRM.zip"
record=dist/macos/submission-id.txt
profile=repasscloud-notary
id=${1:-$(cat "$record" 2>/dev/null || true)}
[[ -n $id && -d $app ]] || { echo "ERROR: no submission ID or $app; run scripts/build-macos.sh" >&2; exit 1; }

xcrun notarytool wait "$id" --keychain-profile "$profile" --timeout "${NOTARY_TIMEOUT:-10m}" || true
status=$(xcrun notarytool info "$id" --keychain-profile "$profile" --output-format json | plutil -extract status raw -)
case $status in
  Accepted) ;;
  "In Progress") echo "Still in progress at Apple. Re-run later: scripts/macos-notary-finish.sh $id"; exit 2 ;;
  *) echo "Notarization status: $status" >&2
     xcrun notarytool log "$id" --keychain-profile "$profile" || true
     exit 1 ;;
esac

xcrun stapler staple "$app"
xcrun stapler validate "$app"
spctl --assess --type execute --verbose=4 "$app"
rm -f "$zip"
ditto -c -k --sequesterRsrc --keepParent "$app" "$zip"
rm -f "$record"
echo "Ready to distribute: $zip"
