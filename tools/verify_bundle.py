"""Check the packaged base manifest and the release merger's XML output."""
import hashlib
import sys
from pathlib import Path
from zipfile import ZipFile
from xml.etree import ElementTree as ET

package = "com.kirtagapps.tensecrush"
application = "ca-app-pub-7094485651472008~6664355549"
units = ["ca-app-pub-7094485651472008/8392370188","ca-app-pub-7094485651472008/6547815794","ca-app-pub-7094485651472008/3454748591"]
aab = Path(sys.argv[1])
code = sys.argv[2]
live = sys.argv[3] == "true"
android = "{http://schemas.android.com/apk/res/android}"
with ZipFile(aab) as bundle:
    manifest = bundle.read("base/manifest/AndroidManifest.xml")
    assert package.encode() in manifest and application.encode() in manifest
    assert b"android.permission.ACCESS_FINE_LOCATION" not in manifest
    assert b"android.permission.ACCESS_COARSE_LOCATION" not in manifest
    assert b"android.permission.ACCESS_BACKGROUND_LOCATION" not in manifest
    if not live and code in ("42","43"):
        binary = bundle.read("base/lib/arm64-v8a/libapp.so")
        assert all(("ca-app-pub-3940256099942544/"+suffix).encode() in binary for suffix in ["6300978111","1033173712","5224354917"])
        print("RUSH_CHECK sample units verified")
    if live:
        binary = bundle.read("base/lib/arm64-v8a/libapp.so")
        for abi in (n for n in bundle.namelist() if n.endswith('/libapp.so')):
            binary = bundle.read(abi)
            assert all(unit.encode() in binary for unit in units)
            assert b'ca-app-pub-3940256099942544/' not in binary
            print("RUSH_CHECK live units only",abi)
for file in Path("build/app/intermediates").rglob("AndroidManifest.xml"):
    if "release" not in str(file).lower():
        continue
    root = ET.parse(file).getroot()
    if root.get("package") != package or root.get(android+"versionCode") != code:
        continue
    sdk = root.find("uses-sdk")
    if sdk is None or not sdk.get(android+"targetSdkVersion"):
        continue
    target = int(sdk.get(android+"targetSdkVersion"))
    assert target >= 36
    print("RUSH_CHECK",package, root.get(android+"versionName"),code,"target",target,"live",live)
    print("RUSH_CHECK permissions",sorted(node.get(android+"name") for node in root.findall("uses-permission")))
    break
else:
    raise ValueError("Release manifest with matching version code not found")
print("RUSH_CHECK SHA256",hashlib.sha256(aab.read_bytes()).hexdigest())
