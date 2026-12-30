import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeWorkspaceTests: XCTestCase {
    private func entry(_ id: String, _ body: String = "") -> NativeWorkspace.Entry {
        .init(id: id, date: "2026-11-30T12:31:45.123Z", title: "Mise à jour", body: body)
    }

    func testRealV21ExportShapeAndConflictPreviewAreNonDestructive() throws {
        let web = Data(#"{"version":21,"data":{"notes":[{"id":"abc","date":"2026-11-30T12:31:45.123Z","title":"Mise à jour","body":"Texte web"}],"studio":[],"audit":[]}}"#.utf8)
        let imported = try NativeWorkspace.decode(web)
        XCTAssertEqual(imported[.notes].first?.body, "Texte web")
        var local = NativeWorkspace.Snapshot()
        local[.notes] = [entry("abc", "Texte natif")]
        let preview = try NativeWorkspace.merge(local: local, incoming: imported)
        XCTAssertEqual(preview.conflicts, 1)
        XCTAssertEqual(preview.added, 0)
        XCTAssertEqual(preview.snapshot, local)
    }

    func testMergeReplayIsIdempotentAndAllGroupsPreserved() throws {
        var incoming = NativeWorkspace.Snapshot()
        incoming[.notes] = [entry("note", "<b>local</b>")]
        incoming[.audit] = [entry("audit")]
        let first = try NativeWorkspace.merge(local: .init(), incoming: incoming)
        let replay = try NativeWorkspace.merge(local: first.snapshot, incoming: incoming)
        XCTAssertEqual(first.added, 2)
        XCTAssertEqual(replay.added, 0)
        XCTAssertEqual(replay.unchanged, 2)
        XCTAssertEqual(replay.snapshot, incoming)
        XCTAssertEqual(try NativeWorkspace.decode(NativeWorkspace.encode(incoming)), incoming)
    }

    func testSyntheticWorkspaceImportNeverDuplicatesAcrossGroupsOrReplays() throws {
        var local = NativeWorkspace.Snapshot()
        var incoming = NativeWorkspace.Snapshot()
        for group in NativeWorkspace.Group.allCases {
            let prefix = group.rawValue
            local[group] = (0..<10).map { entry("\(prefix)-local-\($0)", "local") }
            incoming[group] = (0..<10).map { entry("\(prefix)-local-\($0)", "changed") }
                + (10..<25).map { entry("\(prefix)-new-\($0)", "new") }
        }
        let preview = try NativeWorkspace.merge(local: local, incoming: incoming)
        XCTAssertEqual(preview.added, 45)
        XCTAssertEqual(preview.conflicts, 30)
        let merged = preview.snapshot
        for group in NativeWorkspace.Group.allCases {
            XCTAssertEqual(merged[group].count, 25)
            XCTAssertEqual(Set(merged[group].map(\.id)).count, 25)
            XCTAssertEqual(Array(merged[group].prefix(10)), local[group])
        }
        let replay = try NativeWorkspace.merge(local: merged, incoming: incoming)
        XCTAssertEqual(replay.added, 0)
        XCTAssertEqual(replay.conflicts, 30)
        XCTAssertEqual(replay.snapshot, merged)
    }

    func testRestorePreservesOriginalIdentityAndRejectsConflictingEntry() throws {
        var original = NativeWorkspace.Snapshot()
        let target = entry("restore", "original")
        original[.notes] = [entry("first"), target, entry("last")]
        let removed = try NativeWorkspace.removing(original, group: .notes, expected: target)
        XCTAssertEqual(try NativeWorkspace.restoring(removed, group: .notes, entry: target, index: 1), original)
        XCTAssertThrowsError(try NativeWorkspace.restoring(original, group: .notes, entry: target, index: 1))
    }

    func testUnknownFieldsAndWrongVersionsAreRejected() {
        let cases = [
            #"{"version":20,"data":{"notes":[],"studio":[],"audit":[]}}"#,
            #"{"version":"21","data":{"notes":[],"studio":[],"audit":[]}}"#,
            #"{"version":true,"data":{"notes":[],"studio":[],"audit":[]}}"#,
            #"{"version":21,"data":{"notes":[],"studio":[],"audit":[],"auth":[]}}"#,
            #"{"version":21,"data":{"notes":[{"id":"a","date":"2026-11-30T12:31:45.123Z","title":"a","body":"","token":"not accepted"}],"studio":[],"audit":[]}}"#
        ]
        for value in cases { XCTAssertThrowsError(try NativeWorkspace.decode(Data(value.utf8))) }
    }

    func testLimitDuplicateAndOversizedInputFailClosed() throws {
        XCTAssertThrowsError(try NativeWorkspace.decode(Data(repeating: 0x20, count: NativeWorkspace.maxBytes + 1)))
        var sample = NativeWorkspace.Snapshot()
        sample[.studio] = [entry("a"), entry("a", "Different")]
        XCTAssertThrowsError(try NativeWorkspace.encode(sample)) { error in
            XCTAssertEqual(error as? NativeWorkspace.Rejection, .duplicates)
        }
        sample[.studio] = (0...NativeWorkspace.groupLimit).map { entry("s\($0)") }
        XCTAssertThrowsError(try NativeWorkspace.encode(sample))
    }

    func testPersistenceRoundTripAndInvalidSaveNeverOverwrites() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = NativeWorkspaceStore(path: dir.appendingPathComponent("workspace.json"))
        XCTAssertEqual(try store.load().count, 0)
        var sample = NativeWorkspace.Snapshot()
        sample[.studio] = [entry("one")]
        try store.save(sample)
        var bad = sample
        bad[.studio] += [entry("one", "duplicate")]
        XCTAssertThrowsError(try store.save(bad))
        XCTAssertEqual(try store.load(), sample)
    }
    func testCreateEditAndRoundTripLocalWorkspaceAcrossAllGroups() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = NativeWorkspaceStore(path: dir.appendingPathComponent("workspace.json"))
        for group in NativeWorkspace.Group.allCases {
            let created = try NativeWorkspace.edited(store.load(), group: group, replacing: nil,
                                                    title: " Nouvelle note ", body: "Contenu local")
            try store.save(created)
            let initial = try XCTUnwrap(try store.load()[group].first)
            XCTAssertEqual(initial.title, "Nouvelle note")
            let edited = try NativeWorkspace.edited(store.load(), group: group, replacing: initial,
                                                   title: "Modifiée", body: "Mis à jour")
            try store.save(edited)
            let actual = try XCTUnwrap(try store.load()[group].first)
            XCTAssertEqual(actual.id, initial.id)
            XCTAssertEqual(actual.date, initial.date)
            XCTAssertEqual(actual.body, "Mis à jour")
            XCTAssertThrowsError(try NativeWorkspace.edited(store.load(), group: group, replacing: initial,
                                                            title: "Périmée", body: "")) {
                XCTAssertEqual($0 as? NativeWorkspace.Rejection, .changed)
            }
        }
        let snapshot = try store.load()
        XCTAssertEqual(snapshot.count, 3)
        XCTAssertThrowsError(try NativeWorkspace.edited(snapshot, group: .notes, replacing: nil, title: " ", body: ""))
        XCTAssertEqual(try store.load(), snapshot)
    }

}

extension NativeWorkspaceTests {
    func testDeletePersistsForExactlyOneEntryAndPreservesTheOtherGroups() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = NativeWorkspaceStore(path: dir.appendingPathComponent("workspace.json"))
        for group in NativeWorkspace.Group.allCases {
            var snapshot = NativeWorkspace.Snapshot()
            for item in NativeWorkspace.Group.allCases { snapshot[item] = [entry("shared"), entry("kept")] }
            try store.save(snapshot)
            let after = try NativeWorkspace.removing(store.load(), group: group, expected: entry("shared"))
            try store.save(after)
            snapshot[group] = [entry("kept")]
            XCTAssertEqual(try store.load(), snapshot, group.rawValue)
        }
    }

    func testDeleteRefusesStaleOrReplayedConfirmation() throws {
        var changed = NativeWorkspace.Snapshot()
        changed[.notes] = [entry("same", "Concurrent edit")]
        for stale in [entry("same"), entry("missing")] {
            XCTAssertThrowsError(try NativeWorkspace.removing(changed, group: .notes, expected: stale)) {
                XCTAssertEqual($0 as? NativeWorkspace.Rejection, .changed)
            }
        }
        let removed = try NativeWorkspace.removing(changed, group: .notes, expected: entry("same", "Concurrent edit"))
        XCTAssertThrowsError(try NativeWorkspace.removing(removed, group: .notes, expected: entry("same", "Concurrent edit"))) {
            XCTAssertEqual($0 as? NativeWorkspace.Rejection, .changed)
        }
        XCTAssertEqual(changed[.notes], [entry("same", "Concurrent edit")])
    }

    func testWorkspaceCopyCoversEverySupportedLanguage() {
        for code in NativeShellLocale.supported {
            XCTAssertTrue(NativeWorkspaceCopy.complete(code), code)
            let preview = NativeWorkspaceCopy.counts(.counts, code, [12, 3, 5])
            let imported = NativeWorkspaceCopy.counts(.imported, code, [12])
            XCTAssertEqual(preview.filter { $0 == "\u{2068}" }.count, 3, code)
            XCTAssertEqual(imported.filter { $0 == "\u{2068}" }.count, 1, code)
            XCTAssertEqual(preview.filter { $0 == "\u{2069}" }.count, 3, code)
            XCTAssertEqual(imported.filter { $0 == "\u{2069}" }.count, 1, code)
            XCTAssertFalse(preview.contains("%@") || imported.contains("%@"), code)
        }
    }

    func testWorkspaceChineseCopyAndArabicDirectionalIsolation() {
        XCTAssertEqual(NativeWorkspaceCopy.text(.importBackup, "zh-Hans"), "导入 Workspace 备份")
        XCTAssertEqual(NativeWorkspaceCopy.auditTitle("zh-Hans"), "安全日志")
        XCTAssertEqual(NativeWorkspaceCopy.text(.deleteEntry, "zh-Hans"), "删除条目")
        XCTAssertEqual(NativeWorkspaceCopy.text(.deleteEntry, "ar"), "حذف الإدخال")
        let ar = NativeWorkspaceCopy.counts(.counts, "ar", [12, 3, 5])
        let groups = ar.components(separatedBy: "\u{2068}").dropFirst().compactMap { $0.split(separator: "\u{2069}").first }
        XCTAssertEqual(groups.map { $0.compactMap(\.wholeNumberValue) }, [[1, 2], [3], [5]])
        XCTAssertEqual(NativeWorkspaceCopy.text(.save, "unknown"), "Save")
    }
    func testPersistentTrashRestoresExactEntryAcrossStoreInstances() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let path = dir.appendingPathComponent("workspace.json")
        let first = NativeWorkspaceStore(path: path)
        var initial = NativeWorkspace.Snapshot()
        initial[.notes] = [entry("keep"), entry("deleted", "original")]
        try first.save(initial)
        let updated = try first.moveToTrash(group: .notes, expected: initial[.notes][1])
        XCTAssertEqual(updated[.notes], [entry("keep")])
        let second = NativeWorkspaceStore(path: path)
        let record = try XCTUnwrap(second.trash(in: second.load()).first)
        XCTAssertEqual(record.entry, initial[.notes][1])
        XCTAssertEqual(try second.restoreTrash(record), initial)
        XCTAssertTrue(try second.trash(in: second.load()).isEmpty)
        XCTAssertThrowsError(try second.restoreTrash(record))
    }

    func testTrashConflictDoesNotOverwriteLiveEntryAndExplicitDiscardKeepsLiveData() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = NativeWorkspaceStore(path: dir.appendingPathComponent("workspace.json"))
        var initial = NativeWorkspace.Snapshot()
        initial[.notes] = [entry("same", "original")]
        try store.save(initial)
        _ = try store.moveToTrash(group: .notes, expected: initial[.notes][0])
        let record = try XCTUnwrap(store.trash(in: store.load()).first)
        initial[.notes] = [entry("same", "newer")]
        try store.save(initial)
        XCTAssertThrowsError(try store.restoreTrash(record))
        XCTAssertEqual(try store.load(), initial)
        try store.discardTrash(record)
        XCTAssertTrue(try store.trash(in: store.load()).isEmpty)
        XCTAssertEqual(try store.load(), initial)
    }
}
