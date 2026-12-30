import XCTest
@testable import VEKAIDNative

final class NativeAccountFolderStagingTests: XCTestCase {
    private func temporaryRoot() throws -> URL {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("vekaid-staging-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }

    func testStageMovesExistingFoldersAsideThenRemoveDeletesThem() throws {
        let root = try temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let first = root.appendingPathComponent("first", isDirectory: true)
        let missing = root.appendingPathComponent("missing", isDirectory: true)
        try FileManager.default.createDirectory(at: first, withIntermediateDirectories: true)
        try Data("keep".utf8).write(to: first.appendingPathComponent("progress.json"))

        let staged = try NativeAccountFolderStaging.stage([first, missing], token: "t1")

        XCTAssertEqual(staged.count, 1)
        XCTAssertFalse(FileManager.default.fileExists(atPath: first.path))
        XCTAssertEqual(staged.first?.aside.lastPathComponent, "first.deleting-t1")
        XCTAssertEqual(try Data(contentsOf: staged[0].aside.appendingPathComponent("progress.json")), Data("keep".utf8))

        NativeAccountFolderStaging.remove(staged)
        XCTAssertFalse(FileManager.default.fileExists(atPath: staged[0].aside.path))
    }

    func testStagePutsEarlierFoldersBackWhenALaterMoveFails() throws {
        let root = try temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let first = root.appendingPathComponent("first", isDirectory: true)
        let second = root.appendingPathComponent("second", isDirectory: true)
        try FileManager.default.createDirectory(at: first, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: second, withIntermediateDirectories: true)
        try Data("account data".utf8).write(to: first.appendingPathComponent("progress.json"))
        // An existing target with the deterministic aside name makes the second move fail.
        try FileManager.default.createDirectory(at: second.appendingPathExtension("deleting-t2"), withIntermediateDirectories: true)

        XCTAssertThrowsError(try NativeAccountFolderStaging.stage([first, second], token: "t2"))

        XCTAssertTrue(FileManager.default.fileExists(atPath: first.appendingPathComponent("progress.json").path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: first.appendingPathExtension("deleting-t2").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: second.path))
    }
}
