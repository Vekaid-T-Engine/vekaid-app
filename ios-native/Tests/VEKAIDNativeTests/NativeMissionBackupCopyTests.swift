import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeMissionBackupCopyTests: XCTestCase {
    func testEveryLocaleHasEveryBackupAndSafetyMessage() {
        let locales = NativeShellLocale.supported
        XCTAssertEqual(locales.count, 16)
        XCTAssertEqual(NativeMissionBackupCopy.Key.allCases.count, 18)
        for id in locales {
            XCTAssertTrue(NativeMissionBackupCopy.complete(id), id)
            let language = NativeShellLocale.resolve(id, systemIdentifier: id)
            let copy = NativeMissionBackupCopy(language)
            for key in NativeMissionBackupCopy.Key.allCases {
                XCTAssertFalse(copy.text(key).isEmpty, id)
            }
        }
        XCTAssertFalse(NativeMissionBackupCopy.complete("xx"))
    }

    func testSelectedLanguageControlsSafetyCopyAndRTLCounts() {
        let arabic = NativeMissionBackupCopy(.resolve("ar", systemIdentifier: "en"))
        let chinese = NativeMissionBackupCopy(.resolve("zh-Hans", systemIdentifier: "en"))
        XCTAssertEqual(arabic.text(.choose), "اختيار ملف JSON")
        XCTAssertTrue(arabic.text(.backupHint).contains("مكانًا خاصًا"))
        XCTAssertTrue(chinese.text(.backupHint).contains("私密位置"))
        XCTAssertEqual(chinese.text(.cancel), "取消导入")
        XCTAssertEqual(arabic.count(3514).first, "\u{2068}")
        XCTAssertEqual(arabic.count(3514).last, "\u{2069}")
        XCTAssertTrue(NativeMissionBackupCopy(.resolve("fr", systemIdentifier: "en")).text(.importHint).contains("missions Atlas"))
    }
}
