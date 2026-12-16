#!/usr/bin/env bash
# Build a local Play metadata tree. Does not send or publish anything.
set -euo pipefail
cd "$(dirname "$0")/.."
root=build/play
mkdir -p "$root"
python3 - <<'PY'
from pathlib import Path
import re
text=Path("store/PLAY.md").read_text()
tr,en,notes=re.split(r"# English\n|## 2.0.0\n",text)
for locale,section,tag in [("tr-TR",tr,"TR"),("en-US",en,"EN")]:
    dest=Path('build/play')/locale
    dest.mkdir(parents=True,exist_ok=True)
    title,rest=section.split("**")[1:]
    short,full=rest.strip().split("\n\n",1)
    note=notes.split(tag+" — ")[1].splitlines()[0]
    for key,value,limit in [("title",title,30),("short_description",short,80),("full_description",full,4000),("release_notes",note,500)]:
        assert 0<len(value.strip())<=limit,(locale,key)
        (dest/(key+".txt")).write_text(value.strip(),encoding="utf-8")
PY
for locale in en-US tr-TR; do
  lang=${locale%-*}
  dir="$root/$locale/images"
  mkdir -p "$dir/phoneScreenshots"
  convert store/icon.png PNG32:"$dir/icon.png"
  convert store/feature.png PNG24:"$dir/featureGraphic.png"
  i=0
  for name in promo-home promo-match promo-result promo-math promo-pulse promo-memory promo-orbit; do
    i=$((i+1))
    convert "store/$lang-$name.png" PNG24:"$dir/phoneScreenshots/$i.png"
  done
  test "$(identify -format '%wx%h' "$dir/icon.png")" = 512x512
  test "$(identify -format '%wx%h' "$dir/featureGraphic.png")" = 1024x500
done
cp store/rush.mp4 "$root/"
printf '%s\n' https://ozgurkirtag.github.io/10-sec-rush/ > "$root/privacy-url.txt"
