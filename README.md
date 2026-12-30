<div align="center">

<img src="assets/arin-logo.png" width="128" height="128" alt="Arın Logo" />

# arin-disk-studio

**Türkçe** · [English](README.en.md)

**macOS için ultra hafif, sıfır harici bağımlılıklı native disk görselleştirici, uygulama bileşen denetçisi ve sıfır-zarar önbellek temizlik stüdyosu.**

[![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-000000?style=flat-square&logo=apple)](https://github.com/atakanargn/arin-disk-studio/releases/latest)
[![Swift](https://img.shields.io/badge/Swift-5.10%2B-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org/)
[![Engine](https://img.shields.io/badge/Engine-POSIX%20lstat%20%2F%20APFS-18D4E8?style=flat-square)](#güvenlik-ve-ölçüm-mimarisi)
[![Sürüm](https://img.shields.io/badge/sürüm-v1.0.0-22C55E?style=flat-square)](https://github.com/atakanargn/arin-disk-studio/releases/tag/v1.0.0)
[![Lisans](https://img.shields.io/badge/lisans-MIT-green?style=flat-square)](LICENSE)

**Arın**, kurulu uygulamalara, kullanıcı ayarlarına, tarayıcı profillerine, Git repolarına ve veritabanlarına zarar vermeden macOS diskinizde nelerin yer kapladığını şeffaf biçimde görselleştirir ve kontrollü temizlik yapmanızı sağlar. Saf **SwiftUI + AppKit + POSIX** ile derlenen ~`1.3 MB` native ikili dosyası, etkileşimli **Treemap & Sunburst** disk haritası, uygulama bileşen ağacı, geliştirici build tarayıcısı ve tek seferlik Touch ID / yönetici onaylı sistem temizleyicileri sunar.

[v1.0.0 macOS Universal (.dmg) İndir](https://github.com/atakanargn/arin-disk-studio/releases/tag/v1.0.0) · [Değişiklik Geçmişi](CHANGELOG.md)

<br />

<img src="screenshots/01-overview.png" width="840" alt="Arın Özet Stüdyosu — macOS" />

</div>

---

## Ekran Görüntüleri

| Güvenli Önbellek Merkezi (`Safe Cache`) | Uygulamalar & Bileşen Denetçisi |
| :---: | :---: |
| ![Güvenli Önbellek Merkezi](screenshots/02-safe-cache.png) | ![Uygulamalar ve Bileşen Denetçisi](screenshots/03-apps-components.png) |
| **Etkileşimli Disk Haritası (`Treemap`)** | **2-Halkalı Disk Haritası (`Sunburst`)** |
| ![Disk Haritası Treemap](screenshots/04-disk-map-treemap.png) | ![Disk Haritası Sunburst](screenshots/05-disk-map-sunburst.png) |
| **Geliştirici Araçları & Docker / Projeler** | **Artıklar, Büyük Dosyalar & Sistem Temizliği** |
| ![Geliştirici ve Projeler](screenshots/06-developer-projects.png) | ![Artıklar ve Sistem Temizliği](screenshots/07-orphans-system.png) |

---

## Özellikler

### Disk Özet Stüdyosu & Canlı Menü Çubuğu
- **APFS Kapasite Halkası** — Gerçek kullanılan, boş ve APFS *Purgeable* alanları tek bakışta gösterir.
- **Kategori Dağılımı & Hızlı Kazançlar** — Saf önbellekler, kaldırılmış uygulama artıkları, proje build çıktıları ve geliştirici SDK'ları için anlık özet kartları.
- **Menü Çubuğu (`MenuBarExtra`)** — Üst çubukta canlı boş SSD alanı, tek tıkla yeniden tarama ve stüdyo erişimi.
- **Canlı Çift Dil (`TR` / `EN`)** — Varsayılan Türkçe, üst bar veya `Cmd + Shift + L` ile yeniden başlatmadan anında İngilizce geçişi.

### Sıfır-Zarar Güvenli Önbellek Merkezi (`Safe Cache`)
Ayarlara, oturumlara, yer imlerine, eklentilere ve veritabanlarına dokunmadan yalnızca yeniden üretilen saf önbellekleri sınıflandırır:
- **IDE & Editörler** — Antigravity IDE (`CachedData`, `Cache`, `logs`, `GPUCache`), VS Code ve Cursor önbellekleri (`User/` ayarları ve eklentiler korunur).
- **Tarayıcılar** — Brave ve Google Chrome sistem cache, `component_crx_cache`, `Service Worker/CacheStorage` ve GPU/Dawn shader önbellekleri (çerezler, şifreler, yer imleri ve geçmiş korunur).
- **Xcode & Swift** — `DerivedData`, `Interface Builder Support`, `CoreSimulator/Caches`, `SwiftPM` ve isteğe bağlı `iOS DeviceSupport`.
- **Geliştirici Araçları** — `go-build`, `gopls`, `~/go/pkg/mod`, `uv`, `pip`, `npm`, `bun`, `node-gyp`, Homebrew indirme cache'i, `.dartServer`, `.pub-cache`, Arduino, Gradle, TypeScript.
- **Çalışan Uygulama Koruması** — `NSWorkspace` ile aktif uygulamaları algılar; açık uygulamaların kilitli cache dosyalarını güvenlik amaçlı uyarır ve atlar.

### Uygulamalar & Bileşen Denetçisi
- `/Applications` ve `~/Applications` altındaki tüm uygulamaları yalnızca `.app` boyutuna göre değil, **Toplam Ayak İzi**ne göre sıralar.
- Her uygulama için `.app`, `Application Support`, `Caches`, `Containers`, `Group Containers`, `Preferences`, `Logs`, `LaunchAgents/Daemons` ve geliştirici SDK dizinlerini tek bileşen ağacında listeler.
- Tek tıkla **"Sadece Cache'leri Sepete Ekle"** aksiyonu ile uygulama verilerine dokunmadan önbellekleri seçebilirsiniz.

### Etkileşimli Disk Haritası (`Treemap` & `Sunburst`)
- **120 FPS Single-Pass `Canvas`** — Squarified **Treemap** ve 2-halkalı **Sunburst** görünümleri arasında anında geçiş.
- **Drill-Down & Breadcrumb** — Herhangi bir blok veya dilime tıklayarak klasör içine dalın, `~`, `~/Library`, `/Applications`, `/Library`, `/opt/homebrew`, `/usr/local` veya kendi seçtiğiniz özel klasörleri anında haritalayın.
- **Anlık İnceleme** — Hover HUD, yan listeden `Finder'da Göster`, `Terminal'de Aç` ve doğrudan `Temizlik Sepetine Ekle`.

### Geliştirici & Proje Build Tarayıcısı
- **SDK & Paket Yöneticileri** — Xcode, Go, Flutter, Android SDK/NDK, ESP-IDF, Arduino, Apple Silicon `/opt/homebrew` ve eski `/usr/local` yan yana görünürlük.
- **Canlı Docker / OrbStack Durumu** — `docker system df` çıktısını canlı okuyup build cache ve kullanılmayan imajları (volume ve DB'lere dokunmadan) sepete ekleme.
- **Proje Build Çıktıları** — Seçtiğiniz proje kök klasörlerinde (`~/Documents/Github`, `~/Desktop` veya özel dizinler) `node_modules`, `build`, `.build`, `.dart_tool`, `target`, `Pods`, `.next`, `.venv`, `__pycache__` klasörlerini **Git-tracked koruması** ve pasiflik süresi ("X gündür pasif") ile listeler.

### Artıklar, Büyük Dosyalar & Resmi Sistem Temizleyicileri
- **Kaldırılmış Uygulama Artıkları (`Orphans`)** — Kurulu olmayan uygulamalardan kalan `Docker.raw` (sparse VM imajı), oyun/wrapper verileri, eski `LaunchDaemons` ve eksik Brew Cask kayıtlarını tespit eder.
- **Büyük Dosya Bulucu (`100 MB+` / `1 GB+`)** — Sparse dosyalarda hem **gerçek fiziksel disk boyutunu** hem **mantıksal boyutu** yan yana gösterir.
- **Resmi Apple Sistem Temizleyicileri (Tek Seferlik Touch ID / Şifre)** — SIP uyumlu ve resmi araçlarla uygulama içinden temizlik:
  - **Eski macOS Güncelleme Yükü**: SIP korumalı `Locked Files` klasörüne dokunmadan `/System/Volumes/Data/macOS Install Data/UpdateBundle` temizliği.
  - **iOS Simulator Runtime & dyld Cache**: Resmi `xcrun simctl runtime delete all` ve `dyld_shared_cache remove --all`.
  - **Birleşik Sistem Günlükleri (`diagnostics`)**: Resmi `/usr/bin/log erase --all` ile `logd` bozulmadan sıfırlama.
  - **APFS Yerel Snapshot'lar**: Resmi `tmutil thinlocalsnapshots` ile güvenli inceltme.

---

## Güvenlik ve Ölçüm Mimarisi

- **Mount Sınırı (`st_dev`) Koruması** — APFS mount sınırlarını aşmaz; sanal iOS Simülatör hacimlerini veya OrbStack/iCloud FUSE mount'larını çift saymaz ve kilitlenmez.
- **Fiziksel Blok & Hardlink Doğruluğu** — `st_blocks * 512` ve hardlink inode tekilleştirmesi ile gerçek SSD tüketimini ölçer.
- **TCC / Tam Disk Erişimi Farkındalığı** — İzin yoksa korumalı Container'larda sistem diyaloğu yığını oluşturmadan güvenle atlar; tek tıkla `Sistem Ayarları > Tam Disk Erişimi` açar.
- **Ön-Onaylı Temizlik Sepeti & Çöp Kutusu Varsayılanı** — Hiçbir dosya tek tıkla silinmez. Varsayılan aksiyon geri alınabilir **Çöp Kutusuna Taşı** (`FileManager.trashItem`) modudur; kalıcı silme açık onay kutusu ister. Root-sahipli veya sistem öğeleri tek bir macOS Touch ID / yönetici şifresi penceresinde toplanır.
- **Değiştirilemez Koruma Listesi (`SafetyGuard`)** — `/System`, `/usr/bin`, `~/.ssh`, `~/.gnupg`, `Keychains`, `CloudKit`, `.git`, `dont_delete`, tarayıcı `Cookies`/`Login Data`/`Bookmarks` ve IDE `User/` ayarları kalıcı olarak engellenmiştir.

---

## Kurulum & Çalıştırma

### 1. Hazır macOS Paketi (Universal: Apple Silicon + Intel)
1. [Releases sayfasından](https://github.com/atakanargn/arin-disk-studio/releases/tag/v1.0.0) **`Arin-1.0.0-macos-universal.dmg`** dosyasını indirin.
2. DMG dosyasını açıp **`Arin.app`** uygulamasını **`Applications`** klasörüne sürükleyin.
3. Açık kaynak sürüm ad-hoc imzalı olduğundan ilk açılışta macOS Gatekeeper uyarısı çıkarsa terminalde bir kez çalıştırın:
   ```bash
   xattr -cr /Applications/Arin.app
   ```
4. **Arın** uygulamasını açın. WhatsApp/Safari/Mail gibi korumalı Container boyutlarını da görmek için üst bardaki erişim rozetinden **Tam Disk Erişimi** iznini verebilirsiniz.

### 2. Kaynak Koddan Derleme
Gereksinimler: macOS 13.0+, Swift 5.10+.

```bash
git clone https://github.com/atakanargn/arin-disk-studio.git
cd arin-disk-studio

./build_app.sh
open Arin.app
```

Universal `.dmg`, `.zip` ve `SHA256SUMS.txt` paketleri üretmek için:

```bash
./scripts/package_release.sh --universal
```

### 3. Eşlik Eden Saf-Cache CLI Betiği (`clean_all.sh`)

Terminalden hızlı saf önbellek analizi ve temizliği yapmak için:

```bash
./clean_all.sh --dry-run      # Sadece analiz raporu (hiçbir dosya silmez)
./clean_all.sh                # İnteraktif önizleme + onaylı saf cache temizliği
./clean_all.sh --deep-cache   # Ek olarak iOS DeviceSupport ve ~/go/pkg/mod
./clean_all.sh --flush-dns    # İsteğe bağlı macOS DNS cache yenileme
```

### Klavye Kısayolları

| Kısayol | İşlev |
| --- | --- |
| `Cmd + R` | Sistemi yeniden tara |
| `Cmd + Shift + K` | Tüm saf önbellekleri Temizlik Sepetine ekle |
| `Cmd + Shift + L` | Arayüz dilini değiştir (`TR` / `EN`) |

---

## Proje Yapısı

```text
arin-disk-studio/
├── Package.swift
├── README.md                          # Türkçe ana dokümantasyon
├── README.en.md                       # İngilizce dokümantasyon
├── CHANGELOG.md                       # Türkçe & İngilizce sürüm notları
├── LICENSE                            # MIT Lisansı
├── build_app.sh                       # WMO stripped macOS release derleme ve imzalama
├── clean_all.sh                       # Eşlik eden sıfır-zarar saf önbellek CLI betiği
├── .github/workflows/build.yml        # macOS CI derleme ve paketleme iş akışı
├── assets/
│   └── arin-logo.png                  # Özel vektörel Arın logosu
├── screenshots/                       # macOS uygulama ekran görüntüleri (7 ekran)
├── scripts/
│   ├── generate_icon.swift            # macOS .icns ve logo PNG üretici
│   └── package_release.sh             # Universal DMG, ZIP ve SHA256SUMS paketleyici
└── Sources/Arin/
    ├── ArinApp.swift                  # Pencere, komutlar ve MenuBarExtra giriş noktası
    ├── Localization/                  # Canlı TR / EN dil yöneticisi
    ├── Models/                        # APFS, Cache, App, DiskNode, Basket modelleri
    ├── Engine/                        # POSIX DiskScanner, CacheCatalog, AppInventory, Dev/Orphan, SafetyGuard, CleanupExecutor
    └── Views/                         # SwiftUI stüdyo görünümleri, Canvas Treemap/Sunburst ve Temizlik Sepeti
```

---

## Lisans

MIT Lisansı — detaylar için [LICENSE](LICENSE) dosyasına bakın.
