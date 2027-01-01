import Foundation
import Darwin

struct PathMeasurement: Sendable {
    let physicalBytes: Int64
    let logicalBytes: Int64
    let fileCount: Int
    let latestModDate: Date?
    let isProtected: Bool
    /// The walk stopped early (deadline or cancellation): sizes are a lower bound.
    var isPartial = false
}

/// High-speed POSIX file-system scanner with APFS mount-boundary (`st_dev`) guard,
/// physical allocated block (`st_blocks * 512`) measurement, hardlink inode dedup,
/// and non-blocking TCC container awareness.
enum DiskScanner {

    /// Containers known to trigger blocking TCC modal dialogs on macOS 15/26 when FDA is missing.
    private static let tccProtectedLibrarySubdirs: Set<String> = [
        "Containers",
        "Group Containers",
        "Mail",
        "Messages",
        "Safari",
        "Calendars",
        "Contacts",
        "Cookies",
        "HomeKit",
        "IdentityServices",
        "PersonalizationPortrait",
        "Suggestions",
        "CloudStorage",
        "Mobile Documents"
    ]

    /// Home folders macOS guards with their own permission dialog. Without Full Disk Access they are
    /// only read when the user picks them, so launching the app never opens a dialog.
    private static let tccProtectedHomeDirs: Set<String> = [
        ".Trash", "Desktop", "Documents", "Downloads", "Pictures", "Movies", "Music"
    ]

    static func readVolumeStats(at path: String = "/") -> DiskVolumeStats {
        let url = URL(fileURLWithPath: path)
        let keys: Set<URLResourceKey> = [
            .volumeNameKey,
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityForOpportunisticUsageKey
        ]
        guard let values = try? url.resourceValues(forKeys: keys) else {
            return DiskVolumeStats()
        }
        return DiskVolumeStats(
            volumeName: values.volumeName ?? "Macintosh HD",
            totalBytes: Int64(values.volumeTotalCapacity ?? 0),
            rawAvailableBytes: Int64(values.volumeAvailableCapacity ?? 0),
            importantAvailableBytes: values.volumeAvailableCapacityForImportantUsage ?? Int64(values.volumeAvailableCapacity ?? 0),
            opportunisticAvailableBytes: values.volumeAvailableCapacityForOpportunisticUsage ?? Int64(values.volumeAvailableCapacity ?? 0)
        )
    }

    /// Physical size of `path`, shared across the engines of one scan.
    static func measurePath(
        _ path: String,
        hasFDA: Bool,
        respectTCCGuard: Bool = true,
        maxSeconds: TimeInterval = 8.0
    ) -> PathMeasurement {
        MeasureCache.shared.measurement(for: "\(hasFDA || !respectTCCGuard ? 1 : 0)\(path)") {
            walk(path, hasFDA: hasFDA || !respectTCCGuard, maxSeconds: maxSeconds)
        }
    }

    /// Walks `path` without leaving its device (`st_dev`); hard-linked files count once.
    private static func walk(_ path: String, hasFDA: Bool, maxSeconds: TimeInterval) -> PathMeasurement {
        var rootStat = stat()
        guard lstat(path, &rootStat) == 0 else {
            let err = errno
            return PathMeasurement(physicalBytes: 0, logicalBytes: 0, fileCount: 0, latestModDate: nil,
                                   isProtected: err == EPERM || err == EACCES)
        }

        let mode = rootStat.st_mode & S_IFMT
        let modDate = Date(timeIntervalSince1970: TimeInterval(rootStat.st_mtimespec.tv_sec))
        if mode == S_IFLNK {
            return PathMeasurement(physicalBytes: 0, logicalBytes: 0, fileCount: 0, latestModDate: modDate, isProtected: false)
        }
        if mode != S_IFDIR {
            return PathMeasurement(physicalBytes: Int64(rootStat.st_blocks) * 512, logicalBytes: Int64(rootStat.st_size),
                                   fileCount: 1, latestModDate: modDate, isProtected: false)
        }
        if !hasFDA && isTCCBlockedPath(path) {
            return PathMeasurement(physicalBytes: 0, logicalBytes: 0, fileCount: 0, latestModDate: modDate, isProtected: true)
        }

        let deadline = Date().addingTimeInterval(maxSeconds)
        var physical: Int64 = 0
        var logical: Int64 = 0
        var files = 0
        var latest = rootStat.st_mtimespec.tv_sec
        var protectedHit = false
        var partial = false
        var seenInodes = Set<UInt64>()
        var stack = [path]
        var visited = 0

        while let dir = stack.popLast() {
            visited += 1
            if visited & 0x3F == 0 && (Task.isCancelled || Date() > deadline) {
                partial = true
                break
            }
            let guarded = !hasFDA && hasTCCBlockedChildren(dir)
            let code = DirectoryReader.forEach(in: dir, device: rootStat.st_dev) { entry in
                if entry.modifiedSeconds > latest { latest = entry.modifiedSeconds }
                if entry.isDirectory {
                    let name = String(cString: entry.name)
                    if guarded && isTCCBlockedChild(parent: dir, name: name) {
                        protectedHit = true
                    } else {
                        stack.append(join(dir, name))
                    }
                    return
                }
                if entry.linkCount > 1 && !seenInodes.insert(entry.inode).inserted { return }
                physical += entry.allocatedBytes
                logical += entry.logicalBytes
                files += 1
            }
            if code == EPERM || code == EACCES { protectedHit = true }
        }

        return PathMeasurement(
            physicalBytes: physical, logicalBytes: logical, fileCount: files,
            latestModDate: Date(timeIntervalSince1970: TimeInterval(latest)),
            isProtected: protectedHit, isPartial: partial
        )
    }

    /// Size of `path` right now, bypassing the shared scan cache. Used for the Trash.
    static func measureFresh(_ path: String) -> Int64 {
        walk(path, hasFDA: true, maxSeconds: 20).physicalBytes
    }

    static func join(_ dir: String, _ name: String) -> String {
        dir == "/" ? "/\(name)" : "\(dir)/\(name)"
    }

    /// Builds an interactive hierarchy tree for the Treemap & Sunburst views.
    /// Level 0 -> Level `maxDepth` have children; leaves deeper than `maxDepth` store full subtree bytes.
    static func scanDirectoryTree(
        at rootPath: String,
        maxDepth: Int = 2,
        hasFDA: Bool,
        overallTimeout: TimeInterval = 20.0
    ) async -> DiskNode {
        let globalDeadline = Date().addingTimeInterval(overallTimeout)
        let rootName = (rootPath as NSString).lastPathComponent.isEmpty ? rootPath : (rootPath as NSString).lastPathComponent
        var rootStat = stat()
        guard lstat(rootPath, &rootStat) == 0 else {
            return DiskNode(
                id: rootPath,
                name: rootName,
                path: rootPath,
                physicalBytes: 0,
                logicalBytes: 0,
                fileCount: 0,
                isDirectory: true,
                isProtected: true,
                lastModified: nil,
                children: []
            )
        }

        let rootDev = rootStat.st_dev
        let rootMod = Date(timeIntervalSince1970: TimeInterval(rootStat.st_mtimespec.tv_sec))

        if !hasFDA && isTCCBlockedPath(rootPath) {
            return DiskNode(
                id: rootPath,
                name: rootName,
                path: rootPath,
                physicalBytes: 0,
                logicalBytes: 0,
                fileCount: 0,
                isDirectory: true,
                isProtected: true,
                lastModified: rootMod,
                children: []
            )
        }

        // Read direct children of rootPath and scan them concurrently for maximum speed on Apple Silicon.
        let directEntries = listDirectEntries(dirPath: rootPath, rootDev: rootDev)

        let childNodes: [DiskNode] = await withTaskGroup(of: DiskNode?.self) { group in
            for entry in directEntries {
                group.addTask {
                    if Task.isCancelled { return nil }
                    if !hasFDA && isTCCBlockedChild(parent: rootPath, name: entry.name) {
                        return DiskNode(
                            id: entry.path,
                            name: entry.name,
                            path: entry.path,
                            physicalBytes: 0,
                            logicalBytes: 0,
                            fileCount: 0,
                            isDirectory: entry.isDirectory,
                            isProtected: true,
                            lastModified: entry.modDate,
                            children: []
                        )
                    }
                    if !entry.isDirectory {
                        return DiskNode(
                            id: entry.path,
                            name: entry.name,
                            path: entry.path,
                            physicalBytes: entry.physicalBytes,
                            logicalBytes: entry.logicalBytes,
                            fileCount: 1,
                            isDirectory: false,
                            isProtected: false,
                            lastModified: entry.modDate,
                            children: []
                        )
                    }
                    return buildSubtreeSync(
                        path: entry.path,
                        name: entry.name,
                        rootDev: rootDev,
                        depth: 1,
                        maxDepth: maxDepth,
                        hasFDA: hasFDA,
                        deadline: globalDeadline
                    )
                }
            }

            var results: [DiskNode] = []
            for await node in group {
                if let n = node {
                    results.append(n)
                }
            }
            return results
        }

        let sorted = compressAndSortChildren(childNodes, parentPath: rootPath, maxVisible: 40)
        let totalPhys = childNodes.reduce(Int64(0)) { $0 + $1.physicalBytes }
        let totalLog = childNodes.reduce(Int64(0)) { $0 + $1.logicalBytes }
        let totalFiles = childNodes.reduce(0) { $0 + $1.fileCount }

        return DiskNode(
            id: rootPath,
            name: rootName,
            path: rootPath,
            physicalBytes: totalPhys,
            logicalBytes: totalLog,
            fileCount: totalFiles,
            isDirectory: true,
            isProtected: false,
            lastModified: rootMod,
            children: sorted,
            isPartial: childNodes.contains { $0.isPartial }
        )
    }

    private struct DirectEntry: Sendable {
        let name: String
        let path: String
        let isDirectory: Bool
        let physicalBytes: Int64
        let logicalBytes: Int64
        let modDate: Date
    }

    private static func listDirectEntries(dirPath: String, rootDev: dev_t) -> [DirectEntry] {
        var list: [DirectEntry] = []
        _ = DirectoryReader.forEach(in: dirPath, device: rootDev) { entry in
            let name = String(cString: entry.name)
            list.append(DirectEntry(
                name: name,
                path: join(dirPath, name),
                isDirectory: entry.isDirectory,
                physicalBytes: entry.allocatedBytes,
                logicalBytes: entry.logicalBytes,
                modDate: Date(timeIntervalSince1970: TimeInterval(entry.modifiedSeconds))
            ))
        }
        return list
    }

    private static func buildSubtreeSync(
        path: String,
        name: String,
        rootDev: dev_t,
        depth: Int,
        maxDepth: Int,
        hasFDA: Bool,
        deadline: Date
    ) -> DiskNode {
        let remaining = max(0.05, deadline.timeIntervalSinceNow)
        if depth >= maxDepth || remaining <= 0.08 {
            let m = measurePath(path, hasFDA: hasFDA, respectTCCGuard: true, maxSeconds: remaining)
            return DiskNode(
                id: path,
                name: name,
                path: path,
                physicalBytes: m.physicalBytes,
                logicalBytes: m.logicalBytes,
                fileCount: m.fileCount,
                isDirectory: true,
                isProtected: m.isProtected,
                lastModified: m.latestModDate,
                children: [],
                isPartial: m.isPartial
            )
        }

        let entries = listDirectEntries(dirPath: path, rootDev: rootDev)
        var children: [DiskNode] = []
        children.reserveCapacity(entries.count)

        var totalPhys: Int64 = 0
        var totalLog: Int64 = 0
        var totalFiles = 0
        var latestMod: Date? = nil
        var anyProtected = false
        var anyPartial = false

        for entry in entries {
            if Task.isCancelled || Date() > deadline {
                anyPartial = true
                break
            }
            if !hasFDA && isTCCBlockedChild(parent: path, name: entry.name) {
                anyProtected = true
                children.append(DiskNode(
                    id: entry.path,
                    name: entry.name,
                    path: entry.path,
                    physicalBytes: 0,
                    logicalBytes: 0,
                    fileCount: 0,
                    isDirectory: entry.isDirectory,
                    isProtected: true,
                    lastModified: entry.modDate,
                    children: []
                ))
                continue
            }

            let node: DiskNode
            if entry.isDirectory {
                node = buildSubtreeSync(
                    path: entry.path,
                    name: entry.name,
                    rootDev: rootDev,
                    depth: depth + 1,
                    maxDepth: maxDepth,
                    hasFDA: hasFDA,
                    deadline: deadline
                )
            } else {
                node = DiskNode(
                    id: entry.path,
                    name: entry.name,
                    path: entry.path,
                    physicalBytes: entry.physicalBytes,
                    logicalBytes: entry.logicalBytes,
                    fileCount: 1,
                    isDirectory: false,
                    isProtected: false,
                    lastModified: entry.modDate,
                    children: []
                )
            }

            totalPhys += node.physicalBytes
            totalLog += node.logicalBytes
            totalFiles += node.fileCount
            if let lm = node.lastModified {
                if latestMod == nil || lm > latestMod! { latestMod = lm }
            }
            if node.isProtected { anyProtected = true }
            if node.isPartial { anyPartial = true }
            children.append(node)
        }

        let trimmed = compressAndSortChildren(children, parentPath: path, maxVisible: 28)

        return DiskNode(
            id: path,
            name: name,
            path: path,
            physicalBytes: totalPhys,
            logicalBytes: totalLog,
            fileCount: totalFiles,
            isDirectory: true,
            isProtected: anyProtected && totalPhys == 0,
            lastModified: latestMod,
            children: trimmed,
            isPartial: anyPartial
        )
    }

    private static func compressAndSortChildren(_ nodes: [DiskNode], parentPath: String, maxVisible: Int) -> [DiskNode] {
        let nonZero = nodes.filter { $0.physicalBytes > 0 || $0.isProtected }
            .sorted { $0.physicalBytes > $1.physicalBytes }
        if nonZero.count <= maxVisible {
            return nonZero
        }
        let head = Array(nonZero.prefix(maxVisible - 1))
        let tail = nonZero.dropFirst(maxVisible - 1)
        let tailPhys = tail.reduce(Int64(0)) { $0 + $1.physicalBytes }
        let tailLog = tail.reduce(Int64(0)) { $0 + $1.logicalBytes }
        let tailFiles = tail.reduce(0) { $0 + $1.fileCount }
        let other = DiskNode(
            id: "__other__:\(parentPath)",
            name: "Diğer (\(tail.count) öğe)",
            path: "__other__:\(parentPath)",
            physicalBytes: tailPhys,
            logicalBytes: tailLog,
            fileCount: tailFiles,
            isDirectory: false,
            isProtected: false,
            lastModified: nil,
            children: [],
            isPartial: tail.contains { $0.isPartial }
        )
        return head + [other]
    }

    static func isTCCBlockedPath(_ path: String) -> Bool {
        let home = NSHomeDirectory()
        guard path.hasPrefix(home + "/") else { return false }
        let parts = path.dropFirst(home.count + 1).split(separator: "/", maxSplits: 2)
        guard let first = parts.first else { return false }
        if tccProtectedHomeDirs.contains(String(first)) { return true }
        guard first == "Library", parts.count > 1 else { return false }
        if tccProtectedLibrarySubdirs.contains(String(parts[1])) { return true }
        // Apple's own folders hide more dialogs (com.apple.Music asks for the media library).
        return parts.count > 2 && (parts[1] == "Caches" || parts[1] == "Application Support")
            && parts[2].hasPrefix("com.apple.") && !parts[2].hasPrefix("com.apple.dt.")
    }

    static func hasTCCBlockedChildren(_ dir: String) -> Bool {
        let home = NSHomeDirectory()
        return dir == home || ["Library", "Library/Caches", "Library/Application Support"].contains { dir == "\(home)/\($0)" }
    }

    private static func isTCCBlockedChild(parent: String, name: String) -> Bool {
        hasTCCBlockedChildren(parent) && isTCCBlockedPath("\(parent)/\(name)")
    }
}
