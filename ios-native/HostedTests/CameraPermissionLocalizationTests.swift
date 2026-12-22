import Foundation
import XCTest

final class CameraPermissionLocalizationTests: XCTestCase {
    func testAppBundlesPairingCameraPurposeInEverySupportedSystemLanguage() throws {
        let locales = ["fr", "en", "ar", "de", "es", "hi", "id", "it",
                       "ja", "ko", "nl", "pt", "ru", "tr", "vi", "zh-Hans"]
        let bundle = Bundle.main
        XCTAssertEqual(bundle.bundleIdentifier, "com.vekaid.app")
        let cameraKey = "NSCameraUsageDescription"
        let resources = try XCTUnwrap(bundle.resourceURL)
        var distinct = Set<String>()
        for locale in locales {
            let strings = resources.appendingPathComponent("\(locale).lproj", isDirectory: true)
                .appendingPathComponent("InfoPlist.strings")
            let bytes = try Data(contentsOf: strings)
            let raw = try PropertyListSerialization.propertyList(from: bytes, options: [], format: nil)
            let copy = try XCTUnwrap((raw as? [String: String])?[cameraKey], locale)
            XCTAssertTrue(copy.contains("VEKAID"), locale)
            XCTAssertFalse(copy.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, locale)
            XCTAssertTrue(distinct.insert(copy).inserted, locale)
        }
        let fallback = try XCTUnwrap(bundle.infoDictionary?[cameraKey] as? String)
        XCTAssertTrue(fallback.contains("invitation QR code"))
    }
}
