import XCTest

/// Use the real Home route and the shipping adapters, with private throwaway
/// profile and local scoresheet directories unique to each test.
@MainActor
final class PlayAndRecordProductTests: XCTestCase {
    private func launch() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = [
            "-functionalUITest", "-functionalProfileIdentity", UUID().uuidString,
            "-functionalPreserveProfile", "-designReduceMotion", "-ApplePersistenceIgnoreState", "YES"
        ]
        enter(app)
        return app
    }

    private func enter(_ app: XCUIApplication) {
        app.launch()
        let open = app.buttons["home-play-and-record"]
        #if os(macOS)
        // macOS can restore the single-window app with only its menu bar.
        // Use Go > Home's shortcut without relying on a hover through menus.
        if !app.windows["main"].waitForExistence(timeout: 3) {
            app.activate()
            app.typeKey("1", modifierFlags: .command)
        }
        #endif
        tap(open)
        XCTAssertTrue(app.buttons["game-start"].waitForExistence(timeout: 8))
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), "Missing \(element)", file: file, line: line)
        XCTAssertTrue(element.wait(for: \.isEnabled, toEqual: true, timeout: 12), file: file, line: line)
        #if os(macOS)
        element.click()
        #else
        element.tap()
        #endif
    }

    private func submit(_ san: String, in app: XCUIApplication) {
        for token in san { tap(app.buttons["san-key-token-\(token)"]) }
        tap(app.buttons["game-submit"])
    }

    private func capture(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testRecorderPersistsAndAllowsUndoAfterRelaunch() {
        let app = launch()
        defer { app.terminate() }
        capture("Setup", app)
        tap(app.buttons["game-mode-record"])
        tap(app.buttons["game-start"])
        submit("e4", in: app)
        XCTAssertTrue(app.staticTexts["game-turn"].wait(for: \.label, toEqual: "Black to move", timeout: 5))
        XCTAssertFalse(app.buttons["game-take-back"].exists)
        #if os(iOS)
        tap(app.segmentedControls.buttons["Board"].firstMatch)
        let squares = app.descendants(matching: .any)
        tap(squares["ChessUI.square.e7"].firstMatch)
        tap(squares["ChessUI.square.e5"].firstMatch)
        #else
        submit("e5", in: app)
        #endif
        XCTAssertTrue(app.staticTexts["game-turn"].wait(for: \.label, toEqual: "White to move", timeout: 5))
        capture("Recorded moves", app)
        app.terminate()
        enter(app)
        tap(app.buttons["game-resume"])
        tap(app.buttons["game-undo"])
        XCTAssertTrue(app.staticTexts["game-turn"].wait(for: \.label, toEqual: "Black to move", timeout: 5))
        tap(app.buttons["game-redo"])
        XCTAssertTrue(app.staticTexts["game-turn"].wait(for: \.label, toEqual: "White to move", timeout: 5))
        tap(app.buttons["game-pause"])
        tap(app.buttons["game-home"])
        XCTAssertTrue(app.buttons["quick-practice"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["home-profile-trends"].firstMatch.exists)
    }

    #if os(iOS)
    func testBlackReceivesOpeningAndCanRequestStockfishScore() {
        let app = launch()
        defer { app.terminate() }
        tap(app.segmentedControls.buttons["Black"].firstMatch)
        tap(app.buttons["game-score-mode"].firstMatch)
        tap(app.buttons["On Demand"].firstMatch)
        tap(app.buttons["game-start"])
        let turn = app.staticTexts["game-turn"]
        XCTAssertTrue(turn.wait(for: \.label, toEqual: "Black to move", timeout: 30))
        let score = app.staticTexts["game-score"]
        XCTAssertFalse(score.exists)
        tap(app.buttons["game-evaluate"])
        XCTAssertTrue(score.waitForExistence(timeout: 30))
        XCTAssertFalse(score.label.isEmpty)
        XCTAssertEqual(turn.label, "Black to move")
        capture("Stockfish on request", app)
    }

    func testCorrectionAndExplicitLibraryCopy() {
        let app = launch()
        defer { app.terminate() }
        tap(app.buttons["game-mode-record"])
        tap(app.buttons["game-start"])
        submit("e5", in: app)
        XCTAssertTrue(app.descendants(matching: .any)["game-input-error"].firstMatch.waitForExistence(timeout: 5))
        tap(app.buttons["san-key-clear"])
        submit("e4", in: app)
        submit("e5", in: app)
        tap(app.buttons["game-verify"])
        tap(app.buttons["game-review-previous"])
        tap(app.buttons["game-correct"])
        submit("c5", in: app)
        tap(app.alerts.buttons["game-confirm"].firstMatch)
        XCTAssertTrue(app.staticTexts["game-turn"].wait(for: \.label, toEqual: "White to move", timeout: 5))
        tap(app.buttons["game-finish"])
        tap(app.buttons["Draw by agreement"].firstMatch)
        tap(app.alerts.buttons["game-confirm"].firstMatch)
        XCTAssertTrue(app.buttons["game-export"].waitForExistence(timeout: 8))
        capture("Game result", app)
        for message in ["Saved to Library.", "This game is already in your Library."] {
            tap(app.buttons["game-library"])
            tap(app.alerts.buttons["game-library-confirm"].firstMatch)
            let text = app.descendants(matching: .any).matching(
                NSPredicate(format: "label CONTAINS %@", message)
            ).firstMatch
            XCTAssertTrue(text.waitForExistence(timeout: 8))
        }
        tap(app.buttons["game-done"])
        tap(app.buttons["game-home"])
        XCTAssertFalse(app.descendants(matching: .any)["home-profile-trends"].firstMatch.exists)
        if app.tabBars.buttons["Library"].exists {
            tap(app.tabBars.buttons["Library"].firstMatch)
        } else {
            tap(app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Library'")).firstMatch)
        }
        let search = app.searchFields.firstMatch
        tap(search)
        search.typeText("Imported game")
        XCTAssertTrue(app.buttons["library-game-number-5001"].waitForExistence(timeout: 6))
        XCTAssertFalse(app.buttons["library-game-number-5002"].exists)
    }
    #endif

    func testBundledMaiaReplyReviewAndTakeBack() {
        let app = launch()
        defer { app.terminate() }
        #if os(iOS)
        tap(app.segmentedControls.buttons["White"].firstMatch)
        #endif
        tap(app.buttons["game-start"])
        let key = app.buttons["san-key-token-e"]
        XCTAssertTrue(key.waitForExistence(timeout: 8))
        XCTAssertTrue(key.wait(for: \.isEnabled, toEqual: true, timeout: 30))
        let turn = app.staticTexts["game-turn"].label
        submit(turn == "White to move" ? "e4" : "e5", in: app)
        let undo = app.buttons["game-take-back"]
        XCTAssertTrue(undo.wait(for: \.isEnabled, toEqual: true, timeout: 10))
        XCTAssertTrue(key.wait(for: \.isEnabled, toEqual: true, timeout: 30))
        XCTAssertEqual(app.staticTexts["game-turn"].label, turn)
        XCTAssertFalse(app.descendants(matching: .any)["ChessUI.square.e4"].firstMatch.exists)
        capture("Maia reply", app)
        tap(app.buttons["game-verify"])
        tap(app.buttons["game-review-previous"])
        capture("Verify position", app)
        tap(app.buttons["game-review-back"])
        tap(undo)
        XCTAssertTrue(undo.wait(for: \.isEnabled, toEqual: false, timeout: 5))
        XCTAssertTrue(key.wait(for: \.isEnabled, toEqual: true, timeout: 8))
    }
}
