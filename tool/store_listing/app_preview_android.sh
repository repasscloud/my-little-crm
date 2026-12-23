#!/usr/bin/env zsh
# Records the app on Android for the Google Play and YouTube video: the real app
# with sample data in a temporary emulator (deleted afterwards), walked through
# by app_preview_main.dart. Needs the Android SDK with an android-35 google_apis
# image, and ffmpeg.
#   tool/store_listing/app_preview_android.sh
# Writes docs/play-store/previews/android-phone.mp4 (1080 x 2400, 30 fps, silent)
# and prints when each part starts, for the cuts in youtube.py.
set -euo pipefail
cd "${0:A:h}/../.."

sdk=${ANDROID_HOME:-$HOME/Library/Android/sdk}
image=system-images/android-35/google_apis/arm64-v8a
bundle=com.repasscloud.mylittlecrm
port=5682 serial=emulator-5682
work=$(mktemp -d)
emulator=
adb() { "$sdk/platform-tools/adb" -s $serial "$@"; }
cleanup() {
  trap - EXIT
  if [[ -n $emulator ]]; then
    adb emu kill >/dev/null 2>&1 || true
    wait $emulator 2>/dev/null || true
  fi
  rm -rf "$work"
}
trap cleanup EXIT # even when a step fails

[[ -d $sdk/$image ]] || { echo "install the emulator image: ${image//\//;}"; exit 1; }
# Profile mode, so it moves as smoothly as the real app.
flutter build apk --profile --target-platform android-arm64 -t tool/store_listing/app_preview_main.dart

# An emulator of our own, outside ~/.android/avd.
export ANDROID_AVD_HOME=$work/avd
mkdir -p "$ANDROID_AVD_HOME/preview.avd"
print "avd.ini.encoding=UTF-8\npath=$ANDROID_AVD_HOME/preview.avd\ntarget=android-35" > "$ANDROID_AVD_HOME/preview.ini"
cat > "$ANDROID_AVD_HOME/preview.avd/config.ini" <<INI
AvdId=preview
PlayStore.enabled=false
abi.type=arm64-v8a
avd.ini.encoding=UTF-8
disk.dataPartition.size=4G
hw.cpu.arch=arm64
hw.cpu.ncore=4
hw.gpu.enabled=yes
hw.gpu.mode=host
hw.keyboard=no
hw.lcd.density=420
hw.lcd.height=2400
hw.lcd.width=1080
hw.ramSize=4096
image.sysdir.1=$image/
tag.id=google_apis
INI
"$sdk/emulator/emulator" -avd preview -port $port -no-window -no-audio -no-snapshot -no-boot-anim > "$work/emulator.log" 2>&1 &
emulator=$!
for _ in {1..90}; do [[ $(adb shell getprop sys.boot_completed 2>/dev/null) == 1* ]] && break; sleep 2; done
[[ $(adb shell getprop sys.boot_completed) == 1* ]] || { tail -20 "$work/emulator.log"; exit 1; }
sleep 10 # let the first-boot work settle

adb shell cmd overlay enable com.android.internal.systemui.navbar.gestural >/dev/null 2>&1 || true
adb shell settings put secure show_ime_with_hard_keyboard 1
adb shell settings put secure stylus_handwriting_enabled 0
adb shell cmd uimode night no >/dev/null
adb shell settings put global sysui_demo_allowed 1
demo() { adb shell am broadcast -a com.android.systemui.demo -e command "$@" >/dev/null; }
demo enter
demo clock -e hhmm 1000
demo battery -e level 100 -e plugged false
demo network -e wifi show -e level 4 -e fully true
demo network -e mobile hide
demo notifications -e visible false

adb install -r build/app/outputs/flutter-apk/app-profile.apk >/dev/null
adb logcat -c
adb shell am start -W -n $bundle/.MainActivity >/dev/null
seen() { adb logcat -d -v epoch -s flutter:I | grep -q "$1"; }
for _ in {1..120}; do seen 'VIDEO READY' && break; sleep 0.25; done
seen 'VIDEO READY' || { echo "the app did not start"; adb logcat -d | tail -40; exit 1; }
adb shell 'date +%s.%N; exec screenrecord --bit-rate 24000000 --time-limit 60 /sdcard/preview.mp4' > "$work/started" &
recorder=$!
for _ in {1..240}; do seen 'VIDEO DONE' && break; sleep 0.25; done
seen 'VIDEO DONE' || { echo "the walkthrough did not finish"; adb logcat -d -s flutter | tail -30; exit 1; }
adb shell pkill -INT screenrecord; wait $recorder || true
sleep 1
adb pull /sdcard/preview.mp4 "$work/raw.mp4" >/dev/null

out=docs/play-store/previews; mkdir -p $out
ffmpeg -v error -y -i "$work/raw.mp4" -an -vf "fps=30,format=yuv420p" -c:v libx264 -preset slow -crf 18 \
  -movflags +faststart $out/android-phone.mp4
began=$(head -1 "$work/started")
adb logcat -d -v epoch -s flutter:I | awk -v t="$began" '/VIDEO/ {printf "%6.2f  %s\n", $1 - t, substr($0, index($0, "VIDEO"))}'
echo "$out/android-phone.mp4: $(ffprobe -v error -show_entries format=duration -of csv=p=0 $out/android-phone.mp4)s"
