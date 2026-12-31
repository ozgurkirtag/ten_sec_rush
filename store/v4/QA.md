# 10 Sec Rush 4.0.0+42 · Dahili test

Paket com.kirtagapps.tensecrush · Android hedef API 36 · Ek harcama 0 TL

- [Uygulama kodu](https://github.com/ozgurkirtag/ten_sec_rush/commit/7a192c0e0a26b502e8e37005eb77cfefa9e848c9) ve [3.0 yedeği](https://github.com/ozgurkirtag/ten_sec_rush/tree/backup/pre-4-b527583)
- [İmzalı derleme ve analiz kayıtları](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/53001585880) ve [AAB arşivi](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/53001585880/artifacts/18345851318)
- SHA-256 `4a7e68c5e0924d5973f11bcad2b9fe622219a749200c52991e06f757a6c0ba2d`
- [Android oynanış](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/53000950374) ve [emülatör ekranları](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/53000950374/artifacts/18345855237)
- GitHub Actions arşivleri oturum gerektirebilir ve kalıcı değildir. Bulut ağı arşiv indirmesine 403 verdi. GitHub üzerinde paket içeriği ve imza kontrol edildi.

## Oynanış ve ekonomi

Beş klasik oyun, üç turluk Karışık, günlük puan hedefi ve alıştırma ekranı var. Eski karmaşık Rush, Chaos ve Hayalet uygulamada açılmıyor. Eski motor yalnız tarihsel testler için depoda duruyor. Eski XP, rekor ve tema anahtarları okunuyor. Eski rozet sayaçları ile yeni görev karşılıklarının büyük olanı kullanılıyor. Arkadaş kodları çevrimdışı çalışıyor ve kimlik doğrulaması yapmıyor.

Block Rush 9×15 alanda 11 parça, saklama, dönüş, hızlı düşürme, gölge ve çoklu satır bonusu sunuyor. Parça yerleşimi 6 puan, tek satır 80 ek puan, iki satır 260 ek puan. Yerleşme aralığı 1450 ms ile başlıyor, alt sınır 470 ms. Topu Deliğe Sok'ta ilk parkur 105, son parkur 350 puan. Tekrarlar can ve XP üretmiyor. Tamamlanan parkurlar kaydediliyor. Yarım kalan parkur yeniden başlıyor.

1.000 ortak puana bir can, en fazla beş. Depo doluyken yeni tam can birikmiyor. Günlük 5 ve haftalık 25 adım için bir ve iki can. Puanlı tur, temizlenen satır veya yeni parkur adım sayılıyor. Her seviye artışında bir can. Canı olmayanlar ücretsiz yeniden başlayabilir. Meydan Okuma'da bir kez 10 saniye devam, arkadaş karşılaşması hariç. Destekli rekorlar ayrı. 50 seviye, 30 rozet, temel renk dışında 20 açılabilir tema.

## Test kapsamı

- Son imzalı derlemede 45 Flutter testi geçti. Sayı eski motorun regresyon testlerini de içeriyor. Ayrıca 6 yayın aracı testi geçti. Flutter analizinde 36 bilgi notu, 0 uyarı ve 0 hata. Yeni kayıt testi, ilk parkur puanlarının iki kez sayıldığını yakaladı. İlk yükleme iptal edildi. Düzeltme sonrası yedek kurtarma, tekrar, görev ve XP kontrolleri geçti.
- 10.000 rastgele blok oturumu, 82.368 yerleşme, toplam 494.768 puan. Rastgele hamleler insan becerisi veya oyun dengesi ölçüsü değildir. Beş klasik oyunda ayrıca 100.000 girdi. 50 farklı parkurda denetleyici gerçek fizik motoru üzerinden hedefe ulaştı. Kırmızı delikler, kalibrasyon ve duvarlar test edildi.
- Sanal süreyle 30 ve 60 dakika blok denemeleri yapıldı. Ayrı Dart ölçümünde 216.000 fizik adımında 3.563 kayıt geri yüklendi. Test süreci belleği iki ölçüm noktasında 201.400 ve 201.420 KiB idi. Bu, Android bellek sızıntısı testi değildir. Gerçek süreyle 30/60 dakika, pil, sıcaklık, dokunma gecikmesi, ses, titreşim, fiziksel sensör ve telefonda 60 FPS doğrulanmadı.
- API 35 Android emülatörünün oynanış koşusu, son can düzeltmesinden önceki sürümde beş mini oyunda puan aldı, Karışık'ı tamamladı, blok yerleştirdi ve topu hareket ettirdi. Sensör akışı algılandı. Fiziksel cihaz erişimi yok.
- Ana menü, tüm oyunlar ve profil ekranlarında yeterli genişlikte sabit banner alanı var. Yükleme sırasında yer değişmiyor. 320 mantıksal pikselden dar alanlarda veya reklam sığmadığında gizleniyor. Meydan Okuma için en az beş tur ve 180 saniye, Rahatlama için üç bitiş ve 240 saniye gerekiyor. Geçiş yalnız sonuç ekranından menüye dönüşte. Ödüllü seçenekler can, tur uzatma ve Block Rush'ta üst beş satırı bir kez boşaltma. Ödül için SDK geri bildirimi gerekiyor.
- Örnek banner, geçiş ve ödüllü reklamlar emülatörde yüklendi. Tam ekran oynatma ve bölgesel izin formları fiziksel cihazda doğrulanmadı. İzin, hatalı yükleme, reklamdan ayrılma ve çift geri bildirim yazılım testleriyle denetlendi. 3.0'da başarısız ilk yüklemeyi izleyen yeniden deneme eksikti. Kullanıcının telefonunda asıl neden için günlük gerekir. 4.0 geçici hatalarda aralıklı deneme yapar.
- Bu paket Google test reklamları içerir. Üretime yükseltilmemelidir. Fiziksel onaydan sonra daha yüksek kodlu gerçek reklam yapılandırmasıyla ayrıca derleme gerekir. Canlı mağaza ve veri güvenliği gönderimi yapılmadı.

## İmzalı Android kontrolü ve kanal durumu

[Android 34 imzalı cihaz testi](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/53002803241/job/164112976296) başarılı. 38, 41 ve 42 imzaları eşleşti. Paketlerden çıkarılan aynı yükleme anahtarıyla imzalı APK'larla çevrimdışı 38→42 ve 41→42 güncellemelerinde örnek 213 rekoru ile 147 XP korundu. Temiz kurulum ve yeniden açılış geçti. Çökme tamponunda uygulama hatası saptanmadı. Play üzerinden kullanıcı güncellemesi ayrıca denenmeli.

Topu Deliğe Sok'ta Android 34 SwiftShader emülatörü SurfaceFlinger ölçümünde 4,852 saniyede 69 kare aralığı, ortalama 14,2 FPS, medyan 69,05 ms ve p95 140,97 ms çıktı. Bu kısa pencere tek bir sürükleme ve sonrasını kapsıyor. Hareket durduğunda çizim durabildiği için ölçüm sürekli yük testi sayılmaz. Diğer ekranlarla veya önceki koşularla doğrudan karşılaştırılmamalı. Fiziksel cihaz akıcılığı yayın öncesi açık risk.

[Play dahili test paneli](https://play.google.com/console/u/0/developers/6647603857878876624/app/4972796721928960766/tracks/internal-testing) ve üretim 3.0.0+41. 42 yüklenmedi. Test işi başarıyla tamamlandıktan sonra ayrı yükleme işi WIF jetonu alamadı. Ana dal değişmedi. Yeni test katılım bağlantısı henüz yok. Gönderim öncesi AAB özetini doğrulayın.
