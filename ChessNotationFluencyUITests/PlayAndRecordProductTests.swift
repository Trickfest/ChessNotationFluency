import XCTest

/// Use the real Home route and the shipping adapters, with private throwaway
/// profile and local scoresheet directories unique to each test.
@MainActor
final class PlayAndRecordProductTests: XCTestCase {
    private func launch(additionalArguments: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = [
            "-functionalUITest", "-functionalProfileIdentity", UUID().uuidString,
            "-functionalPreserveProfile", "-designReduceMotion", "-ApplePersistenceIgnoreState", "YES"
        ] + additionalArguments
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
        #else
        // On a narrow iPad, the sidebar can open over Home rather than beside it.
        let hideSidebar = app.buttons["Hide Sidebar"].firstMatch
        if hideSidebar.exists, open.exists, hideSidebar.frame.maxX > open.frame.minX {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
            XCTAssertTrue(hideSidebar.waitForNonExistence(timeout: 4))
        }
        #endif
        tap(open)
        let ready = app.buttons.matching(NSPredicate(format: "identifier IN %@", ["game-start", "game-resume"]))
        XCTAssertTrue(ready.firstMatch.waitForExistence(timeout: 8))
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

    private func capture(_ name: String, _ source: XCUIScreenshotProviding) {
        let attachment = XCTAttachment(screenshot: source.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func checkOpening(_ expected: String, in app: XCUIApplication, review: Bool = false, line: UInt = #line) {
        let id = review ? "game-review-opening" : "game-opening"
        let opening = app.descendants(matching: .any)[id].firstMatch
        #if os(macOS)
        // AppKit exposes plain static text as its AXValue. The combined
        // name and ECO group on the scoresheet has an explicit AXLabel.
        if review {
            let match = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected), object: opening)
            XCTAssertEqual(XCTWaiter.wait(for: [match], timeout: 5), .completed, "Expected \(expected): \(opening)", line: line)
            return
        }
        #endif
        XCTAssertTrue(opening.wait(for: \.label, toEqual: expected, timeout: 5), "Expected \(expected): \(opening)", line: line)
    }

    func testAdvancedOtterOptionsPersistAndStayOutOfRecording() {
        let app = launch()
        defer { app.terminate() }
        #if os(macOS)
        let disclosure = app.disclosureTriangles["Advanced Options"].firstMatch
        let match = app.checkBoxes["game-match-rating"].firstMatch
        let speech = app.checkBoxes["game-speech"].firstMatch
        let variety = app.popUpButtons["game-move-variety"].firstMatch
        let choices = app.menuItems
        #else
        let disclosure = app.buttons["Advanced Options"].firstMatch
        let match = app.switches["game-match-rating"].firstMatch
        let speech = app.switches["game-speech"].firstMatch
        let variety = app.buttons["game-move-variety"].firstMatch
        let choices = app.buttons
        tap(app.segmentedControls.buttons["White"].firstMatch)
        #endif
        let player = app.steppers["game-player-rating"].firstMatch
        func expandOrCollapse() {
            #if os(macOS)
            // AppKit only toggles the disclosure triangle, not its text.
            XCTAssertTrue(disclosure.waitForExistence(timeout: 5))
            // The disclosure triangle can be below a short Mac window.
            // Coordinate clicks don't scroll the target into view.
            let viewport = app.scrollViews.containing(.disclosureTriangle, identifier: "Advanced Options").firstMatch
            if viewport.exists, !viewport.frame.contains(disclosure.frame) {
                viewport.scroll(byDeltaX: 0, deltaY: disclosure.frame.midY > viewport.frame.midY ? -360 : 360)
            }
            XCTAssertTrue(disclosure.wait(for: \.isHittable, toEqual: true, timeout: 5))
            disclosure.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5)).click()
            #else
            tap(disclosure)
            #endif
        }
        func checkVariety(_ expected: String, line: UInt = #line) {
            XCTAssertTrue(variety.waitForExistence(timeout: 5), line: line)
            #if os(macOS)
            XCTAssertEqual(variety.value as? String, expected, variety.debugDescription, line: line)
            #else
            XCTAssertEqual(variety.label, "Move variety, \(expected)", line: line)
            #endif
        }
        func chooseVariety(_ choice: String) {
            #if os(iOS)
            // A sliver of the menu can be hittable below the Duo's fold.
            // Bring its center into the actual app window before opening it.
            let window = app.windows.firstMatch
            if !window.frame.contains(variety.frame) {
                let middle = window.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.65))
                let top = window.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.25))
                middle.press(forDuration: 0.12, thenDragTo: top)
            }
            #endif
            tap(variety)
            tap(choices[choice].firstMatch)
        }
        XCTAssertFalse(match.exists)
        expandOrCollapse()
        capture("Advanced defaults", app)
        checkVariety("Balanced")
        XCTAssertTrue(player.waitForExistence(timeout: 5))
        XCTAssertFalse(player.isEnabled)
        tap(match)
        XCTAssertTrue(player.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        #if os(iOS)
        tap(player.buttons.element(boundBy: 0))
        #endif
        chooseVariety("Consistent")
        capture("Custom Otter setup", app)
        expandOrCollapse()
        tap(app.buttons["game-start"])
        let key = app.buttons["san-key-token-e"]
        XCTAssertTrue(key.wait(for: \.isEnabled, toEqual: true, timeout: 30))
        let turn = app.staticTexts["game-turn"].label
        submit(turn == "White to move" ? "e4" : "e5", in: app)
        XCTAssertTrue(app.staticTexts["game-reply"].waitForExistence(timeout: 30))
        XCTAssertTrue(key.wait(for: \.isEnabled, toEqual: true, timeout: 30))
        tap(app.buttons["game-options"])
        // Enable after the reply so checking persistence doesn't play audio.
        XCTAssertTrue(speech.waitForExistence(timeout: 5))
        let disabledSpeech = String(describing: speech.value)
        tap(speech)
        let enabledSpeech = String(describing: speech.value)
        XCTAssertNotEqual(enabledSpeech, disabledSpeech)
        expandOrCollapse()
        checkVariety("Consistent")
        XCTAssertTrue(player.isEnabled)
        chooseVariety("Adventurous")
        capture("Midgame Otter options", app)
        tap(app.buttons["Done"].firstMatch)
        tap(app.buttons["game-pause"])
        XCTAssertTrue(app.buttons["game-resume"].waitForExistence(timeout: 8))
        app.terminate()
        enter(app)
        tap(app.buttons["game-new"])
        XCTAssertTrue(speech.waitForExistence(timeout: 5))
        XCTAssertEqual(String(describing: speech.value), enabledSpeech)
        #if os(iOS)
        XCTAssertTrue(app.segmentedControls.buttons["White"].firstMatch.isSelected)
        #endif
        expandOrCollapse()
        checkVariety("Adventurous")
        tap(app.buttons["game-mode-record"])
        XCTAssertFalse(match.exists)
        XCTAssertFalse(variety.exists)
        XCTAssertFalse(disclosure.exists)
        XCTAssertFalse(speech.exists)
        tap(app.buttons["game-cancel-new"])
        tap(app.buttons["game-resume"])
        tap(app.buttons["game-options"])
        XCTAssertTrue(speech.waitForExistence(timeout: 5))
        XCTAssertEqual(String(describing: speech.value), enabledSpeech)
        tap(speech)
        expandOrCollapse()
        checkVariety("Adventurous")
        XCTAssertTrue(player.isEnabled)
        tap(match)
        XCTAssertTrue(player.wait(for: \.isEnabled, toEqual: false, timeout: 5))
        tap(app.buttons["Cancel"].firstMatch)
        tap(app.buttons["game-options"])
        XCTAssertTrue(speech.waitForExistence(timeout: 5))
        XCTAssertEqual(String(describing: speech.value), enabledSpeech)
        expandOrCollapse()
        checkVariety("Adventurous")
        XCTAssertTrue(player.isEnabled)
    }

    func testLongVariationKeepsKeypadUsableAndShowsFullNameInReview() {
        let app = launch(additionalArguments: ["-appAppearance", "dark"])
        defer { app.terminate() }
        tap(app.buttons["game-mode-record"])
        tap(app.buttons["game-start"])
        for move in ["c4", "f5", "e4"] { submit(move, in: app) }
        let variation = "English Opening: Anglo-Dutch Defense, Hickmann Gambit · A10"
        checkOpening(variation, in: app)
        let window = app.windows.firstMatch
        #if os(macOS)
        // Exercise the narrow two-column layout, including both the
        // scoresheet and the adjacent keypad. The content minimum is 760.
        if window.frame.width > 800 {
            window.coordinate(withNormalizedOffset: CGVector(dx: 0.995, dy: 0.995))
                .click(forDuration: 0.2, thenDragTo: window.coordinate(
                    withNormalizedOffset: CGVector(dx: 755 / window.frame.width, dy: 510 / window.frame.height)
                ))
        }
        XCTAssertLessThanOrEqual(window.frame.width, 800)
        checkOpening(variation, in: app)
        #endif
        let submitButton = app.buttons["game-submit"]
        XCTAssertTrue(window.frame.contains(submitButton.frame))
        XCTAssertTrue(submitButton.isHittable)
        capture("Long opening", window)
        tap(app.buttons["game-verify"])
        checkOpening(variation, in: app, review: true)
        capture("Full variation", window)
        tap(app.buttons["game-review-previous"])
        checkOpening("English Opening: Anglo-Dutch Defense · A10", in: app, review: true)
    }

    private func checkBoard(_ app: XCUIApplication, whiteAtBottom: Bool, line: UInt = #line) {
        let squares = app.descendants(matching: .any)
        let a1 = squares["ChessUI.square.a1"].firstMatch
        let h8 = squares["ChessUI.square.h8"].firstMatch
        XCTAssertTrue(a1.waitForExistence(timeout: 5), line: line)
        XCTAssertTrue(h8.waitForExistence(timeout: 5), line: line)
        let oriented = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            MainActor.assumeIsolated {
                let a = a1.frame
                let h = h8.frame
                return whiteAtBottom ? a.midX < h.midX && a.midY > h.midY : a.midX > h.midX && a.midY < h.midY
            }
        }, object: a1)
        XCTAssertEqual(XCTWaiter.wait(for: [oriented], timeout: 5), .completed,
                       "Unexpected board orientation: \(a1.frame), \(h8.frame)", line: line)
    }

    func testStartOverOnlyRemovesTheGameAfterConfirmation() {
        let app = launch()
        defer { app.terminate() }
        tap(app.buttons["game-mode-record"])
        tap(app.buttons["game-start"])
        submit("e4", in: app)
        tap(app.buttons["game-pause"])
        XCTAssertTrue(app.buttons["game-resume"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["game-save-exit"].exists)
        XCTAssertTrue(app.buttons["game-abandon"].exists)
        XCTAssertFalse(app.buttons["game-start"].exists)
        capture("Paused recording", app)

        tap(app.buttons["game-new"])
        XCTAssertTrue(app.buttons["game-start"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["game-rating"].firstMatch.exists)
        tap(app.buttons["game-mode-otter"])
        tap(app.buttons["game-start"])
        #if os(macOS)
        let dialog = app.sheets.buttons
        #else
        let dialog = app.alerts.buttons
        #endif
        let confirm = dialog["game-confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        capture("Replace saved game", app)
        tap(dialog["Cancel"].firstMatch)
        tap(app.buttons["game-cancel-new"])
        tap(app.buttons["game-abandon"])
        tap(dialog["Cancel"].firstMatch)
        tap(app.buttons["game-resume"])
        checkOpening("King's Pawn Game · B00", in: app)

        tap(app.buttons["game-pause"])
        tap(app.buttons["game-new"])
        tap(app.buttons["game-start"])
        tap(confirm)
        let undo = app.buttons["game-undo"]
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        XCTAssertFalse(undo.isEnabled)
        XCTAssertFalse(app.descendants(matching: .any)["game-opening"].firstMatch.exists)
        tap(app.buttons["game-pause"])
        tap(app.buttons["game-abandon"])
        tap(confirm)
        XCTAssertTrue(app.buttons["game-start"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["game-resume"].exists)
        app.terminate()
        enter(app)
        XCTAssertTrue(app.buttons["game-start"].exists)
        XCTAssertFalse(app.buttons["game-resume"].exists)
    }

    #if os(macOS)
    func testHardwareKeypadChoiceSurvivesRelaunch() {
        let app = launch()
        defer { app.terminate() }
        tap(app.buttons["game-mode-record"])
        tap(app.buttons["game-start"])
        let key = app.buttons["san-key-token-e"]
        let toggle = app.buttons["game-keypad-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        if !key.exists { tap(toggle) }
        XCTAssertTrue(key.waitForExistence(timeout: 5))
        tap(toggle)
        XCTAssertTrue(key.waitForNonExistence(timeout: 5))
        tap(app.buttons["game-pause"])
        XCTAssertTrue(app.buttons["game-resume"].waitForExistence(timeout: 5))
        app.terminate()
        enter(app)
        tap(app.buttons["game-resume"])
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        XCTAssertFalse(key.exists)
        tap(toggle)
        XCTAssertTrue(key.waitForExistence(timeout: 5))
    }
    #endif

    func testRecorderPersistsAndAllowsUndoAfterRelaunch() {
        let app = launch()
        defer { app.terminate() }
        capture("Setup", app)
        tap(app.buttons["game-mode-record"])
        tap(app.buttons["game-start"])
        submit("e4", in: app)
        checkOpening("King's Pawn Game · B00", in: app)
        XCTAssertTrue(app.staticTexts["game-turn"].wait(for: \.label, toEqual: "Black to move", timeout: 5))
        XCTAssertFalse(app.buttons["game-take-back"].exists)
        #if os(iOS)
        tap(app.segmentedControls.buttons["Board"].firstMatch)
        checkBoard(app, whiteAtBottom: true)
        tap(app.buttons["game-flip-board"])
        checkBoard(app, whiteAtBottom: false)
        let squares = app.descendants(matching: .any)
        tap(squares["ChessUI.square.e7"].firstMatch)
        tap(squares["ChessUI.square.e5"].firstMatch)
        #else
        submit("e5", in: app)
        #endif
        XCTAssertTrue(app.staticTexts["game-turn"].wait(for: \.label, toEqual: "White to move", timeout: 5))
        checkOpening("King's Pawn Game · C20", in: app)
        capture("Recorded moves", app)
        app.terminate()
        enter(app)
        tap(app.buttons["game-resume"])
        checkOpening("King's Pawn Game · C20", in: app)
        #if os(iOS)
        checkBoard(app, whiteAtBottom: false)
        tap(app.segmentedControls.buttons["Notation"].firstMatch)
        XCTAssertTrue(app.buttons["game-submit"].waitForExistence(timeout: 5))
        tap(app.segmentedControls.buttons["Board"].firstMatch)
        checkBoard(app, whiteAtBottom: false)
        #endif
        tap(app.buttons["game-undo"])
        checkOpening("King's Pawn Game · B00", in: app)
        XCTAssertTrue(app.staticTexts["game-turn"].wait(for: \.label, toEqual: "Black to move", timeout: 5))
        tap(app.buttons["game-redo"])
        checkOpening("King's Pawn Game · C20", in: app)
        #if os(iOS)
        checkBoard(app, whiteAtBottom: false)
        #endif
        XCTAssertTrue(app.staticTexts["game-turn"].wait(for: \.label, toEqual: "White to move", timeout: 5))
        tap(app.buttons["game-pause"])
        tap(app.buttons["game-save-exit"])
        XCTAssertTrue(app.buttons["quick-practice"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["home-profile-trends"].firstMatch.exists)
    }

    #if os(iOS)
    func testRecordingAndSavedGameAdaptToAccessibilityText() {
        let app = launch(additionalArguments: ["-designDynamicType", "accessibility3"])
        defer { app.terminate() }
        tap(app.buttons["game-mode-record"])
        tap(app.buttons["game-start"])
        tap(app.segmentedControls.buttons["Board"].firstMatch)
        let flip = app.buttons["game-flip-board"]
        XCTAssertTrue(flip.waitForExistence(timeout: 5))
        // The two labels can't share one row without splitting words on a phone.
        XCTAssertGreaterThanOrEqual(flip.frame.minY, app.staticTexts["game-turn"].frame.maxY)
        tap(flip)
        checkBoard(app, whiteAtBottom: false)
        capture("Large type board", app)
        tap(app.buttons["game-pause"])
        let resume = app.buttons["game-resume"]
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        capture("Large type pause", app)
        tap(app.buttons["game-new"])
        tap(app.buttons["game-cancel-new"])
        tap(resume)
        checkBoard(app, whiteAtBottom: false)
    }

    private func checkMoveControls(_ app: XCUIApplication, _ state: String) {
        let window = app.windows.firstMatch
        let bounds = window.frame
        // After a rotation, app.screenshot() can crop landscape to the old portrait bounds.
        if bounds.width > bounds.height && bounds.origin == .zero && app.state == .runningForeground {
            capture(state, XCUIScreen.main)
        } else {
            capture(state, window)
        }
        // A tap can scroll an offscreen button into view, masking a layout regression.
        let submit = app.buttons["game-submit"]
        let button = submit.frame
        // Transformed frames can report 43.99999999999989 for a 44-point button.
        XCTAssertGreaterThanOrEqual(button.height, 44 - 0.001, "\(state): \(button) in \(bounds)")
        XCTAssertTrue(bounds.contains(button), "\(state): \(button) outside \(bounds)")
        XCTAssertTrue(submit.isHittable)
        let narrowPortrait = bounds.width < 600 && bounds.width < bounds.height
        XCTAssertTrue(app.navigationBars[narrowPortrait ? "Play Otter" : "Play Against Otter"].exists)
    }

    func testPortraitOtterTitleAndMoveControlsStayVisible() {
        let original = XCUIDevice.shared.orientation
        XCUIDevice.shared.orientation = .portrait
        defer {
            if original.isLandscape || original.isPortrait { XCUIDevice.shared.orientation = original }
        }
        // Enlarged type puts Verify Position and Take Back on separate rows.
        let isPad = UIDevice.current.userInterfaceIdiom == .pad
        let app = launch(additionalArguments: isPad ? ["-designDynamicType", "xxxLarge"] : [])
        defer { app.terminate() }
        tap(app.segmentedControls.buttons["White"].firstMatch)
        tap(app.buttons["game-start"])
        tap(app.buttons["san-key-token-e"])
        tap(app.buttons["san-key-token-4"])
        checkMoveControls(app, "Ready to play")
        tap(app.buttons["game-submit"])
        XCTAssertTrue(app.staticTexts["game-reply"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.descendants(matching: .any)["game-opening"].firstMatch.exists)
        checkMoveControls(app, "Otter reply")
        tap(app.buttons["game-options"])
        tap(app.buttons["game-score-mode"].firstMatch)
        tap(app.buttons["Live"].firstMatch)
        tap(app.buttons["Done"].firstMatch)
        XCTAssertTrue(app.staticTexts["game-score"].waitForExistence(timeout: 30))
        checkMoveControls(app, "Live evaluation")
    }

    func testOtterDraftAndControlsAcrossRotation() {
        let original = XCUIDevice.shared.orientation
        XCUIDevice.shared.orientation = .portrait
        let app = launch()
        defer {
            app.terminate()
            if original.isLandscape || original.isPortrait { XCUIDevice.shared.orientation = original }
        }
        tap(app.segmentedControls.buttons["White"].firstMatch)
        tap(app.buttons["game-start"])
        tap(app.buttons["san-key-token-N"])
        let toggle = app.buttons["game-keypad-toggle"]
        if toggle.exists {
            tap(toggle)
            XCTAssertFalse(app.buttons["san-key-token-N"].exists)
            checkMoveControls(app, "Physical keyboard")
            tap(toggle)
        }
        // The interface orientation changes before the window finishes resizing.
        // With a system side rail, turning the device may leave the active
        // display fixed. Still require the controls and the draft to survive.
        let window = app.windows.firstMatch
        let hasSideRail = app.buttons["game-pause"].frame.maxY < app.buttons["game-options"].frame.minY
        let initial = window.frame.size
        let rotated = CGSize(width: initial.height, height: initial.width)
        XCUIDevice.shared.orientation = .landscapeLeft
        if window.wait(for: \.frame.size, toEqual: rotated, timeout: 6) {
            checkMoveControls(app, "Rotated")
        } else {
            XCTAssertTrue(hasSideRail, "Expected the window to rotate from \(initial)")
            XCTAssertEqual(window.frame.size, initial)
            XCTAssertTrue(XCUIDevice.shared.orientation.isLandscape)
            checkMoveControls(app, "Fixed display after device turn")
        }
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(window.wait(for: \.frame.size, toEqual: initial, timeout: 6))
        checkMoveControls(app, "Original layout")
        submit("f3", in: app)
        XCTAssertTrue(app.staticTexts["game-reply"].waitForExistence(timeout: 30))
        tap(app.buttons["game-verify"])
        tap(app.buttons["game-review-previous"])
        XCTAssertTrue(app.descendants(matching: .any)["game-review-turn"].firstMatch.label.contains("Nf3"))
    }

    func testAccessibilityScoresheetCanReachBothEnds() {
        let original = XCUIDevice.shared.orientation
        XCUIDevice.shared.orientation = .portrait
        let app = launch(additionalArguments: ["-designDynamicType", "accessibility3"])
        defer {
            app.terminate()
            if original.isLandscape || original.isPortrait { XCUIDevice.shared.orientation = original }
        }
        tap(app.buttons["game-score-mode"].firstMatch)
        tap(app.buttons["Live"].firstMatch)
        // On a 13-inch iPad at accessibility sizes the top of Start Game
        // can be hittable while its center lies under the home indicator.
        // Scroll the setup page first; don't retry or mask a missed tap.
        let window = app.windows.firstMatch
        let start = app.buttons["game-start"]
        if !window.frame.contains(start.frame) {
            let from = window.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.65))
            let to = window.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.25))
            from.press(forDuration: 0.12, thenDragTo: to)
        }
        XCTAssertTrue(window.frame.contains(start.frame), "Start Game is not fully visible")
        tap(start)
        XCTAssertTrue(app.buttons["game-pause"].waitForExistence(timeout: 8), "Game did not start")
        XCTAssertTrue(app.staticTexts["game-score"].waitForExistence(timeout: 30))
        let moves = app.descendants(matching: .any)["game-moves"].firstMatch
        // On very short screens keyboard focus can scroll to the entry field.
        // Check both ends using real drags, without letting XCTest tap to scroll.
        let middle = window.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.55))
        if moves.frame.minY < app.navigationBars.firstMatch.frame.maxY {
            let bottom = window.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.87))
            middle.press(forDuration: 0.12, thenDragTo: bottom)
        }
        capture("Accessibility headings", window)
        XCTAssertGreaterThanOrEqual(moves.frame.minY, app.navigationBars.firstMatch.frame.maxY)
        let submit = app.buttons["game-submit"]
        if !window.frame.contains(submit.frame) {
            let top = window.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.15))
            middle.press(forDuration: 0.12, thenDragTo: top)
        }
        checkMoveControls(app, "Accessibility size")
    }
    #endif

    func testBlackReceivesOpeningAndCanRequestArasanScore() {
        let app = launch()
        defer { app.terminate() }
        #if os(macOS)
        tap(app.radioButtons["game-side-black"].firstMatch)
        tap(app.popUpButtons["game-score-mode"].firstMatch)
        tap(app.menuItems["On Demand"].firstMatch)
        #else
        tap(app.segmentedControls.buttons["Black"].firstMatch)
        tap(app.buttons["game-score-mode"].firstMatch)
        tap(app.buttons["On Demand"].firstMatch)
        #endif
        tap(app.buttons["game-start"])
        // The turn can appear as a heading on macOS.
        let turn = app.descendants(matching: .any)["game-turn"].firstMatch
        XCTAssertTrue(turn.wait(for: \.label, toEqual: "Black to move", timeout: 30))
        XCTAssertTrue(app.staticTexts["game-reply"].exists)
        let score = app.staticTexts["game-score"]
        XCTAssertFalse(score.exists)
        tap(app.buttons["game-evaluate"])
        XCTAssertTrue(score.waitForExistence(timeout: 30))
        #if os(macOS)
        // AppKit exposes this plain Text as AXValue.
        XCTAssertFalse(try XCTUnwrap(score.value as? String).isEmpty)
        #else
        XCTAssertFalse(score.label.isEmpty)
        #endif
        XCTAssertEqual(turn.label, "Black to move")
        capture("Arasan on request", app)
    }

    #if os(iOS)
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
        checkOpening("King's Pawn Game · C20", in: app, review: true)
        tap(app.buttons["game-review-previous"])
        checkOpening("King's Pawn Game · B00", in: app, review: true)
        tap(app.buttons["game-correct"])
        submit("c5", in: app)
        tap(app.alerts.buttons["game-confirm"].firstMatch)
        XCTAssertTrue(app.staticTexts["game-turn"].wait(for: \.label, toEqual: "White to move", timeout: 5))
        checkOpening("Sicilian Defense · B20", in: app)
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
        // A selected split-view row on iPad can be static text rather than a button.
        let rows = app.descendants(matching: .any)
        XCTAssertTrue(rows["library-game-number-5001"].firstMatch.waitForExistence(timeout: 6))
        XCTAssertFalse(rows["library-game-number-5002"].firstMatch.exists)
    }
    #endif

    func testBundledOtterReplyReviewAndTakeBack() {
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
        capture("Otter reply", app)
        tap(app.buttons["game-verify"])
        tap(app.buttons["game-review-previous"])
        capture("Verify position", app)
        let whiteAtBottom = turn == "White to move"
        checkBoard(app, whiteAtBottom: whiteAtBottom)
        tap(app.buttons["game-flip-board"])
        checkBoard(app, whiteAtBottom: !whiteAtBottom)
        tap(app.buttons["game-review-next"])
        checkBoard(app, whiteAtBottom: !whiteAtBottom)
        tap(app.buttons["game-review-back"])
        XCTAssertEqual(app.staticTexts["game-turn"].label, turn)
        XCTAssertFalse(app.buttons["game-flip-board"].exists)
        tap(app.buttons["game-verify"])
        checkBoard(app, whiteAtBottom: !whiteAtBottom)
        tap(app.buttons["game-review-back"])
        tap(undo)
        XCTAssertTrue(undo.wait(for: \.isEnabled, toEqual: false, timeout: 5))
        XCTAssertTrue(key.wait(for: \.isEnabled, toEqual: true, timeout: 8))
    }
}
