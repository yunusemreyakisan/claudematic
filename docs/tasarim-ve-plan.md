# Claudematic: tasarım ve plan

**Amaç:** Claude plan limitinin ne kadarının kullanıldığını ve ne kadarının kaldığını macOS üst barında göstermek.

## Kararlar

- **Veri:** Kurulu `claude` komutuna stream-json üzerinden `get_usage` isteği (`skip_behaviors: true`) gönderilir. Model çağrısı yapılmaz. Uygulama şifre veya oturum anahtarı görmez.
- **Seçilmeyen yollar:** Uygulama içinden claude.ai girişi (resmi değil, kolay bozulur); Claude Code durum satırı (yalnızca terminal kullanılırken güncellenir).
- **Yenileme:** 5 dakikada bir, Mac uykudan uyanınca ve veri 1 dakikadan eskiyse pencere açılınca.
- **Renk:** Pencerede normalde yeşil, %75'ten itibaren turuncu, %90'dan itibaren kırmızı.
- **Üst bar:** Solda uygulama ikonundaki göstergenin küçük hali, sağında **kalan** yüzde. Gösterilen limit 5 saatlik olandır. Başka bir limit uyarı eşiğini geçmiş ve daha doluysa o gösterilir.
- **Pencere:** Üst barda gösterilen limit ortada büyük bir göstergede, diğerleri altında kartta durur. Gösterge ve çubuklar **kalanı** gösterir, pencere her açıldığında gösterge dolar.
- **Animasyon:** İbre yalnızca değer değişince ve tıklayınca, bir saniyeden kısa hareket eder. Hareketi Azalt açıksa doğrudan yerine geçer.
- **Açılış:** Mac açılınca otomatik başlar, uygulamada ayarı yoktur. Sistem Ayarları › Genel › Giriş Öğeleri'nden kapatılabilir.
- **Hata:** Açıkça gösterilir. Eski veri varsa soluk ve "son bilinen" etiketiyle kalır.
- **Giriş:** Oturum yoksa "Giriş yap" butonu `claude auth login` komutunu çalıştırır, tarayıcı açılır, giriş bitince veri yenilenir.
- **Dil:** İngilizce ve Türkçe. Mac'in dil sırasını izler, uygun dil yoksa İngilizce açılır. Sistem Ayarları › Genel › Dil ve Bölge › Uygulamalar'dan yalnızca bu uygulama için değiştirilebilir.
- **Kapsam dışı:** Bildirimler, geçmiş grafiği, birden çok hesap.

## Bilinen risk

`get_usage` Claude Code içinde deneysel olarak işaretli. Biçimi değişirse uygulama yanlış sayı göstermek yerine hata verir ve güncellenmesi gerekir.

## Dosyalar

| Dosya | Görevi |
|---|---|
| `Sources/ClaudematicCore/Usage.swift` | Veri tipleri, eşikler, yanıtı okuma |
| `Sources/ClaudematicCore/Language.swift` | Dil seçimi ve iki dilli metinler |
| `Sources/ClaudematicCore/ClaudeCLI.swift` | `claude` komutunu bulma ve çalıştırma |
| `Sources/ClaudematicCore/NeedleMotion.swift` | İbrenin her anda nerede olduğu |
| `Sources/Claudematic/UsageModel.swift` | Durum, zamanlayıcı, giriş akışı |
| `Sources/Claudematic/Views.swift` | Açılan pencere |
| `Sources/Claudematic/Gauge.swift` | Üst bardaki gösterge ve hareketi |
| `Sources/Claudematic/App.swift` | Üst bar öğesi |
| `Tests/ClaudematicCoreTests/` | Okuma ve komut testleri |
| `build.sh` | `.app` paketini oluşturur |

## Testlerin kapsaması gerekenler

1. Yanıt geç gelirse girdi erken kapatılmaz, yanıt beklenir.
2. Komut takılırsa zaman aşımı çalışır ve süreç kapatılır.
3. Yanıttan önce başka satırlar veya uyarılar gelirse yine doğru okunur.
4. Oturum yok, planın limiti yok ve veri geçici olarak alınamıyor durumları birbirinden ayrılır.
5. Yüzde boşsa o limit atlanır, %0 sanılmaz.
