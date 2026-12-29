import XCTest
@testable import VEKAIDNative

final class NativeInterviewBankTests: XCTestCase {
    func testBilingualScenariosAndLegacyDraftPositions() {
        for fr in [true, false] {
            let general = NativeInterviewBank.prompts(profile: nil, fr: fr)
            XCTAssertEqual(general.count, 7)
            var scenarios = Set<String>()
            for role in NativeLearnerProfile.allCases {
                let questions = NativeInterviewBank.prompts(profile: role, fr: fr)
                XCTAssertEqual(questions.count, 7)
                XCTAssertEqual(Set(questions).count, 7)
                for offset in [0, 2, 3] {
                    XCTAssertEqual(questions.dropFirst(offset).first, general.dropFirst(offset).first)
                }
                scenarios.formUnion(questions.dropFirst(4))
            }
            XCTAssertEqual(scenarios.count, 18)
        }
    }
}
