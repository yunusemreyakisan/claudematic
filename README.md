# Claudematic

<img src="docs/ikon.png" width="96" alt="Claudematic ikonu">

Claude plan limitinden ne kadar kaldığını Mac'in üst barında gösterir.

<img src="docs/ekran.png" width="300" alt="5 saatlik ve haftalık limitin kalan yüzdesini gösteren pencere">

- Solda Claude ikonu, sağında 5 saatlik limitten **kalan** yüzde durur. Tıklayınca haftalık limit ve sıfırlanma süreleri görünür.
- 5 dakikada bir yenilenir.
- Kullanım %75'i geçince turuncu, %90'ı geçince kırmızı olur.
- Mac açılınca kendiliğinden başlar.

## Gerekenler

- macOS 14 veya üstü (Apple Silicon veya Intel)
- Claude Pro veya Max gibi plan limiti olan bir hesap
- [Claude Code](https://code.claude.com/docs/en/setup). Terminal'de kurmak için:

  ```bash
  curl -fsSL https://claude.ai/install.sh | bash
  ```

## Kurulum

1. [Son sürümden](../../releases/latest) `Claudematic.zip` dosyasını indir ve aç.
2. `Claudematic.app` dosyasını **Uygulamalar** klasörüne taşı ve çift tıkla.
3. macOS uygulamayı açmazsa uyarıyı kapat, **Sistem Ayarları › Gizlilik ve Güvenlik** bölümünün altındaki **Yine de Aç** düğmesine bas. Bu yalnızca ilk açılışta gerekir, çünkü uygulama Apple tarafından onaylanmış (notarized) değil.
4. Üst barda "Giriş yap" yazıyorsa tıkla, düğmeye bas ve tarayıcıda Claude hesabınla girişi tamamla.

## Kaldırma

Uygulamadan **Çıkış**'a bas, sonra `Claudematic.app` dosyasını çöpe at.

## Gizlilik

Claudematic şifreni veya oturum anahtarını görmez. Limiti bilgisayarındaki `claude` komutuna sorar, başka bir yere veri göndermez. Bu sorgu limitinden harcamaz.

Sorgu Claude Code içinde deneysel olarak işaretli. Biçimi değişirse uygulama hata gösterir ve güncellenmesi gerekir.

## Kaynaktan derleme

Xcode gerekir.

```bash
swift test
./build.sh
```

Sonuç `build/Claudematic.app` olarak çıkar.

---

Bu kişisel bir projedir, Anthropic ile bağlantısı yoktur.
