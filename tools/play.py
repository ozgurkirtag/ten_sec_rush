"""Play edit lifecycle restricted to one package and the internal track."""
import json
import os
import sys
from pathlib import Path
from urllib.request import Request, urlopen
from urllib.error import HTTPError

PACKAGE = "com.kirtagapps.tensecrush"
ROOT = f"/androidpublisher/v3/applications/{PACKAGE}/edits"

def call(path, method="GET", payload=None, media=False):
    host = "https://androidpublisher.googleapis.com"
    url = host + ("/upload" if media else "") + ROOT + path
    headers = {"Authorization": "Bearer " + os.environ["PLAY_TOKEN"],
               "Content-Type": ("image/png" if media == "png" else "application/octet-stream") if media else "application/json"}
    data = payload if media or payload is None else json.dumps(payload).encode()
    try:
        with urlopen(Request(url, data=data, method=method, headers=headers), timeout=240) as response:
            return json.loads(response.read() or b"{}")
    except HTTPError as e:
        msg = json.loads(e.read()).get("error", {}).get("message", "Play API error")
        raise RuntimeError(f"{method} {path}: HTTP {e.code} {msg}") from None

def run(args):
    if args != ["check"] and not (len(args)==3 and args[0]=="internal" and args[2].isdigit()):
        raise ValueError("check | internal file.aab versionCode")
    edit = "/" + call("", "POST", {})["id"]
    committed = False
    try:
        tracks = call(edit + "/tracks").get("tracks", [])
        bundles = call(edit + "/bundles").get("bundles", [])
        codes = [int(b["versionCode"]) for b in bundles]
        codes += [int(c) for t in tracks for r in t.get("releases", []) for c in r.get("versionCodes", [])]
        last = max(codes, default=0)
        for track in tracks:
            if track.get("track") in ("internal","production"):
                print("Track verified",track["track"],[(r.get("status"),r.get("versionCodes")) for r in track.get("releases",[])])
        print("Play read access confirmed. Highest visible code", last)
        if args[0]=="check":
            return
        code = int(args[2])
        if code <= last:
            raise ValueError("Version code already used or superseded")
        result = call(edit+"/bundles?uploadType=media","POST",Path(args[1]).read_bytes(),True)
        if int(result["versionCode"]) != code:
            raise ValueError("Unexpected bundle code")
        priority = int(os.getenv('UPDATE_PRIORITY','4'))
        if priority not in (2,4,5): raise ValueError("priority")
        release = {"inAppUpdatePriority":priority,"status":"completed","versionCodes":[str(code)]}
        call(edit+"/tracks/internal","PUT",{"track":"internal","releases":[release]})
        call(edit+":commit","POST",{})
        committed = True
        print("Internal track committed", code)
    finally:
        if not committed:
            call(edit, "DELETE")

if __name__=="__main__":
    run(sys.argv[1:])
