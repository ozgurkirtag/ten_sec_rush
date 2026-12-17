"""Version-pinned, no listing or testing track mutations."""
import hashlib,os,json,re,zipfile
from pathlib import Path
from urllib.request import Request,urlopen
from play import PACKAGE,call

def states(package):
    req=Request(f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{package}/tracks/production/releases",headers={"Authorization":"Bearer "+os.environ["PLAY_TOKEN"]})
    with urlopen(req,timeout=45) as r:
        rows=[(x['releaseLifecycleState'].removeprefix('RELEASE_LIFECYCLE_STATE_'),[int(a['versionCode']) for a in x.get('activeArtifacts',[])]) for x in json.load(r)['releases']]
    print('CHECK',package,rows,flush=True)
    return rows

for package in ['com.kirtagapps.maassayaci2','com.kirtagapps.muslimone']:
    try: states(package)
    except Exception as err: print('CHECK read status failed',package,type(err).__name__)
current=states(PACKAGE)
if os.environ.get('SUBMIT')!='true':quit()
if current!=[('PUBLISHED',[36])]:raise ValueError('Expected only live 36')
bundle=Path('signed/app-release.aab')
digest='183550c8c38121880a0d9fbe4829e7fcd4300840d0cff16d7378d41bce0f9adc'
assert hashlib.sha256(bundle.read_bytes()).hexdigest()==digest
with zipfile.ZipFile(bundle) as a:
    detected=set()
    for f in a.namelist():
        blob=a.read(f)
        for buf in (blob,blob.replace(b'\x00',b'')):
            if b'3940256099942544' in buf: raise ValueError('Demo publisher ID in '+f)
            # UMP 4.0.0 zzco/zzp contain a literal null app ID. Never allow it in manifest or Dart.
            ids=set(re.findall(rb'ca-app-pub-\d{16}[/~]\d{10}',buf))
            blank=b'ca-app-pub-0000000000000000~0000000000'
            if blank in ids:
                assert re.fullmatch(r'base/dex/classes[0-9]*[.]dex',f)
                print('CHECK UMP placeholder in',f)
                ids.remove(blank)
            detected.update(ids)
    print('CHECK',detected)
    assert detected=={('ca-app-pub-7094485651472008'+x).encode() for x in ['~6664355549','/6547815794','/3454748591','/8392370188']}
    manifest=a.read('base/manifest/AndroidManifest.xml')
    assert b"ca-app-pub-7094485651472008~6664355549" in manifest and PACKAGE.encode() in manifest and b'2.0.1' in manifest and b'ACCESS_FINE_LOCATION' not in manifest
edit='/'+call('', 'POST',{})['id']
committed=False
try:
    track=edit+'/tracks/production'
    previous=call(track)['releases']
    assert len(previous)==1 and previous[0]['versionCodes']==['36'] and previous[0]['status']=='completed'
    uploaded=call(edit+'/bundles?uploadType=media','POST',bundle.read_bytes(),True)
    assert int(uploaded['versionCode'])==37 and uploaded['sha256']==digest
    notes=[{'language':'tr-TR','text':'İstersen reklam izleyerek 10 saniye daha oyna. Bonus puanların normal rekorunu ve arkadaş karşılaştırmalarını etkilemez.'},{'language':'en-US','text':'Choose to watch an ad for 10 extra seconds. Bonus points stay separate from personal bests and friend challenges.'}]
    release={'versionCodes':['37'],'status':'completed','name':'2.0.1 (37)','releaseNotes':notes}
    call(track,'PUT',{'track':'production','releases':[release]})
    call(edit+':validate','POST',{})
    print('CHECK validated 37',digest)
    call(edit+':commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW','POST',{})
    committed=True
    print('CHECK production committed 37')
finally:
    if not committed:call(edit,'DELETE')
states(PACKAGE)
