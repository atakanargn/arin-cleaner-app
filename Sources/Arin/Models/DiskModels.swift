import Foundation
import SwiftUI

// MARK: - Formatting Helpers

enum ByteFormat {
    static func string(_ bytes: Int64) -> String {
        if bytes <= 0 { return "0 B" }
        let d = Double(bytes)
        if d < 1000 { return "\(bytes) B" }
        if d < 1_000_000 { return String(format: "%.1f KB", d / 1_000) }
        if d < 1_000_000_000 { return String(format: "%.1f MB", d / 1_000_000) }
        return String(format: "%.2f GB", d / 1_000_000_000)
    }

    static func compact(_ bytes: Int64) -> String {
        if bytes <= 0 { return "0 B" }
        let d = Double(bytes)
        if d < 1_000_000 { return String(format: "%.0f KB", d / 1_000) }
        if d < 1_000_000_000 { return String(format: "%.0f MB", d / 1_000_000) }
        return String(format: "%.1f GB", d / 1_000_000_000)
    }

    static func shortPath(_ path: String) -> String {
        let home = NSHomeDirectory()
        if path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }
}

// MARK: - Volume Capacity

struct DiskVolumeStats: Equatable, Sendable {
    var volumeName: String = "Macintosh HD"
    var totalBytes: Int64 = 0
    var rawAvailableBytes: Int64 = 0
    var importantAvailableBytes: Int64 = 0
    var opportunisticAvailableBytes: Int64 = 0

    var usedBytes: Int64 { max(0, totalBytes - rawAvailableBytes) }
    var purgeableBytes: Int64 { max(0, importantAvailableBytes - rawAvailableBytes) }
    var usedRatio: Double {
        guard totalBytes > 0 else { return 0 }
        return min(1.0, max(0.0, Double(usedBytes) / Double(totalBytes)))
    }
    var usedPercent: Int { Int((usedRatio * 100).rounded()) }
}

// MARK: - Safety Tier

enum SafetyTier: String, CaseIterable, Codable, Hashable, Sendable {
    case safeCache
    case rebuildable
    case orphan
    case userData
    case systemProtected

    @MainActor
    var title: String {
        switch self {
        case .safeCache: return L("Saf Cache", "Safe Cache")
        case .rebuildable: return L("Yeniden İndirilir", "Rebuildable")
        case .orphan: return L("Uygulama Artığı", "Orphan Leftover")
        case .userData: return L("Veri / Ayar", "Data / Config")
        case .systemProtected: return L("Sistem Korumalı", "System Protected")
        }
    }

    var color: Color {
        switch self {
        case .safeCache: return Color(red: 0.18, green: 0.86, blue: 0.56)
        case .rebuildable: return Color(red: 0.22, green: 0.86, blue: 0.96)
        case .orphan: return Color(red: 0.98, green: 0.72, blue: 0.24)
        case .userData: return Color(red: 0.98, green: 0.42, blue: 0.44)
        case .systemProtected: return Color(white: 0.56)
        }
    }

    var icon: String {
        switch self {
        case .safeCache: return "checkmark.shield.fill"
        case .rebuildable: return "arrow.triangle.2.circlepath"
        case .orphan: return "tray.and.arrow.up.fill"
        case .userData: return "exclamationmark.triangle.fill"
        case .systemProtected: return "lock.shield.fill"
        }
    }
}

// MARK: - Safe Cache Items

enum CacheCategory: String, CaseIterable, Identifiable, Hashable, Sendable {
    case ide
    case browser
    case xcode
    case devTools
    case appsAndLogs
    case docker

    var id: String { rawValue }

    @MainActor
    var title: String {
        switch self {
        case .ide: return L("IDE & Editörler", "IDEs & Editors")
        case .browser: return L("Tarayıcılar", "Browsers")
        case .xcode: return L("Xcode & Swift", "Xcode & Swift")
        case .devTools: return L("Geliştirici Araçları", "Dev Toolchains")
        case .appsAndLogs: return L("Uygulama & Loglar", "Apps & Logs")
        case .docker: return "Docker / OrbStack"
        }
    }

    var icon: String {
        switch self {
        case .ide: return "chevron.left.forwardslash.chevron.right"
        case .browser: return "globe"
        case .xcode: return "hammer.fill"
        case .devTools: return "terminal.fill"
        case .appsAndLogs: return "doc.text.fill"
        case .docker: return "shippingbox.fill"
        }
    }

    var accentColor: Color {
        switch self {
        case .ide: return Color(red: 0.56, green: 0.52, blue: 0.98)
        case .browser: return Color(red: 0.24, green: 0.88, blue: 0.96)
        case .xcode: return Color(red: 0.28, green: 0.66, blue: 1.0)
        case .devTools: return Color(red: 0.18, green: 0.86, blue: 0.56)
        case .appsAndLogs: return Color(red: 0.98, green: 0.72, blue: 0.28)
        case .docker: return Color(red: 0.20, green: 0.78, blue: 0.92)
        }
    }
}

struct CleanableItem: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let subtitleTR: String
    let subtitleEN: String
    let path: String?
    let cliAction: String?
    let category: CacheCategory
    let safety: SafetyTier
    let physicalBytes: Int64
    let logicalBytes: Int64
    let fileCount: Int
    let guardProcessName: String?
    var isAppRunning: Bool
    let cleanDirectoryContentsOnly: Bool
    var isPartial = false

    @MainActor
    var subtitle: String { L(subtitleTR, subtitleEN) }
}

// MARK: - Installed Apps & Components

enum AppComponentKind: String, CaseIterable, Hashable, Sendable {
    case bundle
    case cache
    case appSupport
    case container
    case groupContainer
    case preferences
    case logs
    case daemon
    case shared
    case devData

    @MainActor
    var title: String {
        switch self {
        case .bundle: return L("Uygulama (.app)", "App Bundle")
        case .cache: return L("Önbellek", "Cache")
        case .appSupport: return "App Support"
        case .container: return "Container"
        case .groupContainer: return "Group Container"
        case .preferences: return L("Tercihler", "Preferences")
        case .logs: return L("Günlükler", "Logs")
        case .daemon: return "Launch Agent/Daemon"
        case .shared: return L("Paylaşılan", "Shared Data")
        case .devData: return L("Geliştirici / SDK", "Developer / SDK")
        }
    }

    var icon: String {
        switch self {
        case .bundle: return "app.fill"
        case .cache: return "sparkles"
        case .appSupport: return "folder.fill"
        case .container: return "shippingbox"
        case .groupContainer: return "square.stack.3d.up"
        case .preferences: return "slider.horizontal.3"
        case .logs: return "doc.plaintext"
        case .daemon: return "gearshape.2.fill"
        case .shared: return "person.2.fill"
        case .devData: return "wrench.and.screwdriver.fill"
        }
    }
}

struct AppComponent: Identifiable, Hashable, Sendable {
    let id: String
    let label: String
    let path: String
    let kind: AppComponentKind
    let safety: SafetyTier
    let physicalBytes: Int64
    let logicalBytes: Int64
    let isTCCProtected: Bool
    var isPartial = false
}

struct AppEntry: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let bundleID: String
    let version: String
    let bundlePath: String
    let bundleBytes: Int64
    let components: [AppComponent]
    let isRunning: Bool
    let source: String
    var isBundlePartial = false

    var isPartial: Bool { isBundlePartial || components.contains { $0.isPartial } }

    var totalBytes: Int64 {
        bundleBytes + components.reduce(0) { $0 + $1.physicalBytes }
    }

    var cacheBytes: Int64 {
        components.filter { $0.safety == .safeCache }.reduce(0) { $0 + $1.physicalBytes }
    }

    var dataBytes: Int64 {
        components.filter { $0.safety != .safeCache }.reduce(0) { $0 + $1.physicalBytes }
    }

    var hasTCCProtected: Bool {
        components.contains { $0.isTCCProtected }
    }
}

// MARK: - Disk Map Tree (Treemap & Sunburst)

struct DiskNode: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let path: String
    let physicalBytes: Int64
    let logicalBytes: Int64
    let fileCount: Int
    let isDirectory: Bool
    let isProtected: Bool
    let lastModified: Date?
    let children: [DiskNode]
    var isPartial = false

    var isAggregateOther: Bool { path.hasPrefix("__other__:") }
}

struct DiskMapPreset: Identifiable, Hashable, Sendable {
    let id: String
    let titleTR: String
    let titleEN: String
    let path: String
    let icon: String

    @MainActor
    var title: String { L(titleTR, titleEN) }
}

// MARK: - Developer & Projects

struct DevToolchainItem: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let group: String
    let path: String
    let physicalBytes: Int64
    let noteTR: String
    let noteEN: String
    let safety: SafetyTier
    let icon: String
    let accentHex: UInt32
    let cliHint: String?
    var isPartial = false

    @MainActor
    var note: String { L(noteTR, noteEN) }

    var accentColor: Color {
        Color(
            red: Double((accentHex >> 16) & 0xFF) / 255.0,
            green: Double((accentHex >> 8) & 0xFF) / 255.0,
            blue: Double(accentHex & 0xFF) / 255.0
        )
    }
}

struct DockerDFRow: Identifiable, Hashable, Sendable {
    let id: String
    let type: String
    let total: String
    let active: String
    let sizeText: String
    let reclaimableText: String
}

struct DockerStatusSummary: Equatable, Sendable {
    var isInstalled: Bool = false
    var isRunning: Bool = false
    var runtimeName: String = "Docker / OrbStack"
    var rows: [DockerDFRow] = []
}

struct ProjectArtifactItem: Identifiable, Hashable, Sendable {
    let id: String
    let projectName: String
    let artifactName: String
    let path: String
    let physicalBytes: Int64
    let lastModified: Date?
    let isGitTracked: Bool
    var isPartial = false

    var daysSinceModified: Int {
        guard let d = lastModified else { return 0 }
        return max(0, Int(Date().timeIntervalSince(d) / 86400))
    }
}

// MARK: - Orphans, Large Files & System Advisories

struct OrphanItem: Identifiable, Hashable, Sendable {
    let id: String
    let appName: String
    let locationTag: String
    let path: String
    let physicalBytes: Int64
    let logicalBytes: Int64
    let lastModified: Date?
    let reasonTR: String
    let reasonEN: String
    let requiresAdmin: Bool
    var isPartial = false

    @MainActor
    var reason: String { L(reasonTR, reasonEN) }

    var isSparse: Bool {
        logicalBytes > 100_000_000 && logicalBytes > physicalBytes * 2
    }
}

struct LargeFileItem: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let path: String
    let physicalBytes: Int64
    let logicalBytes: Int64
    let lastModified: Date?
    let category: String

    var isSparse: Bool {
        logicalBytes > 100_000_000 && logicalBytes > physicalBytes * 2
    }
}

struct SystemAdvisory: Identifiable, Hashable, Sendable {
    let id: String
    let titleTR: String
    let titleEN: String
    let path: String
    let physicalBytes: Int64
    let explanationTR: String
    let explanationEN: String
    let guidanceTR: String
    let guidanceEN: String
    let terminalCommand: String?
    let cleanupActionID: String?
    let requiresAdmin: Bool

    @MainActor var title: String { L(titleTR, titleEN) }
    @MainActor var explanation: String { L(explanationTR, explanationEN) }
    @MainActor var guidance: String { L(guidanceTR, guidanceEN) }
}

// MARK: - Overview Space Category

struct SpaceCategorySummary: Identifiable, Hashable, Sendable {
    let id: String
    let titleTR: String
    let titleEN: String
    let bytes: Int64
    let colorHex: UInt32
    let icon: String
    let detailPath: String?

    @MainActor var title: String { L(titleTR, titleEN) }

    var color: Color {
        Color(
            red: Double((colorHex >> 16) & 0xFF) / 255.0,
            green: Double((colorHex >> 8) & 0xFF) / 255.0,
            blue: Double(colorHex & 0xFF) / 255.0
        )
    }
}

// MARK: - Staging Basket & Console Log

struct BasketItem: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let path: String?
    let cliAction: String?
    let sourceLabelTR: String
    let sourceLabelEN: String
    let safety: SafetyTier
    let physicalBytes: Int64
    let guardProcessName: String?
    let cleanDirectoryContentsOnly: Bool
    let requiresAdmin: Bool

    @MainActor var sourceLabel: String { L(sourceLabelTR, sourceLabelEN) }

    /// Tool-driven cleanups (simctl, docker, log, tmutil) delete at once; the Trash cannot hold them.
    var bypassesTrash: Bool { cliAction != nil }
}

enum ActionLogLevel: String, Sendable {
    case info = "INFO"
    case success = "OK"
    case warning = "WARN"
    case error = "ERR"

    var color: Color {
        switch self {
        case .info: return .cyan
        case .success: return .green
        case .warning: return .orange
        case .error: return .red
        }
    }
}

struct ActionLogEntry: Identifiable, Hashable, Sendable {
    let id: UUID
    let timestamp: Date
    let level: ActionLogLevel
    let title: String
    let detail: String
    let bytesReclaimed: Int64

    var timeString: String {
        Self.formatter.string(from: timestamp)
    }

    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()
}

enum DeletionMode: String, CaseIterable, Identifiable {
    case moveToTrash
    case permanentDelete

    var id: String { rawValue }

    @MainActor
    var title: String {
        switch self {
        case .moveToTrash: return L("Çöp Kutusuna Taşı (Geri Alınabilir)", "Move to Trash (Undoable)")
        case .permanentDelete: return L("Kalıcı Sil (Geri Alınamaz)", "Permanent Delete (Irreversible)")
        }
    }
}
