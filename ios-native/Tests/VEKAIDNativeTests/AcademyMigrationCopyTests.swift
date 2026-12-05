import XCTest
@testable import VEKAIDNative

final class AcademyMigrationCopyTests: XCTestCase {
    func testEveryShellLanguageExplainsAdditiveImportAndProtectsSource() {
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(AcademyMigrationCopy.complete(locale), locale)
            let keys = AcademyMigrationCopy.Key.allCases
            let labels = keys.map { AcademyMigrationCopy.text($0, locale: locale) }
            XCTAssertEqual(Set(labels).count, labels.count, locale)
            if locale != "en" {
                XCTAssertNotEqual(AcademyMigrationCopy.text(.instructions, locale: locale),
                                  AcademyMigrationCopy.text(.instructions, locale: "en"), locale)
            }
        }
        XCTAssertEqual(AcademyMigrationCopy.text(.importProgress, locale: "zh-Hans"), "导入学习进度")
        XCTAssertTrue(AcademyMigrationCopy.text(.privacy, locale: "ar").contains("لا يُرسل"))
    }
}
