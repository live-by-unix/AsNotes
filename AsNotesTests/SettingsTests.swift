import XCTest
import SwiftUI
@testable import AsNotes

final class SettingsTests: XCTestCase {
    override func setUp() {
        super.setUp()
        AppSettings.reset()
    }

    override func tearDown() {
        AppSettings.reset()
        super.tearDown()
    }

    func testDefaultValues() {
        XCTAssertEqual(AppSettings.appearance, .system)
        XCTAssertEqual(AppSettings.defaultTemplateID, PaperTemplate.blank.id)
        XCTAssertEqual(AppSettings.defaultStrokeWidth, 3.0)
        XCTAssertTrue(AppSettings.autosaveEnabled)
    }

    func testSettingsPersistence() {
        AppSettings.appearance = .dark
        AppSettings.defaultInkColorHex = "#FF0000"
        AppSettings.defaultStrokeWidth = 7
        XCTAssertEqual(AppSettings.appearance, .dark)
        XCTAssertEqual(AppSettings.defaultInkColorHex, "#FF0000")
        XCTAssertEqual(AppSettings.defaultStrokeWidth, 7)
    }

    func testRecentColorsLimit() {
        for i in 0..<12 {
            AppSettings.recordRecentColor(String(format: "#%06X", i))
        }
        XCTAssertLessThanOrEqual(AppSettings.recentColors.count, 8)
        XCTAssertEqual(AppSettings.recentColors.first, "#00000B")
    }

    func testRecentSearches() {
        AppSettings.recordSearch("alpha")
        AppSettings.recordSearch("beta")
        AppSettings.recordSearch("alpha")
        XCTAssertEqual(AppSettings.recentSearches, ["alpha", "beta"])
    }

    func testColorHexRoundTrip() {
        let color = Color(hex: "#5B8DEF")
        XCTAssertNotNil(color.hexString)
    }
}
