"""Validate or promote the already-tested Play artifact without re-uploading."""
from play import call
from pathlib import Path
import os

digest='f57f6a7dbd820ee7edd5600bfe6201a016da711af48dbd2ea6815628db5e7ffb'
edit="/"+call("", "POST", {})["id"]
committed=False
try:
    for target,code in [('production','38'),('internal','41')]:
        release,=call(edit+'/tracks/'+target)['releases']
        print('Verified track',target,release['status'],release['versionCodes'])
        if release['status']!='completed' or release['versionCodes']!=[code]:
            raise ValueError('Track changed')
    signed,=[b for b in call(edit+'/bundles')['bundles'] if int(b['versionCode'])==41]
    if signed.get('sha256','').lower()!=digest:
        raise ValueError('Play digest mismatch')
    print('Verified Play SHA-256',digest)
    root=Path('store/v3')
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
    release={'versionCodes':['41'],'status':'completed','name':'3.0.0 (41)','inAppUpdatePriority':4,'releaseNotes':notes}
    call(edit+'/tracks/production','PUT',{'track':'production','releases':[release]})
    call(edit+':validate','POST',{})
    print("CHECK Play validated production edit")
    if os.getenv("OPERATION") == "review":
        call(edit+":commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW","POST",{})
        committed=True
        print("CHECK committed Rush 41")
finally:
    if not committed:
        call(edit,"DELETE")
        print("CHECK temporary edit discarded")
