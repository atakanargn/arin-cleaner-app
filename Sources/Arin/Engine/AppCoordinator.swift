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
    @Published var projectScanRoots: [String] = {
        let h = NSHomeDirectory()
        return ["\(h)/Documents/Github", "\(h)/Desktop"].filter { FileManager.default.fileExists(atPath: $0) }
    }()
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
        ].filter { FileManager.default.fileExists(atPath: $0.path) }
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

            let runningSigs = SafetyGuard.runningAppSignatures()
            let fda = self.hasFullDiskAccess
            let roots = self.projectScanRoots

            // Stage 1: Run independent scans concurrently off main actor
            async let cachesTask = CacheCatalogEngine.scan(runningSignatures: runningSigs, hasFDA: fda)
            async let appsTask = AppInventoryEngine.scan(runningSignatures: runningSigs, hasFDA: fda)
            async let toolchainsTask = DevAndOrphanEngine.scanToolchains(hasFDA: fda)
            async let dockerTask = Task.detached(priority: .userInitiated) {
                DevAndOrphanEngine.scanDockerStatus()
            }.value
            async let artifactsTask = DevAndOrphanEngine.scanProjectArtifacts(roots: roots, hasFDA: fda)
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

            // Also kick off initial Disk Map scan on Home if not yet loaded
            if self.diskMapRoot == nil {
                self.scanDiskMap(path: NSHomeDirectory(), presetID: "home")
            }
        }
    }

    func refreshVolumeAndPermissions() {
        hasFullDiskAccess = SafetyGuard.hasFullDiskAccess()
        volumeStats = DiskScanner.readVolumeStats()
    }

    // MARK: - Interactive Disk Map Scanning

    func scanDiskMap(path: String, presetID: String? = nil) {
        activeDiskMapTask?.cancel()
        if let presetID {
            selectedDiskMapPresetID = presetID
            diskMapCustomPath = nil
        } else {
            selectedDiskMapPresetID = "custom"
            diskMapCustomPath = path
        }

        let fda = hasFullDiskAccess
        isScanningDiskMap = true

        activeDiskMapTask = Task { [weak self] in
            guard let self else { return }
            let tree = await Task.detached(priority: .userInitiated) {
                await DiskScanner.scanDirectoryTree(at: path, maxDepth: 2, hasFDA: fda, overallTimeout: 7.0)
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
            let fda = hasFullDiskAccess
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
        let fda = hasFullDiskAccess
        Task {
            let scanned = await DevAndOrphanEngine.scanProjectArtifacts(roots: roots, hasFDA: fda)
            self.projectArtifacts = scanned
        }
    }

    // MARK: - Staging Basket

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
        let needsAdmin = item.path.map { SafetyGuard.requiresAdminPrivileges(for: $0) } ?? false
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
            guardProcessName: app.name,
            cleanDirectoryContentsOnly: false,
            requiresAdmin: SafetyGuard.requiresAdminPrivileges(for: component.path)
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
            requiresAdmin: SafetyGuard.requiresAdminPrivileges(for: node.path)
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
            requiresAdmin: SafetyGuard.requiresAdminPrivileges(for: artifact.path)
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
            requiresAdmin: orphan.requiresAdmin || SafetyGuard.requiresAdminPrivileges(for: orphan.path)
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
            requiresAdmin: SafetyGuard.requiresAdminPrivileges(for: file.path)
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

        // Remove succeeded items from basket
        let failedOrSkippedTitles = Set(result.logs.filter { $0.level == .error || $0.level == .warning }.map(\.title))
        basket.removeAll { !failedOrSkippedTitles.contains($0.title) }

        isExecutingCleanup = false
        cleanupProgressText = ""
        lastCleanupSummary = L(
            "\(result.succeededCount) öğe temizlendi · \(ByteFormat.string(result.bytesReclaimed)) kazanıldı (\(result.skippedCount) atlandı, \(result.failedCount) hata)",
            "\(result.succeededCount) items cleaned · \(ByteFormat.string(result.bytesReclaimed)) reclaimed (\(result.skippedCount) skipped, \(result.failedCount) failed)"
        )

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
