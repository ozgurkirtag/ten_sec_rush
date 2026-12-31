# 10 Sec Rush • Android 34 performans incelemesi

31 Aralık 2026. Sürüm 40 ile 41 aynı sanal Pixel 5 üzerinde, SwiftShader, uçak modu ve aynı test kayıtlarıyla ölçüldü. İki AAB'nin SHA-256 değerleri ve imza sertifikaları kontrol edildi. Bundletool ile aynı geçici anahtardan iki evrensel test APK'sı üretildi. Bu anahtar yalnızca ölçüm içindi. Play'deki imzalı paketler değişmedi.

[Beş mod, 20 ölçüm](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52895660327). Sıra 40, 41, 41, 40. Her kurulumda aynı Rush ısınma süresi, aynı mod sırası ve her mod için yeniden açılış. Classic için Flash, Chaos için ilk tur, Ghost için boş geçmiş. Geri sayım sonrasında yaklaşık 5,5 saniyelik otomatik çizim pencereleri. Hedefler rastgele dizilebilir. Aktif çarpışma, güç seçimleri, skor kaydı, dokunma gecikmesi ve reklam yüklemesi bu ölçüm kapsamında değil. Android SurfaceFlinger çıktısında uygulamanın sunum yapan SurfaceView katmanı seçildi ve mükerrer zaman damgaları ayıklandı. Her mod iki kez ölçüldü. P95 sütunları tekil ölçümlerin yüzde 95 kare süresi değerlerinin ortalamasıdır. Düşük süre daha iyi.

| Mod | 40 FPS | 41 FPS | 40 p95 ms | 41 p95 ms |
|---|---:|---:|---:|---:|
| Rush |18,205|18,095|87,29|84,61|
| Chaos |17,925|18,005|90,05|86,40|
| Ghost |18,035|17,595|85,66|93,34|
| Daily |18,155|18,490|89,38|89,73|
| Classic |18,125|17,850|89,10|84,79|
| Ortalama |18,089|18,007|88,30|87,77|

Ayrı sanal makinelerde ölçülen 28,2 ve 21 FPS sonuçlarındaki yaklaşık %25,5 düşüş bu testte tekrarlanmadı. Genel fark −%0,45. Sanal makine ve yazılım grafik yükü farklı olabildiğinden önceki düşüşün kesin nedeni belirlenemez. Rush ve Chaos ortak hedef önbelleğini kullanıyor. İki modda p95 düşmüş. Efekt azaltılmadı.

Fiziksel cihaz bağlı değil. Play Console'da bu paket için lansman öncesi cihaz raporu görüntülenmedi. [Firebase Test Lab Spark](https://firebase.google.com/docs/test-lab/usage-quotas-pricing) ücretsiz fiziksel test kotası sunuyor. Mevcut izinlerle kullanılabilir bir Spark projesi ve boş kota doğrulanamadığından ücret doğurabilecek bir test başlatılmadı. 60 FPS ve fiziksel dokunma gecikmesi için bu ölçümler kanıt değildir.

[Ghost kontrolü](https://github.com/ozgurkirtag/ten_sec_rush/actions/runs/52896935537). İlk karşılaştırmada Ghost p95 değeri 7,68 ms yükseldiği için yalnız Ghost tekrarlanarak sıra ters çevrildi. 41 → 40 → 40 → 41, kurulum başına üçer ölçüm, toplam 12 pencere. 40 ortalama 19,77 FPS ve 79,47 ms p95, 41 ortalama 19,78 FPS ve 80,13 ms p95. P95 farkı yuvarlanmamış değerlerle +0,67 ms. İlk testte görülen büyük fark tekrarlanamadı. Sürümler arasında tutarlı bir performans gerilemesi saptanmadı. Uygulama kodu ve görsel efektler korundu.
