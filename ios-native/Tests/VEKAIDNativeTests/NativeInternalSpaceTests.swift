import XCTest
@testable import VEKAIDNative
import VEKAIDInternalResources

final class NativeInternalSpaceTests: XCTestCase {
    // The owner-space data is linked by the internal app only; these tests play that app.
    override func setUp() {
        super.setUp()
        NativeInternalResources.install(VEKAIDInternalResources.url)
    }

    func testInternalCommandsAreHiddenUntilTheSettingIsOn() {
        for command in NativeCommand.allCases {
            XCTAssertTrue(NativeInternalSpace.isVisible(command, internalSpace: true), command.rawValue)
            XCTAssertEqual(NativeInternalSpace.isVisible(command, internalSpace: false),
                           !NativeInternalSpace.internalCommands.contains(command), command.rawValue)
        }
        for hidden in [NativeCommand.guardian, .ecosystem, .github, .projects, .agents, .playbook, .security] {
            XCTAssertFalse(NativeInternalSpace.isVisible(hidden, internalSpace: false), hidden.rawValue)
        }
        for client in [NativeCommand.today, .missions, .briefing, .academy, .certifications, .live, .profile, .evidence] {
            XCTAssertTrue(NativeInternalSpace.isVisible(client, internalSpace: false), client.rawValue)
        }
    }

    func testSettingIsOffByDefaultAndSaysItIsNotAccessControl() {
        let defaults = UserDefaults(suiteName: "NativeInternalSpaceTests")!
        defaults.removePersistentDomain(forName: "NativeInternalSpaceTests")
        XCTAssertFalse(defaults.bool(forKey: NativeInternalSpace.preferenceKey))
        XCTAssertTrue(NativeInternalSpace.footnote("fr").contains("pas un contrôle d’accès"))
        XCTAssertTrue(NativeInternalSpace.footnote("en").contains("not access control"))
    }

    func testOnboardingDoesNotOfferTheOwnersAgentsToNewUsers() {
        XCTAssertFalse(NativeInternalSpace.onboardingGoals(internalSpace: false).contains(.agents))
        XCTAssertEqual(NativeInternalSpace.onboardingGoals(internalSpace: false).count, NativeOnboarding.Goal.allCases.count - 1)
        XCTAssertEqual(NativeInternalSpace.onboardingGoals(internalSpace: true), NativeOnboarding.Goal.allCases)
    }

    func testCopyCoversAllSupportedLanguages() {
        XCTAssertEqual(NativeShellLocale.supported.count, 16)
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(NativeInternalSpace.hasCopy(locale), locale)
            XCTAssertFalse(NativeInternalSpace.title(locale).isEmpty, locale)
            XCTAssertTrue(NativeInternalSpace.footnote(locale).contains("Guardian"), locale)
        }
    }

    func testTheCommercialAppHasNoOwnerSpaceWhateverThePreference() throws {
        NativeInternalResources.uninstall()
        defer { NativeInternalResources.install(VEKAIDInternalResources.url) }
        XCTAssertFalse(NativeInternalSpace.isAvailable)
        XCTAssertFalse(NativeInternalSpace.isOn(true), "a stored preference cannot turn it on")
        for command in NativeInternalSpace.internalCommands {
            XCTAssertFalse(NativeInternalSpace.isVisible(command, internalSpace: true), command.rawValue)
        }
        XCTAssertFalse(NativeInternalSpace.onboardingGoals(internalSpace: true).contains(.agents))
        for route in NativeInternalSpace.internalRoutes {
            XCTAssertFalse(NativeInternalSpace.allows(route, internalSpace: true), route.rawValue)
        }
        for route in [NativeIntelligenceRoute.briefing, .live, .code, .workshop] {
            XCTAssertTrue(NativeInternalSpace.allows(route, internalSpace: false), "client route \(route.rawValue) stays")
        }
        XCTAssertThrowsError(try NativeEcosystemCatalog.local())
        XCTAssertThrowsError(try NativeWorkBoard.local())
        XCTAssertThrowsError(try NativePublicPlaybook.local())
    }

    func testTheInternalAppFindsTheOwnerSpaceData() throws {
        XCTAssertTrue(NativeInternalSpace.isAvailable)
        XCTAssertTrue(NativeInternalSpace.isOn(true))
        XCTAssertFalse(NativeInternalSpace.isOn(false), "still hidden by default in the internal app")
        XCTAssertFalse(try NativeEcosystemCatalog.local().projects.isEmpty)
        XCTAssertFalse(try NativeWorkBoard.local().entries.isEmpty)
        XCTAssertFalse(try NativePublicPlaybook.local().chapters.isEmpty)
    }
}
