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

        rules += editorRules(home: h) + browserRules(home: h) + packageManagerRules(home: h)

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
                // Folders covered by a more specific rule below them are not offered whole.
                if coveredPaths.contains(where: { $0 == full || $0.hasPrefix(full + "/") }) { continue }
                if skipApplePrefixes.contains(where: { name.hasPrefix($0) }) { continue }
                // JetBrains IDEs keep Local History here, so it is not a disposable cache.
                let holdsHistory = name == "JetBrains"
                rules.append(CacheRule(
                    id: "extra.cache.\(name)",
                    title: name,
                    subtitleTR: holdsHistory ? "IDE indeksleri ve Yerel Geçmiş (Local History) içerir" : "~/Library/Caches altında tespit edilen ek önbellek",
                    subtitleEN: holdsHistory ? "Contains IDE indexes and Local History" : "Additional cache detected under ~/Library/Caches",
                    path: full,
                    category: .appsAndLogs,
                    safety: holdsHistory ? .userData : .safeCache,
                    guardProcess: name,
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
                        cleanDirectoryContentsOnly: rule.contentsOnly,
                        isPartial: m.isPartial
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

    // MARK: - Rule Families

    private static func editorRules(home h: String) -> [CacheRule] {
        let editors = [("Antigravity IDE", "Antigravity IDE", "Antigravity IDE"), ("VS Code", "Code", "com.microsoft.VSCode"), ("Cursor", "Cursor", "Cursor")]
        let folders = ["CachedData", "Cache", "Code Cache", "CachedExtensionVSIXs", "GPUCache", "DawnGraphiteCache", "DawnWebGPUCache", "logs"]
        return editors.flatMap { title, dir, process in
            folders.map { folder in
                CacheRule(
                    id: "ide.\(dir).\(folder)", title: "\(title) · \(folder)",
                    subtitleTR: "Ayarlar, eklentiler ve oturumlar korunur",
                    subtitleEN: "Settings, extensions and sessions are preserved",
                    path: "\(h)/Library/Application Support/\(dir)/\(folder)",
                    category: .ide, safety: .safeCache, guardProcess: process, contentsOnly: false
                )
            }
        }
    }

    /// Cookies, bookmarks, passwords, history and extensions are never listed.
    private static func browserRules(home h: String) -> [CacheRule] {
        let support = "\(h)/Library/Application Support"
        let caches = "\(h)/Library/Caches"
        let browsers: [(title: String, data: String, cache: String, process: String)] = [
            ("Brave", "\(support)/BraveSoftware/Brave-Browser", "\(caches)/BraveSoftware", "com.brave.Browser"),
            ("Chrome", "\(support)/Google/Chrome", "\(caches)/Google/Chrome", "com.google.Chrome"),
            ("Edge", "\(support)/Microsoft Edge", "\(caches)/Microsoft Edge", "com.microsoft.edgemac"),
            ("Arc", "\(support)/Arc/User Data", "\(caches)/Arc", "company.thebrowser.Browser"),
            ("Vivaldi", "\(support)/Vivaldi", "\(caches)/Vivaldi", "com.vivaldi.Vivaldi")
        ]
        var rules: [CacheRule] = []
        for browser in browsers {
            func add(_ key: String, _ title: String, _ path: String) {
                rules.append(CacheRule(
                    id: "browser.\(browser.title).\(key)", title: "\(browser.title) · \(title)",
                    subtitleTR: "Çerez, şifre, yer imi ve geçmiş korunur",
                    subtitleEN: "Cookies, passwords, bookmarks and history are preserved",
                    path: path, category: .browser, safety: .safeCache, guardProcess: browser.process, contentsOnly: false
                ))
            }
            add("caches", "Cache", browser.cache)
            for folder in ["component_crx_cache", "GraphiteDawnCache", "ShaderCache", "GrShaderCache"] {
                add(folder, folder, "\(browser.data)/\(folder)")
            }
            let entries = (try? FileManager.default.contentsOfDirectory(atPath: browser.data)) ?? []
            for profile in entries.sorted() where profile == "Default" || profile.hasPrefix("Profile ") {
                for folder in ["Service Worker/CacheStorage", "Code Cache", "GPUCache"] {
                    add("\(profile)/\(folder)", "\(profile) · \(folder)", "\(browser.data)/\(profile)/\(folder)")
                }
            }
        }
        return rules
    }

    private static func packageManagerRules(home h: String) -> [CacheRule] {
        let caches = "\(h)/Library/Caches"
        let specs: [(id: String, title: String, path: String, safety: SafetyTier)] = [
            ("pnpm.store", "pnpm · Store", "\(h)/Library/pnpm/store", .rebuildable),
            ("pnpm.cache", "pnpm · Cache", "\(caches)/pnpm", .safeCache),
            ("yarn", "Yarn · Cache", "\(caches)/Yarn", .safeCache),
            ("yarn.berry", "Yarn Berry · Cache", "\(h)/.yarn/berry/cache", .rebuildable),
            ("cargo.cache", "Cargo · Registry Cache", "\(h)/.cargo/registry/cache", .rebuildable),
            ("cargo.src", "Cargo · Registry Src", "\(h)/.cargo/registry/src", .rebuildable),
            ("cocoapods", "CocoaPods · Cache", "\(caches)/CocoaPods", .safeCache),
            ("playwright", "Playwright · Browsers", "\(caches)/ms-playwright", .rebuildable)
        ]
        return specs.map { spec in
            CacheRule(
                id: "dev.\(spec.id)", title: spec.title,
                subtitleTR: "Gerektiğinde yeniden indirilir", subtitleEN: "Downloaded again when needed",
                path: spec.path, category: .devTools, safety: spec.safety, guardProcess: nil, contentsOnly: false
            )
        }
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
