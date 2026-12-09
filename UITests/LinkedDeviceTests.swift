import XCTest

final class LinkedDeviceTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testJoiningAnIdentityFromAnotherBurrowAppAndAnsweringAFriend() throws {
        guard let exchange = ProcessInfo.processInfo.environment["BURROW_E2E_DIR"].map(URL.init(fileURLWithPath:)) else {
            throw XCTSkip("runs from scripts/e2e.sh, which plays the other device and the friend")
        }
        let app = XCUIApplication()
        app.launch()

        let link = app.buttons["Link to My Other Device"]
        XCTAssertTrue(link.waitForExistence(timeout: 30))
        link.tap()
        let name = app.textFields["Name of this device"]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        name.tap()
        name.press(forDuration: 1.2)
        if app.menuItems["Select All"].waitForExistence(timeout: 2) { app.menuItems["Select All"].tap() }
        name.typeText(XCUIKeyboardKey.delete.rawValue)
        name.typeText("Test Phone")
        app.buttons["Show Linking Code"].tap()
        let code = app.images["Linking code as a QR code"]
        XCTAssertTrue(code.waitForExistence(timeout: 60), "this device shows a code for the keeper")
        let linkText = try XCTUnwrap(code.value as? String)
        try linkText.write(to: exchange.appendingPathComponent("code"), atomically: true, encoding: .utf8)

        let match = app.buttons["The Words Match"]
        XCTAssertTrue(match.waitForExistence(timeout: 120), "the keeper met the code and both sides show the words")
        match.tap()

        let chats = app.navigationBars["Chats"]
        let skip = app.buttons["Continue"]
        let deadline = Date().addingTimeInterval(120)
        while !chats.exists && Date() < deadline {
            if skip.exists { skip.tap() }
            _ = chats.waitForExistence(timeout: 2)
        }
        XCTAssertTrue(chats.exists, "linked, the sync screen ends and the circle opens")
        try "linked".write(to: exchange.appendingPathComponent("linked"), atomically: true, encoding: .utf8)

        let hello = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Hello from a friend")).firstMatch
        XCTAssertTrue(hello.waitForExistence(timeout: 180), "the friend's message reaches this new device")
        hello.tap()
        let field = app.descendants(matching: .any).matching(identifier: "composer").firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("Hello back from the app")
        app.buttons["Send"].tap()
        XCTAssertTrue(app.staticTexts["Hello back from the app"].waitForExistence(timeout: 10))
        try "sent".write(to: exchange.appendingPathComponent("sent"), atomically: true, encoding: .utf8)
    }
}
