#!/usr/bin/env zsh
# Records the App Store app preview video: the real app with sample data in a
# temporary iPhone simulator (deleted afterwards), walked through by
# app_preview_main.dart. Needs macOS, Xcode and ffmpeg.
#   tool/store_listing/app_preview.sh
# Writes docs/app-store/previews/iphone-medium.mp4: 886 x 1920, H.264, 30 fps,
# 15 to 30 seconds, with a silent stereo track, as Apple asks.
set -euo pipefail
cd "${0:A:h}/../.."

export FLUTTER_ROOT="${FLUTTER_ROOT:-$(cd "$(dirname "$(readlink -f "$(command -v flutter)")")/.." && pwd)}"
bundle=com.repasscloud.mylittlecrm
runtime=$(xcrun simctl list runtimes | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9]+(-[0-9]+)*$' | sort -V | tail -1)
work=$(mktemp -d)
sim= recorder=
cleanup() {
  trap - EXIT
  [[ -z $recorder ]] || kill -INT $recorder 2>/dev/null || true
  [[ -z $sim ]] || { xcrun simctl shutdown $sim 2>/dev/null || true; xcrun simctl delete $sim; }
  rm -rf "$work"
}
trap cleanup EXIT # even when a step fails

flutter build ios --simulator --debug -t tool/store_listing/app_preview_main.dart

sim=$(xcrun simctl create store-preview com.apple.CoreSimulator.SimDeviceType.iPhone-18-Pro "$runtime")
xcrun simctl bootstatus $sim -b >/dev/null
for try in {1..10}; do
  xcrun simctl ui $sim appearance light 2>/dev/null &&
    xcrun simctl status_bar $sim override --time 9:41 --batteryState charged \
      --batteryLevel 100 --wifiBars 3 --cellularBars 4 --operatorName '' 2>/dev/null &&
    break
  (( try < 10 )) || { echo "could not set up the simulator"; exit 1; }
  sleep 3
done
xcrun simctl install $sim build/ios/iphonesimulator/Runner.app

log=$work/app.log; : > "$log"
xcrun simctl launch --console-pty $sim $bundle > "$log" 2>&1 &
app=$!
for _ in {1..120}; do grep -q 'VIDEO READY' "$log" && break; sleep 0.5; done
grep -q 'VIDEO READY' "$log" || { echo "the app did not start"; tail -30 "$log"; exit 1; }
xcrun simctl io $sim recordVideo --codec=h264 --force "$work/raw.mov" 2>/dev/null &
recorder=$!
for _ in {1..240}; do grep -q 'VIDEO DONE' "$log" && break; sleep 0.25; done
grep -q 'VIDEO DONE' "$log" || { echo "the walkthrough did not finish"; tail -30 "$log"; exit 1; }
kill -INT $recorder; wait $recorder || true; recorder=
kill $app 2>/dev/null || true

out=docs/app-store/previews; mkdir -p $out
# The simulator's 1206 x 2622 is a touch taller than 886 x 1920: fit the
# width and trim 3 px from the top and bottom.
ffmpeg -v error -y -i "$work/raw.mov" -f lavfi -i anullsrc=channel_layout=stereo:sample_rate=48000 \
  -vf "fps=30,scale=886:-2:flags=lanczos,crop=886:1920,format=yuv420p" \
  -c:v libx264 -profile:v high -level 4.0 -b:v 10M -maxrate 12M -bufsize 20M \
  -c:a aac -b:a 256k -shortest -t 30 -movflags +faststart "$out/iphone-medium.mp4"
seconds=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$out/iphone-medium.mp4")
echo "$out/iphone-medium.mp4: ${seconds}s"
(( seconds >= 15 && seconds <= 30 )) || { echo "Apple wants 15 to 30 seconds"; exit 1; }
