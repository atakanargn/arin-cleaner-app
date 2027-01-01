import Foundation
import SwiftUI
import AppKit

/// Central @MainActor state & scan coordinator for Arın.
@MainActor
final class AppCoordinator: ObservableObject {
    // Disk & Permissions
    @Published var volumeStats: DiskVolumeStats = DiskScanner.readVolumeStats()
    @Published var hasFullDiskAccess: Bool = SafetyGuard.hasFullDiskAccess()

    // Scan State
    @Published var isScanning: Bool = false
    @Published var scanStageLabel: String = ""
    @Published var lastScanDuration: TimeInterval = 0
    @Published var lastScanDate: Date? = nil

    // Tab Data
    @Published var cacheItems: [CleanableItem] = []
    @Published var apps: [AppEntry] = []
    @Published var toolchains: [DevToolchainItem] = []
    @Published var dockerStatus: DockerStatusSummary = DockerStatusSummary()
    @Published var projectArtifacts: [ProjectArtifactItem] = []
    @Published var projectScanRoots: [String] = UserDefaults.standard.stringArray(forKey: rootsKey) ?? defaultProjectRoots {
        didSet { UserDefaults.standard.set(projectScanRoots, forKey: Self.rootsKey) }
    }
    private static let rootsKey = "Arin.ProjectRoots"
    private static let defaultProjectRoots = ["Documents/Github", "Desktop"].map { "\(NSHomeDirectory())/\($0)" }

    /// Roots the user picked; the defaults are only read with Full Disk Access.
    private var userProjectRoots: Set<String> {
        Set(projectScanRoots).subtracting(hasFullDiskAccess ? [] : Self.defaultProjectRoots)
    }

    /// Bytes in the user's Trash, or nil when it cannot be read without Full Disk Access.
    @Published var trashBytes: Int64? = nil
    @Published var isEmptyingTrash = false
    @Published var orphans: [OrphanItem] = []
    @Published var largeFiles: [LargeFileItem] = []
    @Published var advisories: [SystemAdvisory] = []
    @Published var spaceCategories: [SpaceCategorySummary] = []

    // Interactive Disk Map
    @Published var diskMapRoot: DiskNode? = nil
    @Published var diskMapNavigationStack: [DiskNode] = []
    @Published var isScanningDiskMap: Bool = false
    @Published var selectedDiskMapPresetID: String = "home"
    @Published var diskMapCustomPath: String? = nil

    // Staging Basket (Manual Review Queue)
    @Published var basket: [BasketItem] = []
    @Published var isExecutingCleanup: Bool = false
    @Published var cleanupProgressText: String = ""
    @Published var lastCleanupSummary: String? = nil

    // Console Log
    @Published var actionLog: [ActionLogEntry] = []

    private var activeScanTask: Task<Void, Never>?
    private var diskMapHasAccess = false
    private var activeDiskMapTask: Task<Void, Never>?

    var diskMapPresets: [DiskMapPreset] {
        let h = NSHomeDirectory()
        return [
            DiskMapPreset(id: "home", titleTR: "Ana Klasör (~)", titleEN: "Home (~)", path: h, icon: "house.fill"),
            DiskMapPreset(id: "library", titleTR: "~/Library", titleEN: "~/Library", path: "\(h)/Library", icon: "books.vertical.fill"),
            DiskMapPreset(id: "apps", titleTR: "Uygulamalar", titleEN: "Applications", path: "/Applications", icon: "square.grid.2x2.fill"),
            DiskMapPreset(id: "documents", titleTR: "Belgeler", titleEN: "Documents", path: "\(h)/Documents", icon: "folder.fill"),
            DiskMapPreset(id: "syslib", titleTR: "/Library", titleEN: "/Library", path: "/Library", icon: "internaldrive.fill"),
            DiskMapPreset(id: "homebrew", titleTR: "Homebrew", titleEN: "Homebrew", path: "/opt/homebrew", icon: "mug.fill"),
            DiskMapPreset(id: "usrlocal", titleTR: "/usr/local", titleEN: "/usr/local", path: "/usr/local", icon: "terminal.fill")
        ].filter {
            // Checking a guarded folder without access is pointless; the map explains it when opened.
            DiskScanner.isTCCBlockedPath($0.path) || FileManager.default.fileExists(atPath: $0.path)
        }
    }

    var currentDiskMapNode: DiskNode? {
        diskMapNavigationStack.last ?? diskMapRoot
    }

    // MARK: - Computed Totals

    var pureSafeCacheBytes: Int64 {
        cacheItems.filter { $0.safety == .safeCache }.reduce(0) { $0 + $1.physicalBytes }
    }

    var allCacheReclaimableBytes: Int64 {
        cacheItems.reduce(0) { $0 + $1.physicalBytes }
    }

    var totalOrphanBytes: Int64 {
        orphans.reduce(0) { $0 + $1.physicalBytes }
    }

    var totalProjectArtifactBytes: Int64 {
        projectArtifacts.filter { !$0.isGitTracked }.reduce(0) { $0 + $1.physicalBytes }
    }

    var basketTotalBytes: Int64 {
        basket.reduce(0) { $0 + $1.physicalBytes }
    }

    var basketIDs: Set<String> {
        Set(basket.map(\.id))
    }

    // MARK: - Full System Scan

    func startFullScan() {
        activeScanTask?.cancel()
        activeScanTask = Task { [weak self] in
            guard let self else { return }
            let start = Date()
            self.isScanning = true
            self.hasFullDiskAccess = SafetyGuard.hasFullDiskAccess()
            self.volumeStats = DiskScanner.readVolumeStats()
            self.scanStageLabel = L("Önbellekler, uygulamalar ve bileşenler taranıyor...", "Scanning caches, apps, and components...")
            self.appendLog(.info, title: L("Sistem Taraması Başladı", "System Scan Started"), detail: "SSD: \(ByteFormat.string(self.volumeStats.usedBytes)) / \(ByteFormat.string(self.volumeStats.totalBytes))")

            MeasureCache.shared.reset()
            self.pathFacts.removeAll()

            let runningSigs = SafetyGuard.runningAppSignatures()
            let fda = self.hasFullDiskAccess
            let roots = self.projectScanRoots
            let userRoots = self.userProjectRoots

            // Stage 1: Run independent scans concurrently off main actor
            async let cachesTask = CacheCatalogEngine.scan(runningSignatures: runningSigs, hasFDA: fda)
            async let appsTask = AppInventoryEngine.scan(runningSignatures: runningSigs, hasFDA: fda)
            async let toolchainsTask = DevAndOrphanEngine.scanToolchains(hasFDA: fda)
            async let dockerTask = Task.detached(priority: .userInitiated) {
                DevAndOrphanEngine.scanDockerStatus()
            }.value
            async let artifactsTask = DevAndOrphanEngine.scanProjectArtifacts(roots: roots, userRoots: userRoots, hasFDA: fda)
            async let advisoriesTask = DevAndOrphanEngine.scanSystemAdvisories()
            async let largeFilesTask = DevAndOrphanEngine.scanLargeFiles(minBytes: 100_000_000, hasFDA: fda)

            let scannedCaches = await cachesTask
            let scannedApps = await appsTask
            if Task.isCancelled { return }

            self.cacheItems = scannedCaches
            self.apps = scannedApps
            self.scanStageLabel = L("Uygulama artıkları ve büyük dosyalar analiz ediliyor...", "Analyzing app orphans and large files...")

            // Stage 2: Orphans depend on installedApps
            async let orphansTask = DevAndOrphanEngine.scanOrphans(installedApps: scannedApps, hasFDA: fda)

            let scannedToolchains = await toolchainsTask
            let scannedDocker = await dockerTask
            let scannedArtifacts = await artifactsTask
            let scannedAdvisories = await advisoriesTask
            let scannedLarge = await largeFilesTask
            let scannedOrphans = await orphansTask
            if Task.isCancelled { return }

            self.toolchains = scannedToolchains
            self.dockerStatus = scannedDocker
            self.projectArtifacts = scannedArtifacts
            self.advisories = scannedAdvisories
            self.largeFiles = scannedLarge
            self.orphans = scannedOrphans
            self.rebuildSpaceCategories()

            let elapsed = Date().timeIntervalSince(start)
            self.lastScanDuration = elapsed
            self.lastScanDate = Date()
            self.isScanning = false
            self.scanStageLabel = ""

            self.appendLog(
                .success,
                title: L("Tarama Tamamlandı", "Scan Complete"),
                detail: String(
                    format: "%.1fs · %d uygulama · %@ saf cache · %@ artık",
                    elapsed,
                    scannedApps.count,
                    ByteFormat.string(self.pureSafeCacheBytes),
                    ByteFormat.string(self.totalOrphanBytes)
                )
            )

            self.refreshTrash()
        }
    }

    func refreshVolumeAndPermissions() {
        hasFullDiskAccess = SafetyGuard.hasFullDiskAccess()
        volumeStats = DiskScanner.readVolumeStats()
    }

    // MARK: - Trash

    func refreshTrash() {
        guard hasFullDiskAccess else {
            trashBytes = nil
            return
        }
        Task {
            trashBytes = await Task.detached(priority: .utility) {
                let trash = "\(NSHomeDirectory())/.Trash"
                return ((try? FileManager.default.contentsOfDirectory(atPath: trash)) ?? [])
                    .filter { $0 != ".DS_Store" }
                    .reduce(Int64(0)) { $0 + DiskScanner.measureFresh("\(trash)/\($1)") }
            }.value
        }
    }

    /// Asks first, then deletes everything in the user's Trash. Without Full Disk Access macOS hides
    /// the Trash from apps, so Finder opens it instead.
    func emptyTrash() {
        guard !isEmptyingTrash else { return }
        let trash = "\(NSHomeDirectory())/.Trash"
        guard hasFullDiskAccess else {
            NSWorkspace.shared.open(URL(fileURLWithPath: trash))
            return
        }
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = L("Çöp Kutusu kalıcı olarak boşaltılsın mı?", "Permanently empty the Trash?")
        alert.informativeText = L(
            "Arın'ın taşımadıkları dahil Çöp Kutusu'ndaki her şey silinir (\(ByteFormat.string(trashBytes ?? 0))). Bu işlem geri alınamaz.",
            "Everything in the Trash is deleted, including items Arın did not put there (\(ByteFormat.string(trashBytes ?? 0))). This cannot be undone."
        )
        alert.addButton(withTitle: L("Çöpü Boşalt", "Empty Trash")).hasDestructiveAction = true
        alert.addButton(withTitle: L("Vazgeç", "Cancel")).keyEquivalent = "\u{1b}"
        guard alert.runModal() == .alertFirstButtonReturn else { return }

        isEmptyingTrash = true
        let before = trashBytes ?? 0
        Task {
            let failures = await Task.detached(priority: .userInitiated) {
                let fm = FileManager.default
                return ((try? fm.contentsOfDirectory(atPath: trash)) ?? []).filter { name in
                    (try? fm.removeItem(atPath: "\(trash)/\(name)")) == nil
                }.count
            }.value
            isEmptyingTrash = false
            refreshVolumeAndPermissions()
            refreshTrash()
            if failures == 0 {
                lastCleanupSummary = L("Çöp Kutusu boşaltıldı · \(ByteFormat.string(before))", "Trash emptied · \(ByteFormat.string(before))")
                appendLog(.success, title: L("Çöp Kutusu", "Trash"), detail: L("Boşaltıldı", "Emptied"), bytes: before)
            } else {
                lastCleanupSummary = L("\(failures) öğe Çöp Kutusu'ndan silinemedi", "\(failures) items could not be deleted from the Trash")
                appendLog(.error, title: L("Çöp Kutusu", "Trash"), detail: lastCleanupSummary ?? "")
            }
        }
    }

    // MARK: - Interactive Disk Map Scanning

    /// The map is only scanned once its tab is opened.
    func loadDiskMapIfNeeded() {
        if diskMapRoot == nil && !isScanningDiskMap {
            scanDiskMap(path: NSHomeDirectory(), presetID: "home")
        }
    }

    func scanDiskMap(path: String, presetID: String? = nil) {
        activeDiskMapTask?.cancel()
        if let presetID {
            selectedDiskMapPresetID = presetID
            diskMapCustomPath = nil
        } else {
            selectedDiskMapPresetID = "custom"
            diskMapCustomPath = path
        }

        // A folder picked in the open panel may be read even without Full Disk Access.
        let fda = hasFullDiskAccess || (presetID == nil && DiskScanner.isTCCBlockedPath(path))
        diskMapHasAccess = fda
        isScanningDiskMap = true

        activeDiskMapTask = Task { [weak self] in
            guard let self else { return }
            let tree = await Task.detached(priority: .userInitiated) {
                await DiskScanner.scanDirectoryTree(at: path, maxDepth: 2, hasFDA: fda, overallTimeout: 20.0)
            }.value
            if Task.isCancelled { return }
            self.diskMapRoot = tree
            self.diskMapNavigationStack = [tree]
            self.isScanningDiskMap = false
        }
    }

    func drillDownDiskMap(into node: DiskNode) {
        guard node.isDirectory && !node.isAggregateOther && !node.isProtected else { return }
        if !node.children.isEmpty {
            diskMapNavigationStack.append(node)
        } else {
            // Dynamically scan deeper leaf directory on click
            let fda = hasFullDiskAccess || diskMapHasAccess
            isScanningDiskMap = true
            activeDiskMapTask?.cancel()
            activeDiskMapTask = Task { [weak self] in
                guard let self else { return }
                let subtree = await Task.detached(priority: .userInitiated) {
                    await DiskScanner.scanDirectoryTree(at: node.path, maxDepth: 2, hasFDA: fda)
                }.value
                if Task.isCancelled { return }
                self.diskMapNavigationStack.append(subtree)
                self.isScanningDiskMap = false
            }
        }
    }

    func navigateDiskMap(toIndex index: Int) {
        guard index >= 0 && index < diskMapNavigationStack.count else { return }
        diskMapNavigationStack = Array(diskMapNavigationStack.prefix(index + 1))
    }

    func chooseCustomDiskMapFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = L("Klasörü Tara", "Scan Folder")
        if panel.runModal() == .OK, let url = panel.url {
            scanDiskMap(path: url.path, presetID: nil)
        }
    }

    func addProjectScanRoot() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = L("Proje Klasörü Ekle", "Add Project Root")
        if panel.runModal() == .OK, let url = panel.url {
            let path = url.path
            if !projectScanRoots.contains(path) {
                projectScanRoots.append(path)
                rescanProjectArtifacts()
            }
        }
    }

    func removeProjectScanRoot(_ path: String) {
        projectScanRoots.removeAll { $0 == path }
        rescanProjectArtifacts()
    }

    func rescanProjectArtifacts() {
        let roots = projectScanRoots
        let userRoots = userProjectRoots
        let fda = hasFullDiskAccess
        Task {
            let scanned = await DevAndOrphanEngine.scanProjectArtifacts(roots: roots, userRoots: userRoots, hasFDA: fda)
            self.projectArtifacts = scanned
        }
    }

    // MARK: - Staging Basket

    /// File-system checks behind each row, remembered per scan so redrawing a list touches no files.
    /// `CleanupExecutor` validates again right before it acts.
    private var pathFacts: [String: (canStage: Bool, needsAdmin: Bool)] = [:]

    private func facts(for path: String) -> (canStage: Bool, needsAdmin: Bool) {
        if let known = pathFacts[path] { return known }
        let fresh = (SafetyGuard.validatePathForDeletion(path).allowed, SafetyGuard.requiresAdminPrivileges(for: path))
        pathFacts[path] = fresh
        return fresh
    }

    func canStage(_ path: String) -> Bool { facts(for: path).canStage }
    func needsAdmin(_ path: String) -> Bool { facts(for: path).needsAdmin }

    func isInBasket(_ id: String) -> Bool {
        basket.contains { $0.id == id }
    }

    func toggleBasketItem(_ item: BasketItem) {
        if let idx = basket.firstIndex(where: { $0.id == item.id }) {
            basket.remove(at: idx)
        } else {
            basket.append(item)
        }
    }

    func addToBasketIfMissing(_ item: BasketItem) {
        if !basket.contains(where: { $0.id == item.id }) {
            basket.append(item)
        }
    }

    func removeFromBasket(id: String) {
        basket.removeAll { $0.id == id }
    }

    func clearBasket() {
        basket.removeAll()
    }

    func stageAllPureSafeCaches(skipRunning: Bool = true) {
        for item in cacheItems where item.safety == .safeCache {
            if skipRunning && item.isAppRunning { continue }
            addToBasketIfMissing(basketItem(from: item))
        }
    }

    func basketItem(from item: CleanableItem) -> BasketItem {
        let needsAdmin = item.path.map { self.needsAdmin($0) } ?? false
        return BasketItem(
            id: item.path ?? item.id,
            title: item.title,
            path: item.path,
            cliAction: item.cliAction,
            sourceLabelTR: "Güvenli Cache",
            sourceLabelEN: "Safe Cache",
            safety: item.safety,
            physicalBytes: item.physicalBytes,
            guardProcessName: item.guardProcessName,
            cleanDirectoryContentsOnly: item.cleanDirectoryContentsOnly,
            requiresAdmin: needsAdmin
        )
    }

    func basketItem(from component: AppComponent, app: AppEntry) -> BasketItem {
        BasketItem(
            id: component.path,
            title: "\(app.name) · \(component.label)",
            path: component.path,
            cliAction: nil,
            sourceLabelTR: "Uygulamalar",
            sourceLabelEN: "Apps",
            safety: component.safety,
            physicalBytes: component.physicalBytes,
            guardProcessName: app.bundleID == "—" ? app.name : app.bundleID,
            cleanDirectoryContentsOnly: false,
            requiresAdmin: needsAdmin(component.path)
        )
    }

    func basketItem(from node: DiskNode) -> BasketItem {
        BasketItem(
            id: node.path,
            title: node.name,
            path: node.path,
            cliAction: nil,
            sourceLabelTR: "Disk Haritası",
            sourceLabelEN: "Disk Map",
            safety: .userData,
            physicalBytes: node.physicalBytes,
            guardProcessName: nil,
            cleanDirectoryContentsOnly: false,
            requiresAdmin: needsAdmin(node.path)
        )
    }

    func basketItem(from tc: DevToolchainItem) -> BasketItem {
        let isSimRuntime = tc.id == "tc.xcode.simrt"
        return BasketItem(
            id: isSimRuntime ? "simctl_delete_all_runtimes" : tc.path,
            title: tc.name,
            path: isSimRuntime ? nil : tc.path,
            cliAction: isSimRuntime ? "simctl_delete_all_runtimes" : nil,
            sourceLabelTR: "Geliştirici",
            sourceLabelEN: "Developer",
            safety: isSimRuntime ? .rebuildable : tc.safety,
            physicalBytes: tc.physicalBytes,
            guardProcessName: isSimRuntime ? "Simulator" : nil,
            cleanDirectoryContentsOnly: false,
            requiresAdmin: isSimRuntime ? false : needsAdmin(tc.path)
        )
    }

    func basketItem(from artifact: ProjectArtifactItem) -> BasketItem {
        BasketItem(
            id: artifact.path,
            title: "\(artifact.projectName) / \(artifact.artifactName)",
            path: artifact.path,
            cliAction: nil,
            sourceLabelTR: "Proje Build",
            sourceLabelEN: "Project Build",
            safety: artifact.isGitTracked ? .userData : .rebuildable,
            physicalBytes: artifact.physicalBytes,
            guardProcessName: nil,
            cleanDirectoryContentsOnly: false,
            requiresAdmin: needsAdmin(artifact.path)
        )
    }

    func basketItem(from orphan: OrphanItem) -> BasketItem {
        BasketItem(
            id: orphan.path,
            title: orphan.appName,
            path: orphan.path,
            cliAction: nil,
            sourceLabelTR: "Artık (\(orphan.locationTag))",
            sourceLabelEN: "Orphan (\(orphan.locationTag))",
            safety: .orphan,
            physicalBytes: orphan.physicalBytes,
            guardProcessName: nil,
            cleanDirectoryContentsOnly: false,
            requiresAdmin: orphan.requiresAdmin || needsAdmin(orphan.path)
        )
    }

    func basketItem(from file: LargeFileItem) -> BasketItem {
        BasketItem(
            id: file.path,
            title: file.name,
            path: file.path,
            cliAction: nil,
            sourceLabelTR: "Büyük Dosya",
            sourceLabelEN: "Large File",
            safety: .userData,
            physicalBytes: file.physicalBytes,
            guardProcessName: nil,
            cleanDirectoryContentsOnly: false,
            requiresAdmin: needsAdmin(file.path)
        )
    }

    func basketItem(from advisory: SystemAdvisory) -> BasketItem {
        BasketItem(
            id: advisory.cleanupActionID ?? advisory.id,
            title: advisory.title,
            path: advisory.cleanupActionID == nil ? advisory.path : nil,
            cliAction: advisory.cleanupActionID,
            sourceLabelTR: "Sistem Temizliği",
            sourceLabelEN: "System Cleanup",
            safety: .systemProtected,
            physicalBytes: advisory.physicalBytes,
            guardProcessName: nil,
            cleanDirectoryContentsOnly: false,
            requiresAdmin: advisory.requiresAdmin
        )
    }

    // MARK: - Execute Staged Cleanup

    func executeBasket(mode: DeletionMode, skipRunningApps: Bool) async {
        guard !basket.isEmpty, !isExecutingCleanup else { return }
        let itemsToRun = basket
        let sigs = SafetyGuard.runningAppSignatures()

        isExecutingCleanup = true
        lastCleanupSummary = nil
        cleanupProgressText = L("Temizlik başlatılıyor...", "Starting cleanup...")

        let result = await Task.detached(priority: .userInitiated) {
            await CleanupExecutor.execute(
                items: itemsToRun,
                mode: mode,
                skipRunningApps: skipRunningApps,
                runningSignatures: sigs
            ) { current, total, name in
                Task { @MainActor in
                    self.cleanupProgressText = "[\(current)/\(total)] \(name)"
                }
            }
        }.value

        for entry in result.logs {
            actionLog.insert(entry, at: 0)
        }
        if actionLog.count > 200 {
            actionLog = Array(actionLog.prefix(200))
        }

        basket.removeAll { result.finishedIDs.contains($0.id) }

        isExecutingCleanup = false
        cleanupProgressText = ""
        var parts: [String] = []
        if result.bytesReclaimed > 0 || result.bytesTrashed == 0 {
            parts.append(L("\(ByteFormat.string(result.bytesReclaimed)) yer açıldı", "\(ByteFormat.string(result.bytesReclaimed)) freed"))
        }
        if result.bytesTrashed > 0 {
            parts.append(L("\(ByteFormat.string(result.bytesTrashed)) Çöp Kutusu'nda (yer açmak için boşaltın)", "\(ByteFormat.string(result.bytesTrashed)) in the Trash (empty it to free space)"))
        }
        if result.skippedCount > 0 { parts.append(L("\(result.skippedCount) atlandı", "\(result.skippedCount) skipped")) }
        if result.failedCount > 0 { parts.append(L("\(result.failedCount) hata", "\(result.failedCount) failed")) }
        lastCleanupSummary = parts.joined(separator: " · ")
        diskMapRoot = nil
        diskMapNavigationStack = []

        // Refresh disk stats & re-scan so UI stays live
        volumeStats = DiskScanner.readVolumeStats()
        startFullScan()
    }

    // MARK: - Helpers

    func appendLog(_ level: ActionLogLevel, title: String, detail: String, bytes: Int64 = 0) {
        actionLog.insert(
            ActionLogEntry(id: UUID(), timestamp: Date(), level: level, title: title, detail: detail, bytesReclaimed: bytes),
            at: 0
        )
        if actionLog.count > 200 {
            actionLog = Array(actionLog.prefix(200))
        }
    }

    func clearLog() {
        actionLog.removeAll()
    }

    private func rebuildSpaceCategories() {
        let appsTotal = apps.reduce(Int64(0)) { $0 + $1.bundleBytes }
        let safeCacheTotal = pureSafeCacheBytes
        let orphanTotal = totalOrphanBytes
        let devToolchainsTotal = toolchains.filter { $0.safety != .safeCache }.reduce(Int64(0)) { $0 + $1.physicalBytes }
        let projectsTotal = totalProjectArtifactBytes
        let advisoriesTotal = advisories.reduce(Int64(0)) { $0 + $1.physicalBytes }

        let knownSum = appsTotal + safeCacheTotal + orphanTotal + devToolchainsTotal + projectsTotal + advisoriesTotal
        let otherSystemAndUser = max(0, volumeStats.usedBytes - knownSum)

        let raw: [SpaceCategorySummary] = [
            SpaceCategorySummary(id: "cat.dev", titleTR: "Geliştirici & SDK", titleEN: "Developer & SDKs", bytes: devToolchainsTotal, colorHex: 0x38BDF8, icon: "hammer.fill", detailPath: "\(NSHomeDirectory())/Library/Developer"),
            SpaceCategorySummary(id: "cat.orphans", titleTR: "Kaldırılmış Uygulama Artıkları", titleEN: "App Orphans", bytes: orphanTotal, colorHex: 0xF59E0B, icon: "tray.and.arrow.up.fill", detailPath: nil),
            SpaceCategorySummary(id: "cat.cache", titleTR: "Saf Önbellekler", titleEN: "Safe Caches", bytes: safeCacheTotal, colorHex: 0x22C55E, icon: "sparkles", detailPath: "\(NSHomeDirectory())/Library/Caches"),
            SpaceCategorySummary(id: "cat.apps", titleTR: "Kurulu Uygulamalar", titleEN: "Installed Apps", bytes: appsTotal, colorHex: 0xA855F7, icon: "square.grid.2x2.fill", detailPath: "/Applications"),
            SpaceCategorySummary(id: "cat.advisory", titleTR: "Sistem Paketleri & Güncelleme", titleEN: "System Payloads", bytes: advisoriesTotal, colorHex: 0xF43F5E, icon: "shield.lefthalf.filled", detailPath: nil),
            SpaceCategorySummary(id: "cat.projects", titleTR: "Proje Build Çıktıları", titleEN: "Project Builds", bytes: projectsTotal, colorHex: 0x14B8A6, icon: "folder.badge.gearshape", detailPath: "\(NSHomeDirectory())/Documents/Github"),
            SpaceCategorySummary(id: "cat.other", titleTR: "macOS, Belgeler & Diğer", titleEN: "macOS, Docs & Other", bytes: otherSystemAndUser, colorHex: 0x64748B, icon: "internaldrive.fill", detailPath: nil)
        ]

        spaceCategories = raw.filter { $0.bytes > 0 }.sorted { $0.bytes > $1.bytes }
    }
}
