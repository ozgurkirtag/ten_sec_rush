set -eu
mkdir -p device
app=com.kirtagapps.tensecrush
collect() {
  adb exec-out screencap -p >device/last.png
  for f in $(adb shell run-as "$app" ls cache | tr -d '\r' | grep '^rush-.*png$'); do
    adb exec-out run-as "$app" cat "cache/$f" >"device/$f"
  done
}
trap collect EXIT
flutter test integration_test/device_test.dart -d emulator-5554 --reporter expanded --no-pub
