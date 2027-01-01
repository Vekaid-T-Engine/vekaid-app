import XCTest

/// The commercial rectification P0, on the installed app: premium welcome, sign-in screen with
/// honest provider states, account centre, Premium offers, privacy and support. The simulator
/// build carries no Apple entitlement, no Google client ID and no App Store products, so the
/// journey checks that each of these is shown as not enabled rather than simulated.
final class NativeCommercialExperienceJourneyTests: XCTestCase {
    @MainActor
    func testPremiumWelcomeOpensAnHonestSignInAndKeepsGuestMode() {
        let app = launch(onboardingDone: false)
        let welcome = app.staticTexts["native-onboarding-welcome"]
        XCTAssertTrue(welcome.waitForExistence(timeout: 12))
        let overview = app.descendants(matching: .any)["native-onboarding-optional-overview"].firstMatch
        app.reveal(overview, attempts: 6)
        XCTAssertTrue(overview.isHittable)
        overview.tap()
        let values = app.descendants(matching: .any)["native-onboarding-values"].firstMatch
        app.reveal(values, attempts: 6)
        XCTAssertTrue(values.waitForExistence(timeout: 8))
        app.reveal(overview, attempts: 6)
        XCTAssertTrue(overview.isHittable)
        overview.tap()
        XCTAssertFalse(values.exists)
        let choose = app.buttons["native-onboarding-choose"]
        let exploreChoice = app.buttons["native-onboarding-explore"]
        app.reveal(choose, attempts: 4)
        XCTAssertTrue(choose.isHittable)
        app.reveal(exploreChoice, attempts: 4)
        XCTAssertTrue(exploreChoice.isHittable, "The guest alternative must stay easy to find.")
        XCTAssertGreaterThanOrEqual(choose.frame.height, exploreChoice.frame.height)
        XCTAssertGreaterThanOrEqual(exploreChoice.frame.height, 44)
        capture(app, "40-Accueil-Premium")

        // Creating an account and signing in are the first choices of the welcome.
        XCTAssertTrue(app.buttons["native-onboarding-create"].exists)
        let signIn = app.buttons["native-onboarding-sign-in"]
        app.reveal(signIn, attempts: 4)
        XCTAssertTrue(signIn.waitForExistence(timeout: 8))
        signIn.tap()
        XCTAssertTrue(app.staticTexts["native-signin-title"].waitForExistence(timeout: 8))
        // No entitlement and no client ID in this build: both providers say so and cannot sign in.
        XCTAssertTrue(app.descendants(matching: .any)["native-signin-apple-inactive"].firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any)["native-signin-google-inactive"].firstMatch.exists)
        XCTAssertFalse(app.buttons["native-signin-google"].isEnabled)
        XCTAssertTrue(app.descendants(matching: .any)["native-signin-github-inactive"].firstMatch.exists)
        capture(app, "41-Connexion")

        // Email account: always reachable; without the account service configured in this build
        // the form says so and cannot send anything (no simulated sign-up).
        let email = app.buttons["native-signin-email"]
        app.reveal(email, attempts: 4)
        email.tap()
        XCTAssertTrue(app.descendants(matching: .any)["native-email-inactive"].firstMatch.waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["native-email-submit"].isEnabled)
        capture(app, "46-Compte-Email")
        app.navigationBars.buttons.element(boundBy: 0).tap()

        let guest = app.buttons["native-signin-guest"]
        app.reveal(guest, attempts: 4)
        guest.tap()
        XCTAssertTrue(welcome.waitForExistence(timeout: 8), "Guest mode keeps the welcome and every feature")
        let explore = app.buttons["native-onboarding-explore"]
        app.reveal(explore, attempts: 4)
        explore.tap()
        XCTAssertTrue(app.dockButton("Accueil").waitForExistence(timeout: 12))
    }

    @MainActor
    func testAccountCentreShowsGuestPremiumOffersPrivacyAndSupport() {
        let app = launch(onboardingDone: true)
        app.dockButton("Profil").tapDock()
        let centre = app.descendants(matching: .any)["native-account-center"].firstMatch
        XCTAssertTrue(centre.waitForExistence(timeout: 12))
        centre.tap()
        XCTAssertTrue(app.descendants(matching: .any)["native-account-guest"].firstMatch.waitForExistence(timeout: 8))
        let sync = app.descendants(matching: .any)["native-account-sync"].firstMatch
        XCTAssertTrue(sync.waitForExistence(timeout: 8))
        XCTAssertTrue(sync.isHittable, "The actual sync state belongs on the visible account identity screen")
        XCTAssertFalse(app.buttons["native-account-delete"].exists, "Nothing to delete without an account")
        XCTAssertTrue(app.buttons["native-account-create"].exists, "Account creation stays reachable from Profile")
        capture(app, "42-Compte-Invite")

        app.descendants(matching: .any)["native-account-premium"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["native-paywall-title"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.descendants(matching: .any)["native-paywall-free"].firstMatch.exists)
        // Two honest outcomes, never an endless spinner:
        // - no product reachable (App Store not available): the paywall says so and nothing can be bought;
        // - the scheme's local StoreKit test configuration is active: real StoreKit test products,
        //   marked as a test environment, and the subscribe button is live (no real transaction).
        // A single snapshot must identify one of the two rendered outcomes. In run
        // 50110650588 two sequential exists calls crossed the transition and stalled XCTest.
        let outcomes = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == %@ OR identifier == %@", "native-paywall-unavailable", "native-paywall-test-environment"))
        let settled = outcomes.firstMatch
        XCTAssertTrue(settled.waitForExistence(timeout: 25),
                      "The paywall must leave the loading state: offers unavailable, or StoreKit test offers")
        XCTAssertEqual(outcomes.count, 1, "The two outcomes are mutually exclusive")
        XCTAssertFalse(app.descendants(matching: .any)["native-paywall-loading"].firstMatch.exists)
        if settled.identifier == "native-paywall-unavailable" {
            let subscribe = app.buttons["native-paywall-subscribe"]
            XCTAssertTrue(!subscribe.exists || !subscribe.isEnabled, "No purchase in the free release")
        } else {
            XCTAssertEqual(settled.identifier, "native-paywall-test-environment")
            XCTAssertTrue(app.buttons["native-paywall-subscribe"].isEnabled)
            let monthly = app.descendants(matching: .any)["native-paywall-plan-monthly"].firstMatch
            let yearly = app.descendants(matching: .any)["native-paywall-plan-yearly"].firstMatch
            XCTAssertTrue(monthly.exists)
            XCTAssertTrue(yearly.exists)
            // One chosen plan at a time, with an explicit accessibility selection state.
            XCTAssertNotEqual(monthly.isSelected, yearly.isSelected)
            app.reveal(monthly, attempts: 4)
            monthly.tap()
            XCTAssertTrue(monthly.isSelected)
            XCTAssertFalse(yearly.isSelected)
            app.reveal(yearly, attempts: 4)
            yearly.tap()
            XCTAssertTrue(yearly.isSelected)
            XCTAssertFalse(monthly.isSelected)
            // No purchase in the UI journey.
        }
        let restore = app.buttons["native-paywall-restore"]
        if settled.identifier == "native-paywall-test-environment" {
            app.reveal(restore, attempts: 4)
            XCTAssertTrue(restore.exists, "Restore stays available when purchases are offered")
        } else {
            XCTAssertFalse(restore.exists, "No misleading restoration action in the free guest release")
        }
        capture(app, "43-Premium-Offres")

        app.navigationBars.buttons.element(boundBy: 0).tap()
        let privacy = app.descendants(matching: .any)["native-account-privacy"].firstMatch
        app.reveal(privacy, attempts: 4)
        XCTAssertTrue(privacy.waitForExistence(timeout: 8))
        XCTAssertTrue(privacy.isHittable)
        privacy.tap()
        XCTAssertTrue(app.descendants(matching: .any)["native-privacy-policy-link"].firstMatch.waitForExistence(timeout: 8))
        XCTAssertFalse(app.descendants(matching: .any)["native-privacy-policy-pending"].firstMatch.exists)
        capture(app, "44-Confidentialite")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let support = app.descendants(matching: .any)["native-account-support"].firstMatch
        // Below the fold since "Create account" and "Data" were added. On iOS 26 a List does not
        // expose rows it has not rendered yet (run 49460149247): scroll first, as a person would,
        // then require the row.
        app.reveal(support, attempts: 4)
        XCTAssertTrue(support.waitForExistence(timeout: 8))
        support.tap()
        XCTAssertTrue(app.descendants(matching: .any)["native-support-link"].firstMatch.waitForExistence(timeout: 8))
        XCTAssertFalse(app.descendants(matching: .any)["native-support-pending"].firstMatch.exists)
        let diagnostics = app.descendants(matching: .any)["native-support-diagnostics"].firstMatch
        app.reveal(diagnostics, attempts: 4)
        XCTAssertTrue(diagnostics.waitForExistence(timeout: 8))
    }

    @MainActor
    func testArabicSignInIsTranslatedAndMirrored() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(ar)", "-AppleLocale", "ar_SA",
            "-vekaid.native.academy.locale.v1", "ar",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "NO"
        ]
        continueAfterFailure = false
        app.launch()
        let signIn = app.buttons["native-onboarding-sign-in"]
        app.reveal(signIn, attempts: 4)
        XCTAssertTrue(signIn.waitForExistence(timeout: 12))
        XCTAssertEqual(signIn.label, "تسجيل الدخول")
        signIn.tap()
        let title = app.staticTexts["native-signin-title"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        XCTAssertEqual(title.label, "تسجيل الدخول إلى VEKAID")
        capture(app, "45-Connexion-Arabe")
    }

    @MainActor
    private func launch(onboardingDone: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", onboardingDone ? "YES" : "NO"
        ]
        continueAfterFailure = false
        app.launch()
        return app
    }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
