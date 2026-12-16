# 10 Sec Rush 2.0 • değerlendirme

## Başlangıç noktası

[Play kaydı](https://play.google.com/store/apps/details?id=com.kirtagapps.tensecrush) 10+ indirme, reklam ve 8 Ağustos 2026 güncellemesini gösteriyor. Kesin kurulum sayısı, geri dönüş, mağaza dönüşümü, cihaz performansı, reklam doluluğu ve gelir ölçülemedi. 1.2.0+12 bilgisi kaynak depodaki 4a7ea0c sürümüne ait. 13 bir sonraki aday kod. Play’de başka bir kanalda kullanılıp kullanılmadığı konsoldan teyit edilemedi.

| Eski görev | Korunabilecek yön | Sorun ve karar |
| --- | --- | --- |
| Seri dokunma | Hemen anlaşılır | Hız tek ölçüt. Şimşek'te erken tepkiye ceza eklendi. |
| Kırmızı kare | Görsel arama | Sabit renk yerine her soruda simge değişiyor. |
| Mavi daire | Birden çok hedef | Renge bağımlılık azaltıldı. İkizler'de her renk farklı simgeyle eşleşiyor. |
| Basılı tutma | Tek hareket | Turun üç saniyesi pasif. Yörünge’de anı oyuncu seçiyor. |
| Sayı bulma | Dikkat | Topla'da sonuç ve seçenekler değişiyor. |
| Sürükleme | El göz koordinasyonu | Ekran ve sürükleme mesafesi farkı var. Yankı'da kısa dokunma dizisi kullanıldı. |

Eski 10/8/6 saniyelik ilerleme yerine 10 saniyelik ortak süre var. Kaçınma ve hareketli hedefte farklı ekran boyutlarında hız ve erişim, ritimde ise ses gecikmesi testleri gerekiyor. İlk koleksiyon beş oyunla sınırlandı. Şimşek'te hız bonusu var, diğer oyunlarda üç isabette bir zorluk değişiyor. Rush toplamı farklı oyun bileşimlerinde değişebilir. Arkadaşa ver seçeneği aynı başlangıç tohumunu yeniden kullanır. Arkadaş karşılaştırması yerel. Bulut sıralaması yok.

[Focus](https://play.google.com/store/apps/details?id=com.tellmewow.focus) 5M+ indirme ve günlük alıştırmalar, [2 Player games](https://play.google.com/store/apps/details?id=com.JindoBlu.TwoPlayerGamesChallenge) 100M+ indirme ve tek cihazda rekabet sunuyor. Bu özelliklerin başarıya etkisi mağaza sayfasından ölçülemez. Burada günlük hedef isteğe bağlı. Gün kaçırınca kayıp yok. Başarı serisi tur içinde. Sınırlı Rush ve sonuçtan menüye dönme, oyuncuya doğal bir bitiş noktası veriyor.

## Reklam ve veri güvenliği için gönderim öncesi taslak

Mevcut AdMob uygulama kimliği, banner ve geçiş kimlikleri kaynaktan korundu. Birimlerin panelde etkinliği doğrulanmadı. Aynı yayımcının diğer uygulamasındaki sıklık ve zaman sınırı yaklaşımı kullanıldı. Banner ana menüde. Geçiş yalnızca sonuçtan menü düğmesine basıldığında, en az beş oturum ve 180 saniye sonra uygun. Ödüllü reklamın skoru etkileyebilmesi ve tekrar baskısı nedeniyle eklenmedi. LIVE_ADS varsayılan olarak kapalı. Reklam istekleri sadece açıkça etkinleştirilmiş Android release derlemesinde izin kontrolünden sonra başlar.

Play kaydında toplama ve paylaşım yok beyanı var. Politika bağlantısı Google Sites düzenleme sayfasına gidiyor ve oturum istiyor. Yayından önce herkese açık, oturumsuz çalışan politika URL'si ve uygulama içi erişim gerekli. Canlı reklam etkinleştirilmeden önce aşağıdaki aday beyanlar tüm dağıtılan sürümlerin gerçek trafiğiyle kontrol edilmeli.

| Play alanı | Reklamlı sürüm için kontrol |
| --- | --- |
| Yaklaşık konum | IP üzerinden bölge tahmini, toplama ve paylaşma |
| Uygulama etkinliği | Etkileşim ve reklam olayları, toplama ve paylaşma |
| Uygulama bilgileri ve performansı | Teşhis, çökme ve performans verilerini kontrol et |
| Cihaz veya diğer kimlikler | Reklam kimliği ve geçerli diğer tanımlayıcılar, toplama ve paylaşma |
| Amaçlar | Reklam, analiz, güvenlik ve sahtekârlık önleme |
| Aktarım | Google SDK aktarımda şifreleme bildiriyor. Tüm bileşenleri doğrula. |
| Hesap ve silme | Uygulama hesabı yok. Yerel veriler uygulama verileri temizlenince silinir. Google tarafındaki saklama ayrı. |

AdMob tarafında AEA, Birleşik Krallık ve İsviçre mesajı, ABD eyalet tercihleri, GPP ve gerekli durumlarda kısıtlı veri işleme kontrol edilmeli. UMP formu, ret, geri çekme, bağlantı kesilmesi, reklam yükleme ve gösterim hataları test cihazında denenmeli. Bu taslak hukuki uygunluk onayı değildir.

[Google SDK beyanı](https://developers.google.com/admob/android/privacy/play-data-disclosure) · [ABD eyaletleri](https://developers.google.com/admob/flutter/privacy/us-states) · [UMP](https://developers.google.com/admob/flutter/privacy)

## Test kapsamı

Flutter 3.50.3 altında 11 test geçti. Türkçe ve İngilizce tam oturum, 320×568 ve 800×1024 oyun alanları, 390×844 ekran kaydı, süre sınırı, hızlı çift giriş, doğru ve yanlış puanları, hafıza dizisi, zamanlama, Rush tekrarsızlığı, günlük ödül, eski kayıtlar, arkadaş sırası, arka plana geçiş ve reklam eşiği denendi. 100.000 sentetik girdi bir yerel çalışmada 106 ms sürdü. Bu süre Android kare hızı değildir. Görseller Flutter test çizimlerinden, video otomatik oynanan kısa kesitlerden üretildi. Video sessizdir.

Fiziksel cihazda 1.x üzerine güncelleme, küçük ekran ve yatay yön, kesintiden dönüş, ses, titreşim, paylaşım, termal performans ve kare süreleri ayrıca doğrulanmalı. Kişisel verileri kaydetmeden Play Vitals, mağaza dönüşümü ve oyuna geri dönüş oranları yeni sürüm öncesi ve sonrası karşılaştırılabilir.
