import XCTest
@testable import VEKAIDNative

final class NativePublicPlaybookCopyTests: XCTestCase {
    func testPlaybookInterfaceCoversSixteenLocalesAndDisclosesOriginalLanguage() {
        let locales = NativeShellLocale.supported
        XCTAssertEqual(NativePublicPlaybookCopy.supported, Set(locales))
        for field in NativePublicPlaybookCopy.Field.allCases {
            let translations = locales.map { NativePublicPlaybookCopy.text(field, $0) }
            XCTAssertTrue(translations.allSatisfy { !$0.isEmpty })
        }
        XCTAssertEqual(NativePublicPlaybookCopy.text(.search, "zh-Hans"), "搜索章节")
        XCTAssertTrue(NativePublicPlaybookCopy.text(.disclosure, "zh-Hans").contains("法语原文"))
        XCTAssertTrue(NativePublicPlaybookCopy.text(.disclosure, "ar").contains("الفرنسية"))
    }

    func testPaletteFindsTheSamePublicRouteInChineseAndByItsLegacyName() {
        let locale = NativeShellLocale.resolve("zh-Hans", systemIdentifier: "en_US")
        XCTAssertEqual(NativeCommand.playbook.title(locale), "离线公开指南")
        XCTAssertTrue(NativeCommand.results("公开指南", language: locale).contains(.playbook))
        XCTAssertTrue(NativeCommand.results("engineering playbook", language: locale).contains(.playbook))
    }
}

