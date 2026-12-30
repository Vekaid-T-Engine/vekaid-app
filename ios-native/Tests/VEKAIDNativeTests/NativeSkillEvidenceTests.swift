import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeSkillEvidenceTests: XCTestCase {
    let timestamp = Date(timeIntervalSince1970: 1_790_000_000)

    func testRealV23FieldsAndAllSkillAndTypeValues() throws {
        let expected = ["Git", "JavaScript", "Sécurité", "DevOps", "Linux", "Réseaux", "Python",
                        "Active Directory", "Docker", "Cloud"]
        XCTAssertEqual(NativeSkill.allCases.map(\.rawValue), expected)
        let web = Data(#"{"format":"vekaid.backup.v23","version":"23.50.1","schemaVersion":2,"skills":[{"id":"1790000000000-0.123","skill":"Réseaux","source":"Git / PR","proof":"Test de connectivité","ref":"https://example.com/pull/42","createdAt":"2026-12-03T11:00:00.001Z"}],"tickets":[]}"#.utf8)
        let plan = try NativeEvidenceRegister.importWeb(web, current: [])
        let item = try XCTUnwrap(plan.additions.first)
        XCTAssertEqual(item.skill, .networks)
        XCTAssertEqual(item.source, .pullRequest)
        XCTAssertEqual(item.proof, "Test de connectivité")
        XCTAssertEqual(item.ref, "https://example.com/pull/42")
        XCTAssertEqual(try plan.apply(to: []), [item])
        let repeated = try NativeEvidenceRegister.importWeb(web, current: [item])
        XCTAssertTrue(repeated.additions.isEmpty)
        XCTAssertEqual(repeated.kept, 1)
    }

    func testConflictAndStalePreviewNeverReplaceLocalData() throws {
        let id = UUID()
        let local = try NativeEvidenceRegister.make(skill: .git, kind: .test, proof: "local", reference: "", at: timestamp, id: id)
        let incoming = try NativeEvidenceRegister.make(skill: .git, kind: .test, proof: "ancien export", reference: "", at: timestamp, id: id)
        let plan = try NativeEvidenceRegister.importWeb(backup([incoming]), current: [local])
        XCTAssertEqual(try plan.apply(to: [local]), [local])
        XCTAssertThrowsError(try plan.apply(to: [incoming])) {
            XCTAssertEqual($0 as? NativeEvidenceRegister.Failure, .changed)
        }
    }

    func testPersistentProtectedStoreRoundTripAndInvalidSave() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = NativeEvidenceStore(path: directory.appendingPathComponent("evidence.json"))
        XCTAssertEqual(try store.load(), [])
        let proof = try NativeEvidenceRegister.make(skill: .python, kind: .project, proof: "  Rapport 🧪  ",
                                                    reference: " v1 ", at: timestamp)
        XCTAssertEqual(proof.proof, "Rapport 🧪")
        XCTAssertEqual(proof.ref, "v1")
        try store.save([proof])
        XCTAssertThrowsError(try store.save([proof, proof]))
        XCTAssertEqual(try store.load(), [proof])
    }

    func testMalformedDuplicatesAndOversizedInputFailClosed() throws {
        XCTAssertThrowsError(try NativeEvidenceRegister.make(skill: .linux, kind: .lab, proof: "\n ", reference: ""))
        XCTAssertThrowsError(try NativeEvidenceRegister.make(skill: .linux, kind: .lab, proof: "A",
                                                             reference: String(repeating: "A", count: 1001)))
        XCTAssertThrowsError(try NativeEvidenceRegister.importWeb(Data(repeating: 0, count: 5_000_001), current: []))
        let proof = try NativeEvidenceRegister.make(skill: .linux, kind: .lab, proof: "A", reference: "")
        XCTAssertThrowsError(try NativeEvidenceRegister.importWeb(backup([proof, proof]), current: []))
        XCTAssertThrowsError(try NativeEvidenceRegister.importWeb(backup([proof], schema: 3), current: []))
    }

    private func backup(_ items: [NativeSkillEvidence], schema: Int = 2) throws -> Data {
        try JSONSerialization.data(withJSONObject: [
            "format": "vekaid.backup.v23", "version": "23.50.1", "schemaVersion": schema,
            "skills": try JSONSerialization.jsonObject(with: JSONEncoder().encode(items))
        ])
    }
}

extension NativeSkillEvidenceTests {
    func testNativeBackupRestoresWithoutChangingLocalRecordsAndIsReplaySafe() throws {
        let id = UUID()
        let current = try NativeEvidenceRegister.make(skill: .git, kind: .test, proof: "local", reference: "", at: timestamp, id: id)
        let conflict = try NativeEvidenceRegister.make(skill: .git, kind: .test, proof: "conflict", reference: "", at: timestamp, id: id)
        let novel = try NativeEvidenceRegister.make(skill: .linux, kind: .lab, proof: "preuve 🧪", reference: "ref", at: timestamp)
        let bytes = try NativeEvidenceRegister.exportBackup([conflict, novel])
        XCTAssertThrowsError(try NativeEvidenceRegister.importWeb(bytes, current: []), "Distinct native format")

        let plan = try NativeEvidenceRegister.importBackup(bytes, current: [current])
        XCTAssertEqual(plan.kept, 1)
        let merged = try plan.apply(to: [current])
        XCTAssertEqual(merged, [current, novel])
        XCTAssertThrowsError(try plan.apply(to: [conflict]))

        let replay = try NativeEvidenceRegister.importBackup(bytes, current: merged)
        XCTAssertEqual(replay.additions, [])
        XCTAssertEqual(replay.kept, 2)
        XCTAssertEqual(try replay.apply(to: merged), merged)
    }

    func testNativeBackupRejectsUnknownSchemaAndAllowsEmptyExport() throws {
        let bytes = try NativeEvidenceRegister.exportBackup([])
        let plan = try NativeEvidenceRegister.importBackup(bytes, current: [])
        XCTAssertEqual(try plan.apply(to: []), [])
        let invalid = Data(#"{"format":"vekaid.skills-evidence.backup","schemaVersion":2,"skills":[]}"#.utf8)
        XCTAssertThrowsError(try NativeEvidenceRegister.importBackup(invalid, current: []))
        let fakeWeb = Data(#"{"format":"vekaid.backup.v23","schemaVersion":2,"skills":[]}"#.utf8)
        XCTAssertThrowsError(try NativeEvidenceRegister.importBackup(fakeWeb, current: []))
    }
}

extension NativeSkillEvidenceTests {
    func testBackupControlsAreLocalizedAndDisclosePlaintext() {
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(NativeEvidenceBackupCopy.isComplete(locale), locale)
        }
        XCTAssertTrue(NativeEvidenceBackupCopy.text(.warning, "fr").contains("sans chiffrement"))
        XCTAssertTrue(NativeEvidenceBackupCopy.text(.warning, "zh-Hans").contains("未加密"))
    }
    func testPortfolioOmitsPrivateMissionReferenceButKeepsPublicReference() throws {
        let missionID = UUID()
        let linked = try NativeEvidenceRegister.make(skill: .git, kind: .project, proof: "Actual outcome",
                                                       reference: "vekaid-mission:" + missionID.uuidString)
        let normal = try NativeEvidenceRegister.make(skill: .git, kind: .project, proof: "Actual outcome",
                                                       reference: "https://example.com/public")
        XCTAssertEqual(NativePortfolioExport.shareReference(linked), "")
        XCTAssertEqual(NativePortfolioExport.shareReference(normal), "https://example.com/public")
        let data = try NativeEvidenceRegister.exportBackup([linked])
        let preview = try NativeEvidenceRegister.importBackup(data, current: [])
        XCTAssertEqual(preview.additions, [linked])
    }

    func testPortfolioExportNeverLeaksInternalOrLocalReferences() throws {
        let blocked = [
            "vekaid-audit:42", "vekaid-mission:" + UUID().uuidString, "vekaid-lesson:42",
            "file:///private/tmp/evidence.json", "/Users/example/Library/evidence",
            "C:\\Users\\example\\evidence.json", "http://localhost:8080/report",
            "http://127.0.0.1/report", "https://192.168.1.8/private",
            "http://[fd00::1]/private", "https://workstation.example.ts.net/private", "http://intranet/report",
            "https://user:secret@example.com/public",
        ]
        var blockedItems: [NativeSkillEvidence] = []
        for reference in blocked {
            let item = try NativeEvidenceRegister.make(skill: .git, kind: .project, proof: "Actual outcome",
                                                       reference: reference)
            XCTAssertEqual(NativePortfolioExport.shareReference(item), "", reference)
            blockedItems.append(item)
        }
        let publicItem = try NativeEvidenceRegister.make(skill: .git, kind: .project, proof: "Actual outcome",
                                                         reference: "https://example.com/public")
        let language = NativeShellLocale.resolve("en", systemIdentifier: "en")
        let html = try XCTUnwrap(String(data: NativePortfolioExport.html([publicItem] + blockedItems, language: language), encoding: .utf8))
        XCTAssertTrue(html.contains("https://example.com/public"))
        for reference in blocked {
            XCTAssertFalse(html.contains(reference), reference)
        }
    }

}


extension NativeSkillEvidenceTests {
    func testCVContainsOnlyDeclaredFieldsAndEscapesHTML() throws {
        var cv = NativeCVProfile()
        XCTAssertFalse(cv.valid)
        cv.name = "Test & <name>"
        cv.role = "IT"
        cv.summary = "<script>alert(1)</script>"
        XCTAssertTrue(cv.valid)
        let language = NativeShellLocale.resolve("en", systemIdentifier: "en")
        let html = try XCTUnwrap(String(data: NativePortfolioExport.html([], language: language, cv: cv), encoding: .utf8))
        XCTAssertTrue(html.contains("Test &amp; &lt;name&gt;"))
        XCTAssertTrue(html.contains("&lt;script&gt;"))
        XCTAssertFalse(html.contains("<script>"))
        XCTAssertFalse(html.contains("Work experience"))
        XCTAssertEqual(try JSONDecoder().decode(NativeCVProfile.self, from: JSONEncoder().encode(cv)), cv)
        cv.name = String(repeating: "x", count: 4_001)
        XCTAssertFalse(cv.valid)
        XCTAssertTrue(NativePortfolioExport.html([], language: language, cv: cv).isEmpty)
    }
}


extension NativeSkillEvidenceTests {
    func testLessonLinkedPracticeKeepsBackupAndOmitsInternalReferenceFromShare() throws {
        let item = try NativeEvidenceRegister.make(skill: .networks, kind: .lab, proof: "Verified local DNS test", reference: "vekaid-lesson:42")
        XCTAssertEqual(item.ref, "vekaid-lesson:42")
        XCTAssertEqual(NativePortfolioExport.shareReference(item), "")
        let data = try NativeEvidenceRegister.exportBackup([item])
        XCTAssertEqual(try NativeEvidenceRegister.importBackup(data, current: []).additions, [item])
    }
}
