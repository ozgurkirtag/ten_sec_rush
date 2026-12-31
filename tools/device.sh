set -euo pipefail
mkdir -p device
# Capture from the emulator before Flutter removes the integration app.
flutter test integration_test/device_test.dart -d emulator-5554 --dart-define=TEST_ADS=true --reporter expanded --no-pub 2>&1 |
while IFS= read -r line; do
  printf '%s\n' "$line"
  if [[ "$line" =~ SAMPLE[[:space:]](interstitial|rewarded)[[:space:]]shown ]]; then
    kind=${BASH_REMATCH[1]}
    sleep 3
    adb shell dumpsys activity activities > /tmp/foreground
    if grep -E '(topResumedActivity|mResumedActivity).*AdActivity' /tmp/foreground; then
      echo "RUSH_CHECK SDK activity $kind"
      adb exec-out screencap -p > "device/rush-$kind.png"
      if [[ "$kind" == rewarded ]];then sleep 38;else sleep 9;fi
      # Android Back only, never touch ad content or installation links.
      for i in {1..4};do
        adb shell dumpsys activity activities > /tmp/foreground
        grep -E '(topResumedActivity|mResumedActivity).*AdActivity' /tmp/foreground || break
        adb shell input keyevent BACK
        sleep 2
      done
    fi
  fi
  if [[ "$line" =~ RUSH_SCREEN[[:space:]]([a-z-]+) ]]; then
    adb exec-out screencap -p >"device/rush-${BASH_REMATCH[1]}.png"
  fi
done
for scene in interstitial rewarded blocks tilt home pulse match math orbit memory result-{pulse,match,math,orbit,memory}; do
  test -s "device/rush-$scene.png"
done
