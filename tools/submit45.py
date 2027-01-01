"""Deploy only the verified production binary with both store localizations."""
from play import call
from pathlib import Path
import os

import hashlib
digest='7f07195d4f4f33ae8c267e7eca852ce6182f57021dbaeefa3aeb6aaf66882a9b'
blob=Path('signed/app-release.aab').read_bytes()
if hashlib.sha256(blob).hexdigest()!=digest:
    raise ValueError("Wrong AAB")
edit="/"+call("", "POST", {})["id"]
committed=False
try:
    for target,code in [('production','41'),('internal','43')]:
        release,=call(edit+'/tracks/'+target)['releases']
        print('Verified track',target,release['status'],release['versionCodes'])
        if release['status']!='completed' or release['versionCodes']!=[code]:
            raise ValueError('Track changed')
    bundles=call(edit+'/bundles')['bundles']
    if max(int(b['versionCode']) for b in bundles)!=43:
        raise ValueError('Unexpected active bundles')
    signed=call(edit+'/bundles?uploadType=media','POST',blob,True)
    if int(signed['versionCode'])!=45:
        raise ValueError('Unexpected version')
    if signed.get('sha256','').lower()!=digest:
        raise ValueError('Play digest mismatch')
    print('Verified Play SHA-256',digest)
    root=Path('store/v4')
    notes=[]
    for lang in ['en-US','tr-TR']:
        folder=root/lang[:2]
        listing=edit+'/listings/'+lang
        payload={key:(folder/(file+'.txt')).read_text().strip() for key,file in [('title','title'),('shortDescription','short'),('fullDescription','full')]}
        response=call(listing,'PATCH',payload)
        if any(response.get(k)!=v for k,v in payload.items()):
            raise ValueError("Listing did not match")
        notes.append({"language":lang,"text":(folder/'notes.txt').read_text().strip()})
        for kind in ['icon','featureGraphic','phoneScreenshots']:
            images=folder
            files=sorted(images.glob('*.png')) if kind=='phoneScreenshots' else [root/('icon.png' if kind=='icon' else 'feature.png')]
            expected=8 if kind=='phoneScreenshots' else 1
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
    release={'versionCodes':['45'],'status':'completed','name':'4.0.0 (45)','inAppUpdatePriority':4,'releaseNotes':notes}
    actual=call(edit+'/tracks/production','PUT',{'track':'production','releases':[release]})
    result,=actual['releases']
    if result['status']!='completed' or result['versionCodes']!=['45']:
        raise ValueError('Incorrect rollout')
    print('CHECK production',result['versionCodes'],result['status'])
    call(edit+':validate','POST',{})
    print("CHECK Play validated production edit")
    if os.getenv("OPERATION") == "review":
        call(edit+":commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW","POST",{})
        committed=True
        print("CHECK committed Rush 45")
finally:
    if not committed:
        call(edit,"DELETE")
        print("CHECK temporary edit discarded")
