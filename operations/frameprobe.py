"""Run against disposable offline API 34 emulator with synthetic app data only."""
import subprocess as sp, re, sys, time, statistics as st, xml.etree.ElementTree as ET
pkg='com.kirtagapps.tensecrush'
def adb(*args):
    return sp.check_output(['adb','shell',*map(str,args)],text=True,timeout=30).strip()
def xml():
    adb('uiautomator dump /sdcard/window.xml >/dev/null')
    return ET.fromstring(adb('cat /sdcard/window.xml'))
def select(root,label):
    for node in root.iter('node'):
        name=node.get('content-desc','')+node.get('text','')
        if label.casefold() not in name.casefold(): continue
        x,y,r,b=map(int,re.findall(r'\d+',node.get('bounds')))
        if r>x and b>y:
            return ((x+r)//2,(y+b)//2)
    raise ValueError((label,[n.get('content-desc') for n in root.iter('node')]))
def tap(pos):
    adb('input tap',*pos)
def home():
    adb('am start -S -W -n '+pkg+'/.MainActivity')
    time.sleep(5)
    for attempt in range(4):
        root=xml()
        if 'RUSH' in ET.tostring(root, encoding='unicode'):return root
        time.sleep(2)
    raise ValueError('Home not ready')
def sample(mode,pos):
    tap(pos)
    time.sleep(4.0 if mode=='Classic' else 3.0)
    layer=next(v for v in adb('dumpsys SurfaceFlinger --list').splitlines() if 'SurfaceView' in v and pkg in v)
    adb('dumpsys SurfaceFlinger --latency-clear')
    ticks=set()
    base=time.monotonic()
    for i in range(3):
        time.sleep(max(0,base+1.7*(i+1)-time.monotonic()))
        rows=adb("dumpsys SurfaceFlinger --latency '"+layer+"'").splitlines()
        for line in rows[1:]:
            vals=line.split()
            if len(vals)==3 and 0<int(vals[1])<2**62:ticks.add(int(vals[1]))
    ts=sorted(ticks)
    gaps=[(b-a)/1e6 for a,b in zip(ts,ts[1:])]
    print('SAMPLE',sys.argv[1],mode,len(gaps),round(sum(gaps)/1000,2),round(1000/st.mean(gaps),2),round(st.median(gaps),2),round(st.quantiles(gaps,n=100)[94],2),flush=True)
    sp.run(['adb','exec-out','screencap','-p'],stdout=open('evidence/'+mode+sys.argv[1]+'.png','wb'),check=True)
root=home()
coords={k:select(root,k) for k in ['RUSH','Chaos','Ghost','Daily','Classic']}
# Same warmup and passive rendering load. No human taps, scores or ads.
tap(coords['RUSH']);time.sleep(5)
for mode in ['RUSH','Chaos','Ghost','Daily','Classic']:
    root=home()
    if mode=='Classic':
        tap(select(root,mode));time.sleep(1);pos=select(xml(),'Flash')
    else:pos=select(root,mode)
    sample(mode,pos)
