"""Validate Rush 36 and optionally submit for review."""
from play import call
from pathlib import Path
import hashlib
import os

bundle=Path('signed/app-release.aab')
digest='55805e8354a61b2dc6f41ad1e3fce578c6f6834352f508b5748e5b7fa4c16df8'
if hashlib.sha256(bundle.read_bytes()).hexdigest()!=digest:
    raise ValueError("Unexpected bundle")
print("CHECK verified production candidate SHA-256",digest)
edit="/"+call("", "POST", {})["id"]
committed=False
try:
    tracks=call(edit+"/tracks").get("tracks",[])
    for t in tracks:
        print("CHECK track",t["track"],[(r.get("status"),r.get("versionCodes")) for r in t.get("releases",[])])
    print("CHECK default language",call(edit+"/details").get("defaultLanguage"))
    print("CHECK listings",[item['language'] for item in call(edit+"/listings").get("listings",[])])
    print("CHECK bundles",sorted(int(x['versionCode']) for x in call(edit+"/bundles").get('bundles',[])))
    active={t["track"]:[str(c) for r in t.get("releases",[]) for c in r.get("versionCodes",[])] for t in tracks}
    if active.get("production")!=["12"] or active.get("internal")!=["35"] or active.get("alpha")!=["11"] or active.get("beta"):
        raise ValueError("Review changed channels before proceeding")
    result=call(edit+"/bundles?uploadType=media","POST",bundle.read_bytes(),True)
    if int(result['versionCode'])!=36 or result.get('sha256',digest)!=digest:
        raise ValueError("Unexpected Play artifact")
    print("CHECK uploaded for temporary validation",result['versionCode'])
    notes=[]
    for lang in ['en-US','tr-TR']:
        folder=Path('build/play')/lang
        listing=edit+'/listings/'+lang
        payload={key:(folder/(file+'.txt')).read_text() for key,file in [('title','title'),('shortDescription','short_description'),('fullDescription','full_description')]}
        response=call(listing,'PATCH',payload)
        if any(response.get(k)!=v for k,v in payload.items()):
            raise ValueError("Listing did not match")
        notes.append({"language":lang,"text":(folder/'release_notes.txt').read_text()})
        for kind in ['icon','featureGraphic','phoneScreenshots']:
            images=folder/'images'
            files=sorted((images/kind).glob('*.png')) if kind=='phoneScreenshots' else [images/(kind+'.png')]
            expected=7 if kind=='phoneScreenshots' else 1
            if len(files)!=expected: raise ValueError(kind)
            path=listing+'/'+kind
            call(path,'DELETE')
            ids=[]
            for f in files:
                response=call(path+'?uploadType=media','POST',f.read_bytes(),'png')
                ids.append(response['image']['id'])
            saved=call(path).get('images',[])
            if [x['id'] for x in saved]!=ids: raise ValueError('Image order mismatch')
            print("CHECK",lang,kind,len(ids))
    release={'versionCodes':['36'],'status':'completed','name':'2.0.0 (36)','releaseNotes':notes}
    call(edit+'/tracks/production','PUT',{'track':'production','releases':[release]})
    call(edit+':validate','POST',{})
    print("CHECK Play validated production edit")
    if os.getenv("SUBMIT") == "true":
        call(edit+":commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW","POST",{})
        committed=True
        print("CHECK committed Rush 36")
finally:
    if not committed:
        call(edit,"DELETE")
        print("CHECK temporary edit discarded")
