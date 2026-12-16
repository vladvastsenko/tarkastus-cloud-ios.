import XCTest

final class LaunchPersistenceTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func ready(_ app: XCUIApplication) throws {
        let start = app.buttons["onboarding-continue"]
        if start.waitForExistence(timeout: 5) { start.tap() }
        XCTAssertEqual(app.state, .runningForeground)
        try reveal(app.descendants(matching: .any)["new-report-inspection"].firstMatch, in: app)
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) throws {
        // List rows may be virtualized, particularly on a small iPhone.
        for _ in 0..<12 {
            if element.exists && element.isHittable { return }
            app.swipeUp()
        }
        XCTAssertTrue(element.waitForExistence(timeout: 10), "Screen or record missing: " + element.debugDescription)
        XCTAssertTrue(element.isHittable)
    }

    private func open(_ id: String, in app: XCUIApplication) throws {
        let element = app.descendants(matching: .any)[id].firstMatch
        try reveal(element, in: app)
        element.tap()
        XCTAssertEqual(app.state, .runningForeground)
    }

    func testLaunchAndRestoreSavedRecord() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-appLanguage", "en"]
        app.launch()
        try ready(app)
        let marker = "CI-" + UUID().uuidString.prefix(8)
        try open("new-report-inspection", in: app)
        let field = app.textFields["report-title-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(marker)
        // Close keyboard before terminating, letting the real autosave complete.
        XCTAssertEqual(field.value as? String, marker)
        app.navigationBars.firstMatch.buttons.firstMatch.tap()
        try open("home-archive", in: app)
        XCTAssertTrue(app.staticTexts[marker].waitForExistence(timeout: 10))
        app.terminate()
        app.launch()
        try ready(app)
        try open("home-archive", in: app)
        XCTAssertTrue(app.staticTexts[marker].waitForExistence(timeout: 10), "Saved draft lost after restart")
        let grouping = app.buttons["Client → Site"].firstMatch
        XCTAssertTrue(grouping.waitForExistence(timeout: 10))
        grouping.tap()
        XCTAssertTrue(app.staticTexts["No linked client → No linked site"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts[marker].waitForExistence(timeout: 10), "The existing draft disappeared under grouping")
        let ungrouped = app.buttons["All reports"].firstMatch
        XCTAssertTrue(ungrouped.waitForExistence(timeout: 10))
        ungrouped.tap()
        XCTAssertTrue(app.staticTexts[marker].waitForExistence(timeout: 10))
        XCTAssertEqual(app.state, .runningForeground)
    }
}
