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
        let direct = checkRules(path)
        guard direct.allowed else { return direct }
        // A symlinked parent must not smuggle a protected location past the rules.
        let parent = (path as NSString).deletingLastPathComponent
        if let real = realpath(parent, nil) {
            defer { free(real) }
            let resolved = (String(cString: real) as NSString).appendingPathComponent((path as NSString).lastPathComponent)
            if resolved != path { return checkRules(resolved) }
        }
        return direct
    }

    private static func checkRules(_ path: String) -> (allowed: Bool, reason: String?) {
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
        if comps.contains(".git") || comps.contains("Keychains") {
            return (false, "Git veya anahtar zinciri verisi korunuyor")
        }
        if FileManager.default.fileExists(atPath: (path as NSString).appendingPathComponent(".git")) {
            return (false, "Git deposunun kökü korunuyor")
        }
        // Check if directory directly contains a dont_delete marker
        let marker = (path as NSString).appendingPathComponent("dont_delete")
        if FileManager.default.fileExists(atPath: marker) {
            return (false, "Klasör 'dont_delete' koruma işareti içeriyor")
        }
        return (true, nil)
    }

    /// Full Disk Access probe. Opening the TCC database is refused silently without the grant,
    /// so this never raises a permission dialog.
    static func hasFullDiskAccess() -> Bool {
        for path in ["/Library/Application Support/com.apple.TCC/TCC.db",
                     "\(homeDir)/Library/Application Support/com.apple.TCC/TCC.db"] {
            let fd = open(path, O_RDONLY | O_CLOEXEC)
            if fd >= 0 {
                close(fd)
                return true
            }
        }
        return false
    }

    /// macOS applies a new Full Disk Access grant only to a freshly started process.
    @MainActor
    static func relaunch() {
        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: config) { _, error in
            guard error == nil else { return }
            DispatchQueue.main.async { NSApp.terminate(nil) }
        }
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

    /// Matches an app name or bundle identifier. A cache folder named after a helper
    /// (`com.vendor.app.ShipIt`) also matches its running parent app.
    static func isProcessRunning(name: String?, signatures: Set<String>) -> Bool {
        guard let name = name?.lowercased(), !name.isEmpty else { return false }
        if signatures.contains(name) { return true }
        return signatures.contains { sig in
            sig.hasPrefix(name + " ")
                || (name.contains(".") && sig.hasPrefix(name + "."))
                || (sig.split(separator: ".").count >= 3 && name.hasPrefix(sig + "."))
        }
    }

    /// True if Git tracks anything under `targetPath`. When Git cannot answer, the path is treated as tracked.
    static func isGitTracked(_ targetPath: String) -> Bool {
        let parentDir = (targetPath as NSString).deletingLastPathComponent
        var dir = parentDir
        while !FileManager.default.fileExists(atPath: (dir as NSString).appendingPathComponent(".git")) {
            if dir == "/" || dir.isEmpty { return false }
            dir = (dir as NSString).deletingLastPathComponent
        }
        let result = runQuickProcess("/usr/bin/git", ["-C", parentDir, "ls-files", "--", targetPath], timeout: 15)
        return result.exitCode != 0 || !result.stdout.isEmpty
    }

    private final class OutputBox: @unchecked Sendable {
        private let lock = NSLock()
        private var data = Data()
        func set(_ value: Data) { lock.lock(); data = value; lock.unlock() }
        var text: String { lock.lock(); defer { lock.unlock() }; return String(decoding: data, as: UTF8.self) }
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
        proc.standardInput = FileHandle.nullDevice
        proc.standardOutput = outPipe
        proc.standardError = errPipe
        let exited = DispatchSemaphore(value: 0)
        proc.terminationHandler = { _ in exited.signal() }

        do {
            try proc.run()
        } catch {
            return (-1, "", error.localizedDescription)
        }

        // Drain both pipes while the process runs: a full pipe (64 KB) would block it forever.
        let out = OutputBox()
        let err = OutputBox()
        let readers = DispatchGroup()
        for (pipe, box) in [(outPipe, out), (errPipe, err)] {
            let handle = pipe.fileHandleForReading
            DispatchQueue.global(qos: .userInitiated).async(group: readers) {
                box.set(handle.readDataToEndOfFile())
            }
        }

        if exited.wait(timeout: .now() + timeout) == .timedOut {
            proc.terminate()
            return (-2, "", "Timeout")
        }
        // A background grandchild may keep the pipe open, so do not wait for it indefinitely.
        if readers.wait(timeout: .now() + 5) == .timedOut { return (-2, "", "Timeout") }
        return (proc.terminationStatus, out.text, err.text)
    }

    static func which(_ tool: String) -> String? {
        let candidates = [
            "/opt/homebrew/bin/\(tool)",
            "/usr/local/bin/\(tool)",
            "/usr/local/go/bin/\(tool)",
            "\(homeDir)/.local/bin/\(tool)",
            "\(homeDir)/.bun/bin/\(tool)",
            "\(homeDir)/.cargo/bin/\(tool)",
            "\(homeDir)/go/bin/\(tool)",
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
        guard lstat(path, &st) == 0 else { return false }
        if st.st_uid == 0 { return true }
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
