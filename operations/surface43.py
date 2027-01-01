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
