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

    private func enterUniqueTitle(_ marker: String, into field: XCUIElement) {
        field.tap()
        // The editor atomically saves on each edit. Pace synthesized hardware-key events
        // and require every chunk, rather than retrying or accepting truncated input.
        let characters = Array(marker)
        for start in stride(from: 0, to: characters.count, by: 3) {
            let end = min(start + 3, characters.count)
            field.typeText(String(characters[start..<end]))
            let prefix = String(characters[..<end])
            let accepted = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", prefix), object: field)
            XCTAssertEqual(XCTWaiter.wait(for: [accepted], timeout: 5), .completed, field.debugDescription)
        }
        XCTAssertEqual(field.value as? String, marker)
    }

    func testLaunchAndRestoreSavedRecord() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-appLanguage", "en"]
        app.launch()
        try ready(app)
        // Keep screenshots of the actual combined candidate on both simulator sizes.
        let home = XCTAttachment(screenshot: app.screenshot())
        home.name = "Android-style Home cards"
        home.lifetime = .keepAlways
        add(home)
        let marker = "CI-" + UUID().uuidString.prefix(8)
        try open("new-report-inspection", in: app)
        let field = app.textFields["report-title-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        enterUniqueTitle(marker, into: field)
        // Close keyboard before terminating, letting the real autosave complete.
        // The nested layout must really open; a crash here used to look like a missing title field.
        try open("report-pdf-layout-open", in: app)
        XCTAssertTrue(app.descendants(matching: .any)["report-pdf-layout-options"].firstMatch.waitForExistence(timeout: 10))
        app.navigationBars.firstMatch.buttons.firstMatch.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        XCTAssertEqual(field.value as? String, marker)
        app.navigationBars.firstMatch.buttons.firstMatch.tap()
        try open("home-archive", in: app)
        let saved = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label == %@", "archive-report-", marker)).firstMatch
        XCTAssertTrue(saved.waitForExistence(timeout: 10), app.debugDescription)
        app.terminate()
        app.launch()
        try ready(app)
        try open("home-archive", in: app)
        XCTAssertTrue(saved.waitForExistence(timeout: 10), "Saved draft lost after restart")
        let grouping = app.buttons["Client → Site"].firstMatch
        XCTAssertTrue(grouping.waitForExistence(timeout: 10))
        grouping.tap()
        XCTAssertTrue(app.staticTexts["No linked client → No linked site"].waitForExistence(timeout: 10))
        XCTAssertTrue(saved.waitForExistence(timeout: 10), "The existing draft disappeared under grouping")
        let ungrouped = app.buttons["All reports"].firstMatch
        XCTAssertTrue(ungrouped.waitForExistence(timeout: 10))
        ungrouped.tap()
        XCTAssertTrue(saved.waitForExistence(timeout: 10))
        saved.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        XCTAssertEqual(field.value as? String, marker)
        XCTAssertEqual(app.state, .runningForeground)
    }

    func testFreeLocalPDFAndPrivateBackupNavigation() throws {
        let app = XCUIApplication()
        let language = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-appLanguage", "en"]
        app.launchArguments = language + ["-cloudTestPremium", "NO"]
        app.launch()
        try ready(app)

        try open("home-settings", in: app)
        let pdfSettings = app.descendants(matching: .any)["settings-pdf"].firstMatch
        XCTAssertTrue(pdfSettings.isHittable, "PDF defaults should be visible without scrolling")
        pdfSettings.tap()
        XCTAssertTrue(app.descendants(matching: .any)["settings-pdf-photo-quality"].firstMatch.waitForExistence(timeout: 10))
        app.navigationBars.firstMatch.buttons.firstMatch.tap()

        try open("settings-general", in: app)
        try reveal(app.buttons["inspector-save-profile"].firstMatch, in: app)
        XCTAssertFalse(app.descendants(matching: .any)["settings-local-backup"].firstMatch.exists)
        XCTAssertFalse(app.descendants(matching: .any)["local-backup-create"].firstMatch.exists)
        XCTAssertFalse(app.buttons["Private backup"].exists)
        app.navigationBars.firstMatch.buttons.firstMatch.tap()

        try open("settings-local-backup", in: app)
        XCTAssertTrue(app.descendants(matching: .any)["local-backup-premium"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["local-backup-create"].exists)
        XCTAssertFalse(app.buttons["local-backup-restore"].exists)
        app.navigationBars.firstMatch.buttons.firstMatch.tap()
        app.navigationBars.firstMatch.buttons.firstMatch.tap()

        let marker = "FreeLocal-" + UUID().uuidString.prefix(8)
        try open("new-report-inspection", in: app)
        let title = app.textFields["report-title-field"]
        try reveal(title, in: app)
        enterUniqueTitle(marker, into: title)
        // The layout link dismisses the keyboard without forcing another draft save.
        try open("report-pdf-layout-open", in: app)
        app.navigationBars.firstMatch.buttons.firstMatch.tap()
        try open("report-save-local-pdf", in: app)
        XCTAssertTrue(app.descendants(matching: .any)["report-share-saved-pdf"].firstMatch.waitForExistence(timeout: 12))
        XCTAssertFalse(app.navigationBars["Google Drive"].exists)
        app.navigationBars.firstMatch.buttons.firstMatch.tap()

        try open("home-archive", in: app)
        let pdfFolder = app.descendants(matching: .any)["archive-local-pdfs"].firstMatch
        try reveal(pdfFolder, in: app)
        pdfFolder.tap()
        let savedPDF = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@ AND identifier CONTAINS %@ AND identifier ENDSWITH %@", "archived-local-pdf:", marker, ".pdf")).firstMatch
        try reveal(savedPDF, in: app)
        savedPDF.tap()
        XCTAssertTrue(app.descendants(matching: .any)["archived-pdf-share"].firstMatch.waitForExistence(timeout: 10))

        app.terminate()
        app.launchArguments = language + ["-cloudTestPremium", "YES"]
        app.launch()
        try ready(app)
        try open("home-settings", in: app)
        try open("settings-local-backup", in: app)
        let create = app.buttons["local-backup-create"]
        let restore = app.buttons["local-backup-restore"]
        XCTAssertTrue(create.waitForExistence(timeout: 10))
        XCTAssertTrue(create.isEnabled)
        XCTAssertTrue(restore.isEnabled)
    }
}
