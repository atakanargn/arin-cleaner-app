import XCTest
@testable import Arin

final class EngineTests: XCTestCase {
    private var dir = ""
    private let fm = FileManager.default

    override func setUpWithError() throws {
        dir = (fm.temporaryDirectory.resolvingSymlinksInPath().path as NSString).appendingPathComponent("arin-tests-\(UUID().uuidString)")
        try fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws { try fm.removeItem(atPath: dir) }

    @discardableResult
    private func write(_ name: String, bytes: Int = 10) throws -> String {
        let path = "\(dir)/\(name)"
        try fm.createDirectory(atPath: (path as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        try Data(repeating: 65, count: bytes).write(to: URL(fileURLWithPath: path))
        return path
    }

    private func sh(_ command: String) -> Int32 { SafetyGuard.runQuickProcess("/bin/sh", ["-c", command], timeout: 20).exitCode }

    // MARK: Processes

    func testLargeOutputDoesNotBlock() {
        let result = SafetyGuard.runQuickProcess("/bin/sh", ["-c", "head -c 300000 /dev/zero | tr '\\0' a; head -c 300000 /dev/zero | tr '\\0' b >&2"], timeout: 10)
        XCTAssertEqual(result.exitCode, 0)
        XCTAssertEqual(result.stdout.count, 300_000)
        XCTAssertEqual(result.stderr.count, 300_000)
    }

    func testTimeoutIsReported() {
        XCTAssertEqual(SafetyGuard.runQuickProcess("/bin/sleep", ["5"], timeout: 0.2).exitCode, -2)
    }

    // MARK: Safety rules

    func testLargeTrackedFolderIsProtected() throws {
        for i in 0..<1500 { try write("repo/node_modules/a_fairly_long_package_file_name_to_fill_the_pipe_\(i).js") }
        try write("repo/build/out.o")
        XCTAssertEqual(sh("cd '\(dir)/repo' && git init -q && git add -f node_modules"), 0)
        XCTAssertTrue(SafetyGuard.isGitTracked("\(dir)/repo/node_modules"))
        XCTAssertFalse(SafetyGuard.isGitTracked("\(dir)/repo/build"))
    }

    func testUnreadableRepositoryCountsAsTracked() throws {
        try write("broken/.git")
        try write("broken/build/x")
        XCTAssertTrue(SafetyGuard.isGitTracked("\(dir)/broken/build"))
    }

    func testGitDataAndRepositoryRootsCannotBeDeleted() throws {
        try write("repo/.git/objects/aa/x")
        try write("repo/build/x")
        XCTAssertFalse(SafetyGuard.validatePathForDeletion("\(dir)/repo/.git/objects").allowed)
        XCTAssertFalse(SafetyGuard.validatePathForDeletion("\(dir)/repo").allowed)
        XCTAssertTrue(SafetyGuard.validatePathForDeletion("\(dir)/repo/build").allowed)
    }

    func testSymlinkedParentCannotReachProtectedPath() throws {
        try fm.createSymbolicLink(atPath: "\(dir)/link", withDestinationPath: "/usr")
        XCTAssertFalse(SafetyGuard.validatePathForDeletion("\(dir)/link/bin/git").allowed)
    }

    func testRunningAppMatching() {
        XCTAssertFalse(SafetyGuard.isProcessRunning(name: "Code", signatures: ["xcode", "com.apple.dt.xcode"]))
        XCTAssertTrue(SafetyGuard.isProcessRunning(name: "com.microsoft.VSCode", signatures: ["com.microsoft.vscode"]))
        XCTAssertTrue(SafetyGuard.isProcessRunning(name: "com.vendor.app.ShipIt", signatures: ["com.vendor.app"]))
        XCTAssertFalse(SafetyGuard.isProcessRunning(name: "com.vendor.app", signatures: ["com.vendor.application"]))
        XCTAssertFalse(SafetyGuard.isProcessRunning(name: nil, signatures: ["x"]))
    }

    // MARK: Measuring

    func testMeasurementMatchesDu() throws {
        for i in 0..<300 { try write("tree/d\(i % 7)/f\(i)", bytes: i * 97) }
        XCTAssertEqual(sh("cd '\(dir)/tree' && ln d1/f1 hard && ln d6/f293 d1/hard2 && ln -s /usr sym"), 0)
        let measured = DiskScanner.measurePath("\(dir)/tree", hasFDA: true)
        // du also counts directory blocks (0 on APFS) and the symlink itself (0 blocks).
        let du = SafetyGuard.runQuickProcess("/usr/bin/du", ["-sk", "\(dir)/tree"]).stdout.split(separator: "\t").first.flatMap { Int64($0) }
        XCTAssertEqual(measured.physicalBytes / 1024, du)
        XCTAssertEqual(measured.fileCount, 300)
        XCTAssertFalse(measured.isPartial)
    }

    func testProtectedFoldersAreSkippedWithoutAccess() {
        let home = NSHomeDirectory()
        for folder in ["Desktop", "Documents/x", "Downloads", ".Trash", "Library/Containers", "Library/Mail/V10", "Library/Caches/com.apple.Music"] {
            XCTAssertTrue(DiskScanner.isTCCBlockedPath("\(home)/\(folder)"), folder)
        }
        for folder in ["Library/Caches", "Library", "DesktopOld", "go/pkg", "Library/Caches/com.spotify.client", "Library/Caches/com.apple.dt.Xcode"] {
            XCTAssertFalse(DiskScanner.isTCCBlockedPath("\(home)/\(folder)"), folder)
        }
        XCTAssertTrue(DiskScanner.measurePath("\(home)/Documents", hasFDA: false).isProtected)
    }

    func testNestedAppsAreFound() throws {
        try write("Apps/Game/_retail_/Game.app/Contents/Info.plist")
        try write("Apps/Top.app/Contents/Helpers/Inner.app/x")
        XCTAssertEqual(AppInventoryEngine.bundlePaths(in: "\(dir)/Apps"),
                       ["\(dir)/Apps/Game/_retail_/Game.app", "\(dir)/Apps/Top.app"])
    }

    // MARK: Cleaning

    /// Runs the exact admin command as a normal user against a stand-in Trash.
    func testAdminTrashModeMovesInsteadOfDeleting() throws {
        try write("Trash/keep")
        let source = try write("it's here/$(touch pwned) file", bytes: 50)
        let command = CleanupExecutor.adminCommand(for: source, mode: .moveToTrash, trash: "\(dir)/Trash", uid: getuid())
        XCTAssertEqual(sh("cd '\(dir)' && \(command)"), 0)
        XCTAssertFalse(fm.fileExists(atPath: source))
        XCTAssertFalse(fm.fileExists(atPath: "\(dir)/pwned"))
        let folder = try XCTUnwrap(fm.contentsOfDirectory(atPath: "\(dir)/Trash").first { $0.hasPrefix("Arin-") })
        XCTAssertEqual(try Data(contentsOf: URL(fileURLWithPath: "\(dir)/Trash/\(folder)/$(touch pwned) file")).count, 50)
    }

    func testAdminTrashFailureKeepsTheFile() throws {
        let source = try write("file")
        let command = CleanupExecutor.adminCommand(for: source, mode: .moveToTrash, trash: "\(dir)/missing", uid: getuid())
        XCTAssertNotEqual(sh(command), 0)
        XCTAssertTrue(fm.fileExists(atPath: source))
    }

    func testPermanentDeleteReportsFreedBytesAndFinishedItems() async throws {
        let path = try write("cache/blob", bytes: 9000)
        let repo = (try write("repo/.git/HEAD") as NSString).deletingLastPathComponent
        func item(_ path: String) -> BasketItem {
            BasketItem(id: path, title: "same title", path: path, cliAction: nil, sourceLabelTR: "", sourceLabelEN: "", safety: .safeCache,
                       physicalBytes: 9000, guardProcessName: nil, cleanDirectoryContentsOnly: false, requiresAdmin: false)
        }
        let result = await CleanupExecutor.execute(items: [item(path), item(repo)], mode: .permanentDelete,
                                                   skipRunningApps: true, runningSignatures: []) { _, _, _ in }
        XCTAssertEqual(result.bytesReclaimed, 9000)
        XCTAssertEqual(result.bytesTrashed, 0)
        XCTAssertEqual(result.finishedIDs, [path])
        XCTAssertFalse(fm.fileExists(atPath: path))
        XCTAssertTrue(fm.fileExists(atPath: repo))
    }
}
