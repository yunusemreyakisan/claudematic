<p align="center">
  <img src="docs/images/icon.png" alt="" height="160">
</p>

<h1 align="center">Claudematic</h1>

<p align="center">
  A lightweight macOS menu bar app that shows your remaining Claude usage at a glance.
</p>

<p align="center">
  <a href="https://github.com/yunusemreyakisan/claudematic/releases/latest"><img alt="Mac için indir" src="docs/images/download.svg" height="44"></a>
</p>

<p align="center">
  <sub>macOS 14 ve üstü · Apple Silicon ve Intel</sub>
</p>

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.png">
  <img alt="Menü çubuğundaki gösterge ve açılan pencere: solda limitin %72'si, sağda %18'i kalmış" src="docs/images/hero-light.png">
</picture>

<br>
<br>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/gauge-dark.png">
    <img alt="İbresi kalan limite göre hareket eden gösterge ikonu" src="docs/images/gauge-light.png" height="72">
  </picture>
</p>

<p align="center">
  <strong>Bir bakışta.</strong> Menü çubuğundaki ibre ve yüzde, 5 saatlik limitten kalanı gösterir.<br>
  <strong>Tek tıkla.</strong> Büyük gösterge dolar, haftalık limit ve sıfırlanma süreleri altında.<br>
  <strong>Zamanında.</strong> Limit azalınca turuncuya, bitmeye yakın kırmızıya döner.<br>
  <strong>Sessizce.</strong> 5 dakikada bir yenilenir, bu sorgu limitinden harcamaz.
</p>

<br>

## Kurulum

[Claude Code](https://code.claude.com/docs/en/setup) ve Pro ya da Max gibi limiti olan bir plan gerekir.

```sh
brew install --cask yunusemreyakisan/tap/claudematic
```

Veya elle:

1. [Son sürümü](https://github.com/yunusemreyakisan/claudematic/releases/latest) indir, **Claudematic**'i **Uygulamalar** klasörüne taşı.
2. Aç. macOS engellerse **Sistem Ayarları → Gizlilik ve Güvenlik → Yine de Aç**.
3. Menü çubuğunda "Giriş yap" yazıyorsa tıkla ve tarayıcıda girişi tamamla.

<sub>Claudematic şifreni ve oturum anahtarını görmez. Limiti bilgisayarındaki <code>claude</code> komutuna sorar. Mac açılınca kendiliğinden başlar, Giriş Öğeleri'nden kapatabilirsin.</sub>

<details>
<summary>Kaynaktan derle</summary>

```sh
git clone https://github.com/yunusemreyakisan/claudematic && cd claudematic
swift test
./build.sh
```

Xcode gerekir. Sonuç `build/Claudematic.app` olarak çıkar.

</details>

<p align="center">
  <sub><a href="LICENSE">MIT lisansı</a> · Kişisel bir projedir, Anthropic ile bağlantısı yoktur.</sub>
</p>
