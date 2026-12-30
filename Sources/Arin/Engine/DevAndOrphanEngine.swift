import Foundation
import Darwin

/// Scans Developer Toolchains, Docker/OrbStack, Project Build Artifacts, Uninstalled App Orphans,
/// Large Files (physical vs sparse logical), and System Advisories.
enum DevAndOrphanEngine {

    // MARK: - Developer Toolchains

    static func scanToolchains(hasFDA: Bool) async -> [DevToolchainItem] {
        let h = NSHomeDirectory()
        struct Spec: Sendable {
            let id: String
            let name: String
            let group: String
            let path: String
            let noteTR: String
            let noteEN: String
            let safety: SafetyTier
            let icon: String
            let accentHex: UInt32
            let cliHint: String?
        }

        let specs: [Spec] = [
            Spec(id: "tc.xcode.derived", name: "Xcode DerivedData", group: "Xcode & iOS", path: "\(h)/Library/Developer/Xcode/DerivedData",
                 noteTR: "Saf derleme önbelleği", noteEN: "Pure build cache", safety: .safeCache, icon: "hammer.fill", accentHex: 0x38BDF8, cliHint: nil),
            Spec(id: "tc.xcode.devices", name: "iOS DeviceSupport", group: "Xcode & iOS", path: "\(h)/Library/Developer/Xcode/iOS DeviceSupport",
                 noteTR: "Fiziksel iPhone hata ayıklama sembolleri", noteEN: "Physical iPhone debug symbols", safety: .rebuildable, icon: "iphone", accentHex: 0x38BDF8, cliHint: nil),
            Spec(id: "tc.xcode.ib", name: "Xcode IB Support", group: "Xcode & iOS", path: "\(h)/Library/Developer/Xcode/UserData/IB Support",
                 noteTR: "Interface Builder simülatör önbelleği", noteEN: "Interface Builder simulator cache", safety: .safeCache, icon: "rectangle.3.group", accentHex: 0x38BDF8, cliHint: nil),
            Spec(id: "tc.xcode.simdev", name: "CoreSimulator Devices", group: "Xcode & iOS", path: "\(h)/Library/Developer/CoreSimulator/Devices",
                 noteTR: "Sanal iOS simülatör cihaz verileri", noteEN: "Virtual iOS simulator device images", safety: .rebuildable, icon: "apps.iphone", accentHex: 0x60A5FA, cliHint: "xcrun simctl delete unavailable"),
            Spec(id: "tc.xcode.simrt", name: "iOS Simulator Runtime", group: "Xcode & iOS", path: "/System/Library/AssetsV2/com_apple_MobileAsset_iOSSimulatorRuntime",
                 noteTR: "İndirilmiş iOS Simulator sistem imajı (Xcode > Settings > Components)", noteEN: "Downloaded iOS Simulator runtime image (Xcode > Settings > Components)", safety: .systemProtected, icon: "externaldrive.fill", accentHex: 0x60A5FA, cliHint: "xcrun simctl runtime list"),
            Spec(id: "tc.xcode.clt", name: "CommandLineTools", group: "Xcode & iOS", path: "/Library/Developer/CommandLineTools",
                 noteTR: "Apple Clang/Swift/Git komut satırı araçları", noteEN: "Apple Clang/Swift/Git CLI tools", safety: .systemProtected, icon: "terminal", accentHex: 0x60A5FA, cliHint: nil),

            Spec(id: "tc.brew.arm", name: "Homebrew (Apple Silicon)", group: "Paket Yöneticileri", path: "/opt/homebrew",
                 noteTR: "Aktif ARM64 Homebrew kurulumu (Cellar + lib + Caskroom)", noteEN: "Active ARM64 Homebrew prefix (Cellar + lib + Caskroom)", safety: .userData, icon: "mug.fill", accentHex: 0xF59E0B, cliHint: "brew cleanup -s && brew autoremove"),
            Spec(id: "tc.brew.intel", name: "Eski /usr/local (Intel Brew & Py3.11)", group: "Paket Yöneticileri", path: "/usr/local",
                 noteTR: "Apple Silicon yanında eski /usr/local kurulumu (Python 3.11 torch + Qt + Postgres)", noteEN: "Legacy /usr/local alongside Apple Silicon Homebrew (Py3.11 torch + Qt + Postgres)", safety: .orphan, icon: "exclamationmark.triangle.fill", accentHex: 0xFB923C, cliHint: "ls -la /usr/local/Cellar"),

            Spec(id: "tc.go.build", name: "Go Build Cache", group: "Diller & SDK", path: "\(h)/Library/Caches/go-build",
                 noteTR: "Saf Go derleme önbelleği", noteEN: "Pure Go build cache", safety: .safeCache, icon: "bolt.fill", accentHex: 0x22D3EE, cliHint: "go clean -cache -testcache"),
            Spec(id: "tc.go.mod", name: "Go Module Store (~/go/pkg/mod)", group: "Diller & SDK", path: "\(h)/go/pkg/mod",
                 noteTR: "İndirilmiş Go modül önbelleği", noteEN: "Downloaded Go module cache", safety: .rebuildable, icon: "shippingbox.fill", accentHex: 0x22D3EE, cliHint: "go clean -modcache"),
            Spec(id: "tc.flutter", name: "Flutter SDK (~/flutter)", group: "Diller & SDK", path: "\(h)/flutter",
                 noteTR: "Aktif Flutter SDK kurulumu", noteEN: "Installed Flutter SDK", safety: .userData, icon: "bird.fill", accentHex: 0x38BDF8, cliHint: nil),
            Spec(id: "tc.android", name: "Android SDK & NDK", group: "Diller & SDK", path: "\(h)/Library/Android/sdk",
                 noteTR: "Android NDK + platform araçları", noteEN: "Android NDK + platform SDK", safety: .userData, icon: "cpu.fill", accentHex: 0x34D399, cliHint: nil),
            Spec(id: "tc.esp", name: "ESP-IDF (~/esp)", group: "Gömülü / Donanım", path: "\(h)/esp",
                 noteTR: "ESP32 geliştirme çatısı", noteEN: "ESP32 development framework", safety: .userData, icon: "memorychip.fill", accentHex: 0xA78BFA, cliHint: nil),
            Spec(id: "tc.espressif", name: "Espressif Toolchain (~/.espressif)", group: "Gömülü / Donanım", path: "\(h)/.espressif",
                 noteTR: "ESP32 çapraz derleyici & Python araçları", noteEN: "ESP32 cross-compiler & Python tools", safety: .userData, icon: "memorychip", accentHex: 0xA78BFA, cliHint: nil),
            Spec(id: "tc.arduino", name: "Arduino15 SDK", group: "Gömülü / Donanım", path: "\(h)/Library/Arduino15",
                 noteTR: "Arduino kart paketleri ve araçları", noteEN: "Arduino board packages and toolchains", safety: .userData, icon: "cpu", accentHex: 0x14B8A6, cliHint: nil),
            Spec(id: "tc.py39", name: "Eski Kullanıcı Python (~/Library/Python)", group: "Diller & SDK", path: "\(h)/Library/Python",
                 noteTR: "Eski sistem Python 3.9 site-packages (PySide6 dahil)", noteEN: "Old user Python 3.9 site-packages (incl. PySide6)", safety: .orphan, icon: "chevron.left.forwardslash.chevron.right", accentHex: 0xFBBF24, cliHint: nil),
            Spec(id: "tc.nvm", name: "Node Sürümleri (~/.nvm)", group: "Diller & SDK", path: "\(h)/.nvm",
                 noteTR: "NVM ile kurulu Node.js sürümleri", noteEN: "Node.js versions installed via NVM", safety: .userData, icon: "cube.fill", accentHex: 0x4ADE80, cliHint: "nvm ls"),
            Spec(id: "tc.uv", name: "uv Python Yöneticisi (~/.local/share/uv)", group: "Diller & SDK", path: "\(h)/.local/share/uv",
                 noteTR: "uv tarafından indirilen Python sürümleri", noteEN: "Python runtimes managed by uv", safety: .userData, icon: "sparkles", accentHex: 0xC084FC, cliHint: "uv cache clean"),
            Spec(id: "tc.gstreamer", name: "GStreamer Framework", group: "Sistem SDK", path: "/Library/Frameworks/GStreamer.framework",
                 noteTR: "Sistem geneli multimedya kütüphanesi", noteEN: "System-wide multimedia framework", safety: .systemProtected, icon: "film.fill", accentHex: 0x94A3B8, cliHint: nil),
            Spec(id: "tc.java", name: "Java JVM & Plugin", group: "Sistem SDK", path: "/Library/Java/JavaVirtualMachines",
                 noteTR: "Kurulu sistem JVM'leri", noteEN: "Installed system JVMs", safety: .systemProtected, icon: "cup.and.saucer.fill", accentHex: 0xF87171, cliHint: nil)
        ]

        let items: [DevToolchainItem] = await withTaskGroup(of: DevToolchainItem?.self) { group in
            for s in specs {
                group.addTask {
                    guard FileManager.default.fileExists(atPath: s.path) else { return nil }
                    let m = DiskScanner.measurePath(s.path, hasFDA: hasFDA, respectTCCGuard: false, maxSeconds: 5.0)
                    guard m.physicalBytes >= 1_000_000 else { return nil }
                    return DevToolchainItem(
                        id: s.id,
                        name: s.name,
                        group: s.group,
                        path: s.path,
                        physicalBytes: m.physicalBytes,
                        noteTR: s.noteTR,
                        noteEN: s.noteEN,
                        safety: s.safety,
                        icon: s.icon,
                        accentHex: s.accentHex,
                        cliHint: s.cliHint
                    )
                }
            }
            var out: [DevToolchainItem] = []
            for await i in group { if let i { out.append(i) } }
            return out
        }

        return items.sorted { $0.physicalBytes > $1.physicalBytes }
    }

    // MARK: - Docker / OrbStack Status

    static func scanDockerStatus() -> DockerStatusSummary {
        guard let dockerBin = SafetyGuard.which("docker") else {
            return DockerStatusSummary(isInstalled: false, isRunning: false, runtimeName: "Docker", rows: [])
        }
        let runtimeName = SafetyGuard.which("orbctl") != nil ? "OrbStack (Docker)" : "Docker"
        let df = SafetyGuard.runQuickProcess(dockerBin, ["system", "df", "--format", "{{.Type}}|{{.TotalCount}}|{{.Active}}|{{.Size}}|{{.Reclaimable}}"], timeout: 4.0)
        guard df.exitCode == 0 else {
            return DockerStatusSummary(isInstalled: true, isRunning: false, runtimeName: runtimeName, rows: [])
        }
        var rows: [DockerDFRow] = []
        for line in df.stdout.split(separator: "\n") {
            let p = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard p.count >= 5 else { continue }
            rows.append(DockerDFRow(id: p[0], type: p[0], total: p[1], active: p[2], sizeText: p[3], reclaimableText: p[4]))
        }
        return DockerStatusSummary(isInstalled: true, isRunning: true, runtimeName: runtimeName, rows: rows)
    }

    // MARK: - Project Build Artifacts

    static func scanProjectArtifacts(roots: [String], hasFDA: Bool) async -> [ProjectArtifactItem] {
        let targetDirNames: Set<String> = [
            "node_modules", ".build", "build", ".dart_tool", "target", "Pods",
            ".next", ".nuxt", ".svelte-kit", ".turbo", ".vite", ".venv", "venv",
            "__pycache__", "DerivedData", ".gradle"
        ]
        let skipNames: Set<String> = [".git", "dont_delete"]

        var foundPaths: [(path: String, artifact: String, project: String)] = []

        for root in roots {
            guard FileManager.default.fileExists(atPath: root) else { continue }
            var rootSt = stat()
            guard lstat(root, &rootSt) == 0 else { continue }
            let rootDev = rootSt.st_dev

            // BFS up to depth 6
            var queue: [(dir: String, depth: Int)] = [(root, 0)]
            while !queue.isEmpty {
                let (current, depth) = queue.removeFirst()
                if depth >= 6 { continue }
                guard let d = opendir(current) else { continue }
                defer { closedir(d) }

                while let ptr = readdir(d) {
                    let entry = ptr.pointee
                    let name = withUnsafePointer(to: entry.d_name) { p in
                        p.withMemoryRebound(to: CChar.self, capacity: Int(MAXNAMLEN)) { String(cString: $0) }
                    }
                    if name == "." || name == ".." || skipNames.contains(name) { continue }
                    let childPath = "\(current)/\(name)"
                    var st = stat()
                    guard lstat(childPath, &st) == 0, st.st_dev == rootDev else { continue }
                    let mode = st.st_mode & S_IFMT
                    guard mode == S_IFDIR else { continue }

                    if targetDirNames.contains(name) {
                        // Validate Rust/Java `target` or generic `build` has project manifest sibling
                        if name == "target" {
                            let hasManifest = FileManager.default.fileExists(atPath: "\(current)/Cargo.toml")
                                || FileManager.default.fileExists(atPath: "\(current)/pom.xml")
                                || FileManager.default.fileExists(atPath: "\(current)/build.gradle")
                            if !hasManifest { continue }
                        }
                        if name == "build" {
                            let hasManifest = FileManager.default.fileExists(atPath: "\(current)/pubspec.yaml")
                                || FileManager.default.fileExists(atPath: "\(current)/CMakeLists.txt")
                                || FileManager.default.fileExists(atPath: "\(current)/package.json")
                                || FileManager.default.fileExists(atPath: "\(current)/build.gradle")
                                || FileManager.default.fileExists(atPath: "\(current)/sdkconfig")
                            if !hasManifest { continue }
                        }
                        let rel = childPath.replacingOccurrences(of: root + "/", with: "")
                        let project = rel.split(separator: "/").first.map(String.init) ?? (current as NSString).lastPathComponent
                        foundPaths.append((childPath, name, project))
                        // Prune inside artifact folder
                        continue
                    }

                    // Skip .app bundles
                    if name.hasSuffix(".app") || name.hasSuffix(".xcodeproj") || name.hasSuffix(".xcworkspace") {
                        continue
                    }
                    queue.append((childPath, depth + 1))
                }
            }
        }

        let results: [ProjectArtifactItem] = await withTaskGroup(of: ProjectArtifactItem?.self) { group in
            for item in foundPaths {
                group.addTask {
                    let m = DiskScanner.measurePath(item.path, hasFDA: hasFDA, respectTCCGuard: false, maxSeconds: 5.0)
                    guard m.physicalBytes >= 1_000_000 else { return nil }
                    let tracked = SafetyGuard.isGitTracked(item.path)
                    return ProjectArtifactItem(
                        id: item.path,
                        projectName: item.project,
                        artifactName: item.artifact,
                        path: item.path,
                        physicalBytes: m.physicalBytes,
                        lastModified: m.latestModDate,
                        isGitTracked: tracked
                    )
                }
            }
            var out: [ProjectArtifactItem] = []
            for await r in group { if let r { out.append(r) } }
            return out
        }

        return results.sorted { $0.physicalBytes > $1.physicalBytes }
    }

    // MARK: - Uninstalled App Orphans

    static func scanOrphans(installedApps: [AppEntry], hasFDA: Bool) async -> [OrphanItem] {
        let h = NSHomeDirectory()
        let fm = FileManager.default

        let installedNames = Set(installedApps.map { $0.name.lowercased() })
        let installedBundleIDs = Set(installedApps.map { $0.bundleID.lowercased() })

        func isInstalled(_ keywords: [String]) -> Bool {
            for kw in keywords {
                let low = kw.lowercased()
                if installedNames.contains(where: { $0.contains(low) || low.contains($0) }) { return true }
                if installedBundleIDs.contains(where: { $0.contains(low) }) { return true }
            }
            return false
        }

        struct KnownOrphanCheck: Sendable {
            let appName: String
            let keywords: [String]
            let locationTag: String
            let path: String
            let reasonTR: String
            let reasonEN: String
            let requiresAdmin: Bool
            let bypassTCC: Bool
        }

        // High-value deterministic checks (works even without FDA for directly stat-able paths like Docker.raw!)
        var checks: [KnownOrphanCheck] = [
            KnownOrphanCheck(
                appName: "Docker Desktop (VM Disk · Docker.raw)",
                keywords: ["docker desktop", "com.docker.docker"],
                locationTag: "Container VM",
                path: "\(h)/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw",
                reasonTR: "Docker Desktop kurulu değil (OrbStack aktif); eski sanal disk imajı yer kaplıyor",
                reasonEN: "Docker Desktop is uninstalled (OrbStack active); orphaned VM disk image remains",
                requiresAdmin: false, bypassTCC: true
            ),
            KnownOrphanCheck(
                appName: "Docker Desktop (App Support)",
                keywords: ["docker desktop", "com.docker.docker"],
                locationTag: "App Support",
                path: "\(h)/Library/Application Support/Docker Desktop",
                reasonTR: "Kaldırılmış Docker Desktop yapılandırma klasörü",
                reasonEN: "Leftover Docker Desktop support directory",
                requiresAdmin: false, bypassTCC: false
            ),
            KnownOrphanCheck(
                appName: "Albion Online (Sandbox Interactive)",
                keywords: ["albion", "sandbox interactive"],
                locationTag: "App Support",
                path: "\(h)/Library/Application Support/Sandbox Interactive GmbH",
                reasonTR: "/Applications altında Albion Online uygulaması bulunamadı",
                reasonEN: "No Albion Online app found in /Applications",
                requiresAdmin: false, bypassTCC: false
            ),
            KnownOrphanCheck(
                appName: "Sikarugir (Wine Wrapper)",
                keywords: ["sikarugir"],
                locationTag: "App Support",
                path: "\(h)/Library/Application Support/Sikarugir",
                reasonTR: "/Applications altında Sikarugir.app bulunamadı (eski Brew cask verisi)",
                reasonEN: "Sikarugir.app not in /Applications (leftover Brew cask data)",
                requiresAdmin: false, bypassTCC: false
            ),
            KnownOrphanCheck(
                appName: "Epic Games Launcher",
                keywords: ["epic games", "com.epicgames"],
                locationTag: "App Support",
                path: "\(h)/Library/Application Support/Epic",
                reasonTR: "/Applications altında Epic Games Launcher bulunamadı",
                reasonEN: "Epic Games Launcher not installed",
                requiresAdmin: false, bypassTCC: false
            ),
            KnownOrphanCheck(
                appName: "Parallels Desktop",
                keywords: ["parallels"],
                locationTag: "Library",
                path: "\(h)/Library/Parallels",
                reasonTR: "/Applications altında Parallels Desktop bulunamadı",
                reasonEN: "Parallels Desktop not installed",
                requiresAdmin: false, bypassTCC: false
            ),
            KnownOrphanCheck(
                appName: "Cursor IDE",
                keywords: ["cursor", "com.todesktop.230313mzl4w4u92"],
                locationTag: "App Support",
                path: "\(h)/Library/Application Support/Cursor",
                reasonTR: "/Applications altında Cursor.app bulunamadı",
                reasonEN: "Cursor.app not installed in /Applications",
                requiresAdmin: false, bypassTCC: false
            ),
            KnownOrphanCheck(
                appName: "Chromium",
                keywords: ["chromium", "org.chromium.chromium"],
                locationTag: "App Support",
                path: "\(h)/Library/Application Support/Chromium",
                reasonTR: "/Applications altında Chromium.app bulunamadı (otomasyon/eski tarayıcı verisi)",
                reasonEN: "Chromium.app not installed (automation/legacy browser data)",
                requiresAdmin: false, bypassTCC: false
            ),
            KnownOrphanCheck(
                appName: "Logi Options+",
                keywords: ["logioptionsplus", "logi options"],
                locationTag: "App Support",
                path: "\(h)/Library/Application Support/LogiOptionsPlus",
                reasonTR: "/Applications altında Logi Options+ uygulaması bulunamadı",
                reasonEN: "Logi Options+ app not installed",
                requiresAdmin: false, bypassTCC: false
            ),
            KnownOrphanCheck(
                appName: "GitKraken CLI",
                keywords: ["gitkraken"],
                locationTag: "App Support",
                path: "\(h)/Library/Application Support/GitKrakenCLI",
                reasonTR: "GitKraken uygulaması kurulu değil",
                reasonEN: "GitKraken app not installed",
                requiresAdmin: false, bypassTCC: false
            ),
            KnownOrphanCheck(
                appName: "Reincubate Camo",
                keywords: ["reincubate", "camo"],
                locationTag: "App Support",
                path: "\(h)/Library/Application Support/Reincubate",
                reasonTR: "Reincubate / Camo kurulu değil",
                reasonEN: "Reincubate / Camo not installed",
                requiresAdmin: false, bypassTCC: false
            ),
            KnownOrphanCheck(
                appName: "Ollama",
                keywords: ["ollama"],
                locationTag: "App Support",
                path: "\(h)/Library/Application Support/Ollama",
                reasonTR: "Ollama.app kurulu değil",
                reasonEN: "Ollama.app not installed",
                requiresAdmin: false, bypassTCC: false
            ),
            KnownOrphanCheck(
                appName: "PyInstaller Cache",
                keywords: ["pyinstaller"],
                locationTag: "App Support",
                path: "\(h)/Library/Application Support/pyinstaller",
                reasonTR: "Eski PyInstaller paketleme önbelleği",
                reasonEN: "Old PyInstaller packaging cache",
                requiresAdmin: false, bypassTCC: false
            ),
            KnownOrphanCheck(
                appName: "Docker Daemon Plists",
                keywords: ["docker desktop"],
                locationTag: "LaunchDaemon",
                path: "/Library/LaunchDaemons/com.docker.vmnetd.plist",
                reasonTR: "Kaldırılmış Docker Desktop arka plan servisi (sudo ile silinir)",
                reasonEN: "Orphaned Docker Desktop LaunchDaemon (requires admin)",
                requiresAdmin: true, bypassTCC: false
            ),
            KnownOrphanCheck(
                appName: "NoMachine Uninstaller Daemon",
                keywords: ["nomachine"],
                locationTag: "LaunchDaemon",
                path: "/Library/LaunchDaemons/com.nomachine.uninstall.plist",
                reasonTR: "Kaldırılmış NoMachine servis kalıntısı (sudo ile silinir)",
                reasonEN: "Orphaned NoMachine daemon plist (requires admin)",
                requiresAdmin: true, bypassTCC: false
            )
        ]

        // Also check Homebrew Casks whose .app is missing from /Applications
        if let caskEntries = try? fm.contentsOfDirectory(atPath: "/opt/homebrew/Caskroom") {
            let cliOnlyCasks: Set<String> = ["gcc-arm-embedded", "ngrok"]
            for cask in caskEntries where !cask.hasPrefix(".") && !cliOnlyCasks.contains(cask) {
                if !isInstalled([cask]) {
                    checks.append(KnownOrphanCheck(
                        appName: "Brew Cask · \(cask)",
                        keywords: [cask],
                        locationTag: "Brew Cask",
                        path: "/opt/homebrew/Caskroom/\(cask)",
                        reasonTR: "Homebrew Cask kaydı duruyor ancak /Applications altında uygulama yok (`brew uninstall --cask \(cask)`)",
                        reasonEN: "Homebrew Cask record remains while app is missing (`brew uninstall --cask \(cask)`)",
                        requiresAdmin: false, bypassTCC: false
                    ))
                }
            }
        }

        // Dynamic scan of uninstalled third-party ~/Library/Application Support dirs >= 5 MB
        let knownCheckPaths = Set(checks.map(\.path))
        let systemOrSafeSupportNames: Set<String> = [
            "AddressBook", "Animoji", "App Store", "CallHistoryDB", "CallHistoryTransactions",
            "CloudDocs", "ControlCenter", "CrashReporter", "DifferentialPrivacy", "DiskImages",
            "Dock", "FaceTime", "FileProvider", "Knowledge", "MobileSync", "Music", "Spotlight",
            "SyncServices", "Google", "BraveSoftware", "Antigravity IDE", "Spotify", "LibreOffice",
            "Battle.net", "Blizzard", "Xcode", "obs-studio", "Mattermost", "CEF", "Qt", "Dart",
            "Microsoft", "Oracle", "Sentry", "cloud-code", "antigravity"
        ]
        if let supportDirs = try? fm.contentsOfDirectory(atPath: "\(h)/Library/Application Support") {
            for dir in supportDirs where !dir.hasPrefix(".") && !dir.hasPrefix("com.apple.") {
                let full = "\(h)/Library/Application Support/\(dir)"
                if knownCheckPaths.contains(full) || systemOrSafeSupportNames.contains(dir) { continue }
                if isInstalled([dir]) { continue }
                checks.append(KnownOrphanCheck(
                    appName: dir,
                    keywords: [dir],
                    locationTag: "App Support",
                    path: full,
                    reasonTR: "/Applications altında eşleşen kurulu uygulama tespit edilmedi",
                    reasonEN: "No matching installed app found in /Applications",
                    requiresAdmin: false, bypassTCC: false
                ))
            }
        }

        let orphans: [OrphanItem] = await withTaskGroup(of: OrphanItem?.self) { group in
            for c in checks {
                group.addTask {
                    guard !isInstalled(c.keywords) else { return nil }
                    guard FileManager.default.fileExists(atPath: c.path) else { return nil }
                    let m = DiskScanner.measurePath(
                        c.path,
                        hasFDA: hasFDA || c.bypassTCC,
                        respectTCCGuard: !c.bypassTCC,
                        maxSeconds: 5.0
                    )
                    let minThreshold: Int64 = c.requiresAdmin || c.locationTag == "Brew Cask" ? 0 : 2_000_000
                    guard m.physicalBytes >= minThreshold else { return nil }
                    return OrphanItem(
                        id: c.path,
                        appName: c.appName,
                        locationTag: c.locationTag,
                        path: c.path,
                        physicalBytes: m.physicalBytes,
                        logicalBytes: m.logicalBytes,
                        lastModified: m.latestModDate,
                        reasonTR: c.reasonTR,
                        reasonEN: c.reasonEN,
                        requiresAdmin: c.requiresAdmin
                    )
                }
            }
            var out: [OrphanItem] = []
            for await item in group { if let item { out.append(item) } }
            return out
        }

        return orphans.sorted { $0.physicalBytes > $1.physicalBytes }
    }

    // MARK: - Large Files (> 100 MB physical)

    static func scanLargeFiles(minBytes: Int64 = 100_000_000, hasFDA: Bool) async -> [LargeFileItem] {
        let h = NSHomeDirectory()
        var found: [LargeFileItem] = []
        var seen = Set<String>()

        func inspectFile(_ path: String, category: String) {
            guard !seen.contains(path) else { return }
            var st = stat()
            guard lstat(path, &st) == 0 else { return }
            guard (st.st_mode & S_IFMT) == S_IFREG else { return }
            let phys = Int64(st.st_blocks) * 512
            let log = Int64(st.st_size)
            guard phys >= minBytes else { return }
            seen.insert(path)
            let name = (path as NSString).lastPathComponent
            let mod = Date(timeIntervalSince1970: TimeInterval(st.st_mtimespec.tv_sec))
            found.append(LargeFileItem(
                id: path,
                name: name,
                path: path,
                physicalBytes: phys,
                logicalBytes: log,
                lastModified: mod,
                category: category
            ))
        }

        // Explicitly check known sparse VM / container files
        inspectFile("\(h)/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw", category: "Orphan VM")

        let scanRoots: [(String, String)] = [
            ("\(h)/Documents", "Belgeler"),
            ("\(h)/Desktop", "Masaüstü"),
            ("\(h)/Downloads", "İndirilenler"),
            ("\(h)/Movies", "Filmler"),
            ("\(h)/Music", "Müzik"),
            ("\(h)/Pictures", "Resimler"),
            ("\(h)/Library/Application Support", "App Support"),
            ("\(h)/Library/Developer", "Developer"),
            ("\(h)/Library/Android", "Android SDK"),
            ("\(h)/Library/Python", "Python"),
            ("\(h)/.gemini", "Antigravity"),
            ("/usr/local", "Eski /usr/local")
        ]

        let results = await withTaskGroup(of: [LargeFileItem].self) { group in
            for (root, cat) in scanRoots {
                group.addTask {
                    scanLargeFilesInTree(root: root, category: cat, minBytes: minBytes, hasFDA: hasFDA)
                }
            }
            var all: [LargeFileItem] = []
            for await batch in group { all.append(contentsOf: batch) }
            return all
        }

        for r in results where !seen.contains(r.path) {
            seen.insert(r.path)
            found.append(r)
        }

        return found.sorted { $0.physicalBytes > $1.physicalBytes }.prefix(60).map { $0 }
    }

    private static func scanLargeFilesInTree(root: String, category: String, minBytes: Int64, hasFDA: Bool) -> [LargeFileItem] {
        var rootSt = stat()
        guard lstat(root, &rootSt) == 0, (rootSt.st_mode & S_IFMT) == S_IFDIR else { return [] }
        let rootDev = rootSt.st_dev
        let deadline = Date().addingTimeInterval(4.0)

        var out: [LargeFileItem] = []
        var stack: [String] = [root]
        var ticks = 0

        while let dirPath = stack.popLast() {
            ticks += 1
            if ticks & 0x7F == 0, Date() > deadline { break }
            guard let dir = opendir(dirPath) else { continue }
            defer { closedir(dir) }

            while let ptr = readdir(dir) {
                let entry = ptr.pointee
                let name = withUnsafePointer(to: entry.d_name) { p in
                    p.withMemoryRebound(to: CChar.self, capacity: Int(MAXNAMLEN)) { String(cString: $0) }
                }
                if name == "." || name == ".." || name == ".git" { continue }
                let child = "\(dirPath)/\(name)"
                var st = stat()
                guard lstat(child, &st) == 0, st.st_dev == rootDev else { continue }
                let mode = st.st_mode & S_IFMT
                if mode == S_IFLNK { continue }
                if mode == S_IFDIR {
                    if !hasFDA && DiskScanner.isTCCBlockedPath(child) { continue }
                    stack.append(child)
                } else if mode == S_IFREG {
                    let phys = Int64(st.st_blocks) * 512
                    if phys >= minBytes {
                        let log = Int64(st.st_size)
                        let mod = Date(timeIntervalSince1970: TimeInterval(st.st_mtimespec.tv_sec))
                        out.append(LargeFileItem(
                            id: child,
                            name: name,
                            path: child,
                            physicalBytes: phys,
                            logicalBytes: log,
                            lastModified: mod,
                            category: category
                        ))
                    }
                }
            }
        }
        return out
    }

    // MARK: - System Advisories (Official Apple Admin & System Cleaners)

    static func scanSystemAdvisories() async -> [SystemAdvisory] {
        var list: [SystemAdvisory] = []

        // 1. /System/Volumes/Data/macOS Install Data/UpdateBundle
        let installUpdateBundle = "/System/Volumes/Data/macOS Install Data/UpdateBundle"
        if FileManager.default.fileExists(atPath: installUpdateBundle) {
            let m = DiskScanner.measurePath(installUpdateBundle, hasFDA: true, respectTCCGuard: false, maxSeconds: 4.0)
            if m.physicalBytes > 10_000_000 {
                list.append(SystemAdvisory(
                    id: "adv.macos.installdata",
                    titleTR: "Eski macOS Güncelleme Kalıntısı (UpdateBundle)",
                    titleEN: "Stale macOS Installer Payload (UpdateBundle)",
                    path: installUpdateBundle,
                    physicalBytes: m.physicalBytes,
                    explanationTR: "Tamamlanmış eski macOS güncellemesine ait UpdateBundle kurulum dosyaları diskte kalmış. SIP korumalı Locked Files klasörüne dokunulmadan güvenle silinebilir.",
                    explanationEN: "Leftover UpdateBundle payload from an old macOS update remains on disk. Can be removed cleanly without touching SIP Locked Files.",
                    guidanceTR: "Yönetici izni (Touch ID / şifre) ile yalnızca UpdateBundle yükü ve eski paket meta dosyaları temizlenir.",
                    guidanceEN: "Removes only the unlocked UpdateBundle payload using macOS administrator authorization (Touch ID / password).",
                    terminalCommand: "sudo rm -rf \"/System/Volumes/Data/macOS Install Data/UpdateBundle\"",
                    cleanupActionID: "macos_install_data_updatebundle",
                    requiresAdmin: true
                ))
            }
        }

        // 2. iOS Simulator Runtime + CoreSimulator dyld shared cache
        let simRuntime = "/System/Library/AssetsV2/com_apple_MobileAsset_iOSSimulatorRuntime"
        let simDyld = "/Library/Developer/CoreSimulator/Caches/dyld"
        var simTotal: Int64 = 0
        if FileManager.default.fileExists(atPath: simRuntime) {
            simTotal += DiskScanner.measurePath(simRuntime, hasFDA: true, respectTCCGuard: false, maxSeconds: 4.0).physicalBytes
        }
        if FileManager.default.fileExists(atPath: simDyld) {
            simTotal += DiskScanner.measurePath(simDyld, hasFDA: true, respectTCCGuard: false, maxSeconds: 3.0).physicalBytes
        }
        if simTotal > 500_000_000 {
            list.append(SystemAdvisory(
                id: "adv.ios.simruntime",
                titleTR: "iOS Simulator Sistem İmajı & dyld Cache",
                titleEN: "iOS Simulator Runtime Image & dyld Cache",
                path: simRuntime,
                physicalBytes: simTotal,
                explanationTR: "Xcode iOS Simülatör sistem imajı (AssetsV2) ve CoreSimulator dyld paylaşımlı önbelleği.",
                explanationEN: "Downloaded Xcode iOS Simulator runtime image (AssetsV2) and CoreSimulator dyld shared cache.",
                guidanceTR: "Apple'ın resmi xcrun simctl runtime delete all + dyld_shared_cache remove --all komutuyla SIP uyumlu ve güvenli şekilde kaldırılır (gerekirse Xcode'dan tekrar indirilir).",
                guidanceEN: "Removed cleanly via Apple's official xcrun simctl runtime delete all + dyld_shared_cache remove --all (re-downloadable anytime in Xcode).",
                terminalCommand: "xcrun simctl runtime delete all && xcrun simctl runtime dyld_shared_cache remove --all",
                cleanupActionID: "simctl_delete_all_runtimes",
                requiresAdmin: false
            ))
        }

        // 3. /private/var/db/diagnostics
        let diag = "/private/var/db/diagnostics"
        if FileManager.default.fileExists(atPath: diag) {
            let m = DiskScanner.measurePath(diag, hasFDA: true, respectTCCGuard: false, maxSeconds: 3.0)
            if m.physicalBytes > 250_000_000 {
                list.append(SystemAdvisory(
                    id: "adv.system.diagnostics",
                    titleTR: "macOS Birleşik Sistem Günlükleri (diagnostics)",
                    titleEN: "macOS Unified System Logs (diagnostics)",
                    path: diag,
                    physicalBytes: m.physicalBytes,
                    explanationTR: "macOS logd servisi tarafından tutulan sistem teşhis ve günlük kayıtları.",
                    explanationEN: "Unified system logs managed by macOS logd.",
                    guidanceTR: "Ham rm yerine Apple'ın resmi /usr/bin/log erase --all komutu yönetici izniyle çalıştırılarak logd bozulmadan sıfırlanır.",
                    guidanceEN: "Safely reset via Apple's official /usr/bin/log erase --all with administrator authorization without breaking logd.",
                    terminalCommand: "sudo /usr/bin/log erase --all",
                    cleanupActionID: "log_erase_all",
                    requiresAdmin: true
                ))
            }
        }

        // 4. APFS Local Snapshots
        let snap = SafetyGuard.runQuickProcess("/usr/bin/tmutil", ["listlocalsnapshots", "/"], timeout: 3.0)
        if snap.exitCode == 0 {
            let lines = snap.stdout.split(separator: "\n").filter { $0.contains("com.apple.TimeMachine.") }
            if !lines.isEmpty {
                list.append(SystemAdvisory(
                    id: "adv.apfs.snapshots",
                    titleTR: "APFS Yerel Anlık Görüntüler (\(lines.count) adet)",
                    titleEN: "APFS Local Snapshots (\(lines.count) found)",
                    path: "/",
                    physicalBytes: 0,
                    explanationTR: "Time Machine yerel snapshot'ları silinen dosyaların yerini geçici olarak tutabilir.",
                    explanationEN: "Time Machine local snapshots can hold freed disk blocks temporarily.",
                    guidanceTR: "Apple'ın resmi tmutil thinlocalsnapshots komutu yönetici izniyle çalıştırılarak güvenli şekilde inceltilir.",
                    guidanceEN: "Safely thinned via Apple's official tmutil thinlocalsnapshots with administrator authorization.",
                    terminalCommand: "sudo tmutil thinlocalsnapshots / 10000000000 4",
                    cleanupActionID: "tmutil_thin_snapshots",
                    requiresAdmin: true
                ))
            }
        }

        return list.sorted { $0.physicalBytes > $1.physicalBytes }
    }
}
