#!/usr/bin/env bash
set -euo pipefail
export PATH="$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
mkdir -p evidence
export ANDROID_USER_HOME="$HOME/.android" ANDROID_AVD_HOME="$HOME/.android/avd" ANDROID_EMULATOR_HOME="$HOME/.android"
mkdir -p "$ANDROID_AVD_HOME"
sudo chmod 666 /dev/kvm
img='system-images;android-34;default;x86_64'
sdkmanager "emulator" "$img" > /tmp/sdk.log || { tail /tmp/sdk.log; exit 1; }
echo no | avdmanager create avd -n mo -k "$img" -d pixel_5 --force
if [[ ! -f "$ANDROID_AVD_HOME/mo.ini" ]]; then
  src=$(find "$HOME" -name mo.ini -print -quit)
  if [[ -n "$src" ]]; then cp "$src" "$ANDROID_AVD_HOME/mo.ini"; else find "$HOME" -name mo.avd; exit 1; fi
fi
emulator -list-avds
set -x
emulator @mo -no-window -no-audio -no-boot-anim -gpu swiftshader_indirect -no-snapshot -camera-back none -camera-front none > /tmp/emu.log 2>&1 &
emu=$!
trap 'adb emu kill || true' EXIT
for i in {1..120}; do
  kill -0 "$emu" || { tail -20 /tmp/emu.log; exit 1; }
  if [[ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == 1 ]]; then break; fi
  sleep 3
done
adb root
adb wait-for-device
adb shell input keyevent 82
adb shell svc wifi disable
adb shell svc data disable
adb shell cmd connectivity airplane-mode enable
sleep 3
adb shell cmd connectivity airplane-mode | grep enabled
pkg=com.kirtagapps.tensecrush
prefs=/data/data/$pkg/shared_prefs/FlutterSharedPreferences.xml
adb logcat -c
check() {
  adb shell dumpsys package "$pkg" > /tmp/package
  grep "versionCode=$2 " /tmp/package


  adb shell am start -S -W -n "$pkg/.MainActivity"
  sleep 13
  adb exec-out screencap -p > "evidence/$1.png"
  adb shell pidof "$pkg"
  adb shell dumpsys activity activities > /tmp/ui
  grep -Ei '(topResumedActivity|mResumedActivity).*com.kirtagapps.tensecrush' /tmp/ui
  adb shell uiautomator dump /sdcard/window.xml
  adb exec-out cat /sdcard/window.xml > /tmp/window.xml
  grep -Eq "10 SEC RUSH|RUSH|Best|Rekor" /tmp/window.xml
  echo "Foreground and rendered $1"
}
for code in 38 41; do
if [[ $code == 38 ]]; then adb install old.apk; else adb install recent.apk; fi
check "baseline-$code" "$code"
adb shell am force-stop "$pkg"
adb shell mkdir -p "$(dirname "$prefs")"
adb shell "cat > $prefs" <<'XML'
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
<boolean name="flutter.intro" value="true" />
<long name="flutter.best.pulse" value="213" />
<long name="flutter.xp" value="147" />
</map>
XML
adb shell "chown \$(stat -c %u /data/data/$pkg) $prefs $(dirname "$prefs"); restorecon $prefs"
adb install -r new.apk
check "upgraded-$code" "${2:-38}"
adb exec-out cat "$prefs" > /tmp/prefs
grep -q 'flutter.best.pulse.*213' /tmp/prefs
grep -q 'flutter.xp.*147' /tmp/prefs
echo 'Upgrade data OK'
if [[ "${2:-38}" == 39 || "${2:-38}" == 40 || "${2:-38}" == 41 ]]; then bash operations/measure39.sh || echo 'RUSH39 frame sampling unavailable'; fi
adb uninstall "$pkg"
done
adb install new.apk
check clean "${2:-38}"
check restart "${2:-38}"
# Network enabled only after older, production-ad builds have been removed.
if [[ "$2" == 42 ]]; then
 adb shell cmd connectivity airplane-mode disable
 adb shell svc wifi enable
 adb shell svc data enable
 sleep 5
 check sample "$2"
 adb logcat -d | grep 'RushAds' | tail -10 || true
 bash operations/measure4.sh || echo 'Sample unavailable'
fi
adb logcat -d -b crash > /tmp/crashes
if grep -q "$pkg" /tmp/crashes; then exit 1; fi
