set -euo pipefail
mkdir -p device
# Capture sample display separately. adb must not consume the test output pipe.
log=$(mktemp)
trap 'rm -f "$log"' EXIT
flutter test integration_test/reward_device_test.dart -d emulator-5554 --dart-define=TEST_ADS=true --reporter expanded --no-pub 2>&1 |
tee "$log" |
while IFS= read -r line; do
  printf '%s\n' "$line"
  if [[ "$line" == *"SAMPLE rewarded shown"* ]]; then
    adb exec-out screencap -p </dev/null >device/sample.png
  fi
done
grep -F 'SAMPLE earned' "$log"
grep -F 'RUSH_CHECK rewarded before=0 after=1 persisted=1' "$log"
grep -F 'All tests passed' "$log"
