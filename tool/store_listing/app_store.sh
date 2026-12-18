#!/usr/bin/env zsh
# Makes the App Store screenshots in docs/app-store/ (needs macOS, Xcode and
# Pillow). iPhone and iPad: the real app in temporary simulators, deleted
# afterwards. Mac: the app's widgets rendered by a test.
#   tool/store_listing/app_store.sh            everything
#   tool/store_listing/app_store.sh <folder>   one set, such as iphone-medium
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
only=${1:-}
[[ $only == mac ]] ||
  flutter build ios --simulator --debug -t tool/store_listing/app_store_main.dart

# The App Store's language for each of the app's: the file name's tag.
typeset -A locales=(en en_US de de_DE es es_ES fr fr_FR it it_IT ko ko_KR pt-BR pt_BR)
langs=(en de es fr it ko pt-BR)

# One set of screenshots: model (the folder too), device type, number per
# language, runtime, display, then the languages. Files are named
# {number}-{model}-{language}-{screen}.png.
shoot() {
  local model=$1 type=$2 count=$3 rt=${4:-$runtime} display=${5:-}
  shift 5; local -a want=("$@")
  [[ -z $only || $only == $model ]] || return 0
  sim=$(xcrun simctl create "store-$model" "com.apple.CoreSimulator.SimDeviceType.$type" "$rt")
  xcrun simctl bootstatus $sim -b >/dev/null
  # Right after booting these can fail (the iPhone Duo's runtime), so retry.
  local try
  for try in {1..10}; do
    xcrun simctl ui $sim appearance light 2>/dev/null &&
      xcrun simctl status_bar $sim override --time 9:41 --batteryState charged \
        --batteryLevel 100 --wifiBars 3 --cellularBars 4 --operatorName '' 2>/dev/null &&
      break
    (( try < 10 )) || { echo "$model: could not set up the simulator"; exit 1; }
    sleep 3
  done
  local out=docs/app-store/screenshots/$model lang
  rm -rf "$out"; mkdir -p "$out"
  for lang in $want; do
    # A fresh install each time, so nothing carries over between languages.
    xcrun simctl uninstall $sim $bundle 2>/dev/null || true
    xcrun simctl install $sim build/ios/iphonesimulator/Runner.app
    local log=$work/$model-$lang.log; : > "$log"
    xcrun simctl launch --console-pty $sim $bundle \
      -AppleLanguages "($lang)" -AppleLocale ${locales[$lang]} > "$log" 2>&1 &
    local app=$! seen=0 name
    for _ in {1..240}; do
      for name in $(grep -oE 'SHOT [0-9a-z-]+' "$log" | cut -d' ' -f2 | tail -n +$((seen + 1))); do
        xcrun simctl io $sim screenshot --type=png --mask=ignored ${display:+--display=$display} \
          "$out/${name%%-*}-$model-$lang-${name#*-}.png" 2>/dev/null
        seen=$((seen + 1))
      done
      grep -q 'SHOTS DONE' "$log" && break
      sleep 0.5
    done
    kill $app 2>/dev/null || true
    xcrun simctl terminate $sim $bundle 2>/dev/null || true
    [[ $seen == $count ]] || { echo "$model $lang: only $seen of $count screenshots"; tail -30 "$log"; exit 1; }
    echo "$model $lang: $seen screenshots"
  done
  xcrun simctl shutdown $sim; xcrun simctl delete $sim; sim=
}

duo=$(xcrun simctl list runtimes | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+-iPhone19-4$' | sort -V | tail -1)
ipad=$(xcrun simctl list devicetypes | grep 'iPad Pro 13-inch (M5)' | head -1 | sed -E 's/.*SimDeviceType\.([^)]*)\).*/\1/')
shoot iphone-large iPhone-18-Pro-Max 6 "$runtime" '' en
shoot iphone-medium iPhone-18-Pro 6 "$runtime" '' $langs
# The iPhone Duo starts closed. It has its own runtime, and two displays: 1 is
# the outer one (1398 x 2034), 3 the inner one.
shoot iphone-duo-closed iPhone-Duo 6 "$duo" 1 en
shoot ipad-13 "$ipad" 5 "$runtime" '' $langs

if [[ -z $only || $only == mac ]]; then
  # Korean has a run of its own, in the Mac's Korean font.
  flutter test tool/store_listing/app_store_mac_test.dart --update-goldens
  flutter test tool/store_listing/app_store_mac_test.dart --update-goldens --dart-define=KOREAN=true
  out=docs/app-store/screenshots/mac
  rm -rf $out; mkdir -p $out
  for f in tool/store_listing/out/mac/*/*.png; do
    n=${f:t}; lang=${f:h:t}
    mv "$f" "$out/${n%%-*}-mac-$lang-${n#*-}"
  done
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
