import XCTest
@testable import VEKAIDNative

final class NativeInternalSpaceTests: XCTestCase {
    func testInternalCommandsAreHiddenUntilTheSettingIsOn() {
        for command in NativeCommand.allCases {
            XCTAssertTrue(NativeInternalSpace.isVisible(command, internalSpace: true), command.rawValue)
            XCTAssertEqual(NativeInternalSpace.isVisible(command, internalSpace: false),
                           !NativeInternalSpace.internalCommands.contains(command), command.rawValue)
        }
        for internal in [NativeCommand.guardian, .ecosystem, .github, .projects, .agents, .playbook, .security] {
            XCTAssertFalse(NativeInternalSpace.isVisible(internal, internalSpace: false), internal.rawValue)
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
}
