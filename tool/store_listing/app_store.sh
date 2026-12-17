#!/usr/bin/env zsh
# Makes the App Store screenshots in docs/app-store/ (needs macOS, Xcode and
# Pillow). iPhone and iPad: the real app in temporary simulators, deleted
# afterwards. Mac: the app's widgets rendered by a test.
#   tool/store_listing/app_store.sh            everything
#   tool/store_listing/app_store.sh <folder>   one set, such as iphone-duo-closed
set -euo pipefail
cd "${0:A:h}/../.."

export FLUTTER_ROOT="${FLUTTER_ROOT:-$(cd "$(dirname "$(readlink -f "$(command -v flutter)")")/.." && pwd)}"
bundle=com.repasscloud.mylittlecrm
runtime=$(xcrun simctl list runtimes | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9]+(-[0-9]+)*$' | sort -V | tail -1)
work=$(mktemp -d)
sim=
cleanup() {
  trap - EXIT
  [[ -z $sim ]] || { xcrun simctl shutdown $sim 2>/dev/null || true; xcrun simctl delete $sim; }
  rm -rf "$work"
}

trap cleanup EXIT # even when a step fails
flutter build ios --simulator --debug -t tool/store_listing/app_store_main.dart

only=${1:-}
shoot() { # folder, device type, number of screenshots[, runtime[, display]]
  [[ -z $only || $only == $1 ]] || return 0
  sim=$(xcrun simctl create "store-$1" "com.apple.CoreSimulator.SimDeviceType.$2" "${4:-$runtime}")
  xcrun simctl bootstatus $sim -b >/dev/null
  # Right after booting these can fail (the iPhone Duo's runtime), so retry.
  local try
  for try in {1..10}; do
    xcrun simctl ui $sim appearance light 2>/dev/null &&
      xcrun simctl status_bar $sim override --time 9:41 --batteryState charged \
        --batteryLevel 100 --wifiBars 3 --cellularBars 4 --operatorName '' 2>/dev/null &&
      break
    (( try < 10 )) || { echo "$1: could not set up the simulator"; exit 1; }
    sleep 3
  done
  xcrun simctl install $sim build/ios/iphonesimulator/Runner.app
  local out=docs/app-store/screenshots/$1 log=$work/$1.log
  rm -rf "$out"; mkdir -p "$out"; : > "$log"
  xcrun simctl launch --console-pty $sim $bundle > "$log" 2>&1 &
  local app=$! seen=0 name
  for _ in {1..240}; do
    for name in $(grep -oE 'SHOT [0-9a-z-]+' "$log" | cut -d' ' -f2 | tail -n +$((seen + 1))); do
      xcrun simctl io $sim screenshot --type=png --mask=ignored ${5:+--display=$5} "$out/$name.png" 2>/dev/null
      seen=$((seen + 1))
    done
    grep -q 'SHOTS DONE' "$log" && break
    sleep 0.5
  done
  kill $app 2>/dev/null || true
  [[ $seen == $3 ]] || { echo "$1: only $seen of $3 screenshots"; tail -30 "$log"; exit 1; }
  xcrun simctl shutdown $sim; xcrun simctl delete $sim; sim=
}

shoot iphone-large iPhone-18-Pro-Max 6
shoot iphone-medium iPhone-18-Pro 6
# The iPhone Duo starts closed. It has its own runtime, and two displays: 1 is
# the outer one (1398 x 2034), 3 the inner one.
shoot iphone-duo-closed iPhone-Duo 6 \
  "$(xcrun simctl list runtimes | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+-iPhone19-4$' | sort -V | tail -1)" 1
shoot ipad-13 "$(xcrun simctl list devicetypes | grep 'iPad Pro 13-inch (M5)' | head -1 | sed -E 's/.*SimDeviceType\.([^)]*)\).*/\1/')" 5

if [[ -z $only || $only == mac ]]; then
  flutter test tool/store_listing/app_store_mac_test.dart --update-goldens
  rm -rf docs/app-store/screenshots/mac
  mv tool/store_listing/out/mac docs/app-store/screenshots/mac
  rm -rf tool/store_listing/out
fi

# App Store Connect refuses an alpha channel.
python3 -I - <<'PY'
from pathlib import Path
from PIL import Image
for path in sorted(Path("docs/app-store/screenshots").glob("*/*.png")):
    image = Image.open(path).convert("RGB")
    image.save(path, optimize=True)
    print(path, *image.size)
PY
