import Foundation
import Darwin

struct PathMeasurement: Sendable {
    let physicalBytes: Int64
    let logicalBytes: Int64
    let fileCount: Int
    let latestModDate: Date?
    let isProtected: Bool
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

    /// Fast POSIX measurement staying strictly on the starting path's device (`st_dev`).
    static func measurePath(
        _ path: String,
        hasFDA: Bool,
        respectTCCGuard: Bool = true,
        maxSeconds: TimeInterval = 8.0
    ) -> PathMeasurement {
        var rootStat = stat()
        guard lstat(path, &rootStat) == 0 else {
            let err = errno
            return PathMeasurement(
                physicalBytes: 0,
                logicalBytes: 0,
                fileCount: 0,
                latestModDate: nil,
                isProtected: (err == EPERM || err == EACCES)
            )
        }

        let mode = rootStat.st_mode & S_IFMT
        let modDate = Date(timeIntervalSince1970: TimeInterval(rootStat.st_mtimespec.tv_sec))

        if mode == S_IFLNK {
            return PathMeasurement(physicalBytes: 0, logicalBytes: 0, fileCount: 0, latestModDate: modDate, isProtected: false)
        }

        if mode != S_IFDIR {
            let phys = Int64(rootStat.st_blocks) * 512
            let log = Int64(rootStat.st_size)
            return PathMeasurement(physicalBytes: phys, logicalBytes: log, fileCount: 1, latestModDate: modDate, isProtected: false)
        }

        if respectTCCGuard && !hasFDA && isTCCBlockedPath(path) {
            return PathMeasurement(physicalBytes: 0, logicalBytes: 0, fileCount: 0, latestModDate: modDate, isProtected: true)
        }

        let rootDev = rootStat.st_dev
        let deadline = Date().addingTimeInterval(maxSeconds)
        var physicalTotal: Int64 = 0
        var logicalTotal: Int64 = 0
        var count = 0
        var latestModSec = rootStat.st_mtimespec.tv_sec
        var protectedHit = false
        var seenInodes = Set<UInt64>()

        var stack: [String] = [path]
        var iterations = 0

        while let dirPath = stack.popLast() {
            iterations += 1
            if iterations & 0x3F == 0 {
                if Task.isCancelled || Date() > deadline {
                    break
                }
            }

            guard let dir = opendir(dirPath) else {
                if errno == EPERM || errno == EACCES {
                    protectedHit = true
                }
                continue
            }
            defer { closedir(dir) }

            while let entryPtr = readdir(dir) {
                let entry = entryPtr.pointee
                let name = withUnsafePointer(to: entry.d_name) { ptr in
                    ptr.withMemoryRebound(to: CChar.self, capacity: Int(MAXNAMLEN)) {
                        String(cString: $0)
                    }
                }
                if name == "." || name == ".." { continue }

                let childPath = dirPath == "/" ? "/\(name)" : "\(dirPath)/\(name)"

                if respectTCCGuard && !hasFDA && isTCCBlockedChild(parent: dirPath, name: name) {
                    protectedHit = true
                    continue
                }

                var st = stat()
                guard lstat(childPath, &st) == 0 else {
                    if errno == EPERM || errno == EACCES {
                        protectedHit = true
                    }
                    continue
                }

                // Never cross APFS mount boundaries (prevents Simulator 17.6GB / FUSE double-count & hangs)
                if st.st_dev != rootDev { continue }

                let childMode = st.st_mode & S_IFMT
                if childMode == S_IFLNK { continue }

                if st.st_mtimespec.tv_sec > latestModSec {
                    latestModSec = st.st_mtimespec.tv_sec
                }

                if childMode == S_IFDIR {
                    stack.append(childPath)
                } else {
                    if st.st_nlink > 1 {
                        let inoKey = UInt64(st.st_ino)
                        if seenInodes.contains(inoKey) { continue }
                        seenInodes.insert(inoKey)
                    }
                    physicalTotal += Int64(st.st_blocks) * 512
                    logicalTotal += Int64(st.st_size)
                    count += 1
                }
            }
        }

        return PathMeasurement(
            physicalBytes: physicalTotal,
            logicalBytes: logicalTotal,
            fileCount: count,
            latestModDate: Date(timeIntervalSince1970: TimeInterval(latestModSec)),
            isProtected: protectedHit
        )
    }

    /// Builds an interactive hierarchy tree for the Treemap & Sunburst views.
    /// Level 0 -> Level `maxDepth` have children; leaves deeper than `maxDepth` store full subtree bytes.
    static func scanDirectoryTree(
        at rootPath: String,
        maxDepth: Int = 2,
        hasFDA: Bool,
        overallTimeout: TimeInterval = 7.0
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
            children: sorted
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
        guard let dir = opendir(dirPath) else { return [] }
        defer { closedir(dir) }

        var list: [DirectEntry] = []
        while let ptr = readdir(dir) {
            let entry = ptr.pointee
            let name = withUnsafePointer(to: entry.d_name) { p in
                p.withMemoryRebound(to: CChar.self, capacity: Int(MAXNAMLEN)) {
                    String(cString: $0)
                }
            }
            if name == "." || name == ".." { continue }
            let childPath = dirPath == "/" ? "/\(name)" : "\(dirPath)/\(name)"
            var st = stat()
            guard lstat(childPath, &st) == 0 else { continue }
            if st.st_dev != rootDev { continue }
            let mode = st.st_mode & S_IFMT
            if mode == S_IFLNK { continue }
            let mod = Date(timeIntervalSince1970: TimeInterval(st.st_mtimespec.tv_sec))
            list.append(DirectEntry(
                name: name,
                path: childPath,
                isDirectory: mode == S_IFDIR,
                physicalBytes: Int64(st.st_blocks) * 512,
                logicalBytes: Int64(st.st_size),
                modDate: mod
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
            let m = measurePath(path, hasFDA: hasFDA, respectTCCGuard: true, maxSeconds: min(2.5, remaining))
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
                children: []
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

        for entry in entries {
            if Task.isCancelled || Date() > deadline { break }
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
            children: trimmed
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
            children: []
        )
        return head + [other]
    }

    static func isTCCBlockedPath(_ path: String) -> Bool {
        let lib = "\(NSHomeDirectory())/Library"
        for sub in tccProtectedLibrarySubdirs {
            let full = "\(lib)/\(sub)"
            if path == full || path.hasPrefix(full + "/") {
                return true
            }
        }
        if path == "\(NSHomeDirectory())/.Trash" || path.hasPrefix("\(NSHomeDirectory())/.Trash/") {
            return true
        }
        return false
    }

    private static func isTCCBlockedChild(parent: String, name: String) -> Bool {
        let lib = "\(NSHomeDirectory())/Library"
        if parent == lib && tccProtectedLibrarySubdirs.contains(name) {
            return true
        }
        if parent == NSHomeDirectory() && name == ".Trash" {
            return true
        }
        return false
    }
}
