<div align="center">

<img src="assets/arin-logo.png" width="112" alt="Arın logosu" />

# Arın

**macOS için hafif, açık kaynak disk temizleyici.**
Neyin yer kapladığını gösterir, siz onaylayınca temizler.

[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-0c5f58?style=flat-square&logo=apple)](https://github.com/atakanargn/arin-cleaner-app/releases/latest)
[![Sürüm](https://img.shields.io/github/v/release/atakanargn/arin-cleaner-app?style=flat-square&label=s%C3%BCr%C3%BCm&color=2edb8f)](https://github.com/atakanargn/arin-cleaner-app/releases/latest)
[![MIT](https://img.shields.io/badge/lisans-MIT-fac757?style=flat-square)](LICENSE)

**Türkçe** · [English](README.en.md)

### [İndir](https://github.com/atakanargn/arin-cleaner-app/releases/latest) · [Web sitesi](https://atakanargn.github.io/arin-cleaner-app/) · [Değişiklikler](CHANGELOG.md)

<img src="docs/img/01-overview-tr.png" width="860" alt="Arın özet ekranı" />

</div>

## Neden Arın?

- **Küçük.** Universal uygulama yaklaşık 3 MB, harici bağımlılık yok. Saf Swift ve SwiftUI.
- **Dikkatli.** Hiçbir şey tek tıkla silinmez. Dosyalar önce sepete, sonra Çöp Kutusu'na gider.
- **Tek izin.** Yalnızca Tam Disk Erişimi ister. Vermezseniz korumalı klasörleri sormadan atlar.
- **Gizli.** Ağ bağlantısı, hesap ya da analiz yok.

## Ne temizler?

| Bölüm | İçerik |
| --- | --- |
| **Önbellek** | Brave, Chrome, Edge, Arc, Vivaldi (tüm profiller) · VS Code, Cursor, Antigravity · Xcode, SwiftPM · npm, pnpm, Yarn, Bun, pip, uv, Go, Cargo, CocoaPods, Gradle, Homebrew, Playwright · Docker · Spotify |
| **Artıklar** | Silinmiş uygulamalardan kalan veriler, servis dosyaları ve Homebrew kayıtları |
| **Projeler** | `node_modules`, `.build`, `target`, `Pods`, `.venv`, `.next` ve benzerleri; kaç gündür dokunulmadığıyla |
| **Geliştirici** | Xcode, Android, Flutter, Go, Homebrew gibi araçların kapladığı yer |
| **Büyük dosyalar** | 100 MB üstü dosyalar, diskteki gerçek boyutlarıyla |
| **Sistem** | Eski macOS güncelleme dosyaları, iOS simülatörleri, sistem günlükleri, yerel snapshot'lar |

Çerezler, şifreler, yer imleri, geçmiş, eklentiler ve IDE ayarları önbellek listesine girmez.

## Ekranlar

| Temizle | Uygulamalar |
| :---: | :---: |
| ![Temizle](docs/img/02-clean-tr.png) | ![Uygulamalar](docs/img/03-apps-tr.png) |
| **Harita** | **Açık tema** |
| ![Harita](docs/img/04-map-treemap-tr.png) | ![Açık tema](docs/img/08-overview-light-tr.png) |

<sub>Görüntülerde örnek veri kullanıldı.</sub>

## Kurulum

### Homebrew

```bash
brew install --cask atakanargn/tap/arin-cleaner && xattr -dr com.apple.quarantine /Applications/Arin.app
```

İlk bölüm Arın'ı kurar. İkincisi macOS'in ilk açılış engelini kaldırır; uygulama Apple tarafından onaylı (notarized) olmadığı için gerekir. Kendiniz karar vermek isterseniz yalnızca ilk bölümü çalıştırın.

Sonra Arın'ı açın, **Tam Disk Erişimi** verin ve uygulamayı yeniden başlatın.

Güncellerken `install` yerine `upgrade` yazın, kaldırmak için `brew uninstall --cask arin-cleaner` kullanın.

### DMG

1. [Son sürümden](https://github.com/atakanargn/arin-cleaner-app/releases/latest) `.dmg` dosyasını indirip **Arın**'ı Uygulamalar'a sürükleyin.
2. Uygulama Apple tarafından onaylı (notarized) değil, macOS ilk açılışta engeller. Terminal'de bir kez çalıştırın:
   ```bash
   xattr -dr com.apple.quarantine /Applications/Arin.app
   ```
3. Arın'ı açın, **Tam Disk Erişimi** verin ve uygulamayı yeniden başlatın.

### İzinler neden tekrar sorulur?

macOS izni uygulamanın imzasına bağlar. Hazır sürüm ad-hoc imzalıdır: izin bir kez verilir, aynı sürümde tekrar sorulmaz, yeni sürüme geçince bir kez daha verilir. Kaynaktan derlerken `build_app.sh`, Keychain'deki Apple Development sertifikanızı bulursa onunla imzalar ve izin yeni derlemelerde de geçerli kalır. Sertifika yoksa her derlemede yeniden izin gerekir.

## Kaynaktan derleme

Swift 5.10 ve üstü gerekir.

```bash
git clone https://github.com/atakanargn/arin-cleaner-app.git
cd arin-cleaner-app
./build_app.sh --install        # derler, imzalar, /Applications'a kopyalar
swift test                      # testler
./scripts/package_release.sh --universal   # DMG, ZIP ve SHA-256
```

## Güvenlik

- **Çöp Kutusu varsayılandır.** Yönetici izni isteyen dosyalar da Çöp Kutusu'na taşınır. Docker, simülatör ve günlük temizliği gibi geri alınamayan işlemler işaretlenir ve ayrı onay ister.
- **Git korumalıdır.** Takip edilen klasörler, `.git` ve depo kökleri silinemez. Git yanıt vermezse klasör takipli sayılır.
- **Kilitli yollar.** Sistem klasörleri, `~/.ssh`, Keychain, tarayıcı oturum dosyaları ve IDE ayarları silinemez. Sembolik bağlantılar çözülerek denetlenir.
- **Açık uygulamalar** varsayılan olarak atlanır.
- **Dürüst ölçüm.** Hardlink'ler bir kez sayılır, başka disklere geçilmez. Yarım kalan ölçüm `≥` ile gösterilir.
- Bir klasöre `dont_delete` adlı dosya koyarsanız Arın o klasörü silmez.

Çöp Kutusu'na taşımak yer açmaz. Alan, **Çöpü Boşalt** dedikten sonra açılır.

## Kısayollar

| Kısayol | İşlev |
| --- | --- |
| `⌘R` | Yeniden tara |
| `⇧⌘K` | Tüm saf önbellekleri sepete ekle |
| `⇧⌘L` | Türkçe / İngilizce |

Terminal sevenler için `./clean_all.sh --dry-run` aynı önbellekleri silmeden raporlar.

## Lisans

[MIT](LICENSE) © Atakan Argın
