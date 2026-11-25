#!/usr/bin/env bash
# Build, sign (Developer ID) and notarize the macOS app locally.
#
#   scripts/build-macos.sh [--force]
#
# If Apple is slow, finish later with scripts/macos-notary-finish.sh.
# --force replaces a build whose notarization is still pending.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
dist=dist/macos
app="$dist/My Little CRM.app"
zip="$dist/My Little CRM.zip"
if [[ -f $dist/submission-id.txt && ${1:-} != --force ]]; then
  echo "ERROR: $dist has a pending notarization. Run scripts/macos-notary-finish.sh, or pass --force." >&2
  exit 1
fi

flutter clean
flutter pub get
flutter config --enable-macos-arm64-only
flutter build macos --release

rm -rf "$dist"
mkdir -p "$dist"
ditto "build/macos/Build/Products/Release/My Little CRM.app" "$app"
scripts/sign-macos.sh "$app" developer-id
ditto -c -k --sequesterRsrc --keepParent "$app" "$zip"

xcrun notarytool submit "$zip" --keychain-profile repasscloud-notary --no-wait \
  --output-format json > "$dist/submit.json"
plutil -extract id raw -o "$dist/submission-id.txt" "$dist/submit.json"
scripts/macos-notary-finish.sh
