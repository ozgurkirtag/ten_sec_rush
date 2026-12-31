#!/bin/bash
set -eu
tap_label() {
  adb shell uiautomator dump /sdcard/window.xml
  adb exec-out cat /sdcard/window.xml >/tmp/current.xml
  xy=$(python3 - "$1" <<'END'
import re, sys,xml.etree.ElementTree as ET
for n in ET.parse('/tmp/current.xml').iter('node'):
    if sys.argv[1] in n.get('content-desc','').splitlines()[0:1] or n.get('content-desc','').startswith(sys.argv[1]) or sys.argv[1] in n.get('content-desc','').splitlines():
        x,y,u,v=map(int,re.findall(r'\d+',n.get('bounds')))
        print((x+u)//2,(y+v)//2)
        break
else:sys.exit(1)
END
)
  adb shell input tap $xy
  sleep 2
}
tap_label 'Block Rush'
tap_label Start
adb exec-out screencap -p >evidence/blocks.png
adb shell am force-stop com.kirtagapps.tensecrush
adb shell am start -W -n com.kirtagapps.tensecrush/.MainActivity
sleep 6
tap_label 'Tilt Ball'
tap_label Start
adb shell dumpsys SurfaceFlinger --latency-clear >/dev/null
adb shell cat /proc/uptime >/tmp/start39
adb shell input touchscreen swipe 480 1050 640 480 3200
sleep 1
adb shell dumpsys SurfaceFlinger --list > /tmp/layers39
python3 - <<'PY'
import statistics, subprocess,shlex
start=int(float(open('/tmp/start39').read().split()[0])*1e9)
for name in open('/tmp/layers39'):
    if 'SurfaceView' not in name or 'com.kirtagapps.tensecrush' not in name: continue
    rows=subprocess.check_output(['adb','shell','dumpsys SurfaceFlinger --latency '+shlex.quote(name.strip())],text=True)
    timestamps=[]
    for row in rows.splitlines()[1:]:
        v=row.split()
        if len(v)==3 and v[1].isdigit() and start<int(v[1])<start+6500000000:timestamps.append(int(v[1]))
    gaps=[(b-a)/1e6 for a,b in zip(timestamps,timestamps[1:]) if b>a]
    if len(gaps)>10:
        print('RUSH4 Active seconds',round(sum(gaps)/1000,3),'median ms',round(statistics.median(gaps),2))
        print('RUSH4 SurfaceView frame intervals',len(gaps),'mean FPS',round(1000/statistics.mean(gaps),1),'p95 ms',round(statistics.quantiles(gaps,n=100)[94],2))
        break
else:
    print('RUSH4 frame sampling unavailable')
PY
adb exec-out screencap -p >evidence/tilt.png
