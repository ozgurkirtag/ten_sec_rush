# 10 Sec Rush · Google Play veri güvenliği çalışma formu

**Taslak. Gönderilmedi.** Paket `com.kirtagapps.tensecrush`. Form tek bir uygulamanın tüm dağıtılan sürümlerini kapsar. Reklamsız dahili test paketiyle sınırlı yanıt verilmemeli. Play'de görünen “toplanmıyor, paylaşılmıyor” beyanı reklamlı sürümler için gözden geçirilmeli.

## Başlangıç yanıtları

- Veri toplama veya paylaşma var mı? Reklamlı dağıtım için evet. Reklam içerir beyanı evet.
- Aktarım şifreli mi? Google Mobile Ads belgeleri TLS bildiriyor. Uygulamada özel sunucu veya şifresiz ağ isteği yok. Tüm aktif sürümler ve varsa AdMob arabuluculuk ortakları için doğrulayın.
- Kullanıcı hesabı oluşturuluyor mu? Hayır. Hesap silme bağlantısı uygulanmıyor. Yerel skorları ve tercihleri silmek için Android uygulama verileri temizlenebilir. Bu işlem Google'ın daha önce işlediği kayıtları silmez.
- Kişisel veri silme isteği mekanizması için SDK kayıtlarına kadar işleyen bir süreç doğrulanmadı. Yerel silmeyi uzaktan silme garantisi olarak işaretlemeyin.
- Bağımsız güvenlik incelemesi veya sertifikasyon iddiası yok.
- Politika adresi https://ozgurkirtag.github.io/10-sec-rush/ . Uygulamadaki Profil bağlantısı Android tarayıcısını açar. Canlı mağaza adresi onay sonrası değiştirilmeli.

## Veri türleri

Google Mobile Ads 25.5.0 ve UMP 4.0.0 bağımlılıkları, google_mobile_ads 9.3.0 üzerinden gelir. Aşağıdaki öneriler reklamlı sürüme ve Google'ın SDK açıklamasına dayanır. “Toplanıyor” ve “paylaşılıyor” işaretlerinin ikisini de değerlendirin. Gerçek yapılandırma ek veri türleri ve istisnalar doğurabilir.

| Play alanı | Öneri | Amaç ve dayanak |
| --- | --- | --- |
| Yaklaşık konum | Toplanıyor ve paylaşılıyor | IP adresinden genel bölge, reklam, analiz ve kötüye kullanımı önleme |
| Kesin konum | Hayır | GPS, konum API'si veya arka plan takibi yok |
| Uygulama etkileşimleri | Toplanıyor ve paylaşılıyor | SDK açılış, dokunma ve video izleme olayları, reklam ve ölçüm |
| Kilitlenme günlükleri | Toplanıyor ve paylaşılıyor | SDK hata analizi |
| Tanılama | Toplanıyor ve paylaşılıyor | Açılış, donma ve enerji ölçümleri, analiz |
| Cihaz veya diğer kimlikler | Toplanıyor ve paylaşılıyor | Reklam ve uygulama grubu kimlikleri, analiz ve sahtekârlık önleme |
| Kişisel bilgiler / Kullanıcı kimlikleri | Panel ve SDK yapılandırmasına göre doğrula | Google geçerli oturumlarda hesap tanımlayıcıları işleyebilir. Oyunun kendi hesabı yok. |
| Diğer uygulama etkinliği | Puan ve seri yerelde | Sonuç metni yalnızca kullanıcı Android paylaşımını seçince seçilen uygulamaya gider, kendi sunucumuz yok |
| Kişiler, mesajlar, kamera, mikrofon, sağlık, finans | Kaynakta yok | Bu işlevleri sağlayan API veya izin yok |

Saklama belgesi olmadan geçici işleme muafiyeti seçmeyin. Kullanıcı tanımlayıcıyı sıfırlayabilse de reklam kişiselleştirmesini reddetmek tüm SDK veri iletimini durdurmaz. Veri türünü yalnızca gerçekten önlenebilen toplama için isteğe bağlı gösterin. Belirsiz türlerde gönderimden önce AdMob hesabındaki ortak listesini ve test cihazı ağ davranışını doğrulayın.

## İzinler ve reklamlar

- Uygulama API 36 hedefliyor. Play'in telefon güncellemeleri için kontrol edilen hedefi API 36. Android 17 / API 37 konum düğmesi ve hassas konum gerekçesi konum isteyen uygulamalar için geçerli. Uygulama konum istemiyor. İnternet üzerinden çıkarılan yaklaşık bölge ayrı veri güvenliği konusudur.
- Manifest birleştirmesinde hassas, yaklaşık ve arka plan konum izinleri kaldırılıyor. Paket kontrolü bu izinlerden birini görürse başarısız olur. Reklam kimliği izni varsa Android reklam kimliği beyanı reklam ve ilgili analiz amaçlarını yansıtmalı.
- UMP izin durumu reklamlı açılışta istenir. Reklam yükleme canRequestAds sonucuna bağlıdır. Gerekli olduğunda Profil içinde gizlilik tercihleri açılabilir. Gerekli AEA, Birleşik Krallık, İsviçre ve ABD eyalet mesajlarının AdMob'da yayın durumu doğrulanmadı. ABD için GPP sinyallerini SDK okur. Uygulama tüm kullanıcılara zorunlu RDP parametresi göndermiyor. Bölge ve işleme amacına göre ek kısıtlama gereğini değerlendirin.
- Yayın öncesi test cihazında izin verme, reddetme, geri alma, çevrimdışı açılış ve reklam gösterim hataları denenmeli. Hedef yaş beyanı ve çocuklara yönelik içerik kararı ayrıca doğrulanmalı. Bu form bir hukuki uygunluk sertifikası değildir.

## Resmi kaynaklar

[SDK veri bildirimi](https://developers.google.com/admob/android/privacy/play-data-disclosure) · [UMP](https://developers.google.com/admob/flutter/privacy) · [ABD eyaletleri ve GPP](https://developers.google.com/admob/flutter/privacy/us-states) · [Google Play izin politikası](https://support.google.com/googleplay/android-developer/answer/9888170?hl=en) · [Hedef API](https://developer.android.com/google/play/requirements/target-sdk)
