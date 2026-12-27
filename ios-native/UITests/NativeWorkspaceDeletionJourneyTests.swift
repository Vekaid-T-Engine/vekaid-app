import Foundation
import XCTest

final class NativeWorkspaceDeletionJourneyTests: XCTestCase {
    @MainActor
    func testChineseSecondBrainCanCancelAndConfirmDeletionThenRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
            "-vekaid.native.academy.locale.v1", "zh-Hans",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        let name = "UITest-" + String(UUID().uuidString.prefix(8))

        @MainActor
        func openWorkspace() {
            let profile = app.dockButton("个人资料")
            XCTAssertTrue(profile.waitForExistence(timeout: 12))
            profile.tapDock()
            let workspace = app.staticTexts["工作区与数据迁移"].firstMatch
            app.reveal(workspace, attempts: 4)
            XCTAssertTrue(workspace.isHittable)
            workspace.tap()
            XCTAssertTrue(app.navigationBars["Workspace"].waitForExistence(timeout: 8))
            XCTAssertTrue(app.buttons["native-workspace-import"].waitForExistence(timeout: 8))
        }

        app.launch()
        openWorkspace()
        let add = app.staticTexts["添加条目"].firstMatch
        app.reveal(add, attempts: 3)
        XCTAssertTrue(add.isHittable)
        add.tap()
        let title = app.textFields["标题"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        title.tap()
        title.typeWhenFocused(name)
        app.buttons["保存"].tap()

        let row = app.staticTexts[name].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        app.reveal(row, attempts: 3)
        XCTAssertTrue(row.isHittable)
        row.tap()
        let remove = app.buttons["native-workspace-delete"]
        app.reveal(remove, attempts: 3)
        XCTAssertTrue(remove.isHittable)
        remove.tap()
        let confirmation = app.alerts.firstMatch
        XCTAssertTrue(confirmation.waitForExistence(timeout: 8))
        XCTAssertTrue(confirmation.staticTexts[name].exists)
        confirmation.buttons["取消"].tap()
        XCTAssertTrue(remove.isHittable)
        XCTAssertTrue(app.textFields["标题"].exists)

        remove.tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 8))
        confirmation.buttons["删除条目"].tap()
        XCTAssertTrue(app.navigationBars["Workspace"].waitForExistence(timeout: 8))
        XCTAssertFalse(row.exists)

        app.terminate()
        app.launch()
        openWorkspace()
        app.reveal(add, attempts: 3)
        XCTAssertTrue(add.isHittable)
        XCTAssertFalse(row.exists)
    }
    @MainActor
    func testGlobalSearchOpensSecondBrainAndSharesTheWorkspaceNotes() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let search = app.buttons["native-hero-search"]
        XCTAssertTrue(search.waitForExistence(timeout: 12))
        search.tap()
        let query = app.textFields["native-command-query"]
        XCTAssertTrue(query.waitForExistence(timeout: 8))
        query.tap()
        query.typeWhenFocused("Second Brain")
        let result = app.buttons["native-command-secondBrain"]
        XCTAssertTrue(result.waitForExistence(timeout: 8))
        result.tap()
        let brain = app.navigationBars["Second Brain"]
        XCTAssertTrue(brain.waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["native-workspace-import"].exists)
        let addNote = app.staticTexts["Ajouter une entrée"].firstMatch
        XCTAssertTrue(addNote.waitForExistence(timeout: 8))
        addNote.tap()
        let name = "Note de recette " + String(UUID().uuidString.prefix(8))
        let title = app.textFields["Titre"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        title.tap()
        title.typeWhenFocused(name)
        app.buttons["Enregistrer"].tap()
        XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 8))

        brain.buttons.firstMatch.tap()
        let workspaceLink = app.descendants(matching: .any)["native-home-open-workspace"].firstMatch
        XCTAssertTrue(workspaceLink.waitForExistence(timeout: 8))
        workspaceLink.tap()
        XCTAssertTrue(app.navigationBars["Workspace"].waitForExistence(timeout: 8))
        // The workspace can expose both a preview and the entry title; verify a real visible match.
        let savedNote = app.staticTexts.matching(NSPredicate(format: "label == %@", name)).firstMatch
        app.reveal(savedNote, attempts: 6)
        XCTAssertTrue(savedNote.waitForExistence(timeout: 8))
        XCTAssertTrue(app.isClearOfDock(savedNote))
    }

}
