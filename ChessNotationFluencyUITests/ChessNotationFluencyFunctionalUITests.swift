import XCTest

/// Focused coverage for the ordinary, catalog-backed application path.
///
/// The larger launch-test suite intentionally remains fixture-driven so the
/// approved 35-state visual contract stays independently reviewable.
final class ChessNotationFluencyFunctionalUITests: XCTestCase {
    @MainActor
    func testCatalogBackedConfigurationStartsARealSANToBoardSession() {
        let app = launchFunctionalApp(reducesMotion: false)
        defer { app.terminate() }

        XCTAssertTrue(app.buttons["customize-practice"].waitForExistence(timeout: 5))
        app.buttons["customize-practice"].tap()

        XCTAssertTrue(element(in: app, identifier: "practice-root").waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["direction-board-to-san"].exists)
        XCTAssertTrue(element(in: app, identifier: "answer-method").exists)

        app.buttons["direction-san-to-board"].tap()
        XCTAssertFalse(element(in: app, identifier: "answer-method").exists)

        let startPractice = app.buttons["start-practice"]
        XCTAssertTrue(startPractice.exists)
        scrollUntilHittable(startPractice, in: app)
        XCTAssertTrue(startPractice.isHittable)
        startPractice.tap()

        assertLivePhase("awaitingBoardMove", in: app)
        assertLiveTrainingFoundation(in: app)
        XCTAssertTrue(element(in: app, identifier: "board-move-instruction").exists)
        XCTAssertFalse(element(in: app, identifier: "san-keypad").exists)

        // d2-d4 is legal in the position, but it is not the source game's e4.
        tapBoardMove(from: "d2", to: "d4", in: app)
        assertLivePhase("showingCorrection", in: app)
        XCTAssertTrue(element(in: app, identifier: "training-feedback").exists)

        // The wrong legal attempt must leave the source timeline untouched so
        // the expected e2-e4 can still complete the same exercise.
        tapBoardMove(from: "e2", to: "e4", in: app)
        assertLivePhase("completedExercise", in: app)

        // Continue through the real ...e5 opponent reply and prove that the
        // next SAN-to-Board exercise becomes interactive after that animation.
        continueToNextExercise(in: app)
        assertLivePhase("awaitingBoardMove", in: app)
        XCTAssertTrue(element(in: app, identifier: "board-move-instruction").exists)
        tapBoardMove(from: "g1", to: "f3", in: app)
        assertLivePhase("completedExercise", in: app)
    }

    @MainActor
    func testQuickPracticeKeypadCorrectionAndThreeMoveSummary() {
        let app = launchFunctionalApp()
        defer { app.terminate() }

        XCTAssertTrue(app.buttons["quick-practice"].waitForExistence(timeout: 5))
        app.buttons["quick-practice"].tap()

        assertLivePhase("awaitingSAN", in: app)
        assertLiveTrainingFoundation(in: app)
        XCTAssertTrue(element(in: app, identifier: "san-keypad").exists)

        let sanAnswer = element(in: app, identifier: "san-answer")
        let castleKingside = app.buttons["Castle kingside"]
        scrollUntilHittable(castleKingside, in: app)
        XCTAssertTrue(castleKingside.isHittable)
        castleKingside.tap()
        XCTAssertTrue(waitForValue("O-O", on: sanAnswer, timeout: 3))
        let clearNotation = app.buttons["Clear notation answer"]
        scrollUntilHittable(clearNotation, in: app)
        XCTAssertTrue(clearNotation.isHittable)
        clearNotation.tap()
        let castleQueenside = app.buttons["Castle queenside"]
        scrollUntilHittable(castleQueenside, in: app)
        XCTAssertTrue(castleQueenside.isHittable)
        castleQueenside.tap()
        XCTAssertTrue(waitForValue("O-O-O", on: sanAnswer, timeout: 3))
        scrollUntilHittable(clearNotation, in: app)
        XCTAssertTrue(clearNotation.isHittable)
        clearNotation.tap()

        // Exercise 1 is e4. Exercise keypad editing before submitting e3 as a
        // deliberately noncanonical/wrong answer.
        tapSAN("e5", in: app)
        let delete = app.buttons["Delete last character"]
        scrollUntilHittable(delete, in: app)
        XCTAssertTrue(delete.isHittable)
        delete.tap()
        tapSAN("3", in: app)
        submitSAN(in: app)

        assertLivePhase("showingCorrection", in: app)
        XCTAssertTrue(element(in: app, identifier: "training-feedback").exists)
        XCTAssertTrue(app.staticTexts["Incorrect"].exists)
        XCTAssertFalse(app.buttons["training-primary-action"].exists)
        XCTAssertTrue(app.buttons["check-answer"].exists)

        let clear = app.buttons["Clear notation answer"]
        scrollUntilHittable(clear, in: app)
        XCTAssertTrue(clear.isHittable)
        clear.tap()
        tapSAN("e4", in: app)
        submitSAN(in: app)

        assertLivePhase("completedExercise", in: app)
        XCTAssertTrue(element(in: app, identifier: "training-feedback").exists)
        XCTAssertTrue(app.staticTexts["Correct"].exists)
        XCTAssertFalse(app.staticTexts["Move accepted"].exists)
        XCTAssertFalse(app.staticTexts["Continue when you are ready for the opponent’s reply."].exists)
        XCTAssertTrue(app.buttons["training-primary-action"].exists)
        continueToNextExercise(in: app)

        // The forced catalog checkpoint then follows the real mainline with
        // ...e5, Nf3 ...Nc6, and Bc4.
        assertLivePhase("awaitingSAN", in: app)
        tapSAN("Nf3", in: app)
        submitSAN(in: app)
        assertLivePhase("completedExercise", in: app)
        continueToNextExercise(in: app)

        assertLivePhase("awaitingSAN", in: app)
        tapSAN("Bc4", in: app)
        submitSAN(in: app)
        assertLivePhase("completedExercise", in: app)
        continueToNextExercise(in: app)

        XCTAssertTrue(app.staticTexts["summary-title"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["summary-done"].exists)
        let metrics = element(in: app, identifier: "session-summary-metrics")
        XCTAssertTrue(metrics.exists)
        XCTAssertTrue(waitForValue("3 moves, 2 first try, 4 attempts", on: metrics, timeout: 3))
    }

    @MainActor
    func testInjectedPhysicalKeyboardStateHidesKeypadAndManualShowRecoversIt() {
        let app = launchFunctionalApp(keyboardArgument: "-functionalKeyboardConnected")
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)

        XCTAssertFalse(element(in: app, identifier: "san-keypad").exists)
        let showKeypad = app.buttons["show-san-keypad"]
        XCTAssertTrue(showKeypad.waitForExistence(timeout: 3))
        scrollUntilHittable(showKeypad, in: app)
        XCTAssertTrue(showKeypad.isHittable)
        showKeypad.tap()
        XCTAssertTrue(element(in: app, identifier: "san-keypad").waitForExistence(timeout: 3))
    }

    @MainActor
    private func launchFunctionalApp(
        keyboardArgument: String = "-functionalKeyboardDisconnected",
        reducesMotion: Bool = true,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-functionalUITest",
            "-functionalGameID", "giuoco-en-passant",
            "-functionalCheckpointID", "opening-white",
            keyboardArgument,
        ]
        if reducesMotion {
            app.launchArguments.append("-designReduceMotion")
        }
        app.launch()

        XCTAssertTrue(
            element(in: app, identifier: "home-root").waitForExistence(timeout: 6),
            "Functional launch did not reach Home",
            file: file,
            line: line
        )
        return app
    }

    @MainActor
    private func assertLiveTrainingFoundation(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(element(in: app, identifier: "training-board").waitForExistence(timeout: 5), file: file, line: line)
        XCTAssertTrue(element(in: app, identifier: "training-panel").exists, file: file, line: line)
        XCTAssertTrue(element(in: app, identifier: "training-prompt").exists, file: file, line: line)
        XCTAssertTrue(element(in: app, identifier: "training-scoresheet").exists, file: file, line: line)
        XCTAssertTrue(app.buttons["pause-practice"].exists, file: file, line: line)
    }

    @MainActor
    private func assertLivePhase(
        _ expectedPhase: String,
        in app: XCUIApplication,
        timeout: TimeInterval = 5,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let marker = element(in: app, identifier: "live-session-phase")
        XCTAssertTrue(marker.waitForExistence(timeout: timeout), "Missing live-session marker", file: file, line: line)
        XCTAssertTrue(
            waitForValue(expectedPhase, on: marker, timeout: timeout),
            "Expected live phase \(expectedPhase); found \(String(describing: marker.value))",
            file: file,
            line: line
        )
    }

    @MainActor
    private func submitSAN(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let button = app.buttons["check-answer"]
        XCTAssertTrue(button.waitForExistence(timeout: 3), file: file, line: line)
        scrollUntilHittable(button, in: app)
        XCTAssertTrue(button.isHittable, file: file, line: line)
        button.tap()
    }

    @MainActor
    private func continueToNextExercise(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let button = app.buttons["training-primary-action"]
        XCTAssertTrue(button.waitForExistence(timeout: 3), file: file, line: line)
        scrollUntilHittable(button, in: app)
        XCTAssertTrue(button.isHittable, file: file, line: line)
        button.tap()
    }

    @MainActor
    private func tapSAN(
        _ san: String,
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        for character in san {
            let label: String
            switch character {
            case "K": label = "King"
            case "Q": label = "Queen"
            case "R": label = "Rook"
            case "B": label = "Bishop"
            case "N": label = "Knight"
            case "a"..."h": label = "File \(character)"
            case "1"..."8": label = "Rank \(character)"
            case "x": label = "Capture"
            case "+": label = "Check"
            case "#": label = "Checkmate"
            default:
                XCTFail("Unsupported one-character SAN test token \(character)", file: file, line: line)
                continue
            }

            let button = app.buttons[label]
            scrollUntilHittable(button, in: app)
            XCTAssertTrue(button.waitForExistence(timeout: 3), "Missing keypad button \(label)", file: file, line: line)
            XCTAssertTrue(button.isHittable, "Keypad button \(label) is not hittable", file: file, line: line)
            button.tap()
        }
    }

    @MainActor
    private func tapBoardMove(
        from source: String,
        to destination: String,
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let sourceSquare = element(in: app, identifier: "ChessUI.square.\(source)")
        let destinationSquare = element(in: app, identifier: "ChessUI.square.\(destination)")
        XCTAssertTrue(sourceSquare.waitForExistence(timeout: 3), "Missing board square \(source)", file: file, line: line)
        XCTAssertTrue(destinationSquare.waitForExistence(timeout: 3), "Missing board square \(destination)", file: file, line: line)
        XCTAssertTrue(sourceSquare.isHittable, "Board square \(source) is not hittable", file: file, line: line)
        XCTAssertTrue(destinationSquare.isHittable, "Board square \(destination) is not hittable", file: file, line: line)
        sourceSquare.tap()
        destinationSquare.tap()
    }

    @MainActor
    private func scrollUntilHittable(_ element: XCUIElement, in app: XCUIApplication) {
        // SwiftUI's LazyVGrid may omit offscreen keypad keys from the
        // accessibility tree. Rewind toward the top first, then scan down.
        var attempts = 0
        while !element.isHittable, attempts < 4 {
            app.swipeDown()
            attempts += 1
        }

        attempts = 0
        while !element.isHittable, attempts < 8 {
            app.swipeUp()
            attempts += 1
        }
    }

    @MainActor
    private func waitForValue(
        _ value: String,
        on element: XCUIElement,
        timeout: TimeInterval
    ) -> Bool {
        let predicate = NSPredicate(format: "value == %@", value)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
    }

    @MainActor
    private func element(in app: XCUIApplication, identifier: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(identifier: identifier)
            .firstMatch
    }
}
