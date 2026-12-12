#if os(iOS)
import XCTest

@MainActor
final class ScoresheetUITests: XCTestCase {
    private func launch() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["PLAY_RECORD_TEST_ID"] = UUID().uuidString
        app.launch()
        XCTAssertTrue(app.buttons["start-game"].waitForExistence(timeout: 12))
        return app
    }

    private func capture(_ name: String, _ app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testRecorderRelaunchAndBoard() {
        let app = launch()
        capture("setup", app)
        app.segmentedControls.buttons["Record a Game"].tap()
        app.buttons["start-game"].tap()
        XCTAssertTrue(app.buttons["san-key-e"].waitForExistence(timeout: 5))
        app.buttons["san-key-e"].tap()
        app.buttons["san-key-4"].tap()
        app.buttons["submit-move"].tap()
        XCTAssertTrue(app.staticTexts["Black to move"].waitForExistence(timeout: 5))
        app.segmentedControls.buttons["Board"].tap()
        capture("recorder", app)
        let squares = app.descendants(matching: .any)
        squares["ChessUI.square.e7"].firstMatch.tap()
        squares["ChessUI.square.e5"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["White to move"].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["Resume Game"].waitForExistence(timeout: 10))
        app.buttons["Resume Game"].tap()
        XCTAssertTrue(app.staticTexts["White to move"].waitForExistence(timeout: 5))
        app.buttons["Undo"].tap()
        XCTAssertTrue(app.staticTexts["Black to move"].waitForExistence(timeout: 5))
        app.buttons["Redo"].tap()
        XCTAssertTrue(app.staticTexts["White to move"].waitForExistence(timeout: 5))
    }

    func testPlayAndReview() {
        let app = launch()
        app.buttons["start-game"].tap()
        let takeBack = app.buttons["Take Back"]
        XCTAssertTrue(takeBack.waitForExistence(timeout: 10))
        let key = app.buttons["san-key-e"]
        XCTAssertTrue(key.wait(for: \.isEnabled, toEqual: true, timeout: 15))
        let file = app.staticTexts["White to move"].exists ? "4" : "5"
        key.tap()
        app.buttons["san-key-" + file].tap()
        app.buttons["submit-move"].tap()
        XCTAssertTrue(takeBack.wait(for: \.isEnabled, toEqual: true, timeout: 10))
        XCTAssertTrue(key.wait(for: \.isEnabled, toEqual: true, timeout: 15))
        capture("scoresheet", app)
        app.buttons["Verify Position"].tap()
        XCTAssertTrue(app.buttons["Return to Live"].waitForExistence(timeout: 5))
        capture("verification", app)
        app.buttons["Return to Live"].tap()
        takeBack.tap()
        XCTAssertTrue(takeBack.wait(for: \.isEnabled, toEqual: false, timeout: 5))
    }
}
#endif
