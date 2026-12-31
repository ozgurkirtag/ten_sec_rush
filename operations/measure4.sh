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
) || return 1
  adb shell input tap $xy
  sleep 2
}
v=$1
pkg=com.kirtagapps.tensecrush
home(){
  adb shell am force-stop "$pkg"
  adb shell am start -W -n "$pkg/.MainActivity"
  sleep 6
}
measure(){
  echo "PROBE $v $1"
  adb shell dumpsys SurfaceFlinger --latency-clear >/dev/null
  adb shell cat /proc/uptime >/tmp/start39
  case "$1" in
    tilt*) adb shell input touchscreen swipe 480 1050 640 480 3200; sleep 1;;
    orbit) sleep 4;;
    blocks) for i in {1..6};do tap_no_wait Left; tap_no_wait Right;done;;
  esac
  adb shell dumpsys SurfaceFlinger --list > /tmp/layers39
  python3 operations/surface43.py
  adb exec-out screencap -p >"evidence/$1-$v.png"
}
tap_label 'Block Rush'
tap_label Start
adb shell uiautomator dump /sdcard/window.xml
adb exec-out cat /sdcard/window.xml >/tmp/current.xml
python3 - <<'PY'
import re,xml.etree.ElementTree as ET
for n in ET.parse('/tmp/current.xml').iter('node'):
    for key in ['Left','Right']:
        if key in n.get('content-desc','').splitlines():
            x,y,u,v=map(int,re.findall(r'\d+',n.get('bounds')))
            open('/tmp/'+key,'w').write(str((x+u)//2)+' '+str((y+v)//2))
PY
tap_no_wait(){ adb shell input tap $(cat "/tmp/$1"); }
if [[ -s /tmp/Left && -s /tmp/Right ]];then measure blocks;fi
home
tap_label 'Tilt Ball'
tap_label Start
measure tilt
home
tap_label 'Challenge'
tap_label 'Orbit' || { echo 'Orbit sampling unavailable'; exit 0; }
tap_label 'Start' || { echo 'Orbit button unavailable'; exit 0; }
sleep 1.5
measure orbit
