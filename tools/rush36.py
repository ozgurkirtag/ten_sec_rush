"""Read Play state for this release, without committing edits."""
from play import call
from pathlib import Path
import hashlib

bundle=Path('signed/app-release.aab')
digest='55805e8354a61b2dc6f41ad1e3fce578c6f6834352f508b5748e5b7fa4c16df8'
if hashlib.sha256(bundle.read_bytes()).hexdigest()!=digest:
    raise ValueError("Unexpected bundle")
print("CHECK verified production candidate SHA-256",digest)
edit="/"+call("", "POST", {})["id"]
try:
    tracks=call(edit+"/tracks").get("tracks",[])
    for t in tracks:
        print("CHECK track",t["track"],[(r.get("status"),r.get("versionCodes")) for r in t.get("releases",[])])
    print("CHECK default language",call(edit+"/details").get("defaultLanguage"))
    print("CHECK listings",[item['language'] for item in call(edit+"/listings").get("listings",[])])
    print("CHECK bundles",sorted(int(x['versionCode']) for x in call(edit+"/bundles").get('bundles',[])))
finally:
    call(edit,"DELETE")
