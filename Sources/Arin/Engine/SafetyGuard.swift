import Foundation
import AppKit
import Darwin

/// Immutable safety barrier: prevents touching OS roots, credentials, active browser profiles,
/// IDE settings, Git repos, or dont_delete markers.
enum SafetyGuard {
    static let homeDir = NSHomeDirectory()

    /// Paths that must NEVER be deleted or trashed under any circumstance.
    static let forbiddenExactPaths: Set<String> = {
        let h = NSHomeDirectory()
        return [
            "/", "/System", "/usr", "/bin", "/sbin", "/private", "/etc", "/var",
            "/Library", "/Applications", "/Users", "/opt", "/Volumes",
            h,
            "\(h)/Library",
            "\(h)/Library/Application Support",
            "\(h)/Library/Caches",
            "\(h)/Library/Containers",
            "\(h)/Library/Group Containers",
            "\(h)/Library/Preferences",
            "\(h)/Library/Keychains",
            "\(h)/Library/Application Support/MobileSync",
            "\(h)/Library/Application Support/CloudDocs",
            "\(h)/Documents",
            "\(h)/Desktop",
            "\(h)/Downloads",
            "\(h)/Pictures",
            "\(h)/Movies",
            "\(h)/Music",
            "\(h)/.ssh",
            "\(h)/.gnupg",
            "\(h)/.aws",
            "\(h)/.kube",
            "\(h)/.config"
        ]
    }()

    /// Path prefixes that are always read-only / blocked from deletion.
    static let forbiddenPrefixes: [String] = [
        "/System/",
        "/usr/bin/",
        "/usr/sbin/",
        "/usr/lib/",
        "/bin/",
        "/sbin/",
        "\(NSHomeDirectory())/.ssh/",
        "\(NSHomeDirectory())/.gnupg/",
        "\(NSHomeDirectory())/Library/Keychains/",
        "\(NSHomeDirectory())/Library/Caches/CloudKit",
        "\(NSHomeDirectory())/Library/Caches/com.apple.CloudDocs",
        "\(NSHomeDirectory())/Library/Caches/FamilyCircle",
        "\(NSHomeDirectory())/Library/Caches/PassKit",
        "\(NSHomeDirectory())/Library/Application Support/Antigravity IDE/User",
        "\(NSHomeDirectory())/Library/Application Support/Code/User",
        "\(NSHomeDirectory())/Library/Application Support/Cursor/User"
    ]

    /// Path components that must never be deleted automatically or without manual review.
    static let forbiddenComponentNames: Set<String> = [
        ".git",
        "dont_delete",
        "Keychains",
        "Cookies",
        "Login Data",
        "Bookmarks",
        "History",
        "Local Storage",
        "IndexedDB"
    ]

    static func validatePathForDeletion(_ rawPath: String) -> (allowed: Bool, reason: String?) {
        let path = (rawPath as NSString).standardizingPath
        if path.isEmpty || path == "/" {
            return (false, "Kök dizin korunuyor / Root path protected")
        }
        if forbiddenExactPaths.contains(path) {
            return (false, "Kritik sistem veya kullanıcı ana dizini korunuyor")
        }
        for prefix in forbiddenPrefixes {
            if path == prefix || path.hasPrefix(prefix) {
                return (false, "Korumalı yol: \(ByteFormat.shortPath(prefix))")
            }
        }
        let comps = (path as NSString).pathComponents
        if let last = comps.last, forbiddenComponentNames.contains(last) {
            return (false, "Korumalı öğe adı: \(last)")
        }
        // Check if directory directly contains a dont_delete marker
        let marker = (path as NSString).appendingPathComponent("dont_delete")
        if FileManager.default.fileExists(atPath: marker) {
            return (false, "Klasör 'dont_delete' koruma işareti içeriyor")
        }
        return (true, nil)
    }

    /// Non-blocking Full Disk Access probe (never touches ~/Library/Containers directly to avoid TCC dialog hangs).
    static func hasFullDiskAccess() -> Bool {
        let probes = [
            "/Library/Application Support/com.apple.TCC/TCC.db",
            "\(homeDir)/Library/Safari/Bookmarks.plist",
            "\(homeDir)/Library/Mail"
        ]
        let fm = FileManager.default
        for p in probes {
            if fm.isReadableFile(atPath: p) {
                return true
            }
        }
        // Also try listing ~/.Trash non-blockingly
        if let _ = try? fm.contentsOfDirectory(atPath: "\(homeDir)/.Trash") {
            return true
        }
        return false
    }

    static func openFullDiskAccessSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    static func revealInFinder(_ path: String) {
        let url = URL(fileURLWithPath: path)
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    static func openInTerminal(_ path: String) {
        var isDir: ObjCBool = false
        let targetDir: String
        if FileManager.default.fileExists(atPath: path, isDirectory: &isDir), isDir.boolValue {
            targetDir = path
        } else {
            targetDir = (path as NSString).deletingLastPathComponent
        }
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        proc.arguments = ["-a", "Terminal", targetDir]
        try? proc.run()
    }

    /// Returns set of lowercase running app names & bundle identifiers.
    @MainActor
    static func runningAppSignatures() -> Set<String> {
        var sigs = Set<String>()
        for app in NSWorkspace.shared.runningApplications {
            if let name = app.localizedName?.lowercased() {
                sigs.insert(name)
            }
            if let bid = app.bundleIdentifier?.lowercased() {
                sigs.insert(bid)
            }
            if let bundleName = app.bundleURL?.deletingPathExtension().lastPathComponent.lowercased() {
                sigs.insert(bundleName)
            }
        }
        return sigs
    }

    static func isProcessRunning(name: String?, signatures: Set<String>) -> Bool {
        guard let name = name?.lowercased(), !name.isEmpty else { return false }
        for sig in signatures {
            if sig == name || sig.contains(name) || name.contains(sig) {
                return true
            }
        }
        return false
    }

    /// Returns true if `targetPath` is inside a Git repo AND has tracked files in Git.
    static func isGitTracked(_ targetPath: String) -> Bool {
        let parentDir = (targetPath as NSString).deletingLastPathComponent
        guard FileManager.default.fileExists(atPath: parentDir) else { return false }
        let checkRepo = runQuickProcess("/usr/bin/git", ["-C", parentDir, "rev-parse", "--is-inside-work-tree"])
        guard checkRepo.exitCode == 0, checkRepo.stdout.trimmingCharacters(in: .whitespacesAndNewlines) == "true" else {
            return false
        }
        let lsFiles = runQuickProcess("/usr/bin/git", ["-C", parentDir, "ls-files", "--", targetPath])
        return !lsFiles.stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static func runQuickProcess(_ executable: String, _ arguments: [String], timeout: TimeInterval = 5.0) -> (exitCode: Int32, stdout: String, stderr: String) {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: executable)
        proc.arguments = arguments

        // Ensure Homebrew & common user bins are in PATH for CLI tools
        var env = ProcessInfo.processInfo.environment
        let extraPaths = ["/opt/homebrew/bin", "/usr/local/bin", "/usr/local/go/bin", "\(homeDir)/.local/bin", "\(homeDir)/.bun/bin"]
        let existing = env["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin"
        env["PATH"] = (extraPaths + [existing]).joined(separator: ":")
        proc.environment = env

        let outPipe = Pipe()
        let errPipe = Pipe()
        proc.standardOutput = outPipe
        proc.standardError = errPipe

        do {
            try proc.run()
        } catch {
            return (-1, "", error.localizedDescription)
        }

        let deadline = Date().addingTimeInterval(timeout)
        while proc.isRunning && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.02)
        }
        if proc.isRunning {
            proc.terminate()
            return (-2, "", "Timeout")
        }

        let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
        let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
        return (
            proc.terminationStatus,
            String(data: outData, encoding: .utf8) ?? "",
            String(data: errData, encoding: .utf8) ?? ""
        )
    }

    static func which(_ tool: String) -> String? {
        let candidates = [
            "/opt/homebrew/bin/\(tool)",
            "/usr/local/bin/\(tool)",
            "/usr/local/go/bin/\(tool)",
            "\(homeDir)/.local/bin/\(tool)",
            "\(homeDir)/.bun/bin/\(tool)",
            "/usr/bin/\(tool)"
        ]
        for c in candidates {
            if FileManager.default.isExecutableFile(atPath: c) {
                return c
            }
        }
        return nil
    }

    /// Detects whether removing `path` requires macOS Administrator privileges
    /// (e.g. root-owned ~/Library/Caches/node-gyp, /Library/LaunchDaemons/*, /usr/local/*).
    static func requiresAdminPrivileges(for rawPath: String) -> Bool {
        let path = (rawPath as NSString).standardizingPath
        var st = stat()
        if lstat(path, &st) == 0 {
            if st.st_uid == 0 {
                return true
            }
        }
        let parent = (path as NSString).deletingLastPathComponent
        var pst = stat()
        if lstat(parent, &pst) == 0 && pst.st_uid == 0 && !FileManager.default.isWritableFile(atPath: parent) {
            return true
        }
        return !FileManager.default.isWritableFile(atPath: path)
    }

    /// Bulletproof POSIX single-quote shell escaping.
    static func shellEscape(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    /// Escapes a string for embedding inside an AppleScript double-quoted literal.
    private static func appleScriptEscape(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
    }

    /// Runs a validated shell script via macOS native Administrator Authorization dialog (Touch ID / Password).
    static func runPrivilegedShellScript(
        _ script: String,
        prompt: String,
        timeout: TimeInterval = 120.0
    ) -> (ok: Bool, stdout: String, stderr: String, cancelled: Bool) {
        let escapedScript = appleScriptEscape(script)
        let escapedPrompt = appleScriptEscape(prompt)
        let appleScript = "do shell script \"\(escapedScript)\" with administrator privileges with prompt \"\(escapedPrompt)\""

        let result = runQuickProcess("/usr/bin/osascript", ["-e", appleScript], timeout: timeout)
        if result.exitCode == 0 {
            return (true, result.stdout, result.stderr, false)
        }
        let lowerErr = result.stderr.lowercased()
        let cancelled = lowerErr.contains("user canceled") || lowerErr.contains("(-128)")
        return (false, result.stdout, result.stderr, cancelled)
    }
}
