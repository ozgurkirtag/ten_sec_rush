# 10 Sec Rush 4.0.0+43 · Android dahili test

com.kirtagapps.tensecrush · target API 36 · Ek harcama 0 TL

[Kaynak](https://github.com/ozgurkirtag/ten_sec_rush/commit/4f233cea6eb93fea4c07cdf28a02fa1e272f9936) · [İmzalı derleme](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/53009869446) · [AAB arşivi](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/53009869446/artifacts/18349280978) · [3.0 yedeği](https://github.com/ozgurkirtag/ten_sec_rush/tree/backup/pre-4-b527583)

SHA-256 `07ad9e03cc694d14adc4100d2545938278c40af620307979bab3b35857f2743a`. GitHub arşivleri oturum gerektirebilir ve süreli saklanır. Bu paket yalnızca test reklamları içerir. Üretime yükseltmeyin.

## Kapsam

- 45 Flutter testi, 6 yayın aracı testi ve 2 dilde görsel yakalama geçti. Analizde 40 bilgi notu, hata ve uyarı yok. Kapsam eski motor regresyonlarını da içerir.
- Blok sınırları, dönüş, saklama, satır temizleme ve kayıt kontrolleri. 10.000 rastgele oturum ve beş klasik oyunda toplam 100.000 girdi. Bu testler insan oyuncuların zorluk algısını ölçmez.
- Sanal 30 ve 60 dakikada 1.779 ve 3.556 kayıt geri okuma. En uzun kayıt 581 karakter. Dart sürecinin bu iki ölçüm sonundaki RSS değeri 197.412 ve 197.432 KiB. Gerçek zamanlı Android ısı, pil veya sızıntı testi değil.
- Elli parkurda fizik denetleyicisiyle hedefe erişim, tuzak, duvar ve kalibrasyon kontrolleri. İlk geçişlerin toplamı 11.375 puan. Her 1.000 puan bir can, üst sınır beş. Başarı tekrarı tekrar puan kazandırmaz. Tek devam hakkı ve destekli skor ayrımı korunur.
- Android 35 [oynanış koşusunda](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/53009874503) beş ayrı oyun, karışık mod, blok ve top adımları geçti. Test bannerı için 106 birimlik sabit alanda 64 birim reklam yüklendi. Geçiş ve ödüllü reklam için SDK gösterim bildirimi ve Android reklam etkinliği görüldü. Birleşik test son can kontrolünde başarısız oldu (1 → 1).
- Tam ekran geçiş için Meydan Okuma 5 oyun ve 180 saniye, Rahatlama 3 bitiş ve 240 saniye gerektirir. Ödül kullanıcı seçimi, SDK kazanım bildirimi ve kapanış gerektirir. Çevrimdışı, atlama ve yinelenen bildirimler otomatik test kapsamındadır.
- Gerçek doluluk, bölgesel UMP formları ve geçmişteki reklam eksikliğinin kesin nedeni bilinmiyor. Canlı birimler test edilmedi. 43 sürümünde başlangıç ve yeniden deneme düzenlendi. Tam ekran reklam hazırlığı banner yüklenmesini beklemiyor.
- Türkçe ve İngilizce 8'er ekran, ikon, tanıtım görseli, metinler ve sessiz video incelendi. Görseller ve videolar Flutter testinde örnek ilerlemeyle üretildi. Gizlilik ve veri güvenliği taslakları yan dosyalarda. Play'de reklam, reklam kimliği ve PEGI 3 beyanları gözden geçirildi. Canlı mağaza değişmedi.

## İmzalı yükseltme ve performans

[Android 34, Pixel 5, SwiftShader, aynı emülatör](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/53065283212). Yükleme anahtarı imzalı evrensel APK'larla çevrimdışı 38 → 43 ve 41 → 43, temiz kurulum ve yeniden açılış geçti. Yapay örneklerde XP 4147, tema 5, peak 12 ve iki rekor 213 ile 110 korundu. Çökme tamponunda uygulama hatası yok. Play tarafından imzalanan paketle fiziksel yükseltme bekliyor.

| SurfaceFlinger | 42 FPS | 43 FPS | 42 p95 ms | 43 p95 ms |
|---|---:|---:|---:|---:|
| Tilt Ball | 11,8 | 11,3 | 161,01 | 173,33 |
| Block Rush | 11,2 | 11,4 | 207,70 | 226,76 |
| Yörünge | 20,1 | 20,0 | 76,15 | 74,54 |

Önceki 14,2 FPS ayrı bir koşudan. Eşleştirilmiş ölçümde top 4,65 ve 4,58 saniyede 55 ve 52 kare aralığı verdi. Bloklarda yaklaşık 1,6 saniye sağ ve sol girişleri ölçüldü, sahne yalnızca değişince çiziliyor. Yörünge yaklaşık 4,4 saniye sürekli hareket içeriyor. P95 kare aralığıdır, dokunma gecikmesi değildir. 43 uygulama PSS değeri başlangıçta 144.939 ve sonunda 164.432 KB. Bu kısa örneklerden kalıcı gerileme veya sızıntı sonucu çıkarılamaz. Statik parkur ayrımı, topun bağımsız çizimi, çarpışma ve sensör filtreleme değişiklikleri emülatörde hız artışı göstermedi. Fiziksel cihazda akıcılık, sensör, dokunma gecikmesi, pil ve ısınma doğrulanmadan üretime geçilmemeli.

## Play sonucu

[Gönderim ve kanal kaydı](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/53066136921) dahili 43 PUBLISHED ve üretim 41 PUBLISHED döndürdü. Ana dal WIF yetkisiyle yalnızca sabit imza kontrolünden, paket özeti eşleşmesinden ve yükseltme testinden geçmiş 43 gönderildi. Console'da iç test grubu seçili. [Telefonda katıl](https://play.google.com/apps/internaltest/4701581786011345407). Yönetilen yayınlama kapalı. Üretime veya incelemeye 4.0 gönderilmedi.

Telefonda mevcut oyunu silmeden güncelleyin. Seviye, XP ve rekoru kontrol edin. İlk parkurda kalibrasyon yapın, dört yönü ve duvarlı bir parkuru deneyin. Biraz uzun oynayıp gecikme ve ısınmayı gözleyin. Beşten az canla bir test reklamını tamamlayın, reklam içeriğine dokunmayın. Kapanışta ve yeniden açılışta aynı tek can artışını kontrol edin.

## Ödül kontrolü açık

[Ayrı SDK testi](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/53065361191) başarısız. Örnek reklam yüklendi ve gösterildi. Son gözlemde Android AdActivity hâlâ öndeydi. 105 saniyelik pencerede kazanım bildirimi görülmedi, bakiye 0 → 0 ve kalıcı kayıt 0. Bu sonuç tamamlanmış bir reklamın karşılıksız kaldığını kanıtlamaz. Başarılı uçtan uca ödül ve devam doğrulaması açık. Ödül koşulu gevşetilmedi. [Test ekranları](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/53065361191/artifacts/18372315216) GitHub oturumu gerektirebilir.

Çevrimdışı açılışta UMP 2 ağ hatası görüldü ve oyun açıldı. Bağlantı sağlanan örnek reklam denemelerinde banner ve ödüllü reklam yüklendi. Bu ölçüm gerçek kullanıcıların izin durumunu veya doluluk oranını belirlemez.
