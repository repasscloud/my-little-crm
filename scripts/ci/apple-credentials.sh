#!/usr/bin/env bash
# Set up Apple credentials on a CI runner from the environment; --remove undoes it.
#
#   P12_1_BASE64/P12_1_PASSWORD, P12_2_BASE64/P12_2_PASSWORD  -> temporary keychain
#   API_KEY_BASE64 + API_KEY_ID                               -> $RUNNER_TEMP/apple/AuthKey_<id>.p8
set -euo pipefail

: "${RUNNER_TEMP:?only for GitHub Actions runners}"
dir="$RUNNER_TEMP/apple"
keychain="$dir/signing.keychain-db"

if [[ ${1:-} == --remove ]]; then
  security delete-keychain "$keychain" 2>/dev/null || true
  rm -rf "$dir"
  exit 0
fi

umask 077
mkdir -p "$dir"

if [[ -n ${API_KEY_ID:-} ]]; then
  [[ -n ${API_KEY_BASE64:-} && -n ${API_ISSUER_ID:-} ]] \
    || { echo "::error::set APPLE_API_KEY_P8_BASE64 and APPLE_API_ISSUER_ID"; exit 1; }
  base64 --decode <<< "$API_KEY_BASE64" > "$dir/AuthKey_$API_KEY_ID.p8"
elif [[ -z ${P12_1_BASE64:-} ]]; then
  echo "::error::Apple secrets are missing from the apple-release environment (docs/APPLE-SETUP.md)"; exit 1
fi

if [[ -n ${P12_1_BASE64:-} ]]; then
  pass=$(openssl rand -hex 24)
  security create-keychain -p "$pass" "$keychain"
  security set-keychain-settings -lut 3600 "$keychain"
  security unlock-keychain -p "$pass" "$keychain"
  for n in 1 2; do
    data="P12_${n}_BASE64"; secret="P12_${n}_PASSWORD"
    [[ -n ${!data:-} ]] || continue
    [[ -n ${!secret:-} ]] || { echo "::error::certificate $n has no password secret"; exit 1; }
    base64 --decode <<< "${!data}" > "$dir/$n.p12"
    security import "$dir/$n.p12" -f pkcs12 -k "$keychain" -P "${!secret}" \
      -T /usr/bin/codesign -T /usr/bin/productbuild -T /usr/bin/security
    rm -f "$dir/$n.p12"
  done
  security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$pass" "$keychain" >/dev/null
  security list-keychains -d user -s "$keychain" login.keychain-db
  security find-identity -v "$keychain"
fi
