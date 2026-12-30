import XCTest
@testable import AsNotes

final class AsNotesUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }

    func testLibraryLaunches() throws {
        XCTAssertTrue(app.navigationBars["All Notes"].waitForExistence(timeout: 5)
                      || app.staticTexts["AsNotes"].waitForExistence(timeout: 5))
    }

    func testNewNotebookButtonExists() throws {
        let addButton = app.buttons["New notebook"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5))
    }

    func testSettingsOpens() throws {
        let settings = app.buttons["Settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
    }
}
