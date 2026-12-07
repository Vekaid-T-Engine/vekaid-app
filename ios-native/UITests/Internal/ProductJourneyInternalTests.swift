import XCTest

/// Journeys of the internal app (com.vekaid.app.internal): the owner space and its data.
/// Moved verbatim from ProductJourneyTests.swift when the commercial app stopped bundling
/// the owner-space data (ios-native/BUILD-VARIANTS.md). Assertions unchanged.
final class ProductJourneyInternalTests: XCTestCase {
    @MainActor
    func testNativeGlobalSearchOpensSecurityAndCertificationCenter() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.internalSpace.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let hero = app.buttons["native-hero-search"]
        waitFor(hero)
        hero.tap()
        let query = app.textFields["native-command-query"]
        waitFor(query)
        query.tap()
        query.typeWhenFocused("securite")
        let security = app.buttons["native-command-security"]
        waitFor(security)
        security.tap()
        waitFor(app.navigationBars["Centre de sécurité"])
        waitFor(app.staticTexts["OWASP ZAP"])

        openTab("Accueil", in: app)
        waitFor(hero)
        hero.tap()
        waitFor(query)
        query.tap()
        query.typeWhenFocused("certification center")
        let certifications = app.buttons["native-command-certifications"]
        waitFor(certifications)
        certifications.tap()
        waitFor(app.navigationBars["Certification Center"])
        let catalogSearch = app.textFields["academy-certification-search"]
        waitFor(catalogSearch)
        catalogSearch.tap()
        catalogSearch.typeWhenFocused("dp700")
        catalogSearch.typeWhenFocused("\n")
        waitFor(app.staticTexts["Microsoft Certified: Fabric Data Engineer Associate (DP-700)"])
    }

    @MainActor
    func testNativeGlobalSearchOpensActualGitHubView() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.internalSpace.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let search = app.buttons["native-hero-search"]
        waitFor(search)
        search.tap()
        let field = app.textFields["native-command-query"]
        waitFor(field)
        field.tap()
        field.typeWhenFocused("github")
        let result = app.buttons["native-command-github"]
        waitFor(result)
        result.tap()
        waitFor(app.navigationBars["GitHub"])
        capture(app, "06-GitHub-via-recherche")
        let directory = app.descendants(matching: .any)["github-open-offline-directory"].firstMatch
        waitFor(directory)
        directory.tap()
        waitFor(app.navigationBars["Registre"])
        let filter = app.descendants(matching: .any)["ecosystem-directory-filter"].firstMatch
        waitFor(filter)
        XCTAssertTrue(filter.label.contains("Type de référence"))
        waitFor(app.searchFields.firstMatch)
        waitFor(app.descendants(matching: .any)["ecosystem-directory-count"].firstMatch)
        XCTAssertFalse(app.staticTexts["Référentiel public hors ligne"].exists)
        waitFor(app.staticTexts["agent-registry"])
        capture(app, "21-Registre-GitHub-hors-ligne")
        filter.tap()
        let filesOnly = app.buttons["Entrées de documentation"].firstMatch
        waitFor(filesOnly)
        filesOnly.tap()
        XCTAssertTrue(filter.label.contains("Entrées de documentation"))
        XCTAssertFalse(app.staticTexts["agent-registry"].exists)

        let directorySearch = app.searchFields.firstMatch
        waitFor(directorySearch)
        directorySearch.tap()
        directorySearch.typeWhenFocused("CORE.md")
        directorySearch.typeWhenFocused("\n")
        waitFor(app.staticTexts["Vekaid CORE"])
        waitFor(app.staticTexts["codex/vekaid-core-prototype / vekaid-runtime/CORE.md"])
        XCTAssertFalse(app.staticTexts["agent-registry"].exists)
        let cancelSearch = app.buttons["Annuler"].firstMatch
        if cancelSearch.exists && cancelSearch.isHittable { cancelSearch.tap() }
        app.navigationBars["Registre"].buttons.firstMatch.tap()
        waitFor(app.navigationBars["GitHub"])
        let account = app.descendants(matching: .any)["github-snapshot-account"].firstMatch
        waitFor(account)
        account.tap()
        waitFor(app.descendants(matching: .any)["github-auth-no-config"].firstMatch)
    }

    @MainActor
    func testIntelligenceOpensManualAvailabilityWithoutClaimingLiveQuota() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.internalSpace.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("Veille", in: app)
        let route = app.descendants(matching: .any)["intelligence-route-availability"].firstMatch
        app.reveal(route, attempts: 2)
        waitFor(route)
        route.tap()
        waitFor(app.navigationBars["Disponibilité IA"])
        waitFor(app.buttons["manual-availability-import"])
        waitFor(app.staticTexts["Aucun rapport chargé."])
    }

    @MainActor
    func testIntelligenceOpensReadOnlyClaudeObservations() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.internalSpace.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("Veille", in: app)
        let route = app.descendants(matching: .any)["intelligence-route-claude"].firstMatch
        app.reveal(route, attempts: 2)
        waitFor(route)
        route.tap()
        waitFor(app.navigationBars["Sessions Claude"])
        waitFor(app.buttons["claude-observations-import"])
        waitFor(app.staticTexts["Aucun rapport importé."])
        capture(app, "12-Sessions-Claude")
    }

    @MainActor
    func testWorkOpensStudioAndReleaseChecklist() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("Travail", in: app)
        let studio = app.descendants(matching: .any)["native-work-studio-open"].firstMatch
        waitFor(studio)
        XCTAssertTrue(studio.isHittable, "Studio est disponible avant de parcourir les missions.")
        XCTAssertTrue(app.descendants(matching: .any)["native-work-release-open"].firstMatch.isHittable)
        studio.tap()
        let imageStudio = app.staticTexts["Image Studio"]
        waitFor(imageStudio)
        imageStudio.tap()
        let ecosystem = app.navigationBars["Écosystème"]
        waitFor(ecosystem)
        waitFor(app.staticTexts["Image Studio"])
        ecosystem.buttons["Studio"].tap()
        let release = app.staticTexts["Release & Discover"]
        waitFor(release)
        release.tap()
        waitFor(app.navigationBars["Release & Discover"])
        let importer = app.buttons["Importer la checklist du Web"]
        waitFor(importer)
        XCTAssertTrue(importer.isEnabled, "Le stockage local doit être prêt")
        // SwiftUI does not expose this section's header as a StaticText on iOS 18.5.
        // Assert a real checklist control from the accessibility tree instead.
        let build = app.switches["release-check-build"]
        waitFor(build)
        XCTAssertTrue(build.isHittable)
        capture(app, "09-Release-et-Decouverte")
    }

    @MainActor
    private func openLiveFromIntelligence(_ app: XCUIApplication) {
        let live = app.descendants(matching: .any)["intelligence-route-live"].firstMatch
        waitFor(live)
        XCTAssertTrue(live.isHittable)
        live.tap()
    }

    @MainActor
    private func openTab(_ title: String, in app: XCUIApplication) {
        let item = app.dockButton(title)
        waitFor(item)
        item.tapDock()
    }

    @MainActor
    private func waitFor(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 12), "Élément attendu absent : \(element)", file: file, line: line)
    }

    @MainActor
    private func capture(_ app: XCUIApplication, _ name: String) {
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }
}
