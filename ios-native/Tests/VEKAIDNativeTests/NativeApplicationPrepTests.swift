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
}
