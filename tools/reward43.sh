set -euo pipefail
mkdir -p device
flutter test integration_test/reward_device_test.dart -d emulator-5554 --dart-define=TEST_ADS=true --reporter expanded --no-pub 2>&1 |
while IFS= read -r line;do
  printf '%s\n' "$line"
  if [[ "$line" == *"SAMPLE rewarded shown"* ]];then
    sleep 4
    adb exec-out screencap -p >device/sample.png
    sleep 39
    for n in {1..5};do
      adb shell dumpsys activity activities >/tmp/ad
      grep -E '(topResumedActivity|mResumedActivity).*com.kirtagapps.tensecrush/com.google.android.gms.ads.AdActivity' /tmp/ad || break
      adb exec-out screencap -p >device/after-$n.png
      adb shell uiautomator dump /sdcard/ad.xml || continue
      adb exec-out cat /sdcard/ad.xml >/tmp/ad.xml
      # Only dismiss the SDK's small, explicitly labelled close control. Never tap creative content.
      if xy=$(python3 - <<'PY'
import re,xml.etree.ElementTree as E
for node in E.parse('/tmp/ad.xml').iter('node'):
 a=node.attrib
 if a.get("text") or a.get("content-desc"): print("Sample UI",a.get("class"),(a.get("content-desc") or a.get("text"))[:58],a.get("bounds"),file=__import__("sys").stderr)
 if a.get('content-desc','').lower() not in ('close','close ad','close video','close button','close advertisement','dismiss ad') or a.get('clickable')!='true':continue
 x,y,r,b=map(int,re.findall('[0-9]+',a['bounds']))
 if 0<r-x<230 and 0<b-y<230 and b<400:
  print((r+x)//2,(b+y)//2);break
else:raise SystemExit(1)
PY
);then adb shell input tap $xy;else adb shell input keyevent BACK;fi
      sleep 4
    done
  fi
done
