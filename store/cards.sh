set -e
export HOME=/tmp
for lang in en tr; do
for key in home match result math pulse orbit memory; do
case $lang-$key in
en-home) title="Three games. One Rush." ; sub="30 seconds of play" ;;
tr-home) title="Üç oyun. Tek Rush." ; sub="30 saniyelik yarış" ;;
en-match) title="Spot the twin." ; sub="Match the symbol in 10 seconds" ;;
tr-match) title="İkizini bul." ; sub="10 saniyede simgeleri eşleştir" ;;
en-result) title="Your friend’s turn." ; sub="Pass the phone and compare scores" ;;
tr-result) title="Sıra arkadaşında." ; sub="Telefonu ver, skorları karşılaştır" ;;
en-math) title="Quick addition." ; sub="Keep your combo going" ;;
tr-math) title="Hızlı topla." ; sub="Doğru yanıtlarla seriyi sürdür" ;;
en-pulse) title="Wait for the flash." ; sub="Tap as soon as the bolt appears" ;;
tr-pulse) title="Şimşeği bekle." ; sub="Görünür görünmez dokun" ;;
en-orbit) title="Time your tap." ; sub="Catch the line inside the blue zone" ;;
tr-orbit) title="Anı yakala." ; sub="Çizgi mavi alandayken dokun" ;;
en-memory) title="Remember the lights." ; sub="Repeat the pattern in order" ;;
tr-memory) title="Işıkları hatırla." ; sub="Yanan yerlere sırayla dokun" ;;
esac
cat >/tmp/card.svg <<SVG
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1080" height="1920">
<defs><radialGradient id="g"><stop stop-color="#213f65"/><stop offset="1" stop-color="#090d21"/></radialGradient><clipPath id="p"><rect x="204" y="367" width="672" height="1454" rx="52"/></clipPath></defs>
<rect width="1080" height="1920" fill="url(#g)"/>
<g stroke="#50ffd5" opacity=".23" fill="none" stroke-width="3"><circle cx="540" cy="1050" r="506"/><circle cx="540" cy="1050" r="578"/><circle cx="540" cy="1050" r="660"/></g>
<g text-anchor="middle" font-family="DejaVu Sans" font-weight="bold">
<text x="540" y="96" font-size="32" letter-spacing="5" fill="#50ffd5">10 SEC RUSH</text>
<text x="540" y="205" font-size="72" letter-spacing="-2" fill="white">$title</text>
<text x="540" y="280" font-size="38" fill="#bac2e3">$sub</text>
</g>
<rect x="198" y="361" width="684" height="1466" rx="58" fill="#50ffd5"/>
<image x="204" y="367" width="672" height="1454" clip-path="url(#p)" xlink:href="file://$PWD/store/$lang-$key.png"/>
</svg>
SVG
inkscape /tmp/card.svg -o store/$lang-promo-$key.png 2>/tmp/ink
done
done
