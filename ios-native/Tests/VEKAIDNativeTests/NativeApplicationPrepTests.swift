import XCTest
@testable import VEKAIDNative

final class NativeApplicationPrepTests: XCTestCase {
    func testOnlySelectedCompleteArgumentsAreIncluded() {
        let values = ["one": ApplicationArgument(requirement: "Linux", response: "Lab"),
                      "private": ApplicationArgument(requirement: "Other", response: "Excluded")]
        XCTAssertEqual(ApplicationArgument.report(role: " Support ", employer: "", orderedIDs: ["one"], arguments: values), "Support\n\nLinux\nLab")
        XCTAssertNil(ApplicationArgument.report(role: "Support", employer: "", orderedIDs: ["one", "missing"], arguments: values))
        XCTAssertNil(ApplicationArgument.report(role: " ", employer: "", orderedIDs: ["one"], arguments: values))
        XCTAssertFalse(ApplicationArgument(requirement: "Linux", response: "  ").complete)
    }
}
