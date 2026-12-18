#!/usr/bin/env bash
# Re-sign a release build for one distribution channel.
#
#   scripts/sign-macos.sh <app> developer-id
#   scripts/sign-macos.sh <app> app-store <profile.provisionprofile>
#
# Xcode only ad-hoc signs Release builds, so anyone (and CI) can build without
# certificates. MACOS_SIGN_IDENTITY overrides the identity. See docs/APPLE-RELEASE.md.
set -euo pipefail

app=${1:?usage: sign-macos.sh <app> developer-id|app-store [profile]}
channel=${2:?usage: sign-macos.sh <app> developer-id|app-store [profile]}
team=S4B6L5VAFG
bundle_id=com.repasscloud.mylittlecrm
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { echo "ERROR: $*" >&2; exit 1; }

[[ -d $app ]] || fail "app not found: $app"
[[ $(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist") == "$bundle_id" ]] || fail "unexpected bundle ID"
cp "$root/macos/Runner/Release.entitlements" "$tmp/app.entitlements"
xattr -cr "$app"
rm -f "$app/Contents/embedded.provisionprofile"

case $channel in
  developer-id)
    authority="Developer ID Application"
    ;;
  app-store)
    authority="Apple Distribution"
    profile=${3:?app-store needs a provisioning profile}
    security cms -D -i "$profile" > "$tmp/profile.plist"
    app_id=$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:com.apple.application-identifier' "$tmp/profile.plist")
    [[ $app_id == "$team.$bundle_id" ]] || fail "profile is for $app_id, not $team.$bundle_id"
    cp "$profile" "$app/Contents/embedded.provisionprofile"
    # A downloaded profile keeps its quarantine attribute, which the App Store
    # rejects (ITMS-91109).
    xattr -c "$app/Contents/embedded.provisionprofile"
    /usr/libexec/PlistBuddy \
      -c "Add :com.apple.application-identifier string $team.$bundle_id" \
      -c "Add :com.apple.developer.team-identifier string $team" "$tmp/app.entitlements"
    ;;
  *) fail "unknown channel: $channel" ;;
esac
identity=${MACOS_SIGN_IDENTITY:-$authority}

# Inside out: nested code first, then the app that seals it.
for item in "$app"/Contents/Frameworks/*.framework "$app"/Contents/Frameworks/*.dylib; do
  [[ -e $item ]] || continue
  codesign --force --timestamp --options runtime --sign "$identity" "$item"
done
codesign --force --timestamp --options runtime \
  --entitlements "$tmp/app.entitlements" --sign "$identity" "$app"

codesign --verify --deep --strict --verbose=1 "$app"
info=$(codesign -dvvv "$app" 2>&1)
grep -q "^Authority=$authority" <<< "$info" || fail "not signed with $authority"
grep -q "^TeamIdentifier=$team$" <<< "$info" || fail "not signed by team $team"
grep -q 'flags=.*runtime' <<< "$info" || fail "hardened runtime missing"
grep -q '^Timestamp=' <<< "$info" || fail "secure timestamp missing"
ents=$(codesign -d --entitlements - --xml "$app" 2>/dev/null)
grep -q 'com.apple.security.app-sandbox' <<< "$ents" || fail "sandbox entitlement missing"
if grep -q 'get-task-allow' <<< "$ents"; then fail "get-task-allow must not be present"; fi
[[ $(lipo -archs "$app/Contents/MacOS/My Little CRM") == arm64 ]] || fail "app is not arm64 only"
if xattr -r "$app" | grep -q com.apple.quarantine; then fail "quarantine attribute left in the app"; fi
echo "OK: signed for $channel: $app"
