import XCTest

/// Exercises the installed simulator app, not the underlying storage model.
final class ProductJourneyTests: XCTestCase {
    @MainActor
    func testNativeNavigationAndMissionSurvivesRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()

        waitFor(app.staticTexts["Contrôle des missions"])
        let workspaceLink = app.descendants(matching: .any)["native-home-open-workspace"].firstMatch
        let missionsButton = app.buttons["native-home-open-missions"]
        waitFor(workspaceLink)
        waitFor(missionsButton)
        XCTAssertTrue(workspaceLink.isHittable)
        XCTAssertTrue(missionsButton.isHittable)
        waitFor(app.descendants(matching: .any)["native-home-observed-sources"].firstMatch)
        waitFor(app.staticTexts.containing(
            NSPredicate(format: "label CONTAINS %@", "aucune activité en direct")
        ).firstMatch)
        capture(app, "01-Accueil")

        workspaceLink.tap()
        let workspace = app.navigationBars["Workspace"]
        waitFor(workspace)
        waitFor(app.descendants(matching: .any)["native-workspace-import"].firstMatch)
        let back = workspace.buttons.firstMatch
        waitFor(back)
        back.tap()
        waitFor(missionsButton)
        XCTAssertTrue(missionsButton.isHittable)
        missionsButton.tap()
        let field = app.textFields["Titre"]
        waitFor(field)
        let title = "Recette native " + String(UUID().uuidString.prefix(6))
        field.tap()
        field.typeText(title)
        let add = app.buttons["Ajouter"]
        waitFor(add)
        add.tap()
        let mission = app.staticTexts[title]
        if !mission.isHittable { app.swipeUp() }
        waitFor(mission)
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 4), "Le clavier se ferme après l’enregistrement.")
        mission.tap()
        let outcomeField = app.descendants(matching: .any)["native-mission-outcome"].firstMatch
        waitFor(outcomeField)
        outcomeField.tap()
        let outcome = "Verifier la publication " + String(UUID().uuidString.prefix(6))
        outcomeField.typeText(outcome)
        app.buttons["Enregistrer"].tap()
        let preview = app.staticTexts[outcome]
        if !preview.isHittable { app.swipeUp() }
        waitFor(preview)
        capture(app, "02-Travail")

        app.terminate()
        app.launch()
        openTab("Travail", in: app)
        if !app.staticTexts[title].isHittable { app.swipeUp() }
        waitFor(app.staticTexts[title])
        if !app.staticTexts[outcome].isHittable { app.swipeUp() }
        waitFor(app.staticTexts[outcome])

        openTab("Académie", in: app)
        waitFor(app.staticTexts["Parcours certifications"])
        capture(app, "03-Academie")

        openTab("Veille", in: app)
        openLiveFromIntelligence(app)
        waitFor(app.secureTextFields["Lien d’invitation privé"])
        XCTAssertFalse(app.buttons["Associer cet appareil"].isEnabled)
        capture(app, "04-Live")

        openTab("Profil", in: app)
        waitFor(app.staticTexts["Profil local"])
        capture(app, "05-Profil")
    }

    @MainActor
    func testStructuredWorkMissionCanBeCancelledAndCreatedWithOutcome() {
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
        let create = app.descendants(matching: .any)["native-work-create-structured"].firstMatch
        let title = app.textFields["native-mission-editor-title"]
        let save = app.buttons["Enregistrer"]
        waitFor(create)
        create.tap()
        waitFor(title)
        XCTAssertFalse(save.isEnabled)
        let abandoned = "Abandon " + String(UUID().uuidString.prefix(6))
        title.tap()
        title.typeText(abandoned)
        let back = app.navigationBars["Nouvelle mission"].buttons.firstMatch
        waitFor(back)
        back.tap()
        waitFor(create)
        XCTAssertFalse(app.staticTexts[abandoned].exists)
        create.tap()
        waitFor(title)
        XCTAssertFalse(save.isEnabled)

        let task = "Mission structuree " + String(UUID().uuidString.prefix(6))
        title.tap()
        title.typeText(task)
        let outcomeField = app.descendants(matching: .any)["native-mission-outcome"].firstMatch
        if !outcomeField.isHittable { app.swipeUp() }
        waitFor(outcomeField)
        outcomeField.tap()
        let outcome = "Verifier la recette " + String(UUID().uuidString.prefix(6))
        outcomeField.typeText(outcome)
        save.tap()

        app.terminate()
        app.launch()
        openTab("Travail", in: app)
        let preview = app.staticTexts[outcome]
        for _ in 0..<4 where !preview.isHittable { app.swipeUp() }
        waitFor(app.staticTexts[task])
        waitFor(preview)
        XCTAssertFalse(app.staticTexts[abandoned].exists)
    }

    @MainActor
    func testWorkMissionEditorUsesArabicCopy() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(ar)", "-AppleLocale", "ar_SA",
            "-vekaid.native.academy.locale.v1", "ar",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("العمل", in: app)
        let field = app.textFields["native-mission-new-title"]
        waitFor(field)
        let title = "RTL " + String(UUID().uuidString.prefix(6))
        field.tap()
        field.typeText(title)
        XCTAssertEqual(field.value as? String, title)
        let add = app.buttons["native-mission-new-save"]
        waitFor(add)
        XCTAssertTrue(add.isEnabled)
        add.tap()
        let submitted = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == false"), object: add)
        XCTAssertEqual(XCTWaiter.wait(for: [submitted], timeout: 12), .completed, "La création doit vider la saisie")
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists {
            let dismissed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: keyboard)
            XCTAssertEqual(XCTWaiter.wait(for: [dismissed], timeout: 12), .completed)
        }

        // SwiftUI materializes only visible rows. Previous journeys may have
        // persisted missions above this append; scroll the list, not the tab bar.
        let list = app.collectionViews.firstMatch
        waitFor(list)
        let mission = list.staticTexts[title]
        let start = list.coordinate(withNormalizedOffset: CGVector(dx: 0.48, dy: 0.78))
        let end = list.coordinate(withNormalizedOffset: CGVector(dx: 0.48, dy: 0.40))
        for _ in 0..<6 where !mission.isHittable {
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        waitFor(mission)
        XCTAssertTrue(mission.isHittable)
        mission.tap()
        waitFor(app.navigationBars["تفاصيل المهمة"])
        let editorTitle = app.textFields["native-mission-editor-title"]
        waitFor(editorTitle)
        XCTAssertEqual(editorTitle.value as? String, title)
        waitFor(app.buttons["حفظ"])
        capture(app, "16-Travail-Detail-Arabe")
    }

    @MainActor
    func testNativeGlobalSearchOpensReleaseChecklist() {
        let app = XCUIApplication()
        app.launchArguments = [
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
        field.typeText("publication checklist")
        let result = app.buttons["native-command-release"]
        waitFor(result)
        result.tap()
        waitFor(app.navigationBars["Release & Discover"])
        capture(app, "14-Release-via-recherche")
    }

    @MainActor
    func testNativeGlobalSearchOpensSecurityAndCertificationCenter() {
        let app = XCUIApplication()
        app.launchArguments = [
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
        query.typeText("securite")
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
        query.typeText("certification center")
        let certifications = app.buttons["native-command-certifications"]
        waitFor(certifications)
        certifications.tap()
        waitFor(app.navigationBars["Certification Center"])
        let catalogSearch = app.textFields["academy-certification-search"]
        waitFor(catalogSearch)
        catalogSearch.tap()
        catalogSearch.typeText("dp700")
        catalogSearch.typeText("\n")
        waitFor(app.staticTexts["Microsoft Certified: Fabric Data Engineer Associate (DP-700)"])
    }

    @MainActor
    func testNativeGlobalSearchOpensActualGitHubView() {
        let app = XCUIApplication()
        app.launchArguments = [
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
        field.typeText("github")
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
        directorySearch.typeText("CORE.md")
        directorySearch.typeText("\n")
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
    func testColdLaunchLeavesHomeSearchReachableWithMotionEnabled() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "NO"
        ]
        continueAfterFailure = false
        app.launch()
        let search = app.buttons["native-hero-search"]
        waitFor(search)
        search.tap()
        waitFor(app.textFields["native-command-query"])
        capture(app, "07-Recherche-apres-lancement")
    }

    @MainActor
    func testCertificationCenterOpensRelatedLessonWithoutEmptySearch() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("Académie", in: app)
        let catalogue = app.staticTexts["Parcours certifications"]
        if !catalogue.isHittable { app.swipeUp() }
        waitFor(catalogue)
        catalogue.tap()
        let review = app.descendants(matching: .any)["academy-certification-review-ad"].firstMatch
        for _ in 0..<3 where !review.isHittable { app.swipeUp() }
        waitFor(review)
        review.tap()
        let lesson = app.descendants(matching: .any)["academy-certification-lesson-5"].firstMatch
        waitFor(lesson)
        lesson.tap()
        waitFor(app.staticTexts["Comprendre"])
        capture(app, "17-Certification-Cours-Associe")
    }

    @MainActor
    func testAcademyFindsDP700AndExposesOfficialPreparation() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("Académie", in: app)
        let catalogue = app.staticTexts["Parcours certifications"]
        if !catalogue.isHittable { app.swipeUp() }
        waitFor(catalogue)
        catalogue.tap()
        waitFor(app.navigationBars["Certification Center"])
        let search = app.textFields["academy-certification-search"]
        waitFor(search)
        XCTAssertTrue(search.isHittable, "The catalogue search must be available without a reveal gesture.")
        search.tap()
        search.typeText("dp700")
        XCTAssertEqual(search.value as? String, "dp700")
        search.typeText("\n")
        let card = app.staticTexts["Microsoft Certified: Fabric Data Engineer Associate (DP-700)"]
        waitFor(card)
        waitFor(app.staticTexts["Examen payant"])
        waitFor(app.descendants(matching: .any)["academy-certification-training-dp700"].firstMatch)
        waitFor(app.descendants(matching: .any)["academy-certification-study-guide-dp700"].firstMatch)
    }

    @MainActor
    func testAcademyCloudCareerOpensARealLesson() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("Académie", in: app)
        let catalogue = app.descendants(matching: .any)["academy-career-library"].firstMatch
        for _ in 0..<3 where !catalogue.isHittable { app.swipeUp() }
        waitFor(catalogue)
        catalogue.tap()
        let cloud = app.descendants(matching: .any)["academy-career-open-2"].firstMatch
        for _ in 0..<4 where !cloud.isHittable { app.swipeUp() }
        waitFor(cloud)
        cloud.tap()
        let lesson = app.descendants(matching: .any)["academy-career-lesson-8"].firstMatch
        for _ in 0..<3 where !lesson.isHittable { app.swipeUp() }
        waitFor(lesson)
        lesson.tap()
        waitFor(app.staticTexts["Comprendre"])
        capture(app, "15-Academy-Parcours-Cloud")
    }

    @MainActor
    func testAcademyOpensTheLocalSkillsEvidenceRegister() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("Académie", in: app)
        let evidence = app.staticTexts["Preuves de compétences"]
        if !evidence.isHittable { app.swipeUp() }
        waitFor(evidence)
        evidence.tap()
        let export = app.buttons["native-skills-evidence-export"]
        waitFor(export)
        XCTAssertTrue(export.isEnabled)
        XCTAssertTrue(app.buttons["native-skills-evidence-import"].exists)
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "sans chiffrement")).firstMatch.exists)
        let git = app.staticTexts["Git"]
        waitFor(git)
        git.tap()
        waitFor(app.buttons["Enregistrer la preuve"])
        XCTAssertFalse(app.buttons["Enregistrer la preuve"].isEnabled)
        capture(app, "08-Registre-preuves-Git")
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
    func testLiveOpensOfflineWindowsReportWithoutPairing() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("Veille", in: app)
        openLiveFromIntelligence(app)
        let entry = app.staticTexts["Rapport Windows hors ligne"]
        if !entry.isHittable { app.swipeUp() }
        waitFor(entry)
        entry.tap()
        waitFor(app.navigationBars["Rapport Windows"])
        let importer = app.buttons["live-report-import"]
        waitFor(importer)
        XCTAssertTrue(importer.isEnabled)
        capture(app, "10-Rapport-Windows-hors-ligne")
    }

    @MainActor
    private func openLiveFromIntelligence(_ app: XCUIApplication) {
        let live = app.descendants(matching: .any)["intelligence-route-live"].firstMatch
        waitFor(live)
        XCTAssertTrue(live.isHittable)
        live.tap()
    }

    @MainActor
    func testIntelligenceOpensRealBriefingAndReportsAppVersion() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("Veille", in: app)
        let briefing = app.descendants(matching: .any)["intelligence-route-briefing"].firstMatch
        waitFor(briefing)
        waitFor(app.descendants(matching: .any)["native-briefing-offline-preview"].firstMatch)
        capture(app, "11-Veille-Sources")
        briefing.tap()
        waitFor(app.buttons["Recharger"])
        openTab("Profil", in: app)
        let network = app.descendants(matching: .any)["native-health-network"].firstMatch
        for _ in 0..<4 where !network.isHittable { app.swipeUp() }
        XCTAssertTrue(network.isHittable)
        XCTAssertTrue(app.descendants(matching: .any)["native-health-academy"].firstMatch.exists)
        let version = app.descendants(matching: .any)["native-app-version"].firstMatch
        if !version.isHittable { app.swipeUp() }
        waitFor(version)
    }

    @MainActor
    func testIntelligenceOpensManualAvailabilityWithoutClaimingLiveQuota() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("Veille", in: app)
        let route = app.descendants(matching: .any)["intelligence-route-availability"].firstMatch
        if !route.isHittable { app.swipeUp() }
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
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("Veille", in: app)
        let route = app.descendants(matching: .any)["intelligence-route-claude"].firstMatch
        if !route.isHittable { app.swipeUp() }
        waitFor(route)
        route.tap()
        waitFor(app.navigationBars["Sessions Claude"])
        waitFor(app.buttons["claude-observations-import"])
        waitFor(app.staticTexts["Aucun rapport importé."])
        capture(app, "12-Sessions-Claude")
    }

    @MainActor
    func testWorkOffersAtlasMigrationWithoutReplacingMissions() {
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
        let entry = app.staticTexts["Importer les missions du Web"]
        for _ in 0..<3 where !entry.isHittable { app.swipeUp() }
        waitFor(entry)
        entry.tap()
        waitFor(app.buttons["Choisir un fichier JSON"])
        waitFor(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "missions Atlas")).firstMatch)
        capture(app, "13-Import-Missions-Atlas")
    }

    @MainActor
    private func openTab(_ title: String, in app: XCUIApplication) {
        let item = app.tabBars.buttons[title]
        waitFor(item)
        item.tap()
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
