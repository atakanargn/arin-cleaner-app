import Foundation

/// Inventories installed macOS apps and maps all their system/user library components
/// (App Support, Caches, Containers, Group Containers, Preferences, LaunchAgents/Daemons, SDKs).
enum AppInventoryEngine {

    private struct RawAppInfo: Sendable {
        let name: String
        let bundleID: String
        let version: String
        let bundlePath: String
        let source: String
    }

    static func scan(runningSignatures: Set<String>, hasFDA: Bool) async -> [AppEntry] {
        let fm = FileManager.default
        let h = NSHomeDirectory()

        let roots: [(String, String)] = [
            ("/Applications", "/Applications"),
            ("\(h)/Applications", "~/Applications")
        ]

        var discovered: [RawAppInfo] = []
        for (dir, sourceLabel) in roots {
            for fullPath in bundlePaths(in: dir) {
                let item = (fullPath as NSString).lastPathComponent
                let infoPlistPath = "\(fullPath)/Contents/Info.plist"
                var displayName = String(item.dropLast(4))
                var bundleID = ""
                var version = "—"
                if let data = fm.contents(atPath: infoPlistPath),
                   let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] {
                    if let dn = plist["CFBundleDisplayName"] as? String, !dn.isEmpty {
                        displayName = dn
                    } else if let bn = plist["CFBundleName"] as? String, !bn.isEmpty {
                        displayName = bn
                    }
                    bundleID = (plist["CFBundleIdentifier"] as? String) ?? ""
                    version = (plist["CFBundleShortVersionString"] as? String)
                        ?? (plist["CFBundleVersion"] as? String)
                        ?? "—"
                }
                discovered.append(RawAppInfo(
                    name: displayName,
                    bundleID: bundleID,
                    version: version,
                    bundlePath: fullPath,
                    source: sourceLabel
                ))
            }
        }

        // Without Full Disk Access, listing other apps' containers opens a dialog on every launch.
        // Pre-list top-level library directories once for fast matching
        let appSupportNames = (try? fm.contentsOfDirectory(atPath: "\(h)/Library/Application Support")) ?? []
        let cacheNames = (try? fm.contentsOfDirectory(atPath: "\(h)/Library/Caches")) ?? []
        let containerNames = hasFDA ? (try? fm.contentsOfDirectory(atPath: "\(h)/Library/Containers")) ?? [] : []
        let groupContainerNames = hasFDA ? (try? fm.contentsOfDirectory(atPath: "\(h)/Library/Group Containers")) ?? [] : []
        let prefNames = (try? fm.contentsOfDirectory(atPath: "\(h)/Library/Preferences")) ?? []
        let userLaunchAgents = (try? fm.contentsOfDirectory(atPath: "\(h)/Library/LaunchAgents")) ?? []
        let sysLaunchDaemons = (try? fm.contentsOfDirectory(atPath: "/Library/LaunchDaemons")) ?? []
        let sysAppSupport = (try? fm.contentsOfDirectory(atPath: "/Library/Application Support")) ?? []

        let entries: [AppEntry] = await withTaskGroup(of: AppEntry.self) { group in
            for app in discovered {
                group.addTask {
                    let bundleMeasure = DiskScanner.measurePath(app.bundlePath, hasFDA: hasFDA, respectTCCGuard: false, maxSeconds: 6.0)
                    let candidates = buildComponentCandidates(
                        app: app,
                        home: h,
                        appSupportNames: appSupportNames,
                        cacheNames: cacheNames,
                        containerNames: containerNames,
                        groupContainerNames: groupContainerNames,
                        prefNames: prefNames,
                        userLaunchAgents: userLaunchAgents,
                        sysLaunchDaemons: sysLaunchDaemons,
                        sysAppSupport: sysAppSupport
                    )

                    var measuredComponents: [AppComponent] = []
                    for cand in candidates {
                        guard FileManager.default.fileExists(atPath: cand.path) else { continue }
                        let m = DiskScanner.measurePath(cand.path, hasFDA: hasFDA, respectTCCGuard: true, maxSeconds: 4.0)
                        if m.physicalBytes > 0 || m.isProtected {
                            measuredComponents.append(AppComponent(
                                id: cand.path,
                                label: cand.label,
                                path: cand.path,
                                kind: cand.kind,
                                safety: cand.safety,
                                physicalBytes: m.physicalBytes,
                                logicalBytes: m.logicalBytes,
                                isTCCProtected: m.isProtected,
                                isPartial: m.isPartial
                            ))
                        }
                    }

                    measuredComponents.sort { $0.physicalBytes > $1.physicalBytes }

                    let running = SafetyGuard.isProcessRunning(name: app.name, signatures: runningSignatures)
                        || (!app.bundleID.isEmpty && runningSignatures.contains(app.bundleID.lowercased()))

                    return AppEntry(
                        id: app.bundlePath,
                        name: app.name,
                        bundleID: app.bundleID.isEmpty ? "—" : app.bundleID,
                        version: app.version,
                        bundlePath: app.bundlePath,
                        bundleBytes: bundleMeasure.physicalBytes,
                        components: measuredComponents,
                        isRunning: running,
                        source: app.source,
                        isBundlePartial: bundleMeasure.isPartial
                    )
                }
            }

            var out: [AppEntry] = []
            for await e in group {
                out.append(e)
            }
            return out
        }

        return entries.sorted { $0.totalBytes > $1.totalBytes }
    }

    /// Finds `.app` bundles up to three folders deep (`/Applications/World of Warcraft/_retail_/…`)
    /// without looking inside bundles.
    static func bundlePaths(in root: String, depth: Int = 3) -> [String] {
        guard depth >= 0, let items = try? FileManager.default.contentsOfDirectory(atPath: root) else { return [] }
        var found: [String] = []
        for item in items.sorted() where !item.hasPrefix(".") {
            let path = "\(root)/\(item)"
            if item.hasSuffix(".app") {
                found.append(path)
            } else if !["bundle", "framework", "plugin", "kext"].contains((item as NSString).pathExtension.lowercased()) {
                var st = stat()
                guard lstat(path, &st) == 0, st.st_mode & S_IFMT == S_IFDIR else { continue }
                found += bundlePaths(in: path, depth: depth - 1)
            }
        }
        return found
    }

    private struct ComponentCandidate {
        let label: String
        let path: String
        let kind: AppComponentKind
        let safety: SafetyTier
    }

    private static func buildComponentCandidates(
        app: RawAppInfo,
        home h: String,
        appSupportNames: [String],
        cacheNames: [String],
        containerNames: [String],
        groupContainerNames: [String],
        prefNames: [String],
        userLaunchAgents: [String],
        sysLaunchDaemons: [String],
        sysAppSupport: [String]
    ) -> [ComponentCandidate] {
        var out: [ComponentCandidate] = []
        var seen = Set<String>()

        func add(_ label: String, _ path: String, _ kind: AppComponentKind, _ safety: SafetyTier) {
            if seen.contains(path) { return }
            seen.insert(path)
            out.append(ComponentCandidate(label: label, path: path, kind: kind, safety: safety))
        }

        let bid = app.bundleID.lowercased()
        let lowerName = app.name.lowercased()

        // 1. Rich curated mappings for major apps so users see exact Cache vs Data components!
        if bid == "com.apple.dt.xcode" || lowerName == "xcode" {
            add("DerivedData (Derleme Cache)", "\(h)/Library/Developer/Xcode/DerivedData", .cache, .safeCache)
            add("Interface Builder Support", "\(h)/Library/Developer/Xcode/UserData/IB Support", .cache, .safeCache)
            add("iOS DeviceSupport (Cihaz Sembolleri)", "\(h)/Library/Developer/Xcode/iOS DeviceSupport", .devData, .rebuildable)
            add("CoreSimulator Devices", "\(h)/Library/Developer/CoreSimulator/Devices", .devData, .rebuildable)
            add("CoreSimulator dyld Cache", "/Library/Developer/CoreSimulator", .devData, .systemProtected)
            add("CommandLineTools", "/Library/Developer/CommandLineTools", .devData, .systemProtected)
            add("SwiftPM Cache", "\(h)/Library/Caches/org.swift.swiftpm", .cache, .safeCache)
        } else if bid == "com.google.antigravity-ide" || lowerName.contains("antigravity") {
            add("CachedData (Saf Cache)", "\(h)/Library/Application Support/Antigravity IDE/CachedData", .cache, .safeCache)
            add("Cache (Saf Cache)", "\(h)/Library/Application Support/Antigravity IDE/Cache", .cache, .safeCache)
            add("Logs (Günlükler)", "\(h)/Library/Application Support/Antigravity IDE/logs", .logs, .safeCache)
            add("GPUCache", "\(h)/Library/Application Support/Antigravity IDE/GPUCache", .cache, .safeCache)
            add("WebStorage", "\(h)/Library/Application Support/Antigravity IDE/WebStorage", .appSupport, .userData)
            add("User Ayarları & Eklentiler", "\(h)/Library/Application Support/Antigravity IDE/User", .appSupport, .userData)
            add("~/.gemini (Konuşma & Beyin)", "\(h)/.gemini", .devData, .userData)
            add("~/.antigravity", "\(h)/.antigravity", .devData, .userData)
            add("~/.antigravity-ide", "\(h)/.antigravity-ide", .devData, .userData)
        } else if bid == "com.brave.browser" {
            add("Brave Caches (Saf Cache)", "\(h)/Library/Caches/BraveSoftware", .cache, .safeCache)
            add("component_crx_cache (Saf Cache)", "\(h)/Library/Application Support/BraveSoftware/Brave-Browser/component_crx_cache", .cache, .safeCache)
            add("Service Worker CacheStorage", "\(h)/Library/Application Support/BraveSoftware/Brave-Browser/Default/Service Worker/CacheStorage", .cache, .safeCache)
            add("BraveOnDeviceSpeechModels (AI Ses)", "\(h)/Library/Application Support/BraveSoftware/Brave-Browser/BraveOnDeviceSpeechModels", .appSupport, .rebuildable)
            add("Default Profil (Eklentiler/Geçmiş/Ayarlar)", "\(h)/Library/Application Support/BraveSoftware/Brave-Browser/Default", .appSupport, .userData)
        } else if bid == "com.google.chrome" {
            add("Chrome Caches (Saf Cache)", "\(h)/Library/Caches/Google/Chrome", .cache, .safeCache)
            add("component_crx_cache (Saf Cache)", "\(h)/Library/Application Support/Google/Chrome/component_crx_cache", .cache, .safeCache)
            add("Chrome Profil & Eklentiler", "\(h)/Library/Application Support/Google/Chrome/Default", .appSupport, .userData)
            add("Chrome App Support (Tümü)", "\(h)/Library/Application Support/Google", .appSupport, .userData)
        } else if bid == "dev.kdrag0n.macvirt" || lowerName == "orbstack" {
            add("OrbStack VM & Docker Verisi", "\(h)/Library/Group Containers/HUAQ24HBR6.dev.orbstack", .groupContainer, .userData)
            add("~/OrbStack Paylaşımı", "\(h)/OrbStack", .shared, .userData)
            add("OrbStack Privileged Helper", "/Library/LaunchDaemons/dev.orbstack.OrbStack.privhelper.plist", .daemon, .systemProtected)
        } else if bid == "com.spotify.client" {
            add("Spotify Akış Önbelleği", "\(h)/Library/Caches/com.spotify.client", .cache, .safeCache)
            add("Spotify Ayarlar & Oturum", "\(h)/Library/Application Support/Spotify", .appSupport, .userData)
        } else if bid == "net.battle.app" {
            add("Battle.net App Support", "\(h)/Library/Application Support/Battle.net", .appSupport, .userData)
            add("/Users/Shared/Battle.net", "/Users/Shared/Battle.net", .shared, .userData)
            add("Blizzard App Support", "\(h)/Library/Application Support/Blizzard", .appSupport, .userData)
        } else if bid == "com.cloudflare.1dot1dot1dot1.macos" {
            add("Cloudflare WARP Sistem Verisi", "/Library/Application Support/Cloudflare", .shared, .systemProtected)
            add("WARP Daemon", "/Library/LaunchDaemons/com.cloudflare.1dot1dot1dot1.macos.warp.daemon.plist", .daemon, .systemProtected)
        } else if bid == "com.obsproject.obs-studio" {
            add("OBS Sahneler & Ayarlar", "\(h)/Library/Application Support/obs-studio", .appSupport, .userData)
        } else if bid == "org.libreoffice.script" {
            add("LibreOffice Profili", "\(h)/Library/Application Support/LibreOffice", .appSupport, .userData)
        }

        // 2. Generic fuzzy matching by Bundle ID and App Name for all other components
        var tokens = Set<String>()
        if !bid.isEmpty { tokens.insert(bid) }
        let cleanedName = lowerName.replacingOccurrences(of: " ", with: "")
        if cleanedName.count >= 4 { tokens.insert(cleanedName) }
        if lowerName.count >= 4 { tokens.insert(lowerName) }
        // Add last bundleID component if distinctive (>= 5 chars)
        if let lastTok = bid.split(separator: ".").last.map(String.init),
           lastTok.count >= 5,
           !["macos", "client", "desktop", "script", "browser", "helper"].contains(lastTok) {
            tokens.insert(lastTok)
        }

        func matches(_ candidateName: String) -> Bool {
            let low = candidateName.lowercased()
            if !bid.isEmpty && (low == bid || low.hasPrefix(bid + ".") || low.contains(bid)) {
                return true
            }
            for tok in tokens where tok.count >= 5 {
                if low == tok || low.replacingOccurrences(of: " ", with: "") == tok {
                    return true
                }
            }
            return false
        }

        // Skip generic AppSupport match if already richly mapped (e.g. Brave, Chrome, Antigravity)
        let richMapped = ["com.brave.browser", "com.google.chrome", "com.google.antigravity-ide"].contains(bid)

        if !richMapped {
            for item in appSupportNames where matches(item) {
                add("App Support / \(item)", "\(h)/Library/Application Support/\(item)", .appSupport, .userData)
            }
            for item in cacheNames where matches(item) {
                add("Cache / \(item)", "\(h)/Library/Caches/\(item)", .cache, .safeCache)
            }
        }
        for item in containerNames where matches(item) {
            add("Container / \(item)", "\(h)/Library/Containers/\(item)", .container, .userData)
        }
        for item in groupContainerNames where matches(item) {
            add("Group Container / \(item)", "\(h)/Library/Group Containers/\(item)", .groupContainer, .userData)
        }
        for item in prefNames where !bid.isEmpty && item.lowercased().hasPrefix(bid) {
            add("Tercih / \(item)", "\(h)/Library/Preferences/\(item)", .preferences, .userData)
        }
        for item in userLaunchAgents where matches(item) {
            add("LaunchAgent / \(item)", "\(h)/Library/LaunchAgents/\(item)", .daemon, .userData)
        }
        for item in sysLaunchDaemons where matches(item) {
            add("LaunchDaemon / \(item)", "/Library/LaunchDaemons/\(item)", .daemon, .systemProtected)
        }
        for item in sysAppSupport where matches(item) {
            add("Sistem App Support / \(item)", "/Library/Application Support/\(item)", .shared, .systemProtected)
        }

        return out
    }
}
