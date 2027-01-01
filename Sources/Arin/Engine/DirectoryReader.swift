import Foundation
import Darwin

/// One directory entry, delivered without a per-file `lstat`.
struct RawEntry {
    let name: UnsafePointer<CChar>
    let isDirectory: Bool
    let isRegular: Bool
    let allocatedBytes: Int64
    let logicalBytes: Int64
    let modifiedSeconds: Int
    let linkCount: UInt32
    let inode: UInt64
}

/// Reads whole directories through `getattrlistbulk`, falling back to `readdir` + `lstat`
/// on file systems that do not support it. Symlinks and other devices are never reported.
enum DirectoryReader {
    private static let bufferSize = 128 * 1024

    /// Returns 0 on success, otherwise the `errno` that stopped the directory from being read.
    static func forEach(in path: String, device: dev_t, _ body: (RawEntry) -> Void) -> Int32 {
        let fd = open(path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        guard fd >= 0 else { return errno }
        defer { close(fd) }

        // A mount point reports its parent's device in the listing, so check the opened directory itself.
        var st = stat()
        guard fstat(fd, &st) == 0 else { return errno }
        guard st.st_dev == device else { return 0 }

        var request = attrlist()
        request.bitmapcount = u_short(ATTR_BIT_MAP_COUNT)
        request.commonattr = attrgroup_t(ATTR_CMN_RETURNED_ATTRS)
            | attrgroup_t(ATTR_CMN_NAME) | attrgroup_t(ATTR_CMN_DEVID) | attrgroup_t(ATTR_CMN_OBJTYPE)
            | attrgroup_t(ATTR_CMN_MODTIME) | attrgroup_t(ATTR_CMN_FILEID)
        request.fileattr = attrgroup_t(ATTR_FILE_LINKCOUNT) | attrgroup_t(ATTR_FILE_TOTALSIZE) | attrgroup_t(ATTR_FILE_ALLOCSIZE)

        let buffer = UnsafeMutableRawPointer.allocate(byteCount: bufferSize, alignment: 8)
        defer { buffer.deallocate() }

        var readAnything = false
        while true {
            let count = getattrlistbulk(fd, &request, buffer, bufferSize, 0)
            if count == 0 { return 0 }
            if count < 0 {
                let code = errno
                if code == EINTR { continue }
                return readAnything ? code : fallback(path: path, device: device, body)
            }
            readAnything = true

            var record = UnsafeRawPointer(buffer)
            for _ in 0..<count {
                let length = Int(record.loadUnaligned(as: UInt32.self))
                parse(record, device: device, body)
                record += length
            }
        }
    }

    private static func parse(_ record: UnsafeRawPointer, device: dev_t, _ body: (RawEntry) -> Void) {
        var cursor = record + 4
        let returned = cursor.loadUnaligned(as: attribute_set_t.self)
        cursor += MemoryLayout<attribute_set_t>.size

        func has(_ mask: Int32) -> Bool { returned.commonattr & attrgroup_t(bitPattern: mask) != 0 }
        func hasFile(_ mask: Int32) -> Bool { returned.fileattr & attrgroup_t(bitPattern: mask) != 0 }
        func take<T>(_ type: T.Type) -> T {
            defer { cursor += MemoryLayout<T>.size }
            return cursor.loadUnaligned(as: type)
        }

        guard has(ATTR_CMN_NAME) else { return }
        let nameBase = cursor
        let nameRef = take(attrreference_t.self)
        let name = (nameBase + Int(nameRef.attr_dataoffset)).assumingMemoryBound(to: CChar.self)

        let entryDevice = has(ATTR_CMN_DEVID) ? take(dev_t.self) : device
        let type = has(ATTR_CMN_OBJTYPE) ? take(fsobj_type_t.self) : 0
        let modified = has(ATTR_CMN_MODTIME) ? take(timespec.self).tv_sec : 0
        let inode = has(ATTR_CMN_FILEID) ? take(UInt64.self) : 0
        guard entryDevice == device, type != VLNK.rawValue else { return }

        let links = hasFile(ATTR_FILE_LINKCOUNT) ? take(UInt32.self) : 1
        let logical = hasFile(ATTR_FILE_TOTALSIZE) ? take(off_t.self) : 0
        let allocated = hasFile(ATTR_FILE_ALLOCSIZE) ? take(off_t.self) : 0

        body(RawEntry(
            name: name,
            isDirectory: type == VDIR.rawValue,
            isRegular: type == VREG.rawValue,
            allocatedBytes: allocated,
            logicalBytes: logical,
            modifiedSeconds: modified,
            linkCount: links,
            inode: inode
        ))
    }

    private static func fallback(path: String, device: dev_t, _ body: (RawEntry) -> Void) -> Int32 {
        guard let dir = opendir(path) else { return errno }
        defer { closedir(dir) }
        while let entry = readdir(dir) {
            withUnsafePointer(to: &entry.pointee.d_name) { raw in
                raw.withMemoryRebound(to: CChar.self, capacity: Int(MAXPATHLEN)) { name in
                    if strcmp(name, ".") == 0 || strcmp(name, "..") == 0 { return }
                    var st = stat()
                    guard fstatat(dirfd(dir), name, &st, AT_SYMLINK_NOFOLLOW) == 0, st.st_dev == device else { return }
                    let mode = st.st_mode & S_IFMT
                    guard mode != S_IFLNK else { return }
                    body(RawEntry(
                        name: name,
                        isDirectory: mode == S_IFDIR,
                        isRegular: mode == S_IFREG,
                        allocatedBytes: Int64(st.st_blocks) * 512,
                        logicalBytes: Int64(st.st_size),
                        modifiedSeconds: st.st_mtimespec.tv_sec,
                        linkCount: UInt32(st.st_nlink),
                        inode: UInt64(st.st_ino)
                    ))
                }
            }
        }
        return 0
    }
}

/// Shares path measurements inside one scan so a folder that several tabs list
/// (DerivedData, for example) is walked once.
final class MeasureCache: @unchecked Sendable {
    static let shared = MeasureCache()

    private let condition = NSCondition()
    private var results: [String: PathMeasurement] = [:]
    private var inFlight = Set<String>()
    private var generation = 0

    func reset() {
        condition.lock()
        generation += 1
        results.removeAll()
        inFlight.removeAll()
        condition.broadcast()
        condition.unlock()
    }

    func measurement(for key: String, compute: () -> PathMeasurement) -> PathMeasurement {
        condition.lock()
        let started = generation
        while started == generation && inFlight.contains(key) { condition.wait() }
        if started == generation, let hit = results[key] {
            condition.unlock()
            return hit
        }
        let owns = started == generation
        if owns { inFlight.insert(key) }
        condition.unlock()

        let value = compute()

        condition.lock()
        if owns && started == generation {
            // A walk cut short by its deadline or by cancellation must not be reused.
            if !value.isPartial { results[key] = value }
            inFlight.remove(key)
            condition.broadcast()
        }
        condition.unlock()
        return value
    }
}
