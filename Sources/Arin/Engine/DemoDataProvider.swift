#if DEBUG
import SwiftUI
import AppKit

/// Populates a coordinator with realistic, privacy-safe sample data and renders
/// crisp 2x Retina PNG screenshots directly from the real SwiftUI views.
@MainActor
enum DemoSnapshotExporter {

    static func makeDemoCoordinator() -> AppCoordinator {
        let c = AppCoordinator()
        c.hasFullDiskAccess = true
        c.isScanning = false
        c.lastScanDuration = 2.4
        c.lastScanDate = Date()
        c.trashBytes = 3_420_000_000

        c.volumeStats = DiskVolumeStats(
            volumeName: "Macintosh HD",
            totalBytes: 245_100_000_000,
            rawAvailableBytes: 35_500_000_000,
            importantAvailableBytes: 37_200_000_000,
            opportunisticAvailableBytes: 24_000_000_000
        )

        c.cacheItems = [
            CleanableItem(id: "xcode.deriveddata", title: "Xcode · DerivedData", subtitleTR: "Proje derleme ve indeks önbelleği (ilk build yeniden üretir)", subtitleEN: "Build intermediates & index cache", path: "/Users/demo/Library/Developer/Xcode/DerivedData", cliAction: nil, category: .xcode, safety: .safeCache, physicalBytes: 6_150_000_000, logicalBytes: 6_150_000_000, fileCount: 41280, guardProcessName: "Xcode", isAppRunning: false, cleanDirectoryContentsOnly: false),
            CleanableItem(id: "dev.gobuild", title: "Go · Build Cache (go-build)", subtitleTR: "Derlenmiş Go paket önbelleği", subtitleEN: "Compiled Go build cache", path: "/Users/demo/Library/Caches/go-build", cliAction: nil, category: .devTools, safety: .safeCache, physicalBytes: 4_550_000_000, logicalBytes: 4_550_000_000, fileCount: 18420, guardProcessName: nil, isAppRunning: false, cleanDirectoryContentsOnly: false),
            CleanableItem(id: "browser.brave.caches", title: "Brave Browser · Sistem Önbelleği", subtitleTR: "Sayfa ve medya cache'i (çerez, şifre, yer imi korunur)", subtitleEN: "Page & media cache (cookies, passwords, bookmarks preserved)", path: "/Users/demo/Library/Caches/BraveSoftware", cliAction: nil, category: .browser, safety: .safeCache, physicalBytes: 1_620_000_000, logicalBytes: 1_620_000_000, fileCount: 9310, guardProcessName: "Brave Browser", isAppRunning: true, cleanDirectoryContentsOnly: false),
            CleanableItem(id: "xcode.ibsupport", title: "Xcode · Interface Builder Support", subtitleTR: "Storyboard / XIB simülatör derleme önbelleği", subtitleEN: "Storyboard / XIB simulator rendering cache", path: "/Users/demo/Library/Developer/Xcode/UserData/IB Support", cliAction: nil, category: .xcode, safety: .safeCache, physicalBytes: 1_040_000_000, logicalBytes: 1_040_000_000, fileCount: 1240, guardProcessName: "Xcode", isAppRunning: false, cleanDirectoryContentsOnly: false),
            CleanableItem(id: "browser.brave.crx", title: "Brave · Bileşen CRX Önbelleği", subtitleTR: "İndirilmiş bileşen arşiv önbelleği (component_crx_cache)", subtitleEN: "Downloaded component package cache", path: "/Users/demo/Library/Application Support/BraveSoftware/Brave-Browser/component_crx_cache", cliAction: nil, category: .browser, safety: .safeCache, physicalBytes: 822_000_000, logicalBytes: 822_000_000, fileCount: 92, guardProcessName: "Brave Browser", isAppRunning: true, cleanDirectoryContentsOnly: false),
            CleanableItem(id: "ide.antigravity.cacheddata", title: "Antigravity IDE · CachedData", subtitleTR: "Derlenmiş V8/Electron önbelleği (ayarlar ve konuşmalar korunur)", subtitleEN: "Compiled V8/Electron cache (settings preserved)", path: "/Users/demo/Library/Application Support/Antigravity IDE/CachedData", cliAction: nil, category: .ide, safety: .safeCache, physicalBytes: 690_000_000, logicalBytes: 690_000_000, fileCount: 418, guardProcessName: "Antigravity IDE", isAppRunning: false, cleanDirectoryContentsOnly: false),
            CleanableItem(id: "ide.antigravity.cache", title: "Antigravity IDE · Cache", subtitleTR: "HTTP ve arayüz önbelleği (ayarlar korunur)", subtitleEN: "HTTP and UI resource cache", path: "/Users/demo/Library/Application Support/Antigravity IDE/Cache", cliAction: nil, category: .ide, safety: .safeCache, physicalBytes: 630_000_000, logicalBytes: 630_000_000, fileCount: 2840, guardProcessName: "Antigravity IDE", isAppRunning: false, cleanDirectoryContentsOnly: false),
            CleanableItem(id: "xcode.swiftpm", title: "SwiftPM · Paket Önbelleği", subtitleTR: "Swift Package Manager indirme önbelleği", subtitleEN: "Swift Package Manager download cache", path: "/Users/demo/Library/Caches/org.swift.swiftpm", cliAction: nil, category: .xcode, safety: .safeCache, physicalBytes: 544_000_000, logicalBytes: 544_000_000, fileCount: 642, guardProcessName: nil, isAppRunning: false, cleanDirectoryContentsOnly: false),
            CleanableItem(id: "app.spotify", title: "Spotify · Akış Önbelleği", subtitleTR: "Müzik akış ve kapak görseli önbelleği (oturum korunur)", subtitleEN: "Audio streaming & artwork cache", path: "/Users/demo/Library/Caches/com.spotify.client", cliAction: nil, category: .appsAndLogs, safety: .safeCache, physicalBytes: 286_000_000, logicalBytes: 286_000_000, fileCount: 1850, guardProcessName: "Spotify", isAppRunning: false, cleanDirectoryContentsOnly: false),
            CleanableItem(id: "dev.uv", title: "Python · uv Cache", subtitleTR: "uv wheel/paket indirme önbelleği (kurulu .venv'ler korunur)", subtitleEN: "uv wheel/package download cache", path: "/Users/demo/.cache/uv", cliAction: nil, category: .devTools, safety: .safeCache, physicalBytes: 256_000_000, logicalBytes: 256_000_000, fileCount: 3120, guardProcessName: nil, isAppRunning: false, cleanDirectoryContentsOnly: false),
            CleanableItem(id: "xcode.devicesupport", title: "Xcode · iOS DeviceSupport Sembolleri", subtitleTR: "Bağlı iPhone hata ayıklama sembolleri (tekrar bağlayınca yeniden çekilir)", subtitleEN: "Connected iPhone debug symbols", path: "/Users/demo/Library/Developer/Xcode/iOS DeviceSupport", cliAction: nil, category: .xcode, safety: .rebuildable, physicalBytes: 7_080_000_000, logicalBytes: 7_080_000_000, fileCount: 8420, guardProcessName: "Xcode", isAppRunning: false, cleanDirectoryContentsOnly: false),
            CleanableItem(id: "dev.gomod", title: "Go · Modül Deposu (~/go/pkg/mod)", subtitleTR: "İndirilmiş Go modülleri (ilk build'de internetten tekrar iner)", subtitleEN: "Downloaded Go modules", path: "/Users/demo/go/pkg/mod", cliAction: nil, category: .devTools, safety: .rebuildable, physicalBytes: 2_250_000_000, logicalBytes: 2_250_000_000, fileCount: 34200, guardProcessName: nil, isAppRunning: false, cleanDirectoryContentsOnly: false)
        ]

        c.apps = [
            AppEntry(
                id: "/Applications/Xcode.app", name: "Xcode", bundleID: "com.apple.dt.Xcode", version: "26.6",
                bundlePath: "/Applications/Xcode.app", bundleBytes: 4_020_000_000,
                components: [
                    AppComponent(id: "x1", label: "iOS DeviceSupport (Cihaz Sembolleri)", path: "/Users/demo/Library/Developer/Xcode/iOS DeviceSupport", kind: .devData, safety: .rebuildable, physicalBytes: 7_080_000_000, logicalBytes: 7_080_000_000, isTCCProtected: false),
                    AppComponent(id: "x2", label: "DerivedData (Derleme Cache)", path: "/Users/demo/Library/Developer/Xcode/DerivedData", kind: .cache, safety: .safeCache, physicalBytes: 6_150_000_000, logicalBytes: 6_150_000_000, isTCCProtected: false),
                    AppComponent(id: "x3", label: "CoreSimulator dyld Cache", path: "/Library/Developer/CoreSimulator", kind: .devData, safety: .systemProtected, physicalBytes: 3_220_000_000, logicalBytes: 3_220_000_000, isTCCProtected: false),
                    AppComponent(id: "x4", label: "CommandLineTools", path: "/Library/Developer/CommandLineTools", kind: .devData, safety: .systemProtected, physicalBytes: 2_680_000_000, logicalBytes: 2_680_000_000, isTCCProtected: false),
                    AppComponent(id: "x5", label: "CoreSimulator Devices", path: "/Users/demo/Library/Developer/CoreSimulator/Devices", kind: .devData, safety: .rebuildable, physicalBytes: 1_610_000_000, logicalBytes: 1_610_000_000, isTCCProtected: false),
                    AppComponent(id: "x6", label: "Interface Builder Support", path: "/Users/demo/Library/Developer/Xcode/UserData/IB Support", kind: .cache, safety: .safeCache, physicalBytes: 1_040_000_000, logicalBytes: 1_040_000_000, isTCCProtected: false),
                    AppComponent(id: "x7", label: "SwiftPM Cache", path: "/Users/demo/Library/Caches/org.swift.swiftpm", kind: .cache, safety: .safeCache, physicalBytes: 544_000_000, logicalBytes: 544_000_000, isTCCProtected: false)
                ],
                isRunning: false, source: "/Applications"
            ),
            AppEntry(
                id: "/Applications/Brave Browser.app", name: "Brave Browser", bundleID: "com.brave.Browser", version: "159.1",
                bundlePath: "/Applications/Brave Browser.app", bundleBytes: 649_000_000,
                components: [
                    AppComponent(id: "b1", label: "Brave Caches (Saf Cache)", path: "/Users/demo/Library/Caches/BraveSoftware", kind: .cache, safety: .safeCache, physicalBytes: 1_620_000_000, logicalBytes: 1_620_000_000, isTCCProtected: false),
                    AppComponent(id: "b2", label: "Service Worker CacheStorage", path: "/Users/demo/Library/Application Support/BraveSoftware/Brave-Browser/Default/Service Worker/CacheStorage", kind: .cache, safety: .safeCache, physicalBytes: 995_000_000, logicalBytes: 995_000_000, isTCCProtected: false),
                    AppComponent(id: "b3", label: "component_crx_cache (Saf Cache)", path: "/Users/demo/Library/Application Support/BraveSoftware/Brave-Browser/component_crx_cache", kind: .cache, safety: .safeCache, physicalBytes: 822_000_000, logicalBytes: 822_000_000, isTCCProtected: false),
                    AppComponent(id: "b4", label: "Default Profil (Eklentiler/Geçmiş/Ayarlar)", path: "/Users/demo/Library/Application Support/BraveSoftware/Brave-Browser/Default", kind: .appSupport, safety: .userData, physicalBytes: 480_000_000, logicalBytes: 480_000_000, isTCCProtected: false)
                ],
                isRunning: true, source: "/Applications"
            ),
            AppEntry(
                id: "/Applications/Antigravity IDE.app", name: "Antigravity IDE", bundleID: "com.google.antigravity-ide", version: "2.10.0",
                bundlePath: "/Applications/Antigravity IDE.app", bundleBytes: 635_000_000,
                components: [
                    AppComponent(id: "a1", label: "CachedData (Saf Cache)", path: "/Users/demo/Library/Application Support/Antigravity IDE/CachedData", kind: .cache, safety: .safeCache, physicalBytes: 690_000_000, logicalBytes: 690_000_000, isTCCProtected: false),
                    AppComponent(id: "a2", label: "Cache (Saf Cache)", path: "/Users/demo/Library/Application Support/Antigravity IDE/Cache", kind: .cache, safety: .safeCache, physicalBytes: 630_000_000, logicalBytes: 630_000_000, isTCCProtected: false),
                    AppComponent(id: "a3", label: "User Ayarları & Eklentiler", path: "/Users/demo/Library/Application Support/Antigravity IDE/User", kind: .appSupport, safety: .userData, physicalBytes: 124_000_000, logicalBytes: 124_000_000, isTCCProtected: false)
                ],
                isRunning: true, source: "/Applications"
            ),
            AppEntry(
                id: "/Applications/OrbStack.app", name: "OrbStack", bundleID: "dev.kdrag0n.MacVirt", version: "2.3.2",
                bundlePath: "/Applications/OrbStack.app", bundleBytes: 588_000_000,
                components: [
                    AppComponent(id: "o1", label: "OrbStack VM & Docker Verisi", path: "/Users/demo/Library/Group Containers/HUAQ24HBR6.dev.orbstack", kind: .groupContainer, safety: .userData, physicalBytes: 1_820_000_000, logicalBytes: 1_820_000_000, isTCCProtected: false),
                    AppComponent(id: "o2", label: "~/OrbStack Paylaşımı", path: "/Users/demo/OrbStack", kind: .shared, safety: .userData, physicalBytes: 1_340_000_000, logicalBytes: 1_340_000_000, isTCCProtected: false)
                ],
                isRunning: true, source: "/Applications"
            ),
            AppEntry(
                id: "/Applications/Google Chrome.app", name: "Google Chrome", bundleID: "com.google.Chrome", version: "159.0",
                bundlePath: "/Applications/Google Chrome.app", bundleBytes: 792_000_000,
                components: [
                    AppComponent(id: "c1", label: "Chrome Caches (Saf Cache)", path: "/Users/demo/Library/Caches/Google", kind: .cache, safety: .safeCache, physicalBytes: 281_000_000, logicalBytes: 281_000_000, isTCCProtected: false),
                    AppComponent(id: "c2", label: "Chrome Profil & Eklentiler", path: "/Users/demo/Library/Application Support/Google/Chrome/Default", kind: .appSupport, safety: .userData, physicalBytes: 252_000_000, logicalBytes: 252_000_000, isTCCProtected: false)
                ],
                isRunning: false, source: "/Applications"
            ),
            AppEntry(
                id: "/Applications/Spotify.app", name: "Spotify", bundleID: "com.spotify.client", version: "1.3.14",
                bundlePath: "/Applications/Spotify.app", bundleBytes: 459_000_000,
                components: [
                    AppComponent(id: "s1", label: "Spotify Akış Önbelleği", path: "/Users/demo/Library/Caches/com.spotify.client", kind: .cache, safety: .safeCache, physicalBytes: 286_000_000, logicalBytes: 286_000_000, isTCCProtected: false)
                ],
                isRunning: false, source: "/Applications"
            ),
            AppEntry(
                id: "/Applications/OBS.app", name: "OBS", bundleID: "com.obsproject.obs-studio", version: "33.0.3",
                bundlePath: "/Applications/OBS.app", bundleBytes: 510_000_000,
                components: [], isRunning: false, source: "/Applications"
            ),
            AppEntry(
                id: "/Applications/iTerm.app", name: "iTerm", bundleID: "com.googlecode.iterm2", version: "3.7.11",
                bundlePath: "/Applications/iTerm.app", bundleBytes: 321_000_000,
                components: [], isRunning: false, source: "/Applications"
            )
        ]

        c.toolchains = [
            DevToolchainItem(id: "tc.xcode.simrt", name: "iOS Simulator Runtime", group: "Xcode & iOS", path: "/System/Library/AssetsV2/com_apple_MobileAsset_iOSSimulatorRuntime", physicalBytes: 8_490_000_000, noteTR: "İndirilmiş iOS Simulator sistem imajı (simctl ile kaldırılabilir)", noteEN: "Downloaded iOS Simulator runtime image", safety: .systemProtected, icon: "externaldrive.fill", accentHex: 0x60A5FA, cliHint: "xcrun simctl runtime list"),
            DevToolchainItem(id: "tc.xcode.devices", name: "iOS DeviceSupport", group: "Xcode & iOS", path: "/Users/demo/Library/Developer/Xcode/iOS DeviceSupport", physicalBytes: 7_080_000_000, noteTR: "Fiziksel iPhone hata ayıklama sembolleri", noteEN: "Physical iPhone debug symbols", safety: .rebuildable, icon: "iphone", accentHex: 0x38BDF8, cliHint: nil),
            DevToolchainItem(id: "tc.brew.arm", name: "Homebrew (Apple Silicon)", group: "Paket Yöneticileri", path: "/opt/homebrew", physicalBytes: 6_220_000_000, noteTR: "Aktif ARM64 Homebrew kurulumu (Cellar + lib + Caskroom)", noteEN: "Active ARM64 Homebrew prefix", safety: .userData, icon: "mug.fill", accentHex: 0xF59E0B, cliHint: "brew cleanup -s"),
            DevToolchainItem(id: "tc.brew.intel", name: "Eski /usr/local (Intel Brew & Py3.11)", group: "Paket Yöneticileri", path: "/usr/local", physicalBytes: 5_690_000_000, noteTR: "Apple Silicon yanında eski /usr/local kurulumu", noteEN: "Legacy /usr/local alongside Apple Silicon Homebrew", safety: .orphan, icon: "exclamationmark.triangle.fill", accentHex: 0xFB923C, cliHint: "ls -la /usr/local/Cellar"),
            DevToolchainItem(id: "tc.flutter", name: "Flutter SDK (~/flutter)", group: "Diller & SDK", path: "/Users/demo/flutter", physicalBytes: 4_510_000_000, noteTR: "Aktif Flutter SDK kurulumu", noteEN: "Installed Flutter SDK", safety: .userData, icon: "bird.fill", accentHex: 0x38BDF8, cliHint: nil),
            DevToolchainItem(id: "tc.android", name: "Android SDK & NDK", group: "Diller & SDK", path: "/Users/demo/Library/Android/sdk", physicalBytes: 3_760_000_000, noteTR: "Android NDK + platform araçları", noteEN: "Android NDK + platform SDK", safety: .userData, icon: "cpu.fill", accentHex: 0x34D399, cliHint: nil)
        ]

        c.dockerStatus = DockerStatusSummary(
            isInstalled: true, isRunning: true, runtimeName: "OrbStack (Docker)",
            rows: [
                DockerDFRow(id: "Images", type: "Images", total: "10", active: "0", sizeText: "1.68 GB", reclaimableText: "1.67 GB (99%)"),
                DockerDFRow(id: "Containers", type: "Containers", total: "0", active: "0", sizeText: "0 B", reclaimableText: "0 B"),
                DockerDFRow(id: "Local Volumes", type: "Local Volumes", total: "3", active: "0", sizeText: "84.1 MB", reclaimableText: "84.1 MB (100%)"),
                DockerDFRow(id: "Build Cache", type: "Build Cache", total: "14", active: "0", sizeText: "640 MB", reclaimableText: "640 MB (100%)")
            ]
        )

        c.projectScanRoots = ["/Users/demo/Developer", "/Users/demo/Desktop"]
        c.projectArtifacts = [
            ProjectArtifactItem(id: "/Users/demo/Developer/mobile-app/build", projectName: "mobile-app", artifactName: "build", path: "/Users/demo/Developer/mobile-app/build", physicalBytes: 2_580_000_000, lastModified: Date().addingTimeInterval(-22 * 86400), isGitTracked: false),
            ProjectArtifactItem(id: "/Users/demo/Developer/mobile-app/.dart_tool", projectName: "mobile-app", artifactName: ".dart_tool", path: "/Users/demo/Developer/mobile-app/.dart_tool", physicalBytes: 1_440_000_000, lastModified: Date().addingTimeInterval(-22 * 86400), isGitTracked: false),
            ProjectArtifactItem(id: "/Users/demo/Developer/swift-studio/.build", projectName: "swift-studio", artifactName: ".build", path: "/Users/demo/Developer/swift-studio/.build", physicalBytes: 472_000_000, lastModified: Date().addingTimeInterval(-4 * 86400), isGitTracked: false),
            ProjectArtifactItem(id: "/Users/demo/Developer/web-dashboard/node_modules", projectName: "web-dashboard", artifactName: "node_modules", path: "/Users/demo/Developer/web-dashboard/node_modules", physicalBytes: 386_000_000, lastModified: Date().addingTimeInterval(-35 * 86400), isGitTracked: false)
        ]

        c.orphans = [
            OrphanItem(id: "/Users/demo/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw", appName: "Docker Desktop (VM Disk · Docker.raw)", locationTag: "Container VM", path: "/Users/demo/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw", physicalBytes: 22_930_000_000, logicalBytes: 245_110_000_000, lastModified: Date().addingTimeInterval(-120 * 86400), reasonTR: "Docker Desktop kurulu değil (OrbStack aktif); eski sanal disk imajı yer kaplıyor", reasonEN: "Docker Desktop is uninstalled (OrbStack active); orphaned VM disk image remains", requiresAdmin: false),
            OrphanItem(id: "/Users/demo/Library/Application Support/Sandbox Interactive GmbH", appName: "Albion Online (Sandbox Interactive)", locationTag: "App Support", path: "/Users/demo/Library/Application Support/Sandbox Interactive GmbH", physicalBytes: 7_300_000_000, logicalBytes: 7_300_000_000, lastModified: Date().addingTimeInterval(-90 * 86400), reasonTR: "/Applications altında Albion Online uygulaması bulunamadı", reasonEN: "No Albion Online app found in /Applications", requiresAdmin: false),
            OrphanItem(id: "/Users/demo/Library/Parallels", appName: "Parallels Desktop", locationTag: "Library", path: "/Users/demo/Library/Parallels", physicalBytes: 127_000_000, logicalBytes: 127_000_000, lastModified: Date().addingTimeInterval(-180 * 86400), reasonTR: "/Applications altında Parallels Desktop bulunamadı", reasonEN: "Parallels Desktop not installed", requiresAdmin: false),
            OrphanItem(id: "/Library/LaunchDaemons/com.docker.vmnetd.plist", appName: "Docker Daemon Plists", locationTag: "LaunchDaemon", path: "/Library/LaunchDaemons/com.docker.vmnetd.plist", physicalBytes: 4096, logicalBytes: 4096, lastModified: Date().addingTimeInterval(-120 * 86400), reasonTR: "Kaldırılmış Docker Desktop arka plan servisi", reasonEN: "Orphaned Docker Desktop LaunchDaemon", requiresAdmin: true)
        ]

        c.largeFiles = [
            LargeFileItem(id: "/Users/demo/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw", name: "Docker.raw", path: "/Users/demo/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw", physicalBytes: 22_930_000_000, logicalBytes: 245_110_000_000, lastModified: Date(), category: "Orphan VM"),
            LargeFileItem(id: "/Users/demo/Library/Android/sdk/ndk/libclang-cpp.dylib", name: "libclang-cpp.dylib", path: "/Users/demo/Library/Android/sdk/ndk/libclang-cpp.dylib", physicalBytes: 268_000_000, logicalBytes: 268_000_000, lastModified: Date(), category: "Android SDK"),
            LargeFileItem(id: "/Users/demo/Movies/demo-recording.mov", name: "demo-recording.mov", path: "/Users/demo/Movies/demo-recording.mov", physicalBytes: 642_000_000, logicalBytes: 642_000_000, lastModified: Date(), category: "Filmler"),
            LargeFileItem(id: "/Users/demo/Downloads/archive-backup.zip", name: "archive-backup.zip", path: "/Users/demo/Downloads/archive-backup.zip", physicalBytes: 418_000_000, logicalBytes: 418_000_000, lastModified: Date(), category: "İndirilenler")
        ]

        c.advisories = [
            SystemAdvisory(
                id: "adv.macos.installdata",
                titleTR: "Eski macOS Güncelleme Kalıntısı (UpdateBundle)",
                titleEN: "Stale macOS Installer Payload (UpdateBundle)",
                path: "/System/Volumes/Data/macOS Install Data/UpdateBundle",
                physicalBytes: 11_590_000_000,
                explanationTR: "Tamamlanmış eski macOS güncellemesine ait UpdateBundle kurulum dosyaları diskte kalmış. SIP korumalı Locked Files klasörüne dokunulmadan güvenle silinebilir.",
                explanationEN: "Leftover UpdateBundle payload from an old macOS update.",
                guidanceTR: "Yönetici izni (Touch ID / şifre) ile yalnızca UpdateBundle yükü temizlenir.",
                guidanceEN: "Removes only the unlocked UpdateBundle payload via macOS admin auth.",
                terminalCommand: "sudo rm -rf \"/System/Volumes/Data/macOS Install Data/UpdateBundle\"",
                cleanupActionID: "macos_install_data_updatebundle",
                requiresAdmin: true
            ),
            SystemAdvisory(
                id: "adv.ios.simruntime",
                titleTR: "iOS Simulator Sistem İmajı & dyld Cache",
                titleEN: "iOS Simulator Runtime Image & dyld Cache",
                path: "/System/Library/AssetsV2/com_apple_MobileAsset_iOSSimulatorRuntime",
                physicalBytes: 11_480_000_000,
                explanationTR: "Xcode iOS Simülatör sistem imajı (AssetsV2) ve CoreSimulator dyld paylaşımlı önbelleği.",
                explanationEN: "Xcode iOS Simulator runtime image and dyld shared cache.",
                guidanceTR: "Apple'ın resmi xcrun simctl runtime delete all + dyld_shared_cache remove --all komutuyla SIP uyumlu ve güvenli şekilde kaldırılır.",
                guidanceEN: "Removed cleanly via Apple's official simctl commands.",
                terminalCommand: "xcrun simctl runtime delete all && xcrun simctl runtime dyld_shared_cache remove --all",
                cleanupActionID: "simctl_delete_all_runtimes",
                requiresAdmin: false
            ),
            SystemAdvisory(
                id: "adv.system.diagnostics",
                titleTR: "macOS Birleşik Sistem Günlükleri (diagnostics)",
                titleEN: "macOS Unified System Logs (diagnostics)",
                path: "/private/var/db/diagnostics",
                physicalBytes: 1_340_000_000,
                explanationTR: "macOS logd servisi tarafından tutulan sistem teşhis ve günlük kayıtları.",
                explanationEN: "Unified system logs managed by macOS logd.",
                guidanceTR: "Ham rm yerine Apple'ın resmi /usr/bin/log erase --all komutu yönetici izniyle çalıştırılarak logd bozulmadan sıfırlanır.",
                guidanceEN: "Safely reset via Apple's official /usr/bin/log erase --all.",
                terminalCommand: "sudo /usr/bin/log erase --all",
                cleanupActionID: "log_erase_all",
                requiresAdmin: true
            )
        ]

        c.spaceCategories = [
            SpaceCategorySummary(id: "cat.other", titleTR: "macOS, Belgeler & Diğer", titleEN: "macOS, Docs & Other", bytes: 78_400_000_000, colorHex: 0x64748B, icon: "internaldrive.fill", detailPath: nil),
            SpaceCategorySummary(id: "cat.dev", titleTR: "Geliştirici & SDK", titleEN: "Developer & SDKs", bytes: 35_750_000_000, colorHex: 0x38BDF8, icon: "hammer.fill", detailPath: nil),
            SpaceCategorySummary(id: "cat.orphans", titleTR: "Kaldırılmış Uygulama Artıkları", titleEN: "App Orphans", bytes: 30_357_000_000, colorHex: 0xF59E0B, icon: "tray.and.arrow.up.fill", detailPath: nil),
            SpaceCategorySummary(id: "cat.advisory", titleTR: "Sistem Paketleri & Güncelleme", titleEN: "System Payloads", bytes: 24_410_000_000, colorHex: 0xF43F5E, icon: "shield.lefthalf.filled", detailPath: nil),
            SpaceCategorySummary(id: "cat.cache", titleTR: "Saf Önbellekler", titleEN: "Safe Caches", bytes: 16_588_000_000, colorHex: 0x22C55E, icon: "sparkles", detailPath: nil),
            SpaceCategorySummary(id: "cat.apps", titleTR: "Kurulu Uygulamalar", titleEN: "Installed Apps", bytes: 10_400_000_000, colorHex: 0xA855F7, icon: "square.grid.2x2.fill", detailPath: nil),
            SpaceCategorySummary(id: "cat.projects", titleTR: "Proje Build Çıktıları", titleEN: "Project Builds", bytes: 4_878_000_000, colorHex: 0x14B8A6, icon: "folder.badge.gearshape", detailPath: nil)
        ]

        // Rich 2-level Disk Map tree for both Treemap & Sunburst screenshots
        let libNode = DiskNode(
            id: "/Users/demo/Library", name: "Library", path: "/Users/demo/Library",
            physicalBytes: 58_400_000_000, logicalBytes: 58_400_000_000, fileCount: 284100,
            isDirectory: true, isProtected: false, lastModified: Date(),
            children: [
                DiskNode(id: "/Users/demo/Library/Containers", name: "Containers (Docker.raw)", path: "/Users/demo/Library/Containers", physicalBytes: 23_400_000_000, logicalBytes: 245_000_000_000, fileCount: 4100, isDirectory: true, isProtected: false, lastModified: Date(), children: []),
                DiskNode(id: "/Users/demo/Library/Developer", name: "Developer (Xcode)", path: "/Users/demo/Library/Developer", physicalBytes: 15_800_000_000, logicalBytes: 15_800_000_000, fileCount: 84200, isDirectory: true, isProtected: false, lastModified: Date(), children: []),
                DiskNode(id: "/Users/demo/Library/Application Support", name: "Application Support", path: "/Users/demo/Library/Application Support", physicalBytes: 11_400_000_000, logicalBytes: 11_400_000_000, fileCount: 92400, isDirectory: true, isProtected: false, lastModified: Date(), children: []),
                DiskNode(id: "/Users/demo/Library/Caches", name: "Caches", path: "/Users/demo/Library/Caches", physicalBytes: 7_800_000_000, logicalBytes: 7_800_000_000, fileCount: 103400, isDirectory: true, isProtected: false, lastModified: Date(), children: [])
            ]
        )
        let devNode = DiskNode(
            id: "/Users/demo/Developer", name: "Developer", path: "/Users/demo/Developer",
            physicalBytes: 14_200_000_000, logicalBytes: 14_200_000_000, fileCount: 64200,
            isDirectory: true, isProtected: false, lastModified: Date(),
            children: [
                DiskNode(id: "/Users/demo/Developer/mobile-app", name: "mobile-app", path: "/Users/demo/Developer/mobile-app", physicalBytes: 6_400_000_000, logicalBytes: 6_400_000_000, fileCount: 28100, isDirectory: true, isProtected: false, lastModified: Date(), children: []),
                DiskNode(id: "/Users/demo/Developer/web-dashboard", name: "web-dashboard", path: "/Users/demo/Developer/web-dashboard", physicalBytes: 4_800_000_000, logicalBytes: 4_800_000_000, fileCount: 24300, isDirectory: true, isProtected: false, lastModified: Date(), children: []),
                DiskNode(id: "/Users/demo/Developer/swift-studio", name: "swift-studio", path: "/Users/demo/Developer/swift-studio", physicalBytes: 3_000_000_000, logicalBytes: 3_000_000_000, fileCount: 11800, isDirectory: true, isProtected: false, lastModified: Date(), children: [])
            ]
        )
        let sdkNode = DiskNode(
            id: "/Users/demo/SDKs", name: "flutter & esp", path: "/Users/demo/SDKs",
            physicalBytes: 10_600_000_000, logicalBytes: 10_600_000_000, fileCount: 91500,
            isDirectory: true, isProtected: false, lastModified: Date(),
            children: [
                DiskNode(id: "/Users/demo/flutter", name: "flutter", path: "/Users/demo/flutter", physicalBytes: 4_510_000_000, logicalBytes: 4_510_000_000, fileCount: 42100, isDirectory: true, isProtected: false, lastModified: Date(), children: []),
                DiskNode(id: "/Users/demo/esp", name: "esp-idf", path: "/Users/demo/esp", physicalBytes: 4_120_000_000, logicalBytes: 4_120_000_000, fileCount: 38200, isDirectory: true, isProtected: false, lastModified: Date(), children: []),
                DiskNode(id: "/Users/demo/go", name: "go", path: "/Users/demo/go", physicalBytes: 1_970_000_000, logicalBytes: 1_970_000_000, fileCount: 11200, isDirectory: true, isProtected: false, lastModified: Date(), children: [])
            ]
        )
        let aiNode = DiskNode(
            id: "/Users/demo/.gemini", name: ".gemini", path: "/Users/demo/.gemini",
            physicalBytes: 4_350_000_000, logicalBytes: 4_350_000_000, fileCount: 14800,
            isDirectory: true, isProtected: false, lastModified: Date(),
            children: [
                DiskNode(id: "/Users/demo/.gemini/conversations", name: "conversations", path: "/Users/demo/.gemini/conversations", physicalBytes: 2_450_000_000, logicalBytes: 2_450_000_000, fileCount: 8400, isDirectory: true, isProtected: false, lastModified: Date(), children: []),
                DiskNode(id: "/Users/demo/.gemini/brain", name: "brain", path: "/Users/demo/.gemini/brain", physicalBytes: 1_900_000_000, logicalBytes: 1_900_000_000, fileCount: 6400, isDirectory: true, isProtected: false, lastModified: Date(), children: [])
            ]
        )
        let orbNode = DiskNode(
            id: "/Users/demo/OrbStack", name: "OrbStack", path: "/Users/demo/OrbStack",
            physicalBytes: 3_160_000_000, logicalBytes: 3_160_000_000, fileCount: 520,
            isDirectory: true, isProtected: false, lastModified: Date(), children: []
        )
        let mediaNode = DiskNode(
            id: "/Users/demo/Media", name: "Movies & Music", path: "/Users/demo/Media",
            physicalBytes: 2_480_000_000, logicalBytes: 2_480_000_000, fileCount: 340,
            isDirectory: true, isProtected: false, lastModified: Date(), children: []
        )

        let homeRoot = DiskNode(
            id: "/Users/demo", name: "demo (~)", path: "/Users/demo",
            physicalBytes: 93_190_000_000, logicalBytes: 314_790_000_000, fileCount: 455460,
            isDirectory: true, isProtected: false, lastModified: Date(),
            children: [libNode, devNode, sdkNode, aiNode, orbNode, mediaNode]
        )
        c.diskMapRoot = homeRoot
        c.diskMapNavigationStack = [homeRoot]
        c.selectedDiskMapPresetID = "home"

        // Stage 3 representative items in Basket for footer indicator
        c.addToBasketIfMissing(c.basketItem(from: c.cacheItems[0]))
        c.addToBasketIfMissing(c.basketItem(from: c.cacheItems[1]))
        c.addToBasketIfMissing(c.basketItem(from: c.advisories[0]))

        c.actionLog = [
            ActionLogEntry(id: UUID(), timestamp: Date(), level: .success, title: "Tarama Tamamlandı", detail: "2.4s · 8 uygulama · 16.59 GB saf cache · 30.36 GB artık", bytesReclaimed: 0),
            ActionLogEntry(id: UUID(), timestamp: Date(), level: .info, title: "Sistem Taraması Başladı", detail: "SSD: 209.60 GB / 245.10 GB", bytesReclaimed: 0)
        ]
        return c
    }

    static func exportAll(to outputDir: String) {
        let fm = FileManager.default
        try? fm.createDirectory(atPath: outputDir, withIntermediateDirectories: true)

        let coordinator = makeDemoCoordinator()
        let lang = LanguageManager.shared
        let savedLanguage = lang.language
        defer { lang.language = savedLanguage }

        let shots: [(String, ArinTab, DiskMapView.MapVisualStyle, CleanSection, Bool)] = [
            ("01-overview", .overview, .treemap, .cache, true),
            ("02-clean", .clean, .treemap, .cache, true),
            ("03-apps", .apps, .treemap, .cache, true),
            ("04-map-treemap", .diskMap, .treemap, .cache, true),
            ("05-map-sunburst", .diskMap, .sunburst, .cache, true),
            ("06-projects", .clean, .treemap, .projects, true),
            ("07-system", .clean, .treemap, .system, true),
            ("08-overview-light", .overview, .treemap, .cache, false),
            ("09-clean-light", .clean, .treemap, .orphans, false)
        ]

        let size = NSSize(width: 1080, height: 720)

        for language in AppLanguage.allCases {
        lang.language = language
        for (name, tab, mapStyle, section, dark) in shots {
            let filename = "\(name)-\(language.rawValue.lowercased()).png"
            let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            let rootView = WindowChromeFrame {
                MainView(initialTab: tab, initialDiskMapStyle: mapStyle, initialSection: section)
                    .environmentObject(coordinator)
                    .environmentObject(lang)
                    .environment(\.colorScheme, dark ? .dark : .light)
            }
            .frame(width: size.width, height: size.height)

            let hosting = NSHostingView(rootView: rootView)
            hosting.appearance = appearance
            hosting.frame = NSRect(origin: .zero, size: size)

            let window = NSWindow(
                contentRect: NSRect(origin: .zero, size: size),
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            window.appearance = appearance
            window.isOpaque = false
            window.backgroundColor = .clear
            window.contentView = hosting
            window.layoutIfNeeded()
            hosting.layoutSubtreeIfNeeded()

            // Let SwiftUI settle one runloop tick
            RunLoop.current.run(until: Date().addingTimeInterval(0.15))

            // Render at 2x Retina
            let pixelW = Int(size.width * 2)
            let pixelH = Int(size.height * 2)
            if let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: pixelW,
                pixelsHigh: pixelH,
                bitsPerSample: 8,
                samplesPerPixel: 4,
                hasAlpha: true,
                isPlanar: false,
                colorSpaceName: .deviceRGB,
                bytesPerRow: 0,
                bitsPerPixel: 0
            ) {
                rep.size = size
                hosting.cacheDisplay(in: hosting.bounds, to: rep)
                if let png = rep.representation(using: .png, properties: [:]) {
                    let outPath = "\(outputDir)/\(filename)"
                    try? png.write(to: URL(fileURLWithPath: outPath))
                    print("Exported \(outPath)")
                }
            }
            window.close()
        }
        }
    }
}

/// Renders authentic macOS dark rounded window chrome + traffic lights around exported screenshots.
private struct WindowChromeFrame<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ZStack(alignment: .topLeading) {
            content
            HStack(spacing: 8) {
                Circle().fill(Color(red: 1.0, green: 0.37, blue: 0.34)).frame(width: 12, height: 12)
                Circle().fill(Color(red: 1.0, green: 0.74, blue: 0.18)).frame(width: 12, height: 12)
                Circle().fill(Color(red: 0.16, green: 0.79, blue: 0.25)).frame(width: 12, height: 12)
            }
            .padding(.leading, 18)
            .padding(.top, 26)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
        )
    }
}
#endif
