import XCTest

final class ChessNotationFluencyLaunchTests: XCTestCase {
    @MainActor
    func testMinimalApplicationShellLaunches() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(
            app.staticTexts["app-title"].waitForExistence(timeout: 5),
            "The application title should appear after launch."
        )
        XCTAssertTrue(
            app.staticTexts["app-status"].exists,
            "The scaffold status should appear after launch."
        )
    }
}
