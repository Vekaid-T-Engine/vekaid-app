import XCTest

/// Exercises the installed simulator app, not the underlying storage model.
final class ProductJourneyTests: XCTestCase {
    @MainActor
    func testHomeMissionComposerCancelsAndSavesWithoutLeavingHome() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "NO"
        ]
        continueAfterFailure = false
        app.launch()
        let create = app.buttons["native-home-new-mission"]
        waitFor(create)
        XCTAssertTrue(create.isHittable)
        create.tap()
        let field = app.textFields["native-mission-editor-title"]
        waitFor(field)
        let abandoned = "Abandon " + String(UUID().uuidString.prefix(6))
        field.tap()
        field.typeWhenFocused(abandoned)
        app.buttons["native-home-composer-close"].tap()
        waitFor(create)
        create.tap()
        waitFor(field)
        XCTAssertFalse((field.value as? String ?? "").contains(abandoned))
        let title = "Focus " + String(UUID().uuidString.prefix(6))
        field.tap()
        field.typeWhenFocused(title)
        capture(app, "UX-Home-Mission-Composer")
        app.buttons["Enregistrer"].tap()
        waitFor(app.staticTexts["native-product-home"])
        waitFor(create)
        capture(app, "UX-Home-After-Save")
        openTab("Travail", in: app)
        let saved = app.staticTexts[title]
        app.reveal(saved, attempts: 8)
        waitFor(saved)
        XCTAssertFalse(app.staticTexts[abandoned].exists)
        let status = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND value == %@", "native-mission-status-", title)).firstMatch
        app.reveal(status, attempts: 4)
        waitFor(status)
        status.tap()
        let undo = app.buttons["native-mission-undo"]
        app.reveal(undo, attempts: 4)
        waitFor(undo)
        XCTAssertTrue(undo.isEnabled)
        let progress = app.descendants(matching: .any)["native-work-completion-progress"].firstMatch
        app.reveal(progress, attempts: 4)
        waitFor(progress)
        XCTAssertTrue(progress.exists, "Persisted mission count must remain visible after completion.")
        app.reveal(undo, attempts: 4)
        undo.tap()
        XCTAssertTrue(undo.waitForNonExistence(timeout: 5))
        capture(app, "UX-Mission-Reversible-Completion")
    }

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

        waitFor(app.staticTexts["native-product-home"])
        XCTAssertEqual(app.staticTexts["native-product-home"].label, "Apprendre. Avancer.")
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
        capture(app, "13-Workspace")
        let back = workspace.buttons.firstMatch
        waitFor(back)
        back.tap()
        waitFor(missionsButton)
        XCTAssertTrue(missionsButton.isHittable)
        missionsButton.tap()
        let field = app.textFields["Titre"]
        waitFor(field)
        capture(app, "02-Travail-Entree")
        let title = "Recette native " + String(UUID().uuidString.prefix(6))
        field.tap()
        field.typeWhenFocused(title)
        let add = app.buttons["Ajouter"]
        waitFor(add)
        add.tap()
        let mission = app.staticTexts[title]
        app.reveal(mission, attempts: 2)
        waitFor(mission)
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 4), "Le clavier se ferme après l’enregistrement.")
        mission.tap()
        let outcomeField = app.descendants(matching: .any)["native-mission-outcome"].firstMatch
        waitFor(outcomeField)
        capture(app, "12-Detail-Mission")
        outcomeField.tap()
        let outcome = "Verifier la publication " + String(UUID().uuidString.prefix(6))
        outcomeField.typeWhenFocused(outcome)
        app.buttons["Enregistrer"].tap()
        let preview = app.staticTexts[outcome]
        app.reveal(preview, attempts: 2)
        waitFor(preview)
        capture(app, "02-Travail")

        app.terminate()
        app.launch()
        openTab("Travail", in: app)
        app.reveal(app.staticTexts[title], attempts: 2)
        waitFor(app.staticTexts[title])
        app.reveal(app.staticTexts[outcome], attempts: 2)
        waitFor(app.staticTexts[outcome])

        openTab("Académie", in: app)
        waitFor(app.staticTexts["Parcours certifications"])
        capture(app, "03-Academie")

        openTab("Veille", in: app)
        waitFor(app.descendants(matching: .any)["intelligence-route-briefing"].firstMatch)
        capture(app, "04-Veille")
        openLiveFromIntelligence(app)
        let invitation = app.secureTextFields["native-live-invitation"]
        app.reveal(invitation, attempts: 6)
        waitFor(invitation)
        XCTAssertTrue(invitation.isHittable)
        let pair = app.buttons["native-live-pair"]
        app.reveal(pair, attempts: 6)
        waitFor(pair)
        XCTAssertFalse(pair.isEnabled)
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
        title.typeWhenFocused(abandoned)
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
        title.typeWhenFocused(task)
        let outcomeField = app.descendants(matching: .any)["native-mission-outcome"].firstMatch
        app.reveal(outcomeField, attempts: 2)
        waitFor(outcomeField)
        outcomeField.tap()
        let outcome = "Verifier la recette " + String(UUID().uuidString.prefix(6))
        outcomeField.typeWhenFocused(outcome)
        save.tap()

        app.terminate()
        app.launch()
        openTab("Travail", in: app)
        let preview = app.staticTexts[outcome]
        app.reveal(preview, attempts: 4)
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
        field.typeWhenFocused(title)
        XCTAssertEqual(field.valueAfterTyping(title), title)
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

        // Work now owns a native scroll canvas rather than a UIKit-backed List.
        // Keep the genuine mission hit-test and dock clearance checks on that viewport.
        let list = app.scrollViews.firstMatch
        waitFor(list)
        let mission = list.staticTexts[title]
        let start = list.coordinate(withNormalizedOffset: CGVector(dx: 0.48, dy: 0.78))
        let end = list.coordinate(withNormalizedOffset: CGVector(dx: 0.48, dy: 0.40))
        for _ in 0..<6 where !app.isClearOfDock(mission) {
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
    func testProfileGuideReopensIntroductionWithoutResettingOnboarding() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("Profil", in: app)
        let guide = app.descendants(matching: .any)["native-profile-guide"].firstMatch
        app.reveal(guide, attempts: 4)
        waitFor(guide)
        guide.tap()
        waitFor(app.descendants(matching: .any)["native-guide-headline"].firstMatch)
        capture(app, "TARGET-GUIDE-Intro")
        let close = app.buttons["native-product-guide-close"]
        waitFor(close)
        close.tap()
        XCTAssertFalse(app.descendants(matching: .any)["native-guide-headline"].firstMatch.exists)
        openTab("Accueil", in: app)
        waitFor(app.staticTexts["native-product-home"])
        XCTAssertFalse(app.buttons["native-onboarding-choose"].exists)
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
        field.typeWhenFocused("publication checklist")
        let result = app.buttons["native-command-release"]
        waitFor(result)
        result.tap()
        waitFor(app.navigationBars["Release & Discover"])
        capture(app, "14-Release-via-recherche")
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
            // Independent of test order: alone (targeted run 48257815406) it opened on onboarding.
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("Académie", in: app)
        let catalogue = app.staticTexts["Parcours certifications"]
        app.reveal(catalogue, attempts: 2)
        waitFor(catalogue)
        catalogue.tap()
        let review = app.descendants(matching: .any)["academy-certification-review-ad"].firstMatch
        app.reveal(review, attempts: 3)
        waitFor(review)
        review.tap()
        capture(app, "TARGET-15-Certifications")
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
        app.reveal(catalogue, attempts: 2)
        waitFor(catalogue)
        catalogue.tap()
        waitFor(app.navigationBars["Certification Center"])
        let search = app.textFields["academy-certification-search"]
        waitFor(search)
        XCTAssertTrue(search.isHittable, "The catalogue search must be available without a reveal gesture.")
        search.tap()
        search.typeWhenFocused("dp700")
        XCTAssertEqual(search.valueAfterTyping("dp700"), "dp700")
        search.typeWhenFocused("\n")
        let card = app.staticTexts["Microsoft Certified: Fabric Data Engineer Associate (DP-700)"]
        waitFor(card)
        waitFor(app.staticTexts["Examen payant"])
        waitFor(app.descendants(matching: .any)["academy-certification-training-dp700"].firstMatch)
        waitFor(app.descendants(matching: .any)["academy-certification-study-guide-dp700"].firstMatch)
    }

    @MainActor
    func testAcademyCertificationEmptySearchCanReset() {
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
        app.reveal(catalogue, attempts: 2)
        waitFor(catalogue)
        catalogue.tap()
        let search = app.textFields["academy-certification-search"]
        waitFor(search)
        search.tap()
        search.typeWhenFocused("zzvekaidnotfoundzz")
        search.typeWhenFocused("\n")
        let reset = app.buttons["academy-certification-reset-empty"]
        app.reveal(reset, attempts: 3)
        waitFor(reset)
        capture(app, "GUIDE-Certification-Empty-Search")
        reset.tap()
        let restored = app.descendants(matching: .any)["academy-certification-review-ad"].firstMatch
        app.reveal(restored, attempts: 4)
        waitFor(restored)
        XCTAssertFalse(reset.exists)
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
        app.reveal(catalogue, attempts: 3)
        waitFor(catalogue)
        catalogue.tap()
        let cloud = app.descendants(matching: .any)["academy-career-open-2"].firstMatch
        app.reveal(cloud, attempts: 4)
        waitFor(cloud)
        capture(app, "TARGET-16-Parcours-metiers")
        cloud.tap()
        let lesson = app.descendants(matching: .any)["academy-career-lesson-8"].firstMatch
        app.reveal(lesson, attempts: 3)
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
        app.reveal(evidence, attempts: 2)
        waitFor(evidence)
        evidence.tap()
        let export = app.buttons["native-skills-evidence-export"]
        waitFor(export)
        XCTAssertTrue(export.isEnabled)
        XCTAssertTrue(app.buttons["native-skills-evidence-import"].exists)
        capture(app, "TARGET-20-Preuves")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "sans chiffrement")).firstMatch.exists)
        let git = app.staticTexts["Git"]
        waitFor(git)
        git.tap()
        waitFor(app.buttons["Enregistrer la preuve"])
        XCTAssertFalse(app.buttons["Enregistrer la preuve"].isEnabled)
        capture(app, "08-Registre-preuves-Git")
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
        app.reveal(entry, attempts: 2)
        waitFor(entry)
        entry.tap()
        waitFor(app.navigationBars["Rapport Windows"])
        let importer = app.buttons["live-report-import"]
        waitFor(importer)
        XCTAssertTrue(importer.isEnabled)
        capture(app, "10-Rapport-Windows-hors-ligne")
    }

    @MainActor
    func testWorkOpensStudioAndReleaseChecklist() {
        // Commercial app, owner decision of 7 December: the four Studio cards are kept and open the
        // user's own projects of each kind (NativeClientStudioJourneyTests), never the owner's
        // catalogue. The original journey through the catalogue runs unchanged on the internal app
        // (Internal/ProductJourneyInternalTests.swift). Studio still leads to the Release checklist.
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
        app.reveal(studio, attempts: 5)
        waitFor(studio)
        XCTAssertTrue(studio.isHittable, "Studio est accessible dans Travail.")
        XCTAssertTrue(app.descendants(matching: .any)["native-work-release-open"].firstMatch.isHittable)
        studio.tap()
        waitFor(app.navigationBars["Studio"])
        capture(app, "TARGET-14-Studio")
        for kind in ["image", "video", "shortform", "voice"] {
            XCTAssertTrue(app.descendants(matching: .any)["native-studio-kind-\(kind)"].firstMatch.waitForExistence(timeout: 4),
                          "Carte Studio de l’utilisateur absente : \(kind)")
        }
        XCTAssertFalse(app.navigationBars["Écosystème"].exists, "Le catalogue du propriétaire n’est pas dans l’app commerciale")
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
        app.reveal(build, attempts: 6)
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
        capture(app, "TARGET-21-Briefing")
        openTab("Profil", in: app)
        let network = app.descendants(matching: .any)["native-health-network"].firstMatch
        app.reveal(network, attempts: 4)
        XCTAssertTrue(network.isHittable)
        XCTAssertTrue(app.descendants(matching: .any)["native-health-academy"].firstMatch.exists)
        let version = app.descendants(matching: .any)["native-app-version"].firstMatch
        app.reveal(version, attempts: 2)
        waitFor(version)
        capture(app, "TARGET-33-Version")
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
        app.reveal(entry, attempts: 3)
        waitFor(entry)
        entry.tap()
        waitFor(app.buttons["Choisir un fichier JSON"])
        waitFor(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "missions Atlas")).firstMatch)
        capture(app, "13-Import-Missions-Atlas")
    }

    /// New shell: verify the command action and dock occupy separate hit regions.
    @MainActor
    func testRedesignHomeActionsAndDockHaveSeparateHitRegions() {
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
        let dock = app.dockButton("Accueil")
        waitFor(search)
        waitFor(dock)
        XCTAssertTrue(search.isHittable)
        XCTAssertTrue(dock.isHittable)
        XCTAssertLessThanOrEqual(search.frame.maxY, dock.frame.minY)
        capture(app, "REFONTE-Home")
        search.tap()
        waitFor(app.textFields["native-command-query"])
    }

    /// The physical build showed mirrored Latin text until relaunch. Check both RTL and
    /// return to LTR in the same process, and retain screenshots for glyph-level review.
    @MainActor
    func testRedesignLanguageDirectionChangesWithoutRelaunch() {
        let app = XCUIApplication()
        // Do not override the app's preferred language through NSArgumentDomain:
        // the picker must be able to write and read its actual preference.
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let profile = app.dockButton("Profil")
        waitFor(profile)
        profile.tapDock()
        let picker = app.descendants(matching: .any)["native-shell-language-picker"].firstMatch
        app.reveal(picker, attempts: 4)
        waitFor(picker)
        picker.tap()
        let arabic = app.buttons["العربية"]
        waitFor(arabic)
        arabic.tap()
        let rtlHome = app.dockButton("الرئيسية")
        let rtlProfile = app.dockButton("الملف الشخصي")
        waitFor(rtlHome)
        waitFor(rtlProfile)
        XCTAssertGreaterThan(rtlHome.frame.midX, rtlProfile.frame.midX)
        capture(app, "REFONTE-RTL")
        app.reveal(picker, attempts: 4)
        waitFor(picker)
        picker.tap()
        let english = app.buttons["English"]
        waitFor(english)
        english.tap()
        let ltrHome = app.dockButton("Home")
        let ltrProfile = app.dockButton("Profile")
        waitFor(ltrHome)
        waitFor(ltrProfile)
        XCTAssertLessThan(ltrHome.frame.midX, ltrProfile.frame.midX)
        waitFor(app.staticTexts["Local profile"])
        capture(app, "REFONTE-LTR-before-relaunch")
    }

    /// Video 02: the header and real local counts lead to the corresponding existing routes.
    @MainActor
    func testBrandFirstDashboardRoutesAndMissionFilters() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
            "-vekaid.native.academy.locale.v1", "en",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        waitFor(app.descendants(matching: .any)["native-home-brand"].firstMatch)
        waitFor(app.staticTexts["native-product-home"])
        let active = app.buttons["native-today-active"]
        let completed = app.buttons["native-today-completed"]
        app.reveal(active, attempts: 8)
        waitFor(active)
        app.reveal(completed, attempts: 8)
        waitFor(completed)
        XCTAssertTrue(active.isHittable)
        XCTAssertTrue(completed.isHittable)
        XCTAssertNotNil(active.value as? String)
        XCTAssertNotNil(completed.value as? String)
        capture(app, "VIDEO02-01-Branded-dashboard")

        active.tap()
        let activeFilter = app.buttons["native-mission-filter-active"]
        app.reveal(activeFilter, attempts: 4)
        waitFor(activeFilter)
        XCTAssertTrue(activeFilter.isSelected)
        openTab("Home", in: app)
        app.reveal(completed, attempts: 8)
        waitFor(completed)
        XCTAssertTrue(completed.isHittable)
        completed.tap()
        let completedFilter = app.buttons["native-mission-filter-done"]
        app.reveal(completedFilter, attempts: 4)
        waitFor(completedFilter)
        XCTAssertTrue(completedFilter.isSelected)
        openTab("Home", in: app)
        let all = app.buttons["native-home-open-missions"]
        app.reveal(all, attempts: 2)
        waitFor(all)
        all.tap()
        let allFilter = app.buttons["native-mission-filter-all"]
        app.reveal(allFilter, attempts: 4)
        waitFor(allFilter)
        XCTAssertTrue(allFilter.isSelected)

        openTab("Home", in: app)
        let profile = app.buttons["native-hero-profile"]
        app.reveal(profile, attempts: 4)
        waitFor(profile)
        profile.tap()
        waitFor(app.staticTexts["Local profile"])
    }

    /// Capture the distinct native compositions, with real navigation and non-overlapping hit targets.
    @MainActor
    func testProductRebuildScreensAndDockGeometry() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let home = app.staticTexts["native-product-home"]
        waitFor(home)
        let dock = app.dockButton("Accueil")
        waitFor(dock)
        let action = app.buttons["native-home-open-missions"]
        waitFor(action)
        XCTAssertTrue(action.isHittable)
        XCTAssertLessThanOrEqual(action.frame.maxY, dock.frame.minY)
        capture(app, "REBUILD-01-Home")
        action.tap()
        let create = app.descendants(matching: .any)["native-work-create-structured"].firstMatch
        waitFor(create)
        XCTAssertTrue(create.isHittable)
        XCTAssertLessThanOrEqual(create.frame.maxY, dock.frame.minY)
        capture(app, "REBUILD-02-Work")
        openTab("Académie", in: app)
        let session = app.staticTexts["Session quotidienne"]
        waitFor(session)
        capture(app, "REBUILD-03-Academy")
        openTab("Veille", in: app)
        let live = app.descendants(matching: .any)["intelligence-route-live"].firstMatch
        app.reveal(live, attempts: 4)
        waitFor(live)
        XCTAssertTrue(app.isClearOfDock(live))
        capture(app, "REBUILD-04-Intel")
        openTab("Profil", in: app)
        let account = app.descendants(matching: .any)["native-account-center"].firstMatch
        waitFor(account)
        XCTAssertTrue(account.isHittable)
        capture(app, "REBUILD-05-Profile")
    }

    /// Capture the system-rendered, interactive iOS 26+ tab bar, not a custom overlay.
    @MainActor
    func testNativeAppleGlassTabBarAndFilters() throws {
        guard #available(iOS 26.0, *) else { throw XCTSkip("Liquid Glass requires iOS 26") }
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "NO"
        ]
        continueAfterFailure = false
        app.launch()
        let bar = app.tabBars.firstMatch
        waitFor(bar)
        XCTAssertEqual(bar.buttons.count, 5)
        for (index, title) in ["Accueil", "Travail", "Académie", "Veille", "Profil"].enumerated() {
            let tab = app.dockButton(title)
            waitFor(tab)
            tab.tapDock()
            let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: tab)
            XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 8), .completed)
            capture(app, "APPLE-GLASS-\(index + 1)-\(title)")
        }
        openTab("Travail", in: app)
        let active = app.buttons["native-mission-filter-active"]
        app.reveal(active, attempts: 4)
        waitFor(active)
        active.tap()
        XCTAssertTrue(active.isSelected)
        capture(app, "APPLE-GLASS-Work-filter")
        openTab("Accueil", in: app)
        let search = app.buttons["native-hero-search"]
        app.reveal(search, attempts: 3)
        waitFor(search)
        search.tap()
        waitFor(app.textFields["native-command-query"])
        capture(app, "APPLE-GLASS-Native-search-sheet")
    }

    @MainActor
    func testOptionalReminderAndFeedbackWithoutAutomaticPermissionOrSend() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("Profil", in: app)
        let reminder = app.descendants(matching: .any)["native-profile-reminders"].firstMatch
        app.reveal(reminder, attempts: 8)
        waitFor(reminder)
        reminder.tap()
        waitFor(app.descendants(matching: .any)["native-reminder-status"].firstMatch)
        XCTAssertTrue(app.buttons["native-reminder-save"].exists)
        XCTAssertFalse(app.alerts.firstMatch.exists)
        capture(app, "LAUNCH-Reminder-Optional")
        let nav = app.navigationBars.firstMatch
        let back = nav.buttons.matching(NSPredicate(format: "label == %@ OR identifier == %@", "Profil", "Back")).firstMatch
        if back.waitForExistence(timeout: 4) {
            back.tap()
        } else {
            // Reselecting the profile tab is its documented pop-to-root action.
            openTab("Profil", in: app)
        }
        let account = app.descendants(matching: .any)["native-account-center"].firstMatch
        app.reveal(account, attempts: 8)
        waitFor(account)
        account.tap()
        let support = app.descendants(matching: .any)["native-account-support"].firstMatch
        app.reveal(support, attempts: 8)
        waitFor(support)
        support.tap()
        let feedback = app.descendants(matching: .any)["native-support-feedback"].firstMatch
        app.reveal(feedback, attempts: 8)
        waitFor(feedback)
        feedback.tap()
        waitFor(app.textFields["native-feedback-title"])
        let message = app.textViews["native-feedback-message"]
        waitFor(message)
        XCTAssertFalse(app.buttons["native-feedback-share"].exists)
        message.tap()
        message.typeWhenFocused("Test de retour local")
        let share = app.buttons["native-feedback-share"]
        app.reveal(share, attempts: 5)
        waitFor(share)
        XCTAssertTrue(share.isEnabled)
        capture(app, "LAUNCH-Feedback-Draft")
        // No network navigation or posting in the recipe; verify discoverability only.
        let board = app.descendants(matching: .any)["native-feedback-public-board"].firstMatch
        app.reveal(board, attempts: 5)
        waitFor(board)
        let post = app.descendants(matching: .any)["native-feedback-public-post"].firstMatch
        app.reveal(post, attempts: 5)
        waitFor(post)
        // Do not open or send the share sheet. User action must remain explicit.
    }

    @MainActor
    func testLocalMetricsAreOffByDefaultAndCanBeDisabled() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        openTab("Profil", in: app)
        let account = app.descendants(matching: .any)["native-account-center"].firstMatch
        app.reveal(account, attempts: 8)
        waitFor(account)
        account.tap()
        let privacy = app.descendants(matching: .any)["native-account-privacy"].firstMatch
        app.reveal(privacy, attempts: 8)
        waitFor(privacy)
        privacy.tap()
        let link = app.descendants(matching: .any)["native-privacy-product-metrics"].firstMatch
        app.reveal(link, attempts: 8)
        waitFor(link)
        link.tap()
        let toggle = app.switches["native-product-metrics-opt-in"]
        waitFor(toggle)
        // The fresh installation defaults to off; restore off if another test used this device.
        if (toggle.value as? String) == "1" { toggle.tap() }
        XCTAssertEqual(toggle.value as? String, "0")
        XCTAssertFalse(app.buttons["native-product-metrics-share"].exists)
        app.reveal(toggle, attempts: 5)
        XCTAssertTrue(toggle.isHittable)
        toggle.tap()
        let turnedOn = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "1"), object: toggle)
        XCTAssertEqual(XCTWaiter.wait(for: [turnedOn], timeout: 8), .completed)
        XCTAssertEqual(toggle.value as? String, "1")
        let counter = app.descendants(matching: .any)["native-product-metrics-mission_created"].firstMatch
        app.reveal(counter, attempts: 4)
        waitFor(counter)
        capture(app, "METRICS-Local-Opt-In")
        app.reveal(toggle, attempts: 5)
        toggle.tap()
        XCTAssertEqual(toggle.value as? String, "0")
        XCTAssertFalse(app.buttons["native-product-metrics-share"].exists)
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
