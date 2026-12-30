import XCTest
@testable import VEKAIDNative

final class StudioNarrationSettingsTests: XCTestCase {
    func testRestorationAndInvalidValues() throws {
        let saved = StudioNarrationSettings(locale: "fr-FR", voice: "example", pitch: 1.05, rate: 0.48)
        XCTAssertEqual(StudioNarrationSettings.restore(try JSONEncoder().encode(saved)), saved)
        XCTAssertNil(StudioNarrationSettings.restore(Data()))
        for (pitch, rate) in [(0.7, 0.5), (1.3, 0.5), (1.0, 0.2), (1.0, 0.8)] {
            let invalid = StudioNarrationSettings(locale: "", voice: "", pitch: pitch, rate: rate)
            XCTAssertNil(StudioNarrationSettings.restore(try JSONEncoder().encode(invalid)))
        }
    }
}
