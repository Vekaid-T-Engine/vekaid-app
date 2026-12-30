import XCTest
@testable import VEKAIDNative

final class NativeApplicationPrepTests: XCTestCase {
    func testDraftEncodesIncompleteAnswersWithoutApproval() throws {
        let draft = ApplicationDraft(role: "Support", employer: "", arguments: ["abc": ApplicationArgument()])
        try draft.validate()
        let data = try JSONEncoder().encode(draft)
        XCTAssertEqual(try JSONDecoder().decode(ApplicationDraft.self, from: data), draft)
        XCTAssertFalse(String(decoding: data, as: UTF8.self).contains("approved"))
        XCTAssertThrowsError(try ApplicationDraft(role: "", employer: "", arguments: [:]).validate())
    }

    func testOnlySelectedCompleteArgumentsAreIncluded() {
        let values = ["one": ApplicationArgument(requirement: "Linux", response: "Lab"),
                      "private": ApplicationArgument(requirement: "Other", response: "Excluded")]
        XCTAssertEqual(ApplicationArgument.report(role: " Support ", employer: "", orderedIDs: ["one"], arguments: values), "Support\n\nLinux\nLab")
        XCTAssertNil(ApplicationArgument.report(role: "Support", employer: "", orderedIDs: ["one", "missing"], arguments: values))
        XCTAssertNil(ApplicationArgument.report(role: " ", employer: "", orderedIDs: ["one"], arguments: values))
        XCTAssertFalse(ApplicationArgument(requirement: "Linux", response: "  ").complete)
    }

    func testDraftRecoversArgumentsWhoseProofDisappearedWithoutSharingThem() {
        let orphan = ApplicationArgument(requirement: "Linux", response: "Lab result")
        let draft = ApplicationDraft(role: "Support", employer: "Example",
                                     arguments: ["kept": ApplicationArgument(requirement: "Git", response: "Repo"),
                                                 "missing-proof": orphan])
        let recovered = draft.unlinkedArguments(entryIDs: ["kept"])
        XCTAssertEqual(recovered.map(\.id), ["missing-proof"])
        XCTAssertEqual(recovered.first?.value, orphan)
        let report = ApplicationArgument.report(role: draft.role, employer: draft.employer,
                                                orderedIDs: ["kept"], arguments: draft.arguments)
        XCTAssertNotNil(report)
        XCTAssertFalse(report?.contains("Lab result") ?? true)
        let sameVisible = ApplicationDraft(role: "Support", employer: "Example",
                                           arguments: ["kept": ApplicationArgument(requirement: "Git", response: "Repo")])
        XCTAssertTrue(draft.sameVisibleContent(as: sameVisible, entryIDs: ["kept"]))
        let changed = ApplicationDraft(role: "Support", employer: "Example",
                                       arguments: ["kept": ApplicationArgument(requirement: "Git", response: "Other")])
        XCTAssertFalse(draft.sameVisibleContent(as: changed, entryIDs: ["kept"]))
    }

    func testNewerDraftOnDiskIsNeverOverwrittenSilently() throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("vekaid-application-test-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("application-draft-v1.json")
        let opened = ApplicationDraft(role: "Support", employer: "",
                                      arguments: ["one": ApplicationArgument(requirement: "Linux", response: "Old")])
        let newer = ApplicationDraft(role: "Support", employer: "Newer",
                                     arguments: ["one": ApplicationArgument(requirement: "Linux", response: "Recent")])
        XCTAssertNil(try ApplicationDraft.read(from: url))
        XCTAssertTrue(try opened.save(replacing: nil, at: url))
        XCTAssertEqual(try ApplicationDraft.read(from: url), opened)
        XCTAssertTrue(try newer.save(replacing: opened, at: url))
        XCTAssertFalse(try opened.save(replacing: opened, at: url))
        XCTAssertEqual(try ApplicationDraft.read(from: url), newer)
        XCTAssertTrue(try newer.save(replacing: newer, at: url))
    }
}
