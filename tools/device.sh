set -euo pipefail
mkdir -p device
# Capture from the emulator before Flutter removes the integration app.
flutter test integration_test/device_test.dart -d emulator-5554 --dart-define=TEST_ADS=true --reporter expanded --no-pub 2>&1 |
while IFS= read -r line; do
  printf '%s\n' "$line"
  if [[ "$line" =~ RUSH_SCREEN[[:space:]]([a-z-]+) ]]; then
    adb exec-out screencap -p >"device/rush-${BASH_REMATCH[1]}.png"
  fi
done
for scene in blocks tilt home pulse match math orbit memory result-{pulse,match,math,orbit,memory}; do
  test -s "device/rush-$scene.png"
done
