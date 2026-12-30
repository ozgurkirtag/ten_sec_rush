#!/usr/bin/env bash
# Only a fresh offline CI emulator, with the upgraded fixture already on Home.
set -euo pipefail
read -r x y < <(python3 - <<'PY'
import re, xml.etree.ElementTree as ET
for n in ET.parse('/tmp/window.xml').iter('node'):
    if "RUSH" in (n.get('content-desc','') + n.get('text','')):
        x,y,u,v=map(int,re.findall(r'\d+',n.get('bounds')))
        if u>x and v>y:
            print((x+u)//2,(y+v)//2)
            break
PY
)
adb shell input tap "$x" "$y"
sleep 3
adb exec-out screencap -p >evidence/rush39.png
adb shell dumpsys SurfaceFlinger --list > /tmp/layers39
python3 - <<'PY'
import statistics, subprocess,shlex
for name in open('/tmp/layers39'):
    if 'SurfaceView' not in name or 'com.kirtagapps.tensecrush' not in name: continue
    rows=subprocess.check_output(['adb','shell','dumpsys SurfaceFlinger --latency '+shlex.quote(name.strip())],text=True)
    timestamps=[]
    for row in rows.splitlines()[1:]:
        v=row.split()
        if len(v)==3 and v[1].isdigit() and 0<int(v[1])<2**62:timestamps.append(int(v[1]))
    gaps=[(b-a)/1e6 for a,b in zip(timestamps,timestamps[1:]) if b>a]
    if len(gaps)>30:
        print('RUSH39 SurfaceView frame intervals',len(gaps),'mean FPS',round(1000/statistics.mean(gaps),1),'p95 ms',round(statistics.quantiles(gaps,n=100)[94],2))
        break
else:
    print('RUSH39 frame sampling unavailable')
PY
