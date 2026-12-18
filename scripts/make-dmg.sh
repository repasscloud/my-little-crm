#!/usr/bin/env bash
# Put the signed, notarized app in a DMG with a laid-out window: a white
# background, big icons, an arrow to Applications and the RePass Cloud logo.
# The mounted disk shows the app's icon.
#
#   scripts/make-dmg.sh
#
# Run after scripts/build-macos.sh. Writes dist/macos/my-little-crm-<version>-macos.dmg
# and prints its path; then sign, notarize and staple it (docs/APPLE-RELEASE.md).
# Needs Pillow; dmgbuild is installed into build/dmg-venv on first use.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
app="dist/macos/My Little CRM.app"
version=$(sed -nE 's/^version: *([0-9.]+).*/\1/p' pubspec.yaml)
dmg="dist/macos/my-little-crm-$version-macos.dmg"
[[ -d $app ]] || { echo "ERROR: $app not found; run scripts/build-macos.sh first." >&2; exit 1; }

venv=build/dmg-venv
if [[ ! -x $venv/bin/dmgbuild ]]; then
  python3 -m venv "$venv" >&2
  "$venv/bin/pip" install --quiet dmgbuild >&2
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
python3 -I scripts/dmg/background.py "$work" "$version"
# One TIFF with both sizes: Finder picks the sharp one on Retina screens.
tiffutil -cathidpicheck "$work/background.png" "$work/background@2x.png" -out "$work/background.tiff" 2>/dev/null

rm -f "$dmg"
"$venv/bin/dmgbuild" -s scripts/dmg/settings.py \
  -D app="$app" -D background="$work/background.tiff" \
  "My Little CRM" "$dmg" >/dev/null
echo "$dmg"
