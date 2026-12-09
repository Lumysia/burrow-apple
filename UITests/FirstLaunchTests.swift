import XCTest

final class FirstLaunchTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testCreatingAnIdentityShowsThePhraseOnceThenTheChats() {
        let app = XCUIApplication()
        app.launch()

        let create = app.buttons["Create a New Identity"]
        XCTAssertTrue(create.waitForExistence(timeout: 30), "a fresh install offers to create, link or recover")
        snapshot("welcome")
        XCTAssertTrue(app.buttons["Link to My Other Device"].exists)
        XCTAssertTrue(app.buttons["Recover with My Phrase"].exists)
        create.tap()

        let name = app.textFields["Your name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Test Otter")
        app.buttons["Create My Identity"].tap()

        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: 60), "the recovery phrase is shown after creating")
        XCTAssertFalse(done.isEnabled, "the phrase can't be dismissed before saying it was written down")
        snapshot("recovery-phrase")
        app.switches["I wrote the words down"].tap()
        done.tap()

        XCTAssertTrue(app.navigationBars["Chats"].waitForExistence(timeout: 10))
        snapshot("chats")
        app.buttons["Friends"].firstMatch.tap()
        snapshot("friends")
        app.buttons["Add Friend"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Add Friend"].waitForExistence(timeout: 10))
        snapshot("add-friend")
        app.buttons["Done"].tap()
        app.buttons["Moments"].firstMatch.tap()
        snapshot("moments")
        app.buttons["New Moment"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["New Moment"].waitForExistence(timeout: 10))
        snapshot("new-moment")
        app.buttons["Cancel"].tap()
        app.buttons["Me"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Test Otter"].waitForExistence(timeout: 10))
        snapshot("me")
    }

    @MainActor
    private func snapshot(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIApplication().screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
