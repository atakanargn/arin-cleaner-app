# Değişiklik Geçmişi / Changelog

**arin-cleaner-app** projesinin tüm önemli sürümleri burada belgelenir.
All notable changes to **arin-cleaner-app** are documented here.

---

## [1.1.0] - 2027-01-01

### Türkçe
**İzinler**
- Yerel derlemeler varsa Apple Development sertifikasıyla imzalanır; verilen izin yeni derlemelerde kaybolmaz.
- Tam Disk Erişimi yokken korumalı klasörlere hiç dokunulmaz, açılışta izin penceresi çıkmaz.

**Güvenlik**
- Git'in takip ettiği çok büyük klasörler "takip edilmiyor" görünebiliyordu. Düzeltildi; Git yanıt vermezse klasör korunur.
- "Çöp Kutusuna Taşı" modunda yönetici izni isteyen dosyalar kalıcı siliniyordu. Artık Çöp Kutusu'na taşınır.
- Geri alınamayan sistem işlemleri işaretlenir ve ayrı onay ister.
- `.git` içeriği, depo kökleri ve sembolik bağlantı arkasındaki korumalı yollar silinemez.
- Alt klasörlerdeki uygulamalar ve komut satırı araçları artık "artık" sayılmaz.
- JetBrains ve Android Studio'nun Yerel Geçmiş verisi artık saf önbellek sayılmaz.

**Yeni**
- Çöpü Boşalt düğmesi; "yer açıldı" ile "Çöp Kutusu'nda" ayrı gösterilir.
- Tüm tarayıcı profilleri, Edge, Arc, Vivaldi, pnpm, Yarn, Cargo, CocoaPods ve Playwright.
- Açık tema, dört sekmeli sade arayüz, kalıcı proje klasörleri.

**Hız ve boyut**
- `getattrlistbulk` tabanlı tarayıcı; aynı klasör bir taramada bir kez ölçülür, harita sekmesi açılınca taranır.
- Universal uygulama 4,2 MB'tan yaklaşık 3 MB'a indi.

### English
**Permissions**
- Local builds are signed with an Apple Development certificate when available, so granted permissions survive rebuilds.
- Without Full Disk Access, protected folders are not touched and no permission dialog appears at launch.

**Safety**
- Very large folders tracked by Git could be reported as untracked. Fixed; if Git does not answer, the folder stays protected.
- In "Move to Trash" mode, files needing administrator rights were deleted permanently. They now go to the Trash.
- Irreversible system actions are marked and need a separate confirmation.
- `.git` contents, repository roots and protected paths behind symbolic links cannot be deleted.
- Apps in subfolders and command-line tools are no longer reported as leftovers.
- Local History of JetBrains IDEs and Android Studio no longer counts as a safe cache.

**New**
- Empty Trash button; "freed" and "in the Trash" are reported separately.
- All browser profiles, Edge, Arc, Vivaldi, pnpm, Yarn, Cargo, CocoaPods and Playwright.
- Light theme, a simpler four-tab interface, remembered project folders.

**Speed and size**
- Scanner based on `getattrlistbulk`; a folder is measured once per scan, and the map is scanned when its tab opens.
- The universal app went from 4.2 MB to about 3 MB.

---

## [1.0.0] - 2026-12-30

### Türkçe — Yenilikler
- **POSIX + APFS Hızlı Tarama Motoru**: `st_dev` mount sınırı koruması (sanal simülatör/FUSE çift sayımını önler), fiziksel blok (`st_blocks * 512`) ölçümü, hardlink inode tekilleştirmesi ve kilitlenmeyen TCC/Full Disk Access yönetimi.
- **Özet Stüdyosu**: Canlı APFS kapasite halkası, kategori bazlı yığın barı, saf cache / uygulama artığı / proje build KPI kartları ve tek tıkla saf önbellek sepeti.
- **Güvenli Önbellek Merkezi (`Safe Cache`)**: IDE'ler (Antigravity IDE, VS Code, Cursor), tarayıcılar (Brave, Chrome), Xcode (`DerivedData`, `IB Support`, `SwiftPM`), geliştirici araçları (`go-build`, `gopls`, `uv`, `pip`, `npm`, `bun`, `node-gyp`, Homebrew, `dartServer`, Arduino), Spotify, `~/Library/Logs` ve Docker build cache için sıfır-zarar temizlik. Çalışan uygulamaları (`NSWorkspace`) otomatik tespit edip korur.
- **Uygulamalar & Bileşen Denetçisi**: `/Applications` ve `~/Applications` altındaki tüm uygulamaların `.app`, `Application Support`, `Caches`, `Containers`, `Group Containers`, `Preferences`, `Logs` ve `LaunchAgents/Daemons` ayak izini bileşen bazlı listeler; tek tıkla yalnızca cache'leri sepete ekler.
- **Etkileşimli Disk Haritası (`Treemap` & `Sunburst`)**: 120 FPS single-pass `Canvas` Treemap ve 2-halkalı Sunburst görünümü, tıklayarak klasör içine dalma (drill-down), breadcrumb ve özel klasör tarayıcı.
- **Geliştirici & Proje Build Tarayıcısı**: Xcode, Go, Flutter, Android SDK, ESP-IDF, Homebrew (`/opt/homebrew` & `/usr/local`), canlı Docker/OrbStack `df` durumu ve Git korumalı proje build tarayıcısı (`node_modules`, `build`, `.build`, `.dart_tool`, `target`, `Pods`, `.venv`).
- **Artıklar, Büyük Dosyalar & Sistem Temizleyicileri**: Kaldırılmış uygulama kalıntıları (ör. `Docker.raw`, eski `LaunchDaemons` ve `Caskroom` kayıtları), sparse dosyaları gerçek fiziksel boyutlarıyla gösteren büyük dosya bulucu ve tek seferlik macOS Touch ID / yönetici şifresiyle çalışan resmi sistem temizleyicileri (`macOS Install Data/UpdateBundle`, `xcrun simctl runtime delete`, `/usr/bin/log erase --all`, `tmutil thinlocalsnapshots`).
- **Temizlik Sepeti, Menü Çubuğu & CLI**: Varsayılan geri alınabilir **Çöp Kutusuna Taşı** (`FileManager.trashItem`), tek seferlik toplu yönetici onayı, canlı işlem günlüğü, menü çubuğu SSD göstergesi, canlı `TR` / `EN` dil geçişi ve eşlik eden sıfır-zarar `clean_all.sh` CLI betiği.
- **Marka & Paketleme**: Özel vektörel **Arın** amblemi, Universal (`arm64 + x86_64`) `.dmg`, `.zip` ve `SHA256SUMS.txt` sürüm paketleme.

---

### English — Added
- **High-Speed POSIX + APFS Scanner Engine**: `st_dev` mount-boundary guard (prevents mounted simulator/FUSE double-counting), true physical allocated block sizing (`st_blocks * 512`), hardlink inode deduplication, and non-blocking TCC / Full Disk Access handling.
- **Overview Studio**: Live APFS capacity ring gauge, stacked category breakdown bar, reclaimable KPI cards (Safe Caches, App Orphans, Project Builds), and one-click safe cache staging.
- **Safe Cache Center**: Zero-damage cache discovery across IDEs (Antigravity IDE, VS Code, Cursor), browsers (Brave, Chrome), Xcode (`DerivedData`, `IB Support`, `SwiftPM`), developer toolchains (`go-build`, `gopls`, `uv`, `pip`, `npm`, `bun`, `node-gyp`, Homebrew, `dartServer`, Arduino), Spotify, `~/Library/Logs`, and Docker build cache — with live running-app protection via `NSWorkspace`.
- **Apps & Component Inspector**: Maps every installed app in `/Applications` and `~/Applications` to its full footprint (`.app`, `Application Support`, `Caches`, `Containers`, `Group Containers`, `Preferences`, `Logs`, `LaunchAgents/Daemons`) with one-click cache-only staging.
- **Interactive Disk Map (`Treemap` & `Sunburst`)**: 120 FPS single-pass `Canvas` squarified Treemap and 2-ring Sunburst visualizer with hover HUD, click-to-drill-down navigation, breadcrumb trail, and custom folder picker.
- **Developer & Project Build Scanner**: Inspects Xcode, Go, Flutter, Android SDK, ESP-IDF, Homebrew (`/opt/homebrew` & `/usr/local`), live Docker/OrbStack `system df`, and Git-protected project build directories (`node_modules`, `build`, `.build`, `.dart_tool`, `target`, `Pods`, `.venv`).
- **Orphans, Large Files & Official System Cleaners**: Detects uninstalled app leftovers (such as sparse `Docker.raw`, orphaned `LaunchDaemons`, and missing Brew Casks), physical-vs-logical sparse large files, and official Apple system cleaners (`macOS Install Data/UpdateBundle`, `xcrun simctl runtime delete`, `/usr/bin/log erase --all`, `tmutil thinlocalsnapshots`) authorized via a single native macOS Touch ID / admin prompt.
- **Clean Basket, Menu Bar & Companion CLI**: Undoable **Move to Trash** default (`FileManager.trashItem`), batched single-prompt admin authorization, live action console, Menu Bar SSD gauge, live `TR` / `EN` language toggle, and companion zero-damage `clean_all.sh` script.
- **Brand & Packaging**: Custom vector **Arın** emblem, Universal (`arm64 + x86_64`) `.dmg`, `.zip`, and `SHA256SUMS.txt` release packaging.
