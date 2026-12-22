import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeMissionEditorCopyTests: XCTestCase {
    func testEverySupportedLocaleDefinesEveryString() {
        let locales = NativeShellLocale.supported
        XCTAssertEqual(locales.count, 16)
        for id in locales {
            XCTAssertTrue(NativeMissionEditorCopy.complete(id), id)
            let language = NativeShellLocale.resolve(id, systemIdentifier: id)
            let copy = NativeMissionEditorCopy(language)
            for key in NativeMissionEditorCopy.Key.allCases {
                let value = copy.text(key)
                XCTAssertFalse(value.isEmpty, id)
                XCTAssertFalse(value.contains("{title}"), id)
                XCTAssertFalse(value.contains("{note}"), id)
            }
        }
        XCTAssertFalse(NativeMissionEditorCopy.complete("xx"))
    }

    func testArabicLabelsAndIsolatedNumbersRespectRTL() {
        let language = NativeShellLocale.resolve("ar", systemIdentifier: "en")
        let copy = NativeMissionEditorCopy(language)
        XCTAssertTrue(language.isRightToLeft)
        XCTAssertEqual(copy.text(.details), "تفاصيل المهمة")
        XCTAssertEqual(copy.text(.save), "حفظ")
        let limit = copy.text(.limits)
        XCTAssertEqual(limit.filter { $0 == "\u{2068}" }.count, 2)
        XCTAssertEqual(limit.filter { $0 == "\u{2069}" }.count, 2)
        XCTAssertFalse(limit.contains("Title"))
    }

    func testSimplifiedChinesePromptsDoNotFallBack() {
        let language = NativeShellLocale.resolve("zh-Hans", systemIdentifier: "en")
        let copy = NativeMissionEditorCopy(language)
        XCTAssertEqual(copy.text(.outcomePrompt), "可观察的成果")
        XCTAssertEqual(copy.text(.save), "保存")
    }
}
