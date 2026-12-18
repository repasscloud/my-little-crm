#!/usr/bin/env bash
# Put the signed, notarized app in a DMG with a laid-out window: a white
# background, big icons, an arrow to Applications and the RePass Cloud logo.
# The mounted disk shows the app's icon. Then sign the DMG with Developer ID,
# have Apple notarize it, staple the ticket, check it and write its .sha256.
#
#   scripts/make-dmg.sh             build, sign, notarize, staple, check
#   scripts/make-dmg.sh --no-sign   build only, to look at the layout
#
# Run scripts/build-macos.sh first: it builds, signs and notarizes the app.
# This checks the app matches pubspec.yaml's version and build, is signed with
# the RePass Cloud Developer ID and is notarized, and stops if not.
#
# Writes dist/macos/my-little-crm-<version>-macos.dmg and its .sha256. Needs
# Pillow; dmgbuild is installed into build/dmg-venv on first use.
set -euo pipefail

sign=true
case ${1:-} in
  "") ;;
  --no-sign) sign=false ;;
  *) echo "usage: scripts/make-dmg.sh [--no-sign]" >&2; exit 2 ;;
esac

cd "$(dirname "${BASH_SOURCE[0]}")/.."
app="dist/macos/My Little CRM.app"
version=$(sed -nE 's/^version: *([0-9.]+).*/\1/p' pubspec.yaml)
build=$(sed -nE 's/^version: *[0-9.]+\+([0-9]+).*/\1/p' pubspec.yaml)
dmg="dist/macos/my-little-crm-$version-macos.dmg"
fail() { echo "ERROR: $*" >&2; exit 1; }
rebuild="Run scripts/build-macos.sh first, then this again."

# The app must be the one pubspec.yaml describes, signed and notarized by
# scripts/build-macos.sh.
[[ -d $app ]] || fail "$app not found. $rebuild"
plist="$app/Contents/Info.plist"
app_version=$(plutil -extract CFBundleShortVersionString raw "$plist")
app_build=$(plutil -extract CFBundleVersion raw "$plist")
[[ $app_version == "$version" && $app_build == "$build" ]] ||
  fail "the app is $app_version ($app_build), but pubspec.yaml says $version ($build). $rebuild"
if $sign; then
  codesign --verify --deep --strict "$app" 2>/dev/null || fail "the app's signature is broken. $rebuild"
  info=$(codesign -dvv "$app" 2>&1)
  grep -q "^Authority=Developer ID Application: .*(S4B6L5VAFG)$" <<< "$info" ||
    fail "the app isn't signed with the RePass Cloud Developer ID. $rebuild"
  xcrun stapler validate "$app" >/dev/null 2>&1 ||
    fail "the app isn't notarized. If scripts/build-macos.sh is waiting for Apple, finish with scripts/macos-notary-finish.sh; otherwise: $rebuild"
fi
if $sign; then echo "App: $app_version ($app_build), Developer ID signed and notarized"; fi

venv=build/dmg-venv
if [[ ! -x $venv/bin/dmgbuild ]]; then
  echo "Installing dmgbuild into $venv"
  python3 -m venv "$venv"
  "$venv/bin/pip" install --quiet dmgbuild
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
python3 -I scripts/dmg/background.py "$work" "$version"
# One TIFF with both sizes: Finder picks the sharp one on Retina screens.
tiffutil -cathidpicheck "$work/background.png" "$work/background@2x.png" -out "$work/background.tiff" 2>/dev/null

echo "Building $dmg"
rm -f "$dmg" "$dmg.sha256"
"$venv/bin/dmgbuild" -s scripts/dmg/settings.py \
  -D app="$app" -D background="$work/background.tiff" \
  "My Little CRM" "$dmg" >/dev/null

if ! $sign; then
  echo "Built (not signed): $dmg"
  exit 0
fi

echo "Signing"
codesign --timestamp --sign "Developer ID Application" "$dmg"

echo "Notarizing (this waits for Apple)"
xcrun notarytool submit "$dmg" --keychain-profile repasscloud-notary --wait \
  --output-format json > "$work/notary.json" || true
status=$(plutil -extract status raw "$work/notary.json" 2>/dev/null || echo unknown)
if [[ $status != Accepted ]]; then
  id=$(plutil -extract id raw "$work/notary.json" 2>/dev/null || echo "")
  echo "Apple's answer: $status" >&2
  [[ -z $id ]] || xcrun notarytool log "$id" --keychain-profile repasscloud-notary >&2 || true
  fail "notarization failed; the DMG is not ready to share."
fi

echo "Stapling"
xcrun stapler staple -q "$dmg"

echo "Checking"
check=$(spctl --assess --type open --context context:primary-signature --verbose=4 "$dmg" 2>&1) ||
  fail "Gatekeeper rejects the DMG: $check"
grep -q "source=Notarized Developer ID" <<< "$check" || fail "not notarized: $check"

(cd dist/macos && shasum -a 256 "$(basename "$dmg")" > "$(basename "$dmg").sha256")
echo "Ready to share: $dmg and $(basename "$dmg").sha256"
