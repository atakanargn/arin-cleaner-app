import Foundation

/// Discovers and measures pure zero-damage caches & optional rebuildable caches across macOS.
enum CacheCatalogEngine {

    private struct CacheRule: Sendable {
        let id: String
        let title: String
        let subtitleTR: String
        let subtitleEN: String
        let path: String
        let category: CacheCategory
        let safety: SafetyTier
        let guardProcess: String?
        let contentsOnly: Bool
    }

    static func scan(runningSignatures: Set<String>, hasFDA: Bool) async -> [CleanableItem] {
        let h = NSHomeDirectory()

        var rules: [CacheRule] = [
            // IDE & Editors (Settings, extensions, sessions protected)
            CacheRule(
                id: "ide.antigravity.cacheddata",
                title: "Antigravity IDE · CachedData",
                subtitleTR: "Derlenmiş V8/Electron önbelleği (ayarlar ve konuşmalar korunur)",
                subtitleEN: "Compiled V8/Electron cache (settings & chats preserved)",
                path: "\(h)/Library/Application Support/Antigravity IDE/CachedData",
                category: .ide, safety: .safeCache, guardProcess: "Antigravity IDE", contentsOnly: false
            ),
            CacheRule(
                id: "ide.antigravity.cache",
                title: "Antigravity IDE · Cache",
                subtitleTR: "HTTP ve arayüz önbelleği (ayarlar korunur)",
                subtitleEN: "HTTP and UI resource cache (settings preserved)",
                path: "\(h)/Library/Application Support/Antigravity IDE/Cache",
                category: .ide, safety: .safeCache, guardProcess: "Antigravity IDE", contentsOnly: false
            ),
            CacheRule(
                id: "ide.antigravity.logs",
                title: "Antigravity IDE · Logs",
                subtitleTR: "IDE çalışma günlük dosyaları",
                subtitleEN: "IDE runtime log files",
                path: "\(h)/Library/Application Support/Antigravity IDE/logs",
                category: .ide, safety: .safeCache, guardProcess: "Antigravity IDE", contentsOnly: false
            ),
            CacheRule(
                id: "ide.antigravity.gpu",
                title: "Antigravity IDE · GPUCache",
                subtitleTR: "GPU shader önbelleği",
                subtitleEN: "GPU shader cache",
                path: "\(h)/Library/Application Support/Antigravity IDE/GPUCache",
                category: .ide, safety: .safeCache, guardProcess: "Antigravity IDE", contentsOnly: false
            ),
            CacheRule(
                id: "ide.vscode.cacheddata",
                title: "VS Code · CachedData & Cache",
                subtitleTR: "VS Code saf derleme önbelleği",
                subtitleEN: "VS Code pure compiled cache",
                path: "\(h)/Library/Application Support/Code/CachedData",
                category: .ide, safety: .safeCache, guardProcess: "Code", contentsOnly: false
            ),
            CacheRule(
                id: "ide.vscode.cache",
                title: "VS Code · Cache",
                subtitleTR: "VS Code HTTP/kaynak önbelleği",
                subtitleEN: "VS Code HTTP/asset cache",
                path: "\(h)/Library/Application Support/Code/Cache",
                category: .ide, safety: .safeCache, guardProcess: "Code", contentsOnly: false
            ),
            CacheRule(
                id: "ide.cursor.cache",
                title: "Cursor · Cache & Logs",
                subtitleTR: "Cursor önbellek ve günlükleri",
                subtitleEN: "Cursor cache and logs",
                path: "\(h)/Library/Application Support/Cursor/Cache",
                category: .ide, safety: .safeCache, guardProcess: "Cursor", contentsOnly: false
            ),

            // Browsers (Cookies, Bookmarks, Passwords, History, Extensions strictly untouched)
            CacheRule(
                id: "browser.brave.caches",
                title: "Brave Browser · Sistem Önbelleği",
                subtitleTR: "Sayfa ve medya cache'i (çerez, şifre, yer imi korunur)",
                subtitleEN: "Page & media cache (cookies, passwords, bookmarks preserved)",
                path: "\(h)/Library/Caches/BraveSoftware",
                category: .browser, safety: .safeCache, guardProcess: "Brave Browser", contentsOnly: false
            ),
            CacheRule(
                id: "browser.brave.crx",
                title: "Brave · Bileşen CRX Önbelleği",
                subtitleTR: "İndirilmiş bileşen arşiv önbelleği (component_crx_cache)",
                subtitleEN: "Downloaded component package cache (component_crx_cache)",
                path: "\(h)/Library/Application Support/BraveSoftware/Brave-Browser/component_crx_cache",
                category: .browser, safety: .safeCache, guardProcess: "Brave Browser", contentsOnly: false
            ),
            CacheRule(
                id: "browser.brave.sw",
                title: "Brave · Service Worker Cache",
                subtitleTR: "Web sitelerinin çevrimdışı SW önbellek dosyaları",
                subtitleEN: "Website Service Worker offline CacheStorage files",
                path: "\(h)/Library/Application Support/BraveSoftware/Brave-Browser/Default/Service Worker/CacheStorage",
                category: .browser, safety: .safeCache, guardProcess: "Brave Browser", contentsOnly: false
            ),
            CacheRule(
                id: "browser.brave.dawn",
                title: "Brave · GPU / Dawn Cache",
                subtitleTR: "WebGPU/Graphite shader önbelleği",
                subtitleEN: "WebGPU/Graphite shader cache",
                path: "\(h)/Library/Application Support/BraveSoftware/Brave-Browser/GraphiteDawnCache",
                category: .browser, safety: .safeCache, guardProcess: "Brave Browser", contentsOnly: false
            ),
            CacheRule(
                id: "browser.chrome.caches",
                title: "Google Chrome · Sistem Önbelleği",
                subtitleTR: "Sayfa ve medya cache'i (profil verisi korunur)",
                subtitleEN: "Page & media cache (profile data preserved)",
                path: "\(h)/Library/Caches/Google",
                category: .browser, safety: .safeCache, guardProcess: "Google Chrome", contentsOnly: false
            ),
            CacheRule(
                id: "browser.chrome.crx",
                title: "Chrome · Bileşen CRX Önbelleği",
                subtitleTR: "Bileşen indirme arşivi (component_crx_cache)",
                subtitleEN: "Component download cache (component_crx_cache)",
                path: "\(h)/Library/Application Support/Google/Chrome/component_crx_cache",
                category: .browser, safety: .safeCache, guardProcess: "Google Chrome", contentsOnly: false
            ),

            // Xcode & Swift
            CacheRule(
                id: "xcode.deriveddata",
                title: "Xcode · DerivedData",
                subtitleTR: "Proje derleme ve indeks önbelleği (ilk build yeniden üretir)",
                subtitleEN: "Build intermediates & index cache (regenerated on build)",
                path: "\(h)/Library/Developer/Xcode/DerivedData",
                category: .xcode, safety: .safeCache, guardProcess: "Xcode", contentsOnly: false
            ),
            CacheRule(
                id: "xcode.ibsupport",
                title: "Xcode · Interface Builder Support",
                subtitleTR: "Storyboard / XIB simülatör derleme önbelleği",
                subtitleEN: "Storyboard / XIB simulator rendering cache",
                path: "\(h)/Library/Developer/Xcode/UserData/IB Support",
                category: .xcode, safety: .safeCache, guardProcess: "Xcode", contentsOnly: false
            ),
            CacheRule(
                id: "xcode.swiftpm",
                title: "SwiftPM · Paket Önbelleği",
                subtitleTR: "Swift Package Manager indirme önbelleği",
                subtitleEN: "Swift Package Manager download cache",
                path: "\(h)/Library/Caches/org.swift.swiftpm",
                category: .xcode, safety: .safeCache, guardProcess: nil, contentsOnly: false
            ),
            CacheRule(
                id: "xcode.simcaches",
                title: "CoreSimulator · Kullanıcı Cache",
                subtitleTR: "iOS Simülatör geçici önbellek dosyaları",
                subtitleEN: "iOS Simulator temporary cache files",
                path: "\(h)/Library/Developer/CoreSimulator/Caches",
                category: .xcode, safety: .safeCache, guardProcess: "Simulator", contentsOnly: false
            ),
            CacheRule(
                id: "xcode.devicesupport",
                title: "Xcode · iOS DeviceSupport Sembolleri",
                subtitleTR: "Bağlı iPhone hata ayıklama sembolleri (tekrar bağlayınca yeniden çekilir)",
                subtitleEN: "Connected iPhone debug symbols (re-copied when reconnected)",
                path: "\(h)/Library/Developer/Xcode/iOS DeviceSupport",
                category: .xcode, safety: .rebuildable, guardProcess: "Xcode", contentsOnly: false
            ),

            // Developer Toolchains
            CacheRule(
                id: "dev.gobuild",
                title: "Go · Build Cache (go-build)",
                subtitleTR: "Derlenmiş Go paket önbelleği",
                subtitleEN: "Compiled Go build artifact cache",
                path: "\(h)/Library/Caches/go-build",
                category: .devTools, safety: .safeCache, guardProcess: nil, contentsOnly: false
            ),
            CacheRule(
                id: "dev.gopls",
                title: "Go · Language Server (gopls & goimports)",
                subtitleTR: "Go IDE indeks önbelleği",
                subtitleEN: "Go IDE symbol index cache",
                path: "\(h)/Library/Caches/gopls",
                category: .devTools, safety: .safeCache, guardProcess: nil, contentsOnly: false
            ),
            CacheRule(
                id: "dev.gomod",
                title: "Go · Modül Deposu (~/go/pkg/mod)",
                subtitleTR: "İndirilmiş Go modülleri (ilk build'de internetten tekrar iner)",
                subtitleEN: "Downloaded Go modules (re-downloaded on next build)",
                path: "\(h)/go/pkg/mod",
                category: .devTools, safety: .rebuildable, guardProcess: nil, contentsOnly: false
            ),
            CacheRule(
                id: "dev.uv",
                title: "Python · uv Cache",
                subtitleTR: "uv wheel/paket indirme önbelleği (kurulu .venv'ler korunur)",
                subtitleEN: "uv wheel/package download cache (installed .venvs preserved)",
                path: "\(h)/.cache/uv",
                category: .devTools, safety: .safeCache, guardProcess: nil, contentsOnly: false
            ),
            CacheRule(
                id: "dev.pip",
                title: "Python · pip Cache",
                subtitleTR: "pip indirme önbelleği",
                subtitleEN: "pip HTTP and wheel cache",
                path: "\(h)/Library/Caches/pip",
                category: .devTools, safety: .safeCache, guardProcess: nil, contentsOnly: false
            ),
            CacheRule(
                id: "dev.npm",
                title: "Node · npm Cache (_cacache)",
                subtitleTR: "npm paket indirme önbelleği",
                subtitleEN: "npm download cache",
                path: "\(h)/.npm/_cacache",
                category: .devTools, safety: .safeCache, guardProcess: nil, contentsOnly: false
            ),
            CacheRule(
                id: "dev.bun",
                title: "Bun · Install Cache",
                subtitleTR: "Bun paket yöneticisi önbelleği",
                subtitleEN: "Bun package manager cache",
                path: "\(h)/.bun/install/cache",
                category: .devTools, safety: .safeCache, guardProcess: nil, contentsOnly: false
            ),
            CacheRule(
                id: "dev.nodegyp",
                title: "Node · node-gyp Headers",
                subtitleTR: "Native eklenti derleme başlık önbelleği",
                subtitleEN: "Native addon build header cache",
                path: "\(h)/Library/Caches/node-gyp",
                category: .devTools, safety: .safeCache, guardProcess: nil, contentsOnly: false
            ),
            CacheRule(
                id: "dev.homebrew",
                title: "Homebrew · İndirme Önbelleği",
                subtitleTR: "İndirilmiş şişe (bottle) arşivleri (kurulu paketler korunur)",
                subtitleEN: "Downloaded Homebrew bottle archives (installed packages preserved)",
                path: "\(h)/Library/Caches/Homebrew",
                category: .devTools, safety: .safeCache, guardProcess: nil, contentsOnly: false
            ),
            CacheRule(
                id: "dev.dartserver",
                title: "Flutter / Dart · Analysis Server Cache",
                subtitleTR: "Dart analiz sunucusu önbelleği",
                subtitleEN: "Dart analysis server cache",
                path: "\(h)/.dartServer",
                category: .devTools, safety: .safeCache, guardProcess: nil, contentsOnly: false
            ),
            CacheRule(
                id: "dev.pubcache",
                title: "Flutter / Dart · .pub-cache",
                subtitleTR: "İndirilmiş Dart paket deposu (flutter pub get ile yenilenir)",
                subtitleEN: "Downloaded Dart package store (restored via flutter pub get)",
                path: "\(h)/.pub-cache",
                category: .devTools, safety: .rebuildable, guardProcess: nil, contentsOnly: false
            ),
            CacheRule(
                id: "dev.arduino",
                title: "Arduino · Derleme Önbelleği",
                subtitleTR: "Arduino CLI / IDE geçici derleme önbelleği",
                subtitleEN: "Arduino temporary build cache",
                path: "\(h)/Library/Caches/arduino",
                category: .devTools, safety: .safeCache, guardProcess: nil, contentsOnly: false
            ),
            CacheRule(
                id: "dev.gradle",
                title: "Gradle · Caches",
                subtitleTR: "Android/JVM Gradle indirme önbelleği",
                subtitleEN: "Android/JVM Gradle download cache",
                path: "\(h)/.gradle/caches",
                category: .devTools, safety: .rebuildable, guardProcess: nil, contentsOnly: false
            ),
            CacheRule(
                id: "dev.typescript",
                title: "TypeScript · ATA & Cache",
                subtitleTR: "TypeScript tip edinme önbelleği",
                subtitleEN: "TypeScript automatic type acquisition cache",
                path: "\(h)/Library/Caches/typescript",
                category: .devTools, safety: .safeCache, guardProcess: nil, contentsOnly: false
            ),

            // Apps & Logs
            CacheRule(
                id: "app.spotify",
                title: "Spotify · Akış Önbelleği",
                subtitleTR: "Müzik akış ve kapak görseli önbelleği (oturum korunur)",
                subtitleEN: "Audio streaming & artwork cache (login preserved)",
                path: "\(h)/Library/Caches/com.spotify.client",
                category: .appsAndLogs, safety: .safeCache, guardProcess: "Spotify", contentsOnly: false
            ),
            CacheRule(
                id: "app.userlogs",
                title: "Kullanıcı Uygulama Günlükleri (~/Library/Logs)",
                subtitleTR: "Uygulama çökme ve teşhis günlükleri (klasör korunur)",
                subtitleEN: "App diagnostic & crash logs (parent folder preserved)",
                path: "\(h)/Library/Logs",
                category: .appsAndLogs, safety: .safeCache, guardProcess: nil, contentsOnly: true
            ),
            CacheRule(
                id: "app.geoservices",
                title: "Apple Maps · GeoServices Cache",
                subtitleTR: "Harita karo ve konum önbelleği",
                subtitleEN: "Map tile and geocoding cache",
                path: "\(h)/Library/Caches/GeoServices",
                category: .appsAndLogs, safety: .safeCache, guardProcess: "Maps", contentsOnly: false
            )
        ]

        // Discover additional safe non-Apple caches inside ~/Library/Caches >= 5 MB
        let coveredPaths = Set(rules.map(\.path))
        let fm = FileManager.default
        let userCachesDir = "\(h)/Library/Caches"
        if let entries = try? fm.contentsOfDirectory(atPath: userCachesDir) {
            let skipApplePrefixes = [
                "CloudKit", "com.apple.CloudDocs", "FamilyCircle", "PassKit",
                "com.apple.Safari", "com.apple.bird", "com.apple.iCloud"
            ]
            for name in entries where !name.hasPrefix(".") {
                let full = "\(userCachesDir)/\(name)"
                if coveredPaths.contains(full) { continue }
                if skipApplePrefixes.contains(where: { name.hasPrefix($0) }) { continue }
                rules.append(CacheRule(
                    id: "extra.cache.\(name)",
                    title: name,
                    subtitleTR: "~/Library/Caches altında tespit edilen ek önbellek",
                    subtitleEN: "Additional cache detected under ~/Library/Caches",
                    path: full,
                    category: .appsAndLogs,
                    safety: .safeCache,
                    guardProcess: nil,
                    contentsOnly: false
                ))
            }
        }

        // Measure all rules concurrently
        var items: [CleanableItem] = await withTaskGroup(of: CleanableItem?.self) { group in
            for rule in rules {
                group.addTask {
                    guard FileManager.default.fileExists(atPath: rule.path) else { return nil }
                    let m = DiskScanner.measurePath(rule.path, hasFDA: hasFDA, respectTCCGuard: true, maxSeconds: 6.0)
                    // Filter tiny extra caches (< 3 MB), keep named primary rules if >= 500 KB
                    let threshold: Int64 = rule.id.hasPrefix("extra.cache.") ? 3_000_000 : 500_000
                    guard m.physicalBytes >= threshold else { return nil }
                    let running = SafetyGuard.isProcessRunning(name: rule.guardProcess, signatures: runningSignatures)
                    return CleanableItem(
                        id: rule.id,
                        title: rule.title,
                        subtitleTR: rule.subtitleTR,
                        subtitleEN: rule.subtitleEN,
                        path: rule.path,
                        cliAction: nil,
                        category: rule.category,
                        safety: rule.safety,
                        physicalBytes: m.physicalBytes,
                        logicalBytes: m.logicalBytes,
                        fileCount: m.fileCount,
                        guardProcessName: rule.guardProcess,
                        isAppRunning: running,
                        cleanDirectoryContentsOnly: rule.contentsOnly
                    )
                }
            }
            var collected: [CleanableItem] = []
            for await item in group {
                if let i = item { collected.append(i) }
            }
            return collected
        }

        // Check live Docker/OrbStack build cache & unused images
        if let dockerBin = SafetyGuard.which("docker") {
            let df = SafetyGuard.runQuickProcess(dockerBin, ["system", "df", "--format", "{{.Type}}|{{.TotalCount}}|{{.Active}}|{{.Size}}|{{.Reclaimable}}"], timeout: 4.0)
            if df.exitCode == 0 {
                for line in df.stdout.split(separator: "\n") {
                    let parts = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
                    guard parts.count >= 5 else { continue }
                    let type = parts[0]
                    let reclaimableBytes = parseHumanDockerBytes(parts[4])
                    guard reclaimableBytes >= 1_000_000 else { continue }
                    if type == "Build Cache" {
                        items.append(CleanableItem(
                            id: "docker.buildcache",
                            title: "Docker · Build Cache",
                            subtitleTR: "Kullanılmayan katman derleme önbelleği (container/volume korunur)",
                            subtitleEN: "Unused build layer cache (containers & volumes preserved)",
                            path: nil,
                            cliAction: "docker_builder_prune",
                            category: .docker,
                            safety: .safeCache,
                            physicalBytes: reclaimableBytes,
                            logicalBytes: reclaimableBytes,
                            fileCount: Int(parts[1]) ?? 0,
                            guardProcessName: nil,
                            isAppRunning: false,
                            cleanDirectoryContentsOnly: false
                        ))
                    } else if type == "Images" {
                        items.append(CleanableItem(
                            id: "docker.unusedimages",
                            title: "Docker · Kullanılmayan İmajlar (\(parts[1]) imaj, \(parts[2]) aktif)",
                            subtitleTR: "Hiçbir container'a bağlı olmayan imajlar (volume/DB korunur)",
                            subtitleEN: "Unused Docker images with no active containers (volumes preserved)",
                            path: nil,
                            cliAction: "docker_image_prune_all",
                            category: .docker,
                            safety: .rebuildable,
                            physicalBytes: reclaimableBytes,
                            logicalBytes: reclaimableBytes,
                            fileCount: Int(parts[1]) ?? 0,
                            guardProcessName: nil,
                            isAppRunning: false,
                            cleanDirectoryContentsOnly: false
                        ))
                    }
                }
            }
        }

        return items.sorted { $0.physicalBytes > $1.physicalBytes }
    }

    static func parseHumanDockerBytes(_ text: String) -> Int64 {
        // Examples: "1.675GB (99%)", "84.08MB (100%)", "0B"
        let token = text.split(separator: " ").first.map(String.init) ?? text
        let upper = token.uppercased()
        let numStr = upper.filter { $0.isNumber || $0 == "." }
        guard let val = Double(numStr) else { return 0 }
        if upper.hasSuffix("GB") || upper.hasSuffix("GIB") { return Int64(val * 1_000_000_000) }
        if upper.hasSuffix("MB") || upper.hasSuffix("MIB") { return Int64(val * 1_000_000) }
        if upper.hasSuffix("KB") || upper.hasSuffix("KIB") { return Int64(val * 1_000) }
        if upper.hasSuffix("B") { return Int64(val) }
        return 0
    }
}
