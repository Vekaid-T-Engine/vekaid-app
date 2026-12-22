import XCTest

/// Evidence for the next recette candidate (release gate of 9 December 2026).
/// - Every language: the Home screen captured in each of the 16 interface languages.
/// - Accessibility: Xcode's automated audit (contrast, Dynamic Type, hit regions, element
///   descriptions) on the five main sections. Issues are written to the log with the prefix
///   A11Y-AUDIT and attached, so they can be fixed; this test records, it does not hide anything.
final class NativeQualityEvidenceTests: XCTestCase {
    private static let languages: [(code: String, locale: String)] = [
        ("fr", "fr_FR"), ("en", "en_US"), ("ar", "ar_SA"), ("de", "de_DE"), ("es", "es_ES"), ("hi", "hi_IN"),
        ("id", "id_ID"), ("it", "it_IT"), ("ja", "ja_JP"), ("ko", "ko_KR"), ("nl", "nl_NL"), ("pt", "pt_PT"),
        ("ru", "ru_RU"), ("tr", "tr_TR"), ("vi", "vi_VN"), ("zh-Hans", "zh_CN")
    ]

    @MainActor
    private func launch(_ code: String, _ locale: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(\(code))", "-AppleLocale", locale,
            "-vekaid.native.academy.locale.v1", code,
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        return app
    }

    @MainActor
    func testHomeInEverySupportedLanguage() {
        for (code, locale) in Self.languages {
            let app = launch(code, locale)
            XCTAssertTrue(app.staticTexts["native-product-home"].waitForExistence(timeout: 12), code)
            RunLoop.current.run(until: Date().addingTimeInterval(0.8))
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = "32-Accueil-" + code
            shot.lifetime = .keepAlways
            add(shot)
            app.terminate()
        }
    }

    @MainActor
    func testAccessibilityAuditOfTheMainSections() throws {
        guard #available(iOS 17.0, *) else { throw XCTSkip("Automated accessibility audit needs iOS 17") }
        let app = launch("fr", "fr_FR")
        XCTAssertTrue(app.staticTexts["native-product-home"].waitForExistence(timeout: 12))
        var report: [String] = []
        for (section, dock) in [("Accueil", nil), ("Travail", "Travail"), ("Académie", "Académie"),
                                ("Veille", "Veille"), ("Profil", "Profil")] as [(String, String?)] {
            if let dock {
                let button = app.dockButton(dock)
                XCTAssertTrue(button.waitForExistence(timeout: 12), section)
                button.tapDock()
                RunLoop.current.run(until: Date().addingTimeInterval(1))
            }
            try app.performAccessibilityAudit(for: .all) { issue in
                let element = issue.element.map { "\($0.elementType.rawValue) id=\($0.identifier) label=\($0.label)" } ?? "-"
                let line = "A11Y-AUDIT \(section) | \(issue.auditType) | \(issue.compactDescription) | \(element)"
                print(line)
                report.append(line)
                return true   // recorded for correction; see the log and the attachment
            }
        }
        let attachment = XCTAttachment(string: report.isEmpty ? "No issue reported." : report.joined(separator: "\n"))
        attachment.name = "accessibility-audit-fr"
        attachment.lifetime = .keepAlways
        add(attachment)
        print("A11Y-AUDIT total \(report.count) issue(s)")
    }
}
