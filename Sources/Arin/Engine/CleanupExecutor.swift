import Foundation

struct CleanupExecutionResult: Sendable {
    let succeededCount: Int
    let skippedCount: Int
    let failedCount: Int
    /// Bytes that are free on disk now.
    let bytesReclaimed: Int64
    /// Bytes moved to the Trash; they stay on disk until it is emptied.
    let bytesTrashed: Int64
    let logs: [ActionLogEntry]
    /// Items with nothing left to do, which can leave the basket.
    let finishedIDs: Set<String>
}

/// Safely executes staged cleanup items.
/// - In Trash mode no path is ever deleted: root-owned items are moved to the Trash with admin rights too.
/// - Normal user files default to macOS Trash (`FileManager.trashItem`) so actions are undoable.
/// - Root-owned files (e.g. `~/Library/Caches/node-gyp`, `/Library/LaunchDaemons/*`) and official
///   Apple system cleaners (`UpdateBundle`, `log erase --all`, `tmutil thinlocalsnapshots`) are
///   batched into a SINGLE native macOS Administrator Authorization (Touch ID / password) prompt.
enum CleanupExecutor {

    private struct AdminStep {
        let item: BasketItem
        let command: String
        let successLabel: String
    }

    static func execute(
        items: [BasketItem],
        mode: DeletionMode,
        skipRunningApps: Bool,
        runningSignatures: Set<String>,
        onProgress: @escaping @Sendable (Int, Int, String) -> Void
    ) async -> CleanupExecutionResult {
        var succeeded = 0
        var skipped = 0
        var failed = 0
        var reclaimed: Int64 = 0
        var trashed: Int64 = 0
        var logs: [ActionLogEntry] = []
        var finished = Set<String>()
        var adminQueue: [AdminStep] = []

        let total = items.count
        let fm = FileManager.default

        for (idx, item) in items.enumerated() {
            onProgress(idx + 1, total, item.title)

            if skipRunningApps && SafetyGuard.isProcessRunning(name: item.guardProcessName, signatures: runningSignatures) {
                skipped += 1
                logs.append(ActionLogEntry(
                    id: UUID(), timestamp: Date(), level: .warning,
                    title: item.title,
                    detail: "Uygulama açık (\(item.guardProcessName ?? "")) — güvenlik gereği atlandı.",
                    bytesReclaimed: 0
                ))
                continue
            }

            // 1. CLI / Official Apple System Actions
            if let cli = item.cliAction {
                if let privilegedCmd = buildPrivilegedCLIAction(cli) {
                    adminQueue.append(AdminStep(
                        item: item,
                        command: privilegedCmd.command,
                        successLabel: privilegedCmd.label
                    ))
                    continue
                }

                let res = runUserCLIAction(cli)
                if res.ok {
                    succeeded += 1
                    reclaimed += item.physicalBytes
                    finished.insert(item.id)
                    logs.append(ActionLogEntry(
                        id: UUID(), timestamp: Date(), level: .success,
                        title: item.title,
                        detail: res.message,
                        bytesReclaimed: item.physicalBytes
                    ))
                } else if res.retryWithAdmin, let fallback = res.adminFallbackCommand {
                    adminQueue.append(AdminStep(
                        item: item,
                        command: fallback,
                        successLabel: res.message
                    ))
                } else {
                    failed += 1
                    logs.append(ActionLogEntry(
                        id: UUID(), timestamp: Date(), level: .error,
                        title: item.title,
                        detail: res.message,
                        bytesReclaimed: 0
                    ))
                }
                continue
            }

            // 2. Filesystem Path Items
            guard let path = item.path else {
                skipped += 1
                continue
            }

            let check = SafetyGuard.validatePathForDeletion(path)
            guard check.allowed else {
                skipped += 1
                logs.append(ActionLogEntry(
                    id: UUID(), timestamp: Date(), level: .warning,
                    title: item.title,
                    detail: "SafetyGuard engelledi: \(check.reason ?? "Korumalı yol")",
                    bytesReclaimed: 0
                ))
                continue
            }

            guard fm.fileExists(atPath: path) else {
                skipped += 1
                finished.insert(item.id)
                logs.append(ActionLogEntry(
                    id: UUID(), timestamp: Date(), level: .info,
                    title: item.title,
                    detail: "Yol zaten mevcut değil: \(ByteFormat.shortPath(path))",
                    bytesReclaimed: 0
                ))
                continue
            }

            // If item explicitly needs admin or is root-owned (e.g. root-owned node-gyp / LaunchDaemon), queue for single Touch ID / password prompt
            if item.requiresAdmin || SafetyGuard.requiresAdminPrivileges(for: path) {
                adminQueue.append(buildAdminStep(item: item, path: path, mode: mode))
                continue
            }

            do {
                if item.cleanDirectoryContentsOnly {
                    let children = try fm.contentsOfDirectory(atPath: path)
                    var firstError: Error?
                    for child in children {
                        let childPath = "\(path)/\(child)"
                        guard SafetyGuard.validatePathForDeletion(childPath).allowed else { continue }
                        do { try removeOrTrash(path: childPath, mode: mode, fm: fm) } catch { firstError = firstError ?? error }
                    }
                    if let firstError { throw firstError }
                } else {
                    try removeOrTrash(path: path, mode: mode, fm: fm)
                }

                succeeded += 1
                finished.insert(item.id)
                if mode == .moveToTrash { trashed += item.physicalBytes } else { reclaimed += item.physicalBytes }
                let verb = mode == .moveToTrash ? "Çöp Kutusuna taşındı" : "Kalıcı silindi"
                logs.append(ActionLogEntry(
                    id: UUID(), timestamp: Date(), level: .success,
                    title: item.title,
                    detail: "\(verb): \(ByteFormat.shortPath(path))",
                    bytesReclaimed: item.physicalBytes
                ))
            } catch let nsErr as NSError {
                // Auto-promote permission errors (e.g. root-owned files inside user directory) to single batched Admin prompt
                let isPermissionErr = (nsErr.domain == NSCocoaErrorDomain && nsErr.code == NSFileWriteNoPermissionError)
                    || (nsErr.domain == NSPOSIXErrorDomain && (nsErr.code == Int(EACCES) || nsErr.code == Int(EPERM)))
                    || nsErr.localizedDescription.lowercased().contains("permission")
                    || nsErr.localizedDescription.lowercased().contains("izniniz yok")

                if isPermissionErr {
                    adminQueue.append(buildAdminStep(item: item, path: path, mode: mode))
                } else {
                    failed += 1
                    logs.append(ActionLogEntry(
                        id: UUID(), timestamp: Date(), level: .error,
                        title: item.title,
                        detail: "\(ByteFormat.shortPath(path)) — \(nsErr.localizedDescription)",
                        bytesReclaimed: 0
                    ))
                }
            }
        }

        // 3. Execute all Admin / Privileged steps in ONE native macOS Touch ID / Password authorization dialog!
        if !adminQueue.isEmpty {
            onProgress(total, total, "Yönetici izni bekleniyor (\(adminQueue.count) öğe)...")
            let adminResult = executeAdminBatch(adminQueue, mode: mode)
            succeeded += adminResult.succeeded
            skipped += adminResult.skipped
            failed += adminResult.failed
            reclaimed += adminResult.reclaimed
            trashed += adminResult.trashed
            finished.formUnion(adminResult.finished)
            logs.append(contentsOf: adminResult.logs)
        }

        return CleanupExecutionResult(
            succeededCount: succeeded,
            skippedCount: skipped,
            failedCount: failed,
            bytesReclaimed: reclaimed,
            bytesTrashed: trashed,
            logs: logs,
            finishedIDs: finished
        )
    }

    // MARK: - Admin Batch Execution

    private static func buildAdminStep(item: BasketItem, path: String, mode: DeletionMode) -> AdminStep {
        var targets = [path]
        if item.cleanDirectoryContentsOnly {
            let children = (try? FileManager.default.contentsOfDirectory(atPath: path)) ?? []
            targets = children.map { "\(path)/\($0)" }.filter { SafetyGuard.validatePathForDeletion($0).allowed }
        }
        let commands = targets.map { adminCommand(for: $0, mode: mode, trash: "\(NSHomeDirectory())/.Trash", uid: getuid()) }
        return AdminStep(
            item: item,
            command: commands.isEmpty ? "true" : commands.joined(separator: " && "),
            successLabel: mode == .moveToTrash
                ? "Yönetici izniyle Çöp Kutusuna taşındı: \(ByteFormat.shortPath(path))"
                : "Yönetici izniyle silindi: \(ByteFormat.shortPath(path))"
        )
    }

    /// Shell command that trashes or deletes one validated path as root.
    static func adminCommand(for path: String, mode: DeletionMode, trash: String, uid: uid_t) -> String {
        let source = SafetyGuard.shellEscape(path)
        let unload = path.hasPrefix("/Library/LaunchDaemons/") && path.hasSuffix(".plist")
            ? "{ /bin/launchctl bootout system \(source) 2>/dev/null || true; } && " : ""
        switch mode {
        case .moveToTrash:
            // A unique folder keeps the original name and cannot overwrite anything in the Trash.
            let folder = SafetyGuard.shellEscape("\(trash)/Arin-\(UUID().uuidString.prefix(8))")
            return unload + "/bin/mkdir \(folder) && { /usr/bin/chflags -h nouchg \(source) 2>/dev/null || true; }"
                + " && /bin/mv -n \(source) \(folder)/ && test ! -e \(source) && /usr/sbin/chown -hR \(uid) \(folder)"
        case .permanentDelete:
            return unload + "{ /usr/bin/chflags -hR nouchg \(source) 2>/dev/null || true; } && /bin/rm -rf \(source)"
        }
    }

    private static func buildPrivilegedCLIAction(_ action: String) -> (command: String, label: String)? {
        switch action {
        case "macos_install_data_updatebundle":
            // Officially removes only unlocked UpdateBundle payload & stale metadata; leaves SIP Locked Files untouched
            let cmd = """
            /bin/rm -rf '/System/Volumes/Data/macOS Install Data/UpdateBundle' \
            && /bin/rm -f '/System/Volumes/Data/macOS Install Data/index.sproduct' '/System/Volumes/Data/macOS Install Data/InstallAssistant.pkg.integrityDataV1' 2>/dev/null || true; \
            test ! -d '/System/Volumes/Data/macOS Install Data/UpdateBundle'
            """
            return (cmd, "macOS Install Data UpdateBundle yönetici izniyle temizlendi")

        case "log_erase_all":
            return ("/usr/bin/log erase --all", "macOS sistem günlükleri (`/usr/bin/log erase --all`) ile sıfırlandı")

        case "tmutil_thin_snapshots":
            return ("/usr/bin/tmutil thinlocalsnapshots / 10000000000 4", "APFS yerel anlık görüntüler inceltildi")

        default:
            return nil
        }
    }

    private static func executeAdminBatch(_ steps: [AdminStep], mode: DeletionMode) -> (succeeded: Int, skipped: Int, failed: Int, reclaimed: Int64, trashed: Int64, logs: [ActionLogEntry], finished: Set<String>) {
        var scriptLines: [String] = []
        for (i, step) in steps.enumerated() {
            scriptLines.append("if { \(step.command); } >/dev/null 2>&1; then echo '__ARIN_OK__:\(i)'; else echo '__ARIN_FAIL__:\(i)'; fi")
        }
        let combinedScript = scriptLines.joined(separator: "; ")
        let prompt = "Arın, seçilen \(steps.count) sistem/yönetici öğesini temizlemek için izin istiyor."

        let result = SafetyGuard.runPrivilegedShellScript(combinedScript, prompt: prompt, timeout: 180.0)

        if result.cancelled {
            let logs = steps.map { step in
                ActionLogEntry(
                    id: UUID(), timestamp: Date(), level: .warning,
                    title: step.item.title,
                    detail: "Yönetici izni kullanıcı tarafından iptal edildi.",
                    bytesReclaimed: 0
                )
            }
            return (0, steps.count, 0, 0, 0, logs, [])
        }

        var okSet = Set<Int>()
        var failSet = Set<Int>()
        for line in result.stdout.split(whereSeparator: \.isNewline) {
            let s = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if s.hasPrefix("__ARIN_OK__:"), let idx = Int(s.dropFirst("__ARIN_OK__:".count)) {
                okSet.insert(idx)
            } else if s.hasPrefix("__ARIN_FAIL__:"), let idx = Int(s.dropFirst("__ARIN_FAIL__:".count)) {
                failSet.insert(idx)
            }
        }

        var succeeded = 0
        var failed = 0
        var reclaimed: Int64 = 0
        var trashed: Int64 = 0
        var logs: [ActionLogEntry] = []
        var finished = Set<String>()

        for (i, step) in steps.enumerated() {
            if okSet.contains(i) {
                succeeded += 1
                finished.insert(step.item.id)
                if mode == .moveToTrash && !step.item.bypassesTrash {
                    trashed += step.item.physicalBytes
                } else {
                    reclaimed += step.item.physicalBytes
                }
                logs.append(ActionLogEntry(
                    id: UUID(), timestamp: Date(), level: .success,
                    title: step.item.title,
                    detail: step.successLabel,
                    bytesReclaimed: step.item.physicalBytes
                ))
            } else {
                failed += 1
                let errDetail = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
                logs.append(ActionLogEntry(
                    id: UUID(), timestamp: Date(), level: .error,
                    title: step.item.title,
                    detail: errDetail.isEmpty ? "Yönetici komutu başarısız oldu (SIP korumalı veya kilitli olabilir)." : errDetail,
                    bytesReclaimed: 0
                ))
            }
        }

        return (succeeded, 0, failed, reclaimed, trashed, logs, finished)
    }

    // MARK: - User Helpers

    private static func removeOrTrash(path: String, mode: DeletionMode, fm: FileManager) throws {
        let url = URL(fileURLWithPath: path)
        switch mode {
        case .moveToTrash:
            var resultingURL: NSURL?
            try fm.trashItem(at: url, resultingItemURL: &resultingURL)
        case .permanentDelete:
            try fm.removeItem(at: url)
        }
    }

    private static func runUserCLIAction(_ action: String) -> (ok: Bool, message: String, retryWithAdmin: Bool, adminFallbackCommand: String?) {
        switch action {
        case "simctl_delete_all_runtimes":
            let r1 = SafetyGuard.runQuickProcess("/usr/bin/xcrun", ["simctl", "runtime", "delete", "all"], timeout: 120.0)
            let r2 = SafetyGuard.runQuickProcess("/usr/bin/xcrun", ["simctl", "runtime", "dyld_shared_cache", "remove", "--all"], timeout: 60.0)
            if r1.exitCode == 0 {
                if r2.exitCode == 0 {
                    return (true, "iOS Simulator Runtime ve dyld cache resmi `simctl` ile kaldırıldı.", false, nil)
                }
                return (true, "iOS Simulator Runtime kaldırıldı (dyld cache ayrıca temizlenebilir).", false, nil)
            }
            let err = r1.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            return (false, err.isEmpty ? "simctl runtime delete başarısız (\(r1.exitCode))" : err, true, "/usr/bin/xcrun simctl runtime delete all && (/usr/bin/xcrun simctl runtime dyld_shared_cache remove --all || true)")

        case "docker_builder_prune":
            guard let bin = SafetyGuard.which("docker") else { return (false, "docker bulunamadı", false, nil) }
            let r = SafetyGuard.runQuickProcess(bin, ["builder", "prune", "-af"], timeout: 300.0)
            return (r.exitCode == 0, r.exitCode == 0 ? "Docker build cache temizlendi." : (r.stderr.isEmpty ? "Hata (\(r.exitCode))" : r.stderr), false, nil)

        case "docker_image_prune_all":
            guard let bin = SafetyGuard.which("docker") else { return (false, "docker bulunamadı", false, nil) }
            let r = SafetyGuard.runQuickProcess(bin, ["image", "prune", "-af"], timeout: 300.0)
            return (r.exitCode == 0, r.exitCode == 0 ? "Kullanılmayan Docker imajları temizlendi." : (r.stderr.isEmpty ? "Hata (\(r.exitCode))" : r.stderr), false, nil)

        case "brew_cleanup":
            guard let bin = SafetyGuard.which("brew") else { return (false, "brew bulunamadı", false, nil) }
            let r = SafetyGuard.runQuickProcess(bin, ["cleanup", "-s"], timeout: 300.0)
            return (r.exitCode == 0, r.exitCode == 0 ? "Homebrew cache temizlendi." : r.stderr, false, nil)

        case "uv_cache_clean":
            guard let bin = SafetyGuard.which("uv") else { return (false, "uv bulunamadı", false, nil) }
            let r = SafetyGuard.runQuickProcess(bin, ["cache", "clean"], timeout: 20.0)
            return (r.exitCode == 0, r.exitCode == 0 ? "uv cache temizlendi." : r.stderr, false, nil)

        case "go_clean_cache":
            guard let bin = SafetyGuard.which("go") else { return (false, "go bulunamadı", false, nil) }
            let r = SafetyGuard.runQuickProcess(bin, ["clean", "-cache", "-testcache"], timeout: 20.0)
            return (r.exitCode == 0, r.exitCode == 0 ? "Go build/test cache temizlendi." : r.stderr, false, nil)

        case "simctl_delete_unavailable":
            let r = SafetyGuard.runQuickProcess("/usr/bin/xcrun", ["simctl", "delete", "unavailable"], timeout: 20.0)
            return (r.exitCode == 0, r.exitCode == 0 ? "Kullanılamayan simülatörler temizlendi." : r.stderr, false, nil)

        default:
            return (false, "Bilinmeyen CLI aksiyonu: \(action)", false, nil)
        }
    }
}
