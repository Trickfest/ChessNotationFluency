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

        // Show Move is the Read & Play escape hatch. It applies the source
        // move without fabricating a correct learner attempt.
        let preMoveFEN = element(in: app, identifier: "live-board-fen").value as? String
        let showMove = app.buttons["show-answer"]
        XCTAssertTrue(showMove.waitForExistence(timeout: 3))
        XCTAssertEqual(showMove.label, "Show Move")
        showMove.tap()
        assertLivePhase("completedExercise", in: app)
        XCTAssertEqual(
            element(in: app, identifier: "training-feedback").label,
            "Move shown, e4"
        )
        XCTAssertFalse(app.staticTexts["Correct"].exists)
        XCTAssertNotEqual(
            element(in: app, identifier: "live-board-fen").value as? String,
            preMoveFEN
        )

        // Continue through the real ...e5 opponent reply and prove that the
        // next SAN-to-Board exercise becomes interactive after that animation.
        continueToNextExercise(in: app)
        assertLivePhase("awaitingBoardMove", in: app)
        XCTAssertTrue(element(in: app, identifier: "board-move-instruction").exists)
        tapBoardMove(from: "g1", to: "f3", in: app)
        assertLivePhase("awaitingBoardMove", in: app)
        XCTAssertFalse(app.buttons["training-primary-action"].exists)
    }

    @MainActor
    func testSANToBoardWrongMoveCanStillBeCorrected() {
        let app = launchFunctionalApp(correctAdvanceDelay: 3)
        defer { app.terminate() }

        startSANToBoardPractice(in: app)
        assertLivePhase("awaitingBoardMove", in: app)

        tapBoardMove(from: "d2", to: "d4", in: app)
        assertLivePhase("showingCorrection", in: app)
        XCTAssertTrue(app.buttons["show-answer"].exists)

        tapBoardMove(from: "e2", to: "e4", in: app)
        assertImmediateLivePhase("completedExercise", in: app)
        XCTAssertEqual(element(in: app, identifier: "training-feedback").label, "Correct")
        XCTAssertFalse(app.buttons["training-primary-action"].exists)
        assertLivePhase("awaitingBoardMove", in: app)
    }

    @MainActor
    func testMultipleChoiceCorrectAnswerAdvancesAutomatically() {
        let app = launchFunctionalApp(correctAdvanceDelay: 3)
        defer { app.terminate() }

        XCTAssertTrue(app.buttons["customize-practice"].waitForExistence(timeout: 5))
        app.buttons["customize-practice"].tap()
        XCTAssertTrue(element(in: app, identifier: "practice-root").waitForExistence(timeout: 3))

        let multipleChoice = app.buttons["Multiple Choice"]
        XCTAssertTrue(multipleChoice.waitForExistence(timeout: 3))
        multipleChoice.tap()

        let startPractice = app.buttons["start-practice"]
        scrollUntilHittable(startPractice, in: app)
        XCTAssertTrue(startPractice.isHittable)
        startPractice.tap()

        assertLivePhase("awaitingSAN", in: app)
        let correctChoice = app.buttons["choice-e4"]
        XCTAssertTrue(correctChoice.waitForExistence(timeout: 3))
        correctChoice.tap()

        assertImmediateLivePhase("completedExercise", in: app)
        XCTAssertEqual(element(in: app, identifier: "training-feedback").label, "Correct")
        XCTAssertFalse(app.buttons["training-primary-action"].exists)
        assertLivePhase("awaitingSAN", in: app)
    }

    #if os(iOS)
    @MainActor
    func testCompactMultipleChoiceKeepsAllFourAnswersVisible() {
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }

        let app = launchFunctionalApp(
            gameID: "sicilian-long-endgame",
            checkpointID: "endgame-white",
            correctAdvanceDelay: 0.1
        )
        defer { app.terminate() }

        startMultipleChoicePractice(in: app)
        assertLivePhase("awaitingSAN", in: app)

        chooseMultipleChoice("b3", in: app)
        assertLivePhase("awaitingSAN", in: app)
        chooseMultipleChoice("Kb2", in: app)
        assertLivePhase("awaitingSAN", in: app)

        XCTAssertTrue(app.buttons["choice-Kc3"].waitForExistence(timeout: 3))
        assertCompactMultipleChoiceGeometry(expectedCount: 4, in: app)
        XCTAssertFalse(app.staticTexts["Choose one answer above"].exists)
    }
    #endif

    @MainActor
    func testPauseDuringCorrectCueDefersAdvanceUntilResume() {
        let app = launchFunctionalApp(correctAdvanceDelay: 3)
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)
        tapSAN("e4", in: app)
        submitSAN(in: app)
        assertImmediateLivePhase("completedExercise", in: app)

        app.buttons["pause-practice"].tap()
        XCTAssertTrue(app.staticTexts["pause-title"].waitForExistence(timeout: 3))

        let noAutomaticAdvance = XCTestExpectation(
            description: "Correct-answer handoff remains cancelled while paused"
        )
        noAutomaticAdvance.isInverted = true
        XCTAssertEqual(
            XCTWaiter.wait(for: [noAutomaticAdvance], timeout: 3.25),
            .completed
        )
        XCTAssertTrue(app.staticTexts["pause-title"].exists)

        app.buttons["resume-practice"].tap()
        assertImmediateLivePhase("completedExercise", in: app)
        XCTAssertEqual(element(in: app, identifier: "training-feedback").label, "Correct")
        XCTAssertFalse(app.buttons["training-primary-action"].exists)
        assertLivePhase("awaitingSAN", in: app)
    }

    @MainActor
    func testReplayCapturePreservesPartialAnswerAndShownResultsStayHonest() {
        let app = launchFunctionalApp(
            checkpointID: "middlegame-white",
            reducesMotion: false
        )
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)

        let positionMarker = element(in: app, identifier: "live-board-fen")
        XCTAssertTrue(positionMarker.waitForExistence(timeout: 3))
        guard let postCaptureFEN = positionMarker.value as? String else {
            XCTFail("Live board marker did not expose a FEN string")
            return
        }
        let sanAnswer = element(in: app, identifier: "san-answer")
        tapSAN("B", in: app)
        XCTAssertTrue(waitForValue("B", on: sanAnswer, timeout: 3))

        let replay = app.buttons["replay-move"]
        XCTAssertTrue(replay.waitForExistence(timeout: 3))
        scrollUntilHittable(replay, in: app)
        XCTAssertTrue(replay.isHittable)
        replay.tap()

        // The forced target is 11.Bxd4. Replay must first restore the exact
        // pre-capture position (including the knight on d4), then return to the
        // same post-capture FEN without touching the partial answer or phase.
        let replayStage = element(in: app, identifier: "live-move-replay-stage")
        XCTAssertEqual(replayStage.value as? String, "restored")
        XCTAssertEqual(
            positionMarker.value as? String,
            "r1b2rk1/1pppnpp1/pb3q1p/4p3/1PBnP3/P1NPBN2/2P2PPP/R2QR1K1 w - - 2 11"
        )
        XCTAssertTrue(waitForValue("idle", on: replayStage, timeout: 3))
        XCTAssertTrue(waitForValue(postCaptureFEN, on: positionMarker, timeout: 3))
        assertLivePhase("awaitingSAN", in: app)
        XCTAssertTrue(waitForValue("B", on: sanAnswer, timeout: 3))

        let showAnswer = app.buttons["show-answer"]
        XCTAssertTrue(showAnswer.waitForExistence(timeout: 3))
        XCTAssertEqual(showAnswer.label, "Show Answer")
        showAnswer.tap()
        assertLivePhase("completedExercise", in: app)
        let revealedFeedback = element(in: app, identifier: "training-feedback")
        XCTAssertTrue(revealedFeedback.exists)
        XCTAssertEqual(revealedFeedback.label, "Answer shown, Bxd4")
        XCTAssertFalse(app.staticTexts["Correct"].exists)
        let replayAfterReveal = app.buttons["replay-move"]
        let continueAfterReveal = app.buttons["training-primary-action"]
        XCTAssertTrue(replayAfterReveal.exists)
        replayAfterReveal.tap()
        XCTAssertEqual(replayStage.value as? String, "restored")
        XCTAssertFalse(continueAfterReveal.isEnabled)
        XCTAssertTrue(waitForValue("idle", on: replayStage, timeout: 3))
        XCTAssertTrue(continueAfterReveal.isEnabled)
        continueToNextExercise(in: app)

        // Reveal the next two source moves as well so the summary proves shown
        // answers count as completed work, but not attempts or first tries.
        for _ in 0..<2 {
            assertLivePhase("awaitingSAN", in: app)
            let showNextAnswer = app.buttons["show-answer"]
            XCTAssertTrue(showNextAnswer.waitForExistence(timeout: 3))
            showNextAnswer.tap()
            assertLivePhase("completedExercise", in: app)
            continueToNextExercise(in: app)
        }

        XCTAssertTrue(app.staticTexts["summary-title"].waitForExistence(timeout: 5))
        let metrics = element(in: app, identifier: "session-summary-metrics")
        XCTAssertTrue(metrics.exists)
        XCTAssertTrue(
            waitForValue(
                "3 moves, 0 first try, 0 attempts, 3 shown",
                on: metrics,
                timeout: 3
            )
        )
    }

    @MainActor
    func testQuickPracticeKeypadCorrectionAndThreeMoveSummary() {
        let app = launchFunctionalApp(correctAdvanceDelay: 3)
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

        assertImmediateLivePhase("completedExercise", in: app)
        XCTAssertTrue(element(in: app, identifier: "training-feedback").exists)
        XCTAssertTrue(app.staticTexts["Correct"].exists)
        XCTAssertFalse(app.staticTexts["Move accepted"].exists)
        XCTAssertFalse(app.staticTexts["Continue when you are ready for the opponent’s reply."].exists)
        XCTAssertFalse(app.buttons["training-primary-action"].exists)

        // The forced catalog checkpoint then follows the real mainline with
        // ...e5, Nf3 ...Nc6, and Bc4.
        assertLivePhase("awaitingSAN", in: app)
        tapSAN("Nf3", in: app)
        submitSAN(in: app)
        assertImmediateLivePhase("completedExercise", in: app)
        XCTAssertFalse(app.buttons["training-primary-action"].exists)

        assertLivePhase("awaitingSAN", in: app)
        tapSAN("Bc4", in: app)
        submitSAN(in: app)
        assertImmediateLivePhase("completedExercise", in: app)
        XCTAssertFalse(app.buttons["training-primary-action"].exists)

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
        XCTAssertFalse(app.textFields["san-answer"].exists)

        let sanAnswer = element(in: app, identifier: "san-answer")
        tapSAN("e", in: app)
        XCTAssertTrue(waitForValue("e", on: sanAnswer, timeout: 3))

        let hideKeypad = app.buttons["hide-san-keypad"]
        XCTAssertTrue(hideKeypad.exists)
        // XCTest scrolls this nested-panel control into view as part of tap().
        // The dedicated geometry suite owns strict hit-frame assertions.
        hideKeypad.tap()
        XCTAssertTrue(app.textFields["san-answer"].waitForExistence(timeout: 3))
        XCTAssertTrue(waitForValue("e", on: app.textFields["san-answer"], timeout: 3))
    }

    #if os(iOS)
    @MainActor
    func testSelectingAppKeypadDismissesSoftwareInputAndPreservesAnswer() {
        let app = launchFunctionalApp(keyboardArgument: "-functionalKeyboardDisconnected")
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)

        let hideKeypad = app.buttons["hide-san-keypad"]
        scrollUntilHittable(hideKeypad, in: app)
        XCTAssertTrue(hideKeypad.isHittable)
        hideKeypad.tap()

        let answerField = app.textFields["san-answer"]
        XCTAssertTrue(answerField.waitForExistence(timeout: 3))
        answerField.tap()
        answerField.typeText("e")
        XCTAssertTrue(waitForValue("e", on: answerField, timeout: 3))
        let softwareKeyboardWasVisible = app.keyboards.firstMatch.exists

        let showKeypad = app.buttons["show-san-keypad"]
        XCTAssertTrue(showKeypad.waitForExistence(timeout: 3))
        showKeypad.tap()

        XCTAssertTrue(element(in: app, identifier: "san-keypad").waitForExistence(timeout: 3))
        XCTAssertFalse(app.textFields["san-answer"].exists)
        XCTAssertTrue(waitForValue("e", on: element(in: app, identifier: "san-answer"), timeout: 3))
        if softwareKeyboardWasVisible {
            let keyboardGone = NSPredicate(format: "exists == false")
            let expectation = XCTNSPredicateExpectation(
                predicate: keyboardGone,
                object: app.keyboards.firstMatch
            )
            XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 3), .completed)
        }
    }

    @MainActor
    func testLiveRecoveryControlsAdaptAcrossOrientationsAndAccessibilityText() {
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }

        let app = launchFunctionalApp(
            additionalArguments: ["-designDynamicType", "accessibility3"]
        )
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)
        assertLiveRecoveryGeometry(in: app)

        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(element(in: app, identifier: "training-panel").waitForExistence(timeout: 5))
        assertLiveRecoveryGeometry(in: app)
    }
    #endif

    @MainActor
    private func launchFunctionalApp(
        gameID: String = "giuoco-en-passant",
        checkpointID: String = "opening-white",
        keyboardArgument: String = "-functionalKeyboardDisconnected",
        reducesMotion: Bool = true,
        correctAdvanceDelay: Double = 0.8,
        additionalArguments: [String] = [],
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-functionalUITest",
            "-functionalGameID", gameID,
            "-functionalCheckpointID", checkpointID,
            "-functionalCorrectAdvanceDelay", String(correctAdvanceDelay),
            keyboardArgument,
        ] + additionalArguments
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
    private func startSANToBoardPractice(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(app.buttons["customize-practice"].waitForExistence(timeout: 5), file: file, line: line)
        app.buttons["customize-practice"].tap()
        XCTAssertTrue(element(in: app, identifier: "practice-root").waitForExistence(timeout: 3), file: file, line: line)
        app.buttons["direction-san-to-board"].tap()

        let startPractice = app.buttons["start-practice"]
        XCTAssertTrue(startPractice.exists, file: file, line: line)
        scrollUntilHittable(startPractice, in: app)
        XCTAssertTrue(startPractice.isHittable, file: file, line: line)
        startPractice.tap()
    }

    @MainActor
    private func startMultipleChoicePractice(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(app.buttons["customize-practice"].waitForExistence(timeout: 5), file: file, line: line)
        app.buttons["customize-practice"].tap()
        XCTAssertTrue(element(in: app, identifier: "practice-root").waitForExistence(timeout: 3), file: file, line: line)

        let multipleChoice = app.buttons["Multiple Choice"]
        XCTAssertTrue(multipleChoice.waitForExistence(timeout: 3), file: file, line: line)
        multipleChoice.tap()

        let startPractice = app.buttons["start-practice"]
        scrollUntilHittable(startPractice, in: app)
        XCTAssertTrue(startPractice.isHittable, file: file, line: line)
        startPractice.tap()
    }

    @MainActor
    private func chooseMultipleChoice(
        _ san: String,
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let choice = app.buttons["choice-\(san)"]
        XCTAssertTrue(choice.waitForExistence(timeout: 3), "Missing choice \(san)", file: file, line: line)
        XCTAssertTrue(choice.isHittable, "Choice \(san) should be visible without manual scrolling", file: file, line: line)
        choice.tap()
    }

    @MainActor
    private func assertCompactMultipleChoiceGeometry(
        expectedCount: Int,
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let choices = app.buttons
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "choice-"))
            .allElementsBoundByIndex
        XCTAssertEqual(choices.count, expectedCount, file: file, line: line)

        let panel = element(in: app, identifier: "training-panel")
        let replay = app.buttons["replay-move"]
        let showAnswer = app.buttons["show-answer"]
        for control in [replay, showAnswer] {
            XCTAssertTrue(control.waitForExistence(timeout: 3), file: file, line: line)
            XCTAssertTrue(control.isHittable, file: file, line: line)
            XCTAssertGreaterThanOrEqual(control.frame.height, 43, file: file, line: line)
            XCTAssertLessThanOrEqual(control.frame.height, 52, file: file, line: line)
        }
        XCTAssertLessThanOrEqual(abs(replay.frame.midY - showAnswer.frame.midY), 2, file: file, line: line)
        XCTAssertFalse(replay.frame.intersects(showAnswer.frame), file: file, line: line)

        for (index, choice) in choices.enumerated() {
            XCTAssertTrue(choice.isHittable, "Choice \(choice.identifier) is not immediately hittable", file: file, line: line)
            XCTAssertGreaterThanOrEqual(choice.frame.height, 43, file: file, line: line)
            XCTAssertLessThanOrEqual(choice.frame.height, 52, file: file, line: line)
            XCTAssertTrue(
                panel.frame.insetBy(dx: -1, dy: -1).contains(choice.frame),
                "Choice \(choice.identifier) is outside the training panel",
                file: file,
                line: line
            )
            XCTAssertFalse(choice.frame.intersects(replay.frame), file: file, line: line)
            XCTAssertFalse(choice.frame.intersects(showAnswer.frame), file: file, line: line)

            for otherChoice in choices.dropFirst(index + 1) {
                XCTAssertFalse(
                    choice.frame.intersects(otherChoice.frame),
                    "Choice \(choice.identifier) overlaps \(otherChoice.identifier)",
                    file: file,
                    line: line
                )
            }
        }
    }

    @MainActor
    private func assertLiveRecoveryGeometry(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let window = app.windows.firstMatch
        let panel = element(in: app, identifier: "training-panel")
        let replay = app.buttons["replay-move"]
        let showAnswer = app.buttons["show-answer"]
        let checkAnswer = app.buttons["check-answer"]

        for control in [replay, showAnswer, checkAnswer] {
            XCTAssertTrue(control.waitForExistence(timeout: 3), file: file, line: line)
            XCTAssertGreaterThanOrEqual(control.frame.height, 43, file: file, line: line)
            XCTAssertTrue(window.frame.insetBy(dx: -1, dy: -1).contains(control.frame), file: file, line: line)
            XCTAssertTrue(panel.frame.insetBy(dx: -1, dy: -1).contains(control.frame), file: file, line: line)
        }

        XCTAssertFalse(
            replay.frame.intersects(showAnswer.frame),
            "Replay \(replay.frame) overlaps Show Answer \(showAnswer.frame)",
            file: file,
            line: line
        )
        XCTAssertFalse(
            replay.frame.intersects(checkAnswer.frame),
            "Replay \(replay.frame) overlaps Check Answer \(checkAnswer.frame)",
            file: file,
            line: line
        )
        XCTAssertFalse(
            showAnswer.frame.intersects(checkAnswer.frame),
            "Show Answer \(showAnswer.frame) overlaps Check Answer \(checkAnswer.frame)",
            file: file,
            line: line
        )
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
    private func assertImmediateLivePhase(
        _ expectedPhase: String,
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let marker = element(in: app, identifier: "live-session-phase")
        XCTAssertTrue(marker.exists, "Missing live-session marker", file: file, line: line)
        XCTAssertEqual(
            marker.value as? String,
            expectedPhase,
            "Expected immediate live phase \(expectedPhase)",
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
            // XCTest performs a final scroll-to-visible when tapping a key in
            // the panel's nested ScrollView. Geometry/hit sizes are covered by
            // the dedicated layout suite rather than duplicated here.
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
    private func waitForDifferentValue(
        from value: String,
        on element: XCUIElement,
        timeout: TimeInterval
    ) -> Bool {
        let predicate = NSPredicate(format: "value != %@", value)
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
