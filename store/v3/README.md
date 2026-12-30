# 10 Sec Rush 3.0 • Play hazırlığı
Bu klasördeki materyaller yayına gönderilmedi. 3.0 mağaza sürümü için eski store/PLAY.md, tanıtım filmi ve 2.x görselleri yerine v3/ altını kullanın.

- en ve tr dizinleri başlık, kısa ve uzun açıklama, değişiklik notu ve sekizer PNG içerir. İngilizce için en-US, Türkçe için tr-TR seçin. PNG’ler 1080×1920 Flutter görüntüleridir. İlk puanlar ve rakipler yerel test girdileriyle üretilmiştir. Reklam yoktur.
- icon.png 512×512, feature.png 1024×500. Özgün vektörler assets/icon/rush.svg ve feature.svg. Android launcher yoğunlukları uygulamada güncellendi.
- rush.mp4 720×1280, 20 kare/sn, 14,4 sn. Flutter testinde bir tur programlı dokunuşlarla oynanır. Ses katmanı oyun motorundaki özgün sentez ile sonradan eşleştirildi. Cihaz FPS ölçümü değildir. Google Play önizleme videosu için uygun YouTube bağlantısı ayrıca gerekir. Harici yükleme yapılmadı.
- Görüntüleri yeniden üretirken mkdir -p /tmp/rushfinal çalıştırın. FONT_DIR değişkenini Flutter SDK bin/cache/artifacts/material_fonts dizinine ayarlayın. CAPTURE=1 FILM=1 flutter test test/store_capture.dart komutu ekranları ve kaynak kareleri üretir. Rastgele hedefler, skor kodları ve teklifler değişebilir.
- Android ve veri güvenliği kontrolleri için RUSH3_PROGRESS.md ve DATA-SAFETY.md belgelerine bakın. Gizlilik sayfasını ve beyanı üretim öncesi eşleştirin.
