# 10 Sec Rush 3.0.0+41 • Kirtag Apps

**Güncel durum** 31 Aralık 2026 saat 07.00 TSİ. [Üretim gönderimi](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52897853842) Play Console’da 3.0.0 (41) tam dağıtım ve mağaza girişleri incelemede. Yönetilen yayınlama kapalı. Son canlı doğrulama 38. [Performans karşılaştırması](operations/performance41.md).

**Kapsam** 41 onaylı paket tekrar derlenmeden gönderildi. İki dil, ikon, tanıtım görseli ve 16 ekran görüntüsü API üzerinden doğrulandı. Gizlilik sayfası yayında. Veri Güvenliği beyanı kontrol edildi ve uyumlu olduğundan yeniden gönderilmedi. Aşağıdaki önceki aşamaların durumları tarihseldir.

**Yayın sınırı** Yalnız dahili test. Canlı sürüm, mağaza, gizlilik sitesi ve veri güvenliği formu için son onayı bekle. Ödeme, Ads kampanyası ve başka uygulamalarda işlem yok.

## Kayıtlar ve geri dönüş

- [Başlangıç](https://github.com/ozgurkirtag/ten_sec_rush/tree/backup/pre-3-57cff61) main 57cff61, 2.0.2+38. [Play](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52772591445) üretim 38, internal 35. [En yüksek görünen kod](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52772690549) 38.
- [Uygulama](https://github.com/ozgurkirtag/ten_sec_rush/commit/2a339a8ab585dc38b451eb98378f94aaf811369a) ve [dahili CI](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52819166718). Android paket adı, imza kaynağı, Play Updates ve WIF aynı. 39 reklam istemeyen internal pakettir. Reklamlı aday için daha yüksek boş kod gerekecektir. 39’u doğrudan üretime yükseltme.
- 38 yedeğine dönüş gerekiyorsa eski kaynakları ayrı dalda daha yüksek kodla derle, yeni dosyalardaki ayar ve test farklarını kontrol et. Play daha düşük sürüm kodunu güncelleme olarak kabul etmez. Mevcut dağıtımı değiştirme ve veri temizleme yapma.
- lib/engine.dart Classic. lib/arcade.dart yalnız Dart zaman, skor ve kurallar. lib/arena.dart görünüm, yerel istatistik, kayıt ve geçişler. lib/main.dart ticker ve Classic. Android ses ve kartlar MainActivity.kt içinde. Sesler AudioTrack ile yerel sentez. Kullanıcının paylaştığı görsel cache/cards altında tek dosya. iOS tarafında native üretim, App Store ve reklam entegrasyonu doğrulanmadı.
- Migrasyon eklemelidir. bestScore, totalScore, best.*, xp, skin, intro, daily, tr, sound ve haptic anahtarlarını silme. Eski best.rush üçlü listeye ait. arc.rush, arc.chaos, arc.ghost, günlük daily3.YYYY-MM-DD, bonus.* ayrı. trace3 yalnız yeni Ghost rekorunda yazılır. records3 son 50 rekoru saklar, profil son 8’i gösterir. Yerel saat ve açık arkadaş kodları hileye dayanıklı sunucu kanıtı değildir.

## Tasarım karşılaştırması

| No | İlke | 2.0.2 | 3.0.0 uygulaması |
|---|---|---|---|
| 1 | Risk ve ödül | Yetersiz | Daire 10, elmas 19 taban. Elmas sadece altın aralıkta geçerli. |
| 2 | Riski sürdür | Eksik | Her isabette 6 güvenli puan. Kasa kalan puanı korur ve seriyi kapatır. Hata kasayı azaltmaz. |
| 3 | Kombo | Yetersiz | İki saniye dahil, sonrası sıfır. Gösterge ve +5 tavanı. |
| 4 | Kusursuz zaman | Yetersiz | Merkezin −50 ms dahil, +50 ms hariç aralığı +8. Ses, parçacık ve vurgu. Normal elmas penceresi 380 ms. |
| 5 | Üçten birini seç | Eksik | Chaos’ta iki arada üç ayrı seçenek. Saat durur. |
| 6 | Sinerji | Eksik | On güç beş çift. İkinci seçim eşleşme sunar, aynı simge ×1,1. |
| 7 | Karşı hamle | Yetersiz | Belirli vuruşta erken şimşek +21. Elmas beklemeyi, daire güvenliği ödüllendirir. |
| 8 | Tek kaynak | Eksik | Turda bir kez enerjiyle +1 saniye veya +22 güvenli puan. Bonus turunda ek süre yok. |
| 9 | Tehlike uyarısı | Yetersiz | İlk 200 ms işaretler soluk, dokunuş etkisiz. Vuruş sesi ve daralma uyarısı. Dokunmamak puan kaybettirmez. |
| 10 | Güç patlaması | Eksik | 4 ve 8 seride 1,5 sn ×1,4, renk ve ses. Güçler süre ve çarpanı etkiler. |
| 11 | Telafi | Eksik | İlk hata sonrası ilk kusursuz vuruş +6. Sonuçta puan değişmez. |
| 12 | Daralma | Eksik | 5,2 sn uyarıdan sonra 6,5–8,4 sn arası iki yanda en çok %8,5. |
| 13 | Rekora mesafe | Yetersiz | En iyi skor, ilerleme ve geçmek için gereken net fark. |
| 14 | Tekrar | Yetersiz | Sonuçta tek tuş. Arcade 400 ms, Classic 450 ms geri sayım. Cihaza bağlı gecikme ayrıca ölçülmeli. |
| 15 | Kozmetik | Yetersiz | Varsayılan artı 20 renk ve profil simgesi, 200 XP arayla. Rastgele kutu yok. |
| 16 | Hayalet | Eksik | Sabit 31703 başlangıç değeri, zaman ve skor çiftleri, canlı fark. İlk turda rakip yok. |
| 17 | Gizli dizi | Eksik | Elmas, güvenli, kusursuz elmas +7. |
| 18 | Yoğunluk | Yetersiz | 700–1060 ms vuruşlar arasında rahatlama. |
| 19 | Başarıyla açılım | Eksik | İlk XP ile Chaos ve orada kullanılabilen güçler açılır. Kalıcı beceri avantajı Ghost ve günlük yarışı bozacağı için eklenmedi. |
| 20 | Etkileşim | Yetersiz | Hız, enerji, çarpanlar ve kasa tek motorda. Normal ve reklamlı kayıtlar ayrıdır. |

Classic’te eski puan dağılımı, sıra, yanlış cevap cezası ve beş oyun kaldı. Yeni arcade puanlarını klasik rekorlarla karşılaştırmak adil olmaz. Chaos üç tur, diğer yeni modlar bir tur. Normal tur 10 saniye. Seviye 50 ile sınırlı, XP birikmeye devam eder. Haftada on puanlı oyun 150 XP, günlük ilk 100 puan 50 XP. Eski günlük görev Classic içinde ayrıca korunur. Kaçırılan güne ceza yok.

## Test kanıtları

- Flutter 3.50.3, Dart 3.14.3. 31 Flutter testi ve sonrasında iki bağımsız çevrimdışı reklam testi. 6 Python Play testi. flutter analyze 0 hata, 0 uyarı, 8 bilgi (Material kullanımdan kalkma bildirimleri ve test çıktısı). Daha önceki menü taşmaları ve yatay tekrar görünürlüğü düzeltildi.
- test/arcade_test.dart 10.000 turda her adımda değişken ve 37 ms aralıklı saatler eşit sonuç verdi. 2.500’er simülasyonda kusursuz güvenli 281, kusursuz riskli 397, ±270 ms sapma 95,44 ve rastgele hedef 52,45. Sonuncu senaryo merkezde rastgele hedef seçer. Bunlar sentetik puanlardır. Yeni karşı hamle testi erken şimşeğin kusursuz elması geçtiğini denetler. Classic 100.000 giriş 337 ms, bu bir FPS ölçümü değildir.
- test/circuit_widget_test.dart 320×568, 800×1050, 640×320, arka plana alınca tur iptali, eski anahtarlar, çift dokunma, ödüllü devam, tekrar ve güç seçimi. test/ad_flow_test.dart sahte SDK nesneleri ile atlama, kazanma, geçersiz ve yinelenen olay. Canlı reklama dokunulmadı.
- Gerçek telefonda ses dengesi, erişilebilirlik okuyucusu, fiziksel çoklu dokunma, 60 FPS, paylaşım alıcıları, reklam ağının doluluğu ve UMP bölge ekranları doğrulanmadı. Oyun büyük yazı ve ekran okuyucu ile ayrıca incelenmeli. test/store_capture.dart gerçek Flutter çizimlerini programlı girdilerle yakalar, harici rakip veya sahte maç üretmez.

## 30 Aralık • CI sonucu

- [Android 35 oynanış testi](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52818528319) 7b59ef0 üzerinde geçti. Beş Classic oyununda skor alındı, üçlü liste bitti, dört yeni modda ilk isabet doğrulandı. Son şimşek bonusu ve simge metni düzeltmeleri 2a339a8 üzerinde Flutter testleriyle doğrulandı. [Emülatör görüntüleri](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52818528319/artifacts/18268867363).
- [İmzalı AAB](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52819166718/artifacts/18270036652) com.kirtagapps.tensecrush, 3.0.0, kod 39, hedef SDK 36, LIVE_ADS=false. SHA-256 acece8089a6e606714eccb561432fb71a3ecbeb999b580c0854cd65bf83432fb. Geçici GitHub arşivlerinin süresi dolabilir ve indirme oturum gerektirebilir. Yerel bulut bağlantısı arşiv indirme sunucusundan 403 aldı.
- [Play sorgusu](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52820443363) 19.10 UTC. Dahili 39 PUBLISHED, üretim 38 PUBLISHED. Eski Recovery 2/3/5/6/10/12/36 için RECOVERY_STATUS_GENERATION_FAILED. Otomatik uyarı başarısız, tekrar dağıtılmadı. Bu ayrı bir Play işlemi.
- [İmzalı çevrimdışı kontrol](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52820435276) için yalnız internal39.yml çalıştırıldı. Bu akışta üretim işi yok.
- 16 ekran görüntüsü iki dilde 1080×1920, uygulama ikonu 512×512, tanıtım görseli 1024×500, video 720×1280 / 14,4 sn / 20 kare. İki dilin başlık, açıklama ve sürüm notu uzunlukları denetlendi. store/v3 kullanın.
- CI bakım notu: GitHub Node 20 ve setup-java v4 için kullanım ömrü uyarısı veriyor. Sürümden ayrı bir bakımda yükseltin. Gelecek sürümde minimum_code alanını Play’deki en yüksek kodun üzerinde belirleyin.
- Android 34 çevrimdışı imzalı paket testi başarılı. Yükleme sertifikaları eşleşti. Kod 38 → 39 yükseltmede örnek flutter.best.pulse=213 ve flutter.xp=147 korundu. Temiz başlatma ve yeniden açma geçti, uygulamaya ait crash kaydı bulunmadı. [Emülatör kanıtları](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52820435276/artifacts/18270240793). APK’lar imzalı AAB’lerden bundletool ile türetildi. Play App Signing dağıtım anahtarıyla gerçek mağaza kurulumu sınanmadı.
- test/touch_access_test.dart bağımsız olarak geçti. Flutter test ortamında iki eşzamanlı işaretçi tek isabet verdi. 360×640, %140 yazı boyutu, azaltılmış hareket ve daralma sonrası en az 48 dp hedef denendi. Toplam 34 farklı Flutter testi geçti, iki dilde medya yakalama testleri ayrıca başarılı.
- 30 Aralık kontrolünde mevcut gizlilik sitesi HTTP 200. Ghost açıklaması için store/v3/privacy.html hazırlandı. Eski sürüm ve yeni Android artifact’ı GitHub runner üzerinde başarıyla indirildi. GitHub indirme yönlendirmesinin bulut çalışma alanında 403 vermesi testleri etkilemedi.

## 3.0.0+40 • Akıcılık kontrolü
[39 aktif tur ölçümü](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52821052376) Android 34, SwiftShader yazılım grafikleri. Bekleme ekranını içeren ilk örnek geçersizdi. SurfaceFlinger geçmişi temizlenip 5,366 sn içinde 73 kare aralığı ölçüldü. Ortalama 13,6 FPS ve p95 140,54 ms. Bu sonuç fiziksel telefon performansı olarak yorumlanamaz.

[373916d](https://github.com/ozgurkirtag/ten_sec_rush/commit/373916d) oyun saatinin yeniden oluşturduğu widget ağacını daralttı. Hedefler ayrı RepaintBoundary, zaman çizgisi CustomPainter, oyun alanı düz renk, zaman göstergesi onda bir saniye. İç saat ve puanlar milisaniye kullanıyor. 34 Flutter testi tek koşuda geçti. Statik analiz 8 bilgi, 0 hata ve 0 uyarı. 100 bin Classic girdisi 452 ms.

[40 dahili işlem](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52821884496). Bu sürüm için internal39.yml artık code=40 kabul eder. İmzalı çevrimdışı testte 38→40 karşılaştırılmalı. Üretim izni yok. AdMob açık üretim adayı için Play’de uygun sonraki kodu kontrol et.


## Önceki teslim (40)
[Google Play sorgusu](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52823171127) 30 Aralık 19.26 UTC itibarıyla üretim 38 PUBLISHED ve dahili test 40 PUBLISHED. Kod 39 ara paketti. [İmzalı 40 AAB arşivi](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52821884496/artifacts/18269209613). SHA-256 30b5482af9cc69bb13acf762640adee1ee3ca9645992d8e3269a8d9c43fae718. GitHub oturumu gerekebilir. Android min 24, target 36. Son grafikler, çekimler ve video kod 40 ile eşleşir.

**Üretim kontrolü** Dahili 40 reklam isteklerini devre dışı bırakır. Reklamlı sürüm için Play’deki en yüksek kodu tekrar doğrula. Şu anki duruma göre 41 veya üstü gerekir. Eski 36, 37 ve 38 üretim araçları sürüme sabitlenmiştir. Bunlarla üretim gönderme. UMP, fiziksel cihaz, aktif reklam birimleri, yaş grubu, eski Recovery hatası ve politika belgelerini incele. Üretim ve mağaza için son kullanıcı onayı gerekli. Ödeme ve reklam kampanyası işlemi yapılmadı.

[Son imzalı Android 34 testi](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52823164840) başarılı. Bundle imzaları doğrulandı, yükleme sertifikaları aynı. Uçak modunda 38’den 40’a yükseltme, örnek Classic rekor ve XP koruması, temiz kurulum, açılış, yeniden başlatma ve çökme günlüğü denetimi geçti. Test verisi sentetikti. Gerçek kullanıcı verisi okunmadı.

Aktif turda 4,475 saniyede 126 kare aralığı ölçüldü. Kod 40 ortalama 28,2 FPS, ortanca 35,81 ms ve p95 57,66 ms. Aynı SwiftShader emülatör ayarlarında kod 39 ortalama 13,6 FPS idi. Ölçüm betiği eski RUSH39 günlük etiketini koruyor, paket kontrolü kod 40 gösteriyor. Ayrı CI makinelerinde kısa örnekler alındı. Artışın tamamını kod değişikliğine bağlamak mümkün değil. 60 FPS doğrulanmadı. Üretimden önce fiziksel düşük ve orta segment cihazlarda dokunma gecikmesini ve zamanlama doğruluğunu ölçün.

## 3.0.0+41 • Üretim adayı kontrolleri

[Kaynak](https://github.com/ozgurkirtag/ten_sec_rush/commit/4cef322) • [Derleme](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52825969187) • [Android oynanış](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52825976081) • [İzin testi](https://github.com/ozgurkirtag/ten_sec_rush/commit/8603d46)

- Flutter analizinde hata ve uyarı yok. 9 bilgi notu (eski Material içe aktarımları ve simülasyon konsol çıktısı). Derleme öncesi 38 Flutter testi geçti. Sonradan eklenen çevrimdışı UMP testi ve her iki dilin ekran yakalama testleri de geçti.
- Classic, Rush, Chaos, Ghost ve Daily için çevrimdışı senaryolar. Eski rekorlar, bonus ayrımı, günlük ödülün tek sefer verilmesi, oyuna dönüş ve çoklu dokunma kontrol edildi. 50 seviye eşiği, 30 rozetin kapalı ve açılmış durumları, 20 tema ve başlangıç rengi, 10 gücün etkileri test verisiyle kontrol edildi. Bütün rozetlerin sıfırdan elle kazanıldığı bir oturum yapılmadı.
- Perfect artık son çizilen kare yerine dokunma zamanını kullanıyor. 15, 30, 60, 90 ve 120 Hz zaman çizelgeleriyle 100 ms pencerenin iki sınırı ve gecikmiş olaylar test edildi. Yalnız vurulan hedef işaretlenir. Değişmeyen hedefler kareler arasında yeniden kullanılır. İlk anlatımda çarpı ve elmasın anlamı açıklandı. Tek dokunuşla tekrar testinde 500 ms içinde oynanabilir duruma geçildi.
- 10.000 tur simülasyonunda güvenli kusursuz 281, riskli kusursuz 397, zamanlama sapmalı 95,44 ve rastgele 52,45 ortalama puan. Enerji bir kez +1 saniye veya +22 puan. Seri penceresi normalde 2 saniye. Skor ve süre ekonomisi korunuyor.
- Android paylaşım kanalına giden kod ve skor test edildi. Hedef sosyal uygulamanın metni veya PNG’yi kabul etmesi cihaza bağlı. 16 mağaza PNG’si ve 14,4 saniyelik video güncel uygulama görüntülerinden yeniden üretildi. İki dilde başlık, açıklamalar ve notlar uzunluk sınırları içinde. Canlı sayfa 3.0 hayalet verileri ve kod paylaşımı için store/v3/privacy.html ile eşleştirilmeli. Data Safety taslağı güncel, Console formu bağımsız doğrulanmadı.
- Reklamlı 41 için test cihazı kaydı veya uçak modu kullanın. Yalnız ana menüde 320×50 banner, sonuçtan menüye dönüşte hem 5 oyun hem 180 saniye şartıyla geçiş, isteğe bağlı sonuç ekranında ödüllü +10 saniye. İzin hatası, ret, izin, geri çekme, erken kapatma ve çift ödül testlerinde SDK çağrıları yerelde taklit edildi. Gerçek reklam doluluğu, bölgesel izin mesajları, cihaz gecikmesi ve fiziksel telefonda 60 FPS doğrulanmadı.
- [Play tanısı](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52826362047) 4869748132389906034 işlemi GENERATION_FAILED durumunda. 2, 3, 5, 6, 10, 12, 36 için generatedApks sorgularında bu işleme ait modül listelenmedi. API kök neden veya yeniden deneme sunmuyor. Güvenlik ayarı ve eski hedefler korunuyor. Play desteği için paket adı com.kirtagapps.tensecrush, işlem kimliği ve bu sürüm listesi kullanılabilir. Kod 38 uygulama içi güncelleme yolu ayrı çalışır.

## 41 • Play doğrulaması ve karar

[Google Play durumu](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52894059732) 31 Aralık 2026 03.28 UTC. Dahili test 41 PUBLISHED. Üretim 38 PUBLISHED. Eski uyarı başarısız. Üretime gönderim yapılmadı.

[İmzalı paket](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52825969187/artifacts/18271447887) com.kirtagapps.tensecrush 3.0.0+41, target 36, LIVE_ADS açık. Uygulama ve üç reklam birimi denetlendi. Konum izinleri yok. SHA-256 f57f6a7dbd820ee7edd5600bfe6201a016da711af48dbd2ea6815628db5e7ffb.

[Çevrimdışı yükseltme ve dahili yükleme](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52827214763) Android 34 emülatöründe 38 ve 41 imzaları doğrulandı ve yükleme sertifikaları aynı. Test APK’ları AAB’lerden üretildi. 38 → 41 testinde örnek rekor ve XP korundu. Temiz kurulum, yeniden açılış ve çökme günlüğü kontrolü geçti. Android 35 entegrasyonu Classic oyunları ve karışık turu tamamladı. Diğer dört modda giriş ve isabet sınandı. Tam tur ve seçim akışlarını Flutter testleri kapsıyor.

SwiftShader emülatöründe 5,512 saniye boyunca 116 kare aralığı ölçüldü. Ortalama 21,0 FPS, ortanca 47,17 ms ve p95 71,56 ms. Ölçüm betiğindeki RUSH39 sabit log etiketidir. Kurulu sürüm 41’dir. Önceki 40 örneğinin 28,2 FPS değerinden düşük. Farklı sanal makinelerdeki tek örnekler cihaz performansı veya kesin gerileme kanıtı değildir. Üretimden önce fiziksel telefonda Rush ve Chaos için akıcılığı ve dokunma gecikmesini kontrol edin. Çevrimiçi reklam sınaması sadece AdMob test cihazında yapılmalı.

Ek harcama 0 TL. Canlı mağaza, diğer uygulamalar ve Google Ads değişmedi.
