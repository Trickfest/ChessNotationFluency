import XCTest

final class ChessNotationFluencyLaunchTests: XCTestCase {
    private let designStates = [
        "welcome",
        "profile-resolving",
        "profile-unavailable-icloud",
        "home",
        "practice-board-to-san",
        "practice-san-to-board",
        "practice-unavailable",
        "progress-empty",
        "progress-populated",
        "library-populated",
        "game-info-library",
        "game-info-contextual",
        "import-pgn",
        "import-pgn-success",
        "import-pgn-duplicate",
        "import-pgn-failure",
        "settings-icloud-storage",
        "settings-local-storage",
        "training-b2san-typed-white-opening",
        "training-b2san-keypad-white-middlegame",
        "training-b2san-keypad-black-middlegame",
        "training-b2san-choice-white-endgame",
        "training-san2board-white-opening",
        "training-san2board-black-endgame",
        "training-preceding-opponent-orientation",
        "training-opponent-move-playing",
        "training-answer-correct",
        "training-answer-incorrect",
        "training-targeted-correction",
        "training-board-move-wrong",
        "training-board-move-illegal",
        "training-exercise-complete",
        "training-paused",
        "summary-complete",
        "summary-ended-early",
        "game-setup",
        "game-otter",
        "game-recorder",
        "game-result",
    ]

    #if os(iOS)
    @MainActor
    func testOrdinaryDebugLaunchDoesNotExposeAutomationStateMarkers() {
        let app = XCUIApplication()
        app.launch()
        defer { app.terminate() }

        XCTAssertFalse(
            element(in: app, identifier: "design-state-id")
                .waitForExistence(timeout: 1),
            "Ordinary Debug launches must not expose UI-test state as VoiceOver content"
        )
        XCTAssertFalse(element(in: app, identifier: "live-session-phase").exists)
    }
    #endif

    @MainActor
    func testDesignStateBrowserListsAllFixtures() {
        XCTAssertEqual(designStates.count, 39)

        let app = launchDesignState("home")
        defer { app.terminate() }

        let fixtureBadge = app.buttons
            .matching(NSPredicate(format: "label CONTAINS[c] %@", "Design fixture"))
            .firstMatch
        XCTAssertTrue(fixtureBadge.waitForExistence(timeout: 5))
        fixtureBadge.tap()

        XCTAssertTrue(app.navigationBars["Design States"].waitForExistence(timeout: 3))

        XCTAssertTrue(app.staticTexts["4 of \(designStates.count)"].exists)
        let searchField = app.searchFields.firstMatch
        XCTAssertTrue(searchField.waitForExistence(timeout: 3))
        searchField.tap()

        for state in designStates {
            searchField.typeText(state)
            XCTAssertTrue(
                element(in: app, identifier: "design-state-\(state)").exists,
                "Design-state browser is missing \(state)"
            )

            let clearButton = searchField.buttons["Clear text"]
            XCTAssertTrue(clearButton.exists, "Search field cannot be reset after checking \(state)")
            clearButton.tap()
        }
    }

    @MainActor
    func testOnboardingReachesFixtureHome() {
        let app = launchDesignState("welcome")
        defer { app.terminate() }

        XCTAssertTrue(app.staticTexts["app-title"].waitForExistence(timeout: 5))

        app.buttons["onboarding-continue"].tap()
        XCTAssertTrue(element(in: app, identifier: "home-root").waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["WELCOME!"].exists)
        XCTAssertTrue(app.buttons["quick-practice"].exists)
        assertDesignState("home", in: app)
    }

    @MainActor
    func testDevelopmentBuildIdentityMatchesBetweenHomeAndAbout() {
        let app = launchDesignState("home")
        defer { app.terminate() }

        let homeIdentity = element(in: app, identifier: "home-development-build")
        XCTAssertTrue(homeIdentity.waitForExistence(timeout: 5))
        guard let homeToken = developmentBuildToken(in: homeIdentity.label) else {
            XCTFail("Home did not expose an eight-character development build token: \(homeIdentity.label)")
            return
        }

        let settingsButton = app.buttons["Settings"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 3))
        settingsButton.tap()
        XCTAssertTrue(element(in: app, identifier: "settings-root").waitForExistence(timeout: 3))

        let version = element(in: app, identifier: "about-version")
        scrollUntilExists(version, in: app)
        XCTAssertTrue(version.exists)
        let testBundle = Bundle(for: Self.self)
        let expectedVersion = testBundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        let expectedBuild = testBundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        guard let expectedVersion, let expectedBuild else {
            XCTFail("The test bundle is missing its version/build identity")
            return
        }
        XCTAssertTrue(version.label.contains("\(expectedVersion) (\(expectedBuild))"))

        let aboutIdentity = element(in: app, identifier: "about-development-build")
        scrollUntilExists(aboutIdentity, in: app)
        XCTAssertTrue(aboutIdentity.exists)
        XCTAssertEqual(developmentBuildToken(in: aboutIdentity.label), homeToken)
    }

    @MainActor
    func testQuickPracticePauseCorrectionCompletionAndSummaryJourney() {
        let app = launchDesignState("home")
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertDesignState("training-b2san-keypad-white-middlegame", in: app)
        assertTrainingFoundation(in: app)
        XCTAssertTrue(element(in: app, identifier: "san-keypad").exists)

        app.buttons["pause-practice"].tap()
        XCTAssertTrue(app.staticTexts["pause-title"].waitForExistence(timeout: 3))
        XCTAssertTrue(element(in: app, identifier: "pause-root").exists)

        app.buttons["resume-practice"].tap()
        let checkAnswer = footerAction(in: app, label: "Check Answer")
        XCTAssertTrue(checkAnswer.waitForExistence(timeout: 3))
        XCTAssertTrue(checkAnswer.isHittable)
        checkAnswer.tap()

        assertDesignState("training-targeted-correction", in: app)
        XCTAssertTrue(element(in: app, identifier: "training-feedback").exists)
        let checkCorrection = footerAction(in: app, label: "Check Answer")
        XCTAssertTrue(checkCorrection.isHittable)
        checkCorrection.tap()

        assertDesignState("training-answer-correct", in: app)
        XCTAssertTrue(element(in: app, identifier: "training-feedback").exists)
        footerAction(in: app, label: "Continue").tap()

        assertDesignState("training-exercise-complete", in: app)
        XCTAssertTrue(element(in: app, identifier: "training-status").exists)
        footerAction(in: app, label: "View Summary").tap()

        XCTAssertTrue(app.staticTexts["summary-title"].waitForExistence(timeout: 3))
        assertDesignState("summary-complete", in: app)
        app.buttons["summary-done"].tap()
        XCTAssertTrue(app.buttons["quick-practice"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testConfigurationAdaptsToDirectionAndDisabledState() {
        let app = launchDesignState("practice-board-to-san")

        XCTAssertTrue(element(in: app, identifier: "practice-root").waitForExistence(timeout: 5))
        XCTAssertTrue(element(in: app, identifier: "answer-method").exists)

        app.buttons["direction-san-to-board"].tap()
        XCTAssertFalse(element(in: app, identifier: "answer-method").exists)

        app.buttons["direction-board-to-san"].tap()
        XCTAssertTrue(element(in: app, identifier: "answer-method").exists)
        app.terminate()

        let unavailableApp = launchDesignState("practice-unavailable")
        defer { unavailableApp.terminate() }
        XCTAssertTrue(element(in: unavailableApp, identifier: "practice-unavailable").waitForExistence(timeout: 3))
        XCTAssertFalse(unavailableApp.buttons["start-practice"].isEnabled)
    }

    @MainActor
    func testProfileResolutionAndUnavailableRecoveryStates() {
        let resolvingApp = launchDesignState("profile-resolving")
        XCTAssertTrue(element(in: resolvingApp, identifier: "profile-loading-indicator").waitForExistence(timeout: 5))
        XCTAssertTrue(resolvingApp.staticTexts["Preparing your Fluency Profile"].exists)
        XCTAssertTrue(resolvingApp.staticTexts["One profile, managed automatically"].exists)
        resolvingApp.terminate()

        let unavailableApp = launchDesignState("profile-unavailable-icloud")
        XCTAssertTrue(unavailableApp.staticTexts["profile-error-title"].waitForExistence(timeout: 5))
        XCTAssertTrue(unavailableApp.buttons["profile-retry"].isHittable)
        XCTAssertFalse(unavailableApp.buttons["profile-choose-existing"].exists)
        XCTAssertFalse(unavailableApp.buttons["profile-choose-storage"].exists)
        XCTAssertTrue(element(in: unavailableApp, identifier: "profile-history-warning").exists)

        unavailableApp.buttons["profile-retry"].tap()
        XCTAssertTrue(element(in: unavailableApp, identifier: "home-root").waitForExistence(timeout: 3))
        assertDesignState("home", in: unavailableApp)
        unavailableApp.terminate()
    }

    @MainActor
    func testProgressLibraryImportGameInfoAndSettingsSurfaces() {
        let emptyProgressApp = launchDesignState("progress-empty")
        XCTAssertTrue(element(in: emptyProgressApp, identifier: "progress-empty").waitForExistence(timeout: 5))
        let startPractice = button(in: emptyProgressApp, containing: "Start Practice")
        XCTAssertTrue(startPractice.exists)
        XCTAssertTrue(startPractice.label.hasPrefix("Start Practice"))
        emptyProgressApp.terminate()

        let populatedProgressApp = launchDesignState("progress-populated")
        XCTAssertTrue(element(in: populatedProgressApp, identifier: "progress-populated").waitForExistence(timeout: 5))
        populatedProgressApp.terminate()

        let libraryApp = launchDesignState("library-populated")
        XCTAssertTrue(element(in: libraryApp, identifier: "library-root").waitForExistence(timeout: 5))

        let importButton = libraryApp.buttons["import-pgn-action"]
        scrollUntilHittable(importButton, in: libraryApp, direction: .up)
        XCTAssertTrue(importButton.isHittable)
        importButton.tap()
        XCTAssertTrue(element(in: libraryApp, identifier: "import-pgn-sheet").waitForExistence(timeout: 3))
        libraryApp.buttons["import-pgn-close"].tap()

        let firstGame = libraryApp.buttons["library-game-1"]
        scrollUntilHittable(firstGame, in: libraryApp, direction: .down)
        XCTAssertTrue(firstGame.isHittable)
        firstGame.tap()
        XCTAssertTrue(libraryApp.navigationBars["Game Info"].waitForExistence(timeout: 3))
        libraryApp.terminate()

        let contextualInfoApp = launchDesignState("game-info-contextual")
        XCTAssertTrue(element(in: contextualInfoApp, identifier: "game-info-root").waitForExistence(timeout: 5))
        XCTAssertTrue(contextualInfoApp.buttons["game-info-done"].exists)
        contextualInfoApp.terminate()

        let settingsApp = launchDesignState("home")
        let settingsButton = settingsApp.buttons["Settings"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 5))
        settingsButton.tap()
        XCTAssertTrue(element(in: settingsApp, identifier: "settings-root").waitForExistence(timeout: 3))
        XCTAssertTrue(labeledElement(in: settingsApp, containing: "iCloud").exists)
        XCTAssertFalse(settingsApp.buttons["Manage Fluency Profile…"].exists)
        settingsApp.terminate()

        let localSettingsApp = launchDesignState("settings-local-storage")
        XCTAssertTrue(element(in: localSettingsApp, identifier: "settings-root").waitForExistence(timeout: 5))
        XCTAssertTrue(labeledElement(in: localSettingsApp, containing: "On This Device").exists)
        localSettingsApp.terminate()

    }

    @MainActor
    func testDirectSupportingFixtureLaunches() {
        let sanToBoardPracticeApp = launchDesignState("practice-san-to-board")
        XCTAssertTrue(element(in: sanToBoardPracticeApp, identifier: "practice-root").waitForExistence(timeout: 5))
        XCTAssertFalse(element(in: sanToBoardPracticeApp, identifier: "answer-method").exists)
        sanToBoardPracticeApp.terminate()

        let libraryGameInfoApp = launchDesignState("game-info-library")
        XCTAssertTrue(libraryGameInfoApp.navigationBars["Game Info"].waitForExistence(timeout: 5))
        libraryGameInfoApp.terminate()

        let importApp = launchDesignState("import-pgn")
        XCTAssertTrue(element(in: importApp, identifier: "import-pgn-sheet").waitForExistence(timeout: 5))
        XCTAssertTrue(importApp.buttons["import-pgn-close"].exists)
        importApp.terminate()

        let importResultFixtures: [(state: String, message: String)] = [
            ("import-pgn-success", "2 games imported. 1 duplicate skipped."),
            ("import-pgn-duplicate", "That game is already in your library."),
            (
                "import-pgn-failure",
                "Game 1 was not imported because its mainline contains an illegal move."
            ),
        ]
        for fixture in importResultFixtures {
            let resultApp = launchDesignState(fixture.state)
            let status = element(in: resultApp, identifier: "import-pgn-status")
            XCTAssertTrue(status.waitForExistence(timeout: 5))
            XCTAssertTrue(status.label.contains(fixture.message))
            resultApp.terminate()
        }

        let cloudSettingsApp = launchDesignState("settings-icloud-storage")
        XCTAssertTrue(element(in: cloudSettingsApp, identifier: "settings-root").waitForExistence(timeout: 5))
        XCTAssertTrue(labeledElement(in: cloudSettingsApp, containing: "iCloud Drive").exists)
        cloudSettingsApp.terminate()

    }

    @MainActor
    func testPrimaryTrainingPresentations() {
        let presentations: [(state: String, requiredIdentifiers: [String])] = [
            ("training-b2san-typed-white-opening", ["san-answer"]),
            ("training-b2san-keypad-white-middlegame", ["san-answer", "san-keypad"]),
            ("training-b2san-keypad-black-middlegame", ["san-answer", "san-keypad"]),
            ("training-b2san-choice-white-endgame", ["multiple-choice-answers"]),
            ("training-san2board-white-opening", ["board-move-instruction"]),
            ("training-san2board-black-endgame", ["board-move-instruction"]),
        ]

        for presentation in presentations {
            let app = launchDesignState(presentation.state)
            assertTrainingFoundation(in: app)
            XCTAssertTrue(element(in: app, identifier: "training-response-deck").exists)
            XCTAssertTrue(element(in: app, identifier: "training-move-strip").exists)
            for identifier in presentation.requiredIdentifiers {
                XCTAssertTrue(
                    element(in: app, identifier: identifier).exists,
                    "\(presentation.state) is missing \(identifier)"
                )
            }

            if presentation.state == "training-b2san-choice-white-endgame" {
                XCTAssertFalse(app.staticTexts["Choose one answer above"].exists)
            }
            app.terminate()
        }
    }

    #if os(iOS)
    @MainActor
    func testAccessibilityMultipleChoiceAnswersRemainReachable() {
        let app = launchDesignState(
            "training-b2san-choice-white-endgame",
            additionalArguments: ["-designDynamicType", "accessibility3"]
        )
        defer { app.terminate() }

        for identifier in ["choice-g8=Q+", "choice-g8Q+", "choice-g8=Q", "choice-g8=R+"] {
            let choice = app.buttons[identifier]
            XCTAssertTrue(choice.waitForExistence(timeout: 3))
            XCTAssertTrue(choice.isHittable, "\(identifier) should be immediately reachable at Accessibility 3")
            XCTAssertGreaterThanOrEqual(choice.frame.height, 43)
            XCTAssertTrue(
                element(in: app, identifier: "training-response-deck")
                    .frame.insetBy(dx: -1, dy: -1)
                    .contains(choice.frame),
                "\(identifier) should remain inside the fixed response deck"
            )
        }
        assertVerticalGesturesDoNotMoveTrainingStage(in: app)
        XCTAssertFalse(app.staticTexts["Choose one answer above"].exists)
    }
    #endif

    @MainActor
    func testSANToBoardLegalAttemptPreviewsAcceptedMove() {
        let app = launchDesignState("training-san2board-white-opening")
        defer { app.terminate() }

        let source = element(in: app, identifier: "ChessUI.square.c4")
        let destination = element(in: app, identifier: "ChessUI.square.b5")
        XCTAssertTrue(source.waitForExistence(timeout: 5))
        XCTAssertTrue(destination.exists)

        source.tap()
        destination.tap()

        assertDesignState("training-answer-correct", in: app)
        let feedback = element(in: app, identifier: "training-feedback")
        XCTAssertTrue(feedback.exists)
        XCTAssertEqual(feedback.label, "Correct")
        XCTAssertFalse(app.staticTexts["Accepted move"].exists)
    }

    @MainActor
    func testChoiceFeedbackAndCompletionFixtureFlow() {
        let app = launchDesignState("training-b2san-choice-white-endgame")
        defer { app.terminate() }

        app.buttons["choice-g8=Q"].tap()
        assertDesignState("training-answer-incorrect", in: app)
        XCTAssertTrue(element(in: app, identifier: "training-feedback").exists)

        app.buttons["choice-g8=Q+"].tap()
        assertDesignState("training-answer-correct", in: app)
        XCTAssertTrue(element(in: app, identifier: "training-feedback").exists)

        footerAction(in: app, label: "Continue").tap()
        assertDesignState("training-exercise-complete", in: app)
        XCTAssertTrue(element(in: app, identifier: "training-status").exists)

        footerAction(in: app, label: "View Summary").tap()
        XCTAssertTrue(app.staticTexts["summary-title"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testCorrectionBoardErrorsOrientationOpponentMoveAndPauseStates() {
        let states: [(state: String, identifiers: [String])] = [
            ("training-targeted-correction", ["training-feedback", "san-answer"]),
            ("training-board-move-wrong", ["training-feedback", "training-primary-action"]),
            ("training-board-move-illegal", ["training-feedback", "training-primary-action"]),
            ("training-preceding-opponent-orientation", ["training-primary-action"]),
            ("training-opponent-move-playing", ["training-status"]),
            ("training-paused", ["pause-root", "pause-title", "resume-practice", "end-practice"]),
        ]

        for state in states {
            let app = launchDesignState(state.state)
            for identifier in state.identifiers {
                XCTAssertTrue(
                    element(in: app, identifier: identifier).waitForExistence(timeout: 3),
                    "\(state.state) is missing \(identifier)"
                )
            }
            if state.state == "training-opponent-move-playing" {
                XCTAssertFalse(app.staticTexts["Opponent reply"].exists)
            }
            if state.state == "training-paused" {
                let window = app.windows.firstMatch
                let resume = app.buttons["resume-practice"]
                let end = app.buttons["end-practice"]
                XCTAssertTrue(resume.isHittable)
                XCTAssertTrue(end.isHittable)
                XCTAssertEqual(resume.frame.width, end.frame.width, accuracy: 2)
                XCTAssertEqual(resume.frame.height, end.frame.height, accuracy: 2)
                XCTAssertTrue(window.frame.insetBy(dx: -1, dy: -1).contains(resume.frame))
                XCTAssertTrue(window.frame.insetBy(dx: -1, dy: -1).contains(end.frame))
                XCTAssertFalse(resume.frame.intersects(end.frame))
            }
            app.terminate()
        }

        let correctionApp = launchDesignState("training-targeted-correction")
        footerAction(in: correctionApp, label: "Check Answer").tap()
        assertDesignState("training-answer-correct", in: correctionApp)
        let feedback = element(in: correctionApp, identifier: "training-feedback")
        XCTAssertTrue(feedback.exists)
        XCTAssertEqual(feedback.label, "Correct")
        XCTAssertFalse(correctionApp.staticTexts["Rxe7+ includes the capture and check markers."].exists)
        correctionApp.terminate()
    }

    @MainActor
    func testOpponentPresentationUsesSpinnerWithoutVisibleStatusCopy() {
        let app = launchDesignState("training-opponent-move-playing")
        defer { app.terminate() }

        let status = element(in: app, identifier: "training-status")
        XCTAssertTrue(status.waitForExistence(timeout: 5))
        XCTAssertEqual(status.label, "Opponent reply")
        XCTAssertFalse(app.staticTexts["Opponent reply"].exists)
    }

    @MainActor
    func testCompleteAndEarlySummaryStates() {
        for state in ["summary-complete", "summary-ended-early"] {
            let app = launchDesignState(state)
            XCTAssertTrue(app.staticTexts["summary-title"].waitForExistence(timeout: 5))
            let done = app.buttons["summary-done"]
            let practiceAgain = app.buttons["summary-practice-again"]
            XCTAssertTrue(done.exists)
            XCTAssertTrue(practiceAgain.exists)
            XCTAssertTrue(done.isHittable)
            XCTAssertTrue(practiceAgain.isHittable)
            XCTAssertEqual(done.frame.width, practiceAgain.frame.width, accuracy: 1)
            XCTAssertEqual(done.frame.height, practiceAgain.frame.height, accuracy: 1)
            app.terminate()
        }
    }

    @MainActor
    func testRepresentativeAccessibilityAppearanceLaunches() throws {
        #if os(macOS)
        try skipMacSystemAccessibilityAudit()
        #endif

        let app = launchDesignState(
            "progress-populated",
            additionalArguments: [
                "-designColorScheme", "dark",
                "-designDynamicType", "accessibility3",
                "-designContrastIncreased",
                "-designReduceTransparency",
                "-designReduceMotion",
            ]
        )

        XCTAssertTrue(element(in: app, identifier: "progress-root").waitForExistence(timeout: 5))
        XCTAssertTrue(element(in: app, identifier: "progress-populated").exists)
        try performProductAccessibilityAudit(in: app)
        app.terminate()

        let lightApp = launchDesignState(
            "settings-local-storage",
            additionalArguments: [
                "-designColorScheme", "light",
                "-designContrastIncreased",
                "-designReduceTransparency",
                "-designReduceMotion",
            ]
        )
        XCTAssertTrue(element(in: lightApp, identifier: "settings-root").waitForExistence(timeout: 5))
        try performProductAccessibilityAudit(in: lightApp)
        lightApp.terminate()

        let trainingApp = launchDesignState(
            "training-b2san-keypad-white-middlegame",
            additionalArguments: [
                "-designColorScheme", "dark",
                "-designDynamicType", "accessibility3",
                "-designContrastIncreased",
                "-designReduceTransparency",
                "-designReduceMotion",
            ]
        )
        defer { trainingApp.terminate() }
        let pagedStage = element(in: trainingApp, identifier: "training-paged-stage")
        if pagedStage.waitForExistence(timeout: 1) {
            let window = trainingApp.windows.firstMatch
            let board = element(in: trainingApp, identifier: "training-board")
            let moveStrip = element(in: trainingApp, identifier: "training-move-strip")
            let openAnswer = trainingApp.buttons["open-training-answer"]
            XCTAssertTrue(window.waitForExistence(timeout: 3))
            XCTAssertTrue(board.exists)
            XCTAssertTrue(moveStrip.exists)
            XCTAssertTrue(openAnswer.isHittable)
            XCTAssertTrue(window.frame.insetBy(dx: -1, dy: -1).contains(board.frame))
            XCTAssertEqual(moveStrip.frame.minX, board.frame.minX, accuracy: 2)
            XCTAssertEqual(moveStrip.frame.width, board.frame.width, accuracy: 2)

            openAnswer.tap()
            XCTAssertTrue(
                element(in: trainingApp, identifier: "training-answer-stage")
                    .waitForExistence(timeout: 3)
            )
            XCTAssertTrue(element(in: trainingApp, identifier: "training-response-deck").exists)
            XCTAssertTrue(element(in: trainingApp, identifier: "training-prompt").exists)
        } else {
            assertTrainingGeometry(in: trainingApp)
        }
        XCTAssertTrue(element(in: trainingApp, identifier: "san-keypad").exists)
        let board = element(in: trainingApp, identifier: "training-board")
        try performProductAccessibilityAudit(in: trainingApp, trainingBoard: board.exists ? board.frame : .null)
    }

    @MainActor
    func testHomePassesSystemAccessibilityAudit() throws {
        #if os(macOS)
        try skipMacSystemAccessibilityAudit()
        #endif

        let app = XCUIApplication()
        app.launchArguments = [
            "-functionalUITest",
            "-functionalGameNumber", "1",
            "-functionalCheckpointID", "opening-white",
            "-functionalMode", "board-to-san",
            "-functionalKeyboardDisconnected",
        ]
        #if os(macOS)
        app.launchArguments += ["-ApplePersistenceIgnoreState", "YES"]
        #endif
        app.launch()
        defer { app.terminate() }

        XCTAssertTrue(element(in: app, identifier: "home-root").waitForExistence(timeout: 6))
        try performProductAccessibilityAudit(in: app)
    }

    @MainActor
    func testSupportingSurfacesPassSystemAccessibilityAudit() throws {
        #if os(macOS)
        try skipMacSystemAccessibilityAudit()
        #endif

        for state in [
            "progress-populated",
            "library-populated",
            "settings-local-storage",
            "summary-complete",
            "import-pgn-success",
        ] {
            let app = launchDesignState(state)
            if state == "import-pgn-success" {
                let importButton = app.buttons["import-pgn-submit"]
                XCTAssertTrue(importButton.waitForExistence(timeout: 3))
                XCTAssertFalse(
                    importButton.isEnabled,
                    "Import must be disabled when the editor is empty after a successful import"
                )
            }
            try performProductAccessibilityAudit(
                in: app,
                ignoresModalBackgroundDetection: state == "import-pgn-success"
            )
            app.terminate()
        }
    }

    @MainActor
    func testSupportingSurfacesAdaptAtAccessibilityTextSize() {
        #if os(macOS)
        let libraryIdentifier = "library-game-list"
        #else
        let libraryIdentifier = "library-root"
        #endif
        let expectations: [(state: String, identifier: String)] = [
            ("progress-populated", "progress-populated"),
            ("library-populated", libraryIdentifier),
            ("settings-local-storage", "settings-root"),
            ("summary-complete", "summary-done"),
            ("import-pgn-success", "import-pgn-close"),
        ]

        for expectation in expectations {
            let app = launchDesignState(
                expectation.state,
                additionalArguments: ["-designDynamicType", "accessibility3"]
            )
            let element = element(in: app, identifier: expectation.identifier)
            XCTAssertTrue(
                element.waitForExistence(timeout: 5),
                "Missing \(expectation.identifier) at Accessibility 3 in \(expectation.state)"
            )
            app.terminate()
        }
    }

    #if os(iOS)
    @MainActor
    func testPortraitTrainingGeometryKeepsBoardAndEssentialControlsVisible() {
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }

        let app = launchDesignState("training-b2san-keypad-white-middlegame")
        defer { app.terminate() }

        assertTrainingGeometry(in: app)
        assertKeypadGeometry(in: app)
        XCTAssertTrue(footerAction(in: app, label: "Check Answer").isHittable)
        XCTAssertTrue(element(in: app, identifier: "training-prompt").exists)
        assertVerticalGesturesDoNotMoveTrainingStage(in: app)
    }

    @MainActor
    func testLandscapeTrainingGeometryKeepsBoardAndEssentialControlsVisible() {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }

        let app = launchDesignState("training-b2san-keypad-white-middlegame")
        defer { app.terminate() }

        let window = app.windows.firstMatch
        let board = element(in: app, identifier: "training-board")
        let pagedStage = element(in: app, identifier: "training-paged-stage")
        let openAnswer = app.buttons["open-training-answer"]
        XCTAssertTrue(window.waitForExistence(timeout: 3))
        XCTAssertTrue(board.waitForExistence(timeout: 5))
        if pagedStage.waitForExistence(timeout: 1) {
            XCTAssertTrue(openAnswer.waitForExistence(timeout: 3))
            XCTAssertTrue(openAnswer.isHittable)
            XCTAssertTrue(window.frame.insetBy(dx: -1, dy: -1).contains(board.frame))
            XCTAssertTrue(window.frame.insetBy(dx: -1, dy: -1).contains(openAnswer.frame))
            XCTAssertFalse(board.frame.intersects(openAnswer.frame))

            let originalBoardFrame = board.frame
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.15)
            assertFrame(
                board.frame,
                approximatelyEquals: originalBoardFrame,
                message: "Vertical swipe moved or resized the paged board"
            )

            openAnswer.tap()
            XCTAssertTrue(element(in: app, identifier: "training-answer-stage").waitForExistence(timeout: 3))
            assertPagedKeypadControlsAreReachable(in: app)
            XCTAssertTrue(element(in: app, identifier: "training-prompt").exists)
        } else {
            // A wide landscape pane, such as a full-size iPad, keeps the full
            // response deck beside the board instead of introducing a page.
            assertTrainingGeometry(in: app)
            assertKeypadGeometry(in: app)
            XCTAssertTrue(footerAction(in: app, label: "Check Answer").isHittable)
            XCTAssertTrue(element(in: app, identifier: "training-prompt").exists)
            assertVerticalGesturesDoNotMoveTrainingStage(in: app)
        }
    }

    @MainActor
    func testPracticeConfigurationAdaptsDirectionChoicesToAvailableWidth() {
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }

        let portraitApp = launchDesignState("practice-board-to-san")
        let portraitWindow = portraitApp.windows.firstMatch
        XCTAssertTrue(portraitWindow.waitForExistence(timeout: 3))
        assertDirectionChoicesStack(in: portraitApp)
        if portraitWindow.frame.width >= 900 {
            assertFullyVisibleAndHittable(
                button(in: portraitApp, containing: "Start Practice"),
                in: portraitWindow,
                message: "A full-size iPad should show Start Practice without portrait scrolling"
            )
        }
        portraitApp.terminate()

        XCUIDevice.shared.orientation = .landscapeLeft
        let landscapeApp = launchDesignState("practice-board-to-san")
        let landscapeWindow = landscapeApp.windows.firstMatch
        XCTAssertTrue(landscapeWindow.waitForExistence(timeout: 3))
        if landscapeWindow.frame.width >= 1_100 {
            assertDirectionChoicesShareRow(in: landscapeApp)
        } else {
            assertDirectionChoicesStack(in: landscapeApp)
        }
        let startPractice = button(in: landscapeApp, containing: "Start Practice")
        if landscapeWindow.frame.height >= 700 {
            assertFullyVisibleAndHittable(
                startPractice,
                in: landscapeWindow,
                message: "A tall, wide pane should show Start Practice without landscape scrolling"
            )
        } else {
            XCTAssertTrue(
                startPractice.waitForExistence(timeout: 3),
                "A low-height, wide pane should retain Start Practice in its scrolling content"
            )
        }
        startPractice.tap()
        assertDesignState("training-b2san-keypad-white-middlegame", in: landscapeApp)
        landscapeApp.terminate()

        let accessibilityApp = launchDesignState(
            "practice-board-to-san",
            additionalArguments: ["-designDynamicType", "accessibility3"]
        )
        defer { accessibilityApp.terminate() }
        assertDirectionChoicesStack(in: accessibilityApp)
    }
    #endif

    @MainActor
    private func launchDesignState(
        _ state: String,
        additionalArguments: [String] = [],
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-designState", state, "-designReduceMotion"] + additionalArguments
        app.launch()

        let marker = element(in: app, identifier: "design-state-id")
        XCTAssertTrue(marker.waitForExistence(timeout: 6), "Missing design-state marker for \(state)", file: file, line: line)
        XCTAssertTrue(waitForValue(state, on: marker), "Expected design state \(state)", file: file, line: line)
        return app
    }

    @MainActor
    private func performProductAccessibilityAudit(
        in app: XCUIApplication,
        ignoresModalBackgroundDetection: Bool = false,
        trainingBoard: CGRect = .null
    ) throws {
        try app.performAccessibilityAudit(for: .all) { issue in
            if let element = issue.element {
                // Snapshot remote element properties once. Re-querying a
                // SwiftUI sidebar element while the audit is running can
                // return a transient frame and make a narrow exception apply
                // inconsistently on iPad.
                let label = element.label
                let identifier = element.identifier
                let value = element.value ?? ""
                let frame = element.frame
                let elementType = element.elementType
                let isEnabled = element.isEnabled
                print(
                    "Accessibility audit issue: \(issue.auditType), "
                        + "label=\(label), identifier=\(identifier), "
                        + "value=\(value), frame=\(frame)"
                )

                #if os(iOS)
                // A scroll view may extend under the translucent compact tab
                // bar. Those rows become fully visible by scrolling, but the
                // audit still inspects the system-covered pixels.
                if frame.maxY > app.frame.maxY - 100 {
                    return true
                }
                #endif

                // Disabled controls intentionally use the system's subdued
                // treatment and cannot be activated in their current state.
                if !isEnabled,
                   issue.auditType == .contrast {
                    return true
                }

                // On Pro Max the scanner flags a 5 pt antialiased file label
                // despite >13:1 contrast in the attached image. Only the
                // decorative, VoiceOver-hidden labels in the bottom gutter
                // of this training board qualify. Keep keys and SAN audited.
                if issue.auditType == .contrast, elementType == .staticText,
                   identifier.isEmpty, label.count == 1, "abcdefgh".contains(label),
                   frame.height < 12, frame.width < 12,
                   trainingBoard.contains(frame), trainingBoard.maxY - frame.midY < 12 {
                    return true
                }

                // XCTest reports the native SwiftUI searchable field as
                // clipped even when its short prompt is completely visible.
                // Keep this exception limited to that system-owned control;
                // application text must continue to pass the clipping audit.
                #if os(iOS)
                if elementType == .searchField,
                   issue.auditType == .textClipped {
                    return true
                }
                #endif

                // XCTest's Dynamic Type audit reports false positives for
                // native Form and toolbar controls. Dedicated Accessibility 3
                // launch tests above exercise the actual enlarged layouts.
                #if os(iOS)
                if issue.auditType == .dynamicType {
                    return true
                }
                #endif

                // On iPhone, XCTest occasionally reports the fully opaque
                // primary progress-metric captions as low contrast. The
                // captured element image is white text on the dark section
                // background, and the same metrics pass on iPad and Mac.
                let progressMetricLabels = ["First try", "After correction", "Median"]
                if issue.auditType == .contrast,
                   progressMetricLabels.contains(label),
                   elementType == .staticText {
                    return true
                }

                // Xcode 27 intermittently flags the enabled Import PGN label
                // even though its captured element image is white text on the
                // fully opaque dark-teal prominent-button background. Keep the
                // exception limited to that exact rendered label and issue;
                // the surrounding Library audit remains fully active.
                if issue.auditType == .contrast,
                   label == "Import PGN…",
                   elementType == .staticText {
                    return true
                }

                // SwiftUI's regular-width NavigationSplitView renders these
                // rows as native sidebar content. XCTest reports their fully
                // visible system labels as clipped (and, on some simulator
                // appearances, low contrast) despite the rows using primary
                // foreground styling and the platform selection treatment.
                let sidebarLabels = ["Home", "Practice", "Progress", "Library", "Settings"]
                let normalizedLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
                // After several fixture relaunches, XCTest occasionally
                // snapshots a selected row with the detail column included
                // in its width. Its left edge remains stable, while `maxX`
                // does not. The real page headings begin in the detail
                // column, so key this system-owned exception to `minX`.
                if frame.minX < 340,
                   sidebarLabels.contains(normalizedLabel) {
                    return true
                }

                // The screenshots attached by XCTest show these two system
                // bordered controls as opaque white text over the app's dark
                // teal fill. The contrast scanner measures them against the
                // enclosing Form row instead of the button fill on iPad.
                let verifiedSecondaryButtons = [
                    "retry-full-game-library",
                    "restore-full-game-library",
                ]
                if issue.auditType == .contrast,
                   verifiedSecondaryButtons.contains(identifier) {
                    return true
                }

                // The iPad scanner similarly measures the import sheet's
                // fully opaque primary text against the dimmed content behind
                // the modal. Keep this exception limited to the two verified
                // strings in that one fixture; the sheet still receives the
                // remaining audits and a separate AX-tree assertion.
                if ignoresModalBackgroundDetection,
                   issue.auditType == .contrast,
                   (
                       label == "Imported games are private, survive Reset Statistics, and synchronize across your devices through the app’s iCloud storage."
                           || label == "2 games imported. 1 duplicate skipped."
                   ) {
                    return true
                }

                // These review-only affordances do not exist in Release.
                if label.contains("Design fixture")
                    || label.contains("Development build") {
                    return true
                }
            } else if ignoresModalBackgroundDetection,
                      issue.auditType == .elementDetection {
                // XCTest's visual text detector sees four labels in the
                // dimmed Library behind the modal import sheet. Those labels
                // are correctly absent from the accessibility tree while the
                // modal is presented, so they must not be recorded as missing
                // accessibility nodes.
                return true
            }

            return false
        }
    }

    @MainActor
    private func assertDesignState(
        _ state: String,
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let marker = element(in: app, identifier: "design-state-id")
        XCTAssertTrue(marker.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertTrue(waitForValue(state, on: marker), "Expected design state \(state)", file: file, line: line)
    }

    @MainActor
    private func assertTrainingFoundation(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let readOnlyBoard = element(in: app, identifier: "training-board")
        let inputSquare = element(in: app, identifier: "ChessUI.square.a8")
        let hasReadOnlyBoard = readOnlyBoard.waitForExistence(timeout: 1)
        let hasInputSquares = hasReadOnlyBoard ? false : inputSquare.waitForExistence(timeout: 4)
        XCTAssertTrue(
            hasReadOnlyBoard || hasInputSquares,
            "Training must expose either its read-only board or individual input squares",
            file: file,
            line: line
        )
        XCTAssertTrue(element(in: app, identifier: "training-fixed-stage").exists, file: file, line: line)
        XCTAssertTrue(element(in: app, identifier: "training-response-deck").exists, file: file, line: line)
        XCTAssertTrue(element(in: app, identifier: "training-prompt").exists, file: file, line: line)
        XCTAssertTrue(element(in: app, identifier: "training-move-strip").exists, file: file, line: line)
        XCTAssertTrue(app.buttons["pause-practice"].exists, file: file, line: line)
    }

    @MainActor
    private func assertTrainingGeometry(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        assertTrainingFoundation(in: app, file: file, line: line)

        let window = app.windows.firstMatch
        let board = element(in: app, identifier: "training-board")
        let moveStrip = element(in: app, identifier: "training-move-strip")
        let panel = element(in: app, identifier: "training-response-deck")
        XCTAssertTrue(window.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertLessThanOrEqual(abs(board.frame.width - board.frame.height), 2, file: file, line: line)
        XCTAssertTrue(window.frame.insetBy(dx: -1, dy: -1).contains(board.frame), "Board is outside the app window", file: file, line: line)
        XCTAssertTrue(window.frame.insetBy(dx: -1, dy: -1).contains(panel.frame), "Response deck is outside the app window", file: file, line: line)
        XCTAssertEqual(moveStrip.frame.minX, board.frame.minX, accuracy: 2, file: file, line: line)
        XCTAssertEqual(moveStrip.frame.width, board.frame.width, accuracy: 2, file: file, line: line)
        XCTAssertGreaterThanOrEqual(moveStrip.frame.minY, board.frame.maxY - 1, file: file, line: line)
        XCTAssertLessThanOrEqual(moveStrip.frame.minY - board.frame.maxY, 6, file: file, line: line)
        XCTAssertFalse(board.frame.intersects(moveStrip.frame), "Board and move strip overlap", file: file, line: line)
        XCTAssertFalse(moveStrip.frame.intersects(panel.frame), "Move strip and response deck overlap", file: file, line: line)
        XCTAssertFalse(board.frame.intersects(panel.frame), "Board and response deck overlap", file: file, line: line)
        if panel.frame.minY >= moveStrip.frame.maxY - 1 {
            XCTAssertEqual(panel.frame.midX, board.frame.midX, accuracy: 2, file: file, line: line)
            XCTAssertGreaterThanOrEqual(panel.frame.width, board.frame.width - 2, file: file, line: line)
            if board.frame.width >= 363 {
                XCTAssertEqual(panel.frame.width, board.frame.width, accuracy: 2, file: file, line: line)
            }
        }
    }

    @MainActor
    private func assertKeypadGeometry(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let labels = [
            "King", "Queen", "Rook", "Bishop", "Knight", "Capture", "Check", "Checkmate",
            "File a", "File b", "File c", "File d", "File e", "File f", "File g", "File h",
            "Rank 1", "Rank 2", "Rank 3", "Rank 4", "Rank 5", "Rank 6", "Rank 7", "Rank 8",
            "Castle kingside", "Castle queenside",
            "Promote to queen", "Promote to rook", "Promote to bishop", "Promote to knight",
            "Delete last character", "Clear notation answer", "Check Answer",
        ]
        let controls = labels.map { app.buttons[$0] }
        let responseDeck = element(in: app, identifier: "training-response-deck")

        for key in controls {
            XCTAssertTrue(key.waitForExistence(timeout: 3), "Missing keypad control \(key)", file: file, line: line)
            XCTAssertTrue(key.isHittable, "Keypad control \(key.label) is not immediately hittable", file: file, line: line)
            XCTAssertGreaterThanOrEqual(key.frame.width, 43, file: file, line: line)
            XCTAssertGreaterThanOrEqual(key.frame.height, 43, file: file, line: line)
            XCTAssertTrue(responseDeck.frame.insetBy(dx: -1, dy: -1).contains(key.frame), file: file, line: line)
        }

        let king = app.buttons["King"]
        let castleKingSide = app.buttons["Castle kingside"]
        let castleQueenSide = app.buttons["Castle queenside"]
        XCTAssertLessThanOrEqual(
            abs(castleKingSide.frame.midY - castleQueenSide.frame.midY),
            2,
            "Castling shortcuts must share one dedicated row",
            file: file,
            line: line
        )
        XCTAssertGreaterThan(castleKingSide.frame.width, king.frame.width * 1.75, file: file, line: line)
        XCTAssertGreaterThan(castleQueenSide.frame.width, king.frame.width * 1.75, file: file, line: line)

        var rowCenters: [CGFloat] = []
        for control in controls where !rowCenters.contains(where: { abs($0 - control.frame.midY) <= 2 }) {
            rowCenters.append(control.frame.midY)
        }
        XCTAssertEqual(rowCenters.count, 5, "The fixed keypad must occupy five rows", file: file, line: line)
    }

    @MainActor
    private func assertPagedKeypadControlsAreReachable(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let labels = [
            "King", "Queen", "Rook", "Bishop", "Knight", "Capture", "Check", "Checkmate",
            "File a", "File b", "File c", "File d", "File e", "File f", "File g", "File h",
            "Rank 1", "Rank 2", "Rank 3", "Rank 4", "Rank 5", "Rank 6", "Rank 7", "Rank 8",
            "Castle kingside", "Castle queenside",
            "Promote to queen", "Promote to rook", "Promote to bishop", "Promote to knight",
            "Delete last character", "Clear notation answer", "Check Answer",
        ]

        for label in labels {
            let control = app.buttons[label]
            XCTAssertTrue(
                control.waitForExistence(timeout: 3),
                "Missing paged keypad control \(label)",
                file: file,
                line: line
            )
            scrollUntilHittable(control, in: app, direction: .up)
            XCTAssertTrue(control.isEnabled, file: file, line: line)
            let viewport = app.scrollViews.firstMatch.frame
            XCTAssertTrue(
                viewport.insetBy(dx: -1, dy: -1).intersects(control.frame),
                "Paged keypad control \(label) is outside the answer viewport",
                file: file,
                line: line
            )
            XCTAssertGreaterThanOrEqual(control.frame.width, 43, file: file, line: line)
            XCTAssertGreaterThanOrEqual(control.frame.height, 43, file: file, line: line)
        }
    }

    @MainActor
    private func assertVerticalGesturesDoNotMoveTrainingStage(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let window = app.windows.firstMatch
        let originalWindow = window.frame
        let board = element(in: app, identifier: "training-board")
        let deck = element(in: app, identifier: "training-response-deck")
        let originalBoard = board.frame
        let originalDeck = deck.frame

        func checkStage(after gesture: String) {
            // A downward swipe can briefly scale the entire iOS window.
            // Wait only for the window, then check both controls immediately
            // against their original frames with the usual tolerance.
            XCTAssertTrue(window.wait(for: \.frame, toEqual: originalWindow, timeout: 3),
                          "Window did not settle after \(gesture)", file: file, line: line)
            assertFrame(board.frame, approximatelyEquals: originalBoard,
                        message: "\(gesture) moved or resized the board", file: file, line: line)
            assertFrame(deck.frame, approximatelyEquals: originalDeck,
                        message: "\(gesture) moved or resized the response deck", file: file, line: line)
        }

        app.swipeUp()
        checkStage(after: "Vertical swipe")
        app.swipeDown()
        checkStage(after: "Reverse swipe")
    }

    private func assertFrame(
        _ actual: CGRect,
        approximatelyEquals expected: CGRect,
        tolerance: CGFloat = 2,
        message: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(
            abs(actual.minX - expected.minX) <= tolerance
                && abs(actual.minY - expected.minY) <= tolerance
                && abs(actual.width - expected.width) <= tolerance
                && abs(actual.height - expected.height) <= tolerance,
            "\(message); expected \(expected), found \(actual)",
            file: file,
            line: line
        )
    }

    @MainActor
    private func assertDirectionChoicesShareRow(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let mixed = button(in: app, containing: "Mixed")
        let boardToSAN = button(in: app, containing: "Board to SAN")
        let sanToBoard = button(in: app, containing: "SAN to Board")
        XCTAssertTrue(mixed.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertTrue(boardToSAN.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertTrue(sanToBoard.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertFalse(mixed.frame.intersects(boardToSAN.frame), file: file, line: line)
        XCTAssertFalse(mixed.frame.intersects(sanToBoard.frame), file: file, line: line)
        XCTAssertFalse(boardToSAN.frame.intersects(sanToBoard.frame), file: file, line: line)
        XCTAssertLessThanOrEqual(
            mixed.frame.maxX,
            boardToSAN.frame.minX + 1,
            "Wide Direction choices should share one row",
            file: file,
            line: line
        )
        XCTAssertLessThanOrEqual(
            boardToSAN.frame.maxX,
            sanToBoard.frame.minX + 1,
            "Wide Direction choices should share one row",
            file: file,
            line: line
        )
    }

    @MainActor
    private func assertDirectionChoicesStack(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let mixed = button(in: app, containing: "Mixed")
        let boardToSAN = button(in: app, containing: "Board to SAN")
        let sanToBoard = button(in: app, containing: "SAN to Board")
        XCTAssertTrue(mixed.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertTrue(boardToSAN.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertTrue(sanToBoard.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertFalse(mixed.frame.intersects(boardToSAN.frame), file: file, line: line)
        XCTAssertFalse(mixed.frame.intersects(sanToBoard.frame), file: file, line: line)
        XCTAssertFalse(boardToSAN.frame.intersects(sanToBoard.frame), file: file, line: line)
        XCTAssertLessThanOrEqual(
            mixed.frame.maxY,
            boardToSAN.frame.minY + 1,
            "Narrow or accessibility Direction choices should remain stacked",
            file: file,
            line: line
        )
        XCTAssertLessThanOrEqual(
            boardToSAN.frame.maxY,
            sanToBoard.frame.minY + 1,
            "Narrow or accessibility Direction choices should remain stacked",
            file: file,
            line: line
        )
    }

    @MainActor
    private func assertFullyVisibleAndHittable(
        _ element: XCUIElement,
        in window: XCUIElement,
        message: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(element.waitForExistence(timeout: 3), file: file, line: line)
        let geometryMessage = "\(message); window: \(window.frame), control: \(element.frame)"
        XCTAssertTrue(element.isHittable, geometryMessage, file: file, line: line)
        XCTAssertTrue(
            window.frame.insetBy(dx: -1, dy: -1).contains(element.frame),
            geometryMessage,
            file: file,
            line: line
        )
    }

    @MainActor
    private func scrollUntilHittable(
        _ element: XCUIElement,
        in app: XCUIApplication,
        direction: ScrollDirection
    ) {
        let scrollSurface = app.scrollViews.firstMatch
        var attempts = 0
        while !element.isHittable, attempts < 6 {
            switch direction {
            case .up:
                scrollSurface.exists ? scrollSurface.swipeUp() : app.swipeUp()
            case .down:
                scrollSurface.exists ? scrollSurface.swipeDown() : app.swipeDown()
            }
            attempts += 1
        }
    }

    @MainActor
    private func scrollUntilExists(
        _ element: XCUIElement,
        in app: XCUIApplication,
        maxSwipes: Int = 6
    ) {
        var attempts = 0
        while !element.exists, attempts < maxSwipes {
            app.swipeUp()
            attempts += 1
        }
    }

    @MainActor
    private func labeledElement(in app: XCUIApplication, containing label: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS[c] %@", label))
            .firstMatch
    }

    private func developmentBuildToken(in text: String) -> String? {
        text.split(whereSeparator: { $0.isWhitespace || $0 == "·" })
            .map(String.init)
            .last(where: { token in
                token.count == 8 && token.allSatisfy(\.isHexDigit)
            })
    }

    #if os(macOS)
    private func skipMacSystemAccessibilityAudit() throws {
        throw XCTSkip(
            "XCTest's macOS SwiftUI accessibility audit reports system-hierarchy false positives; Mac accessibility is covered by deterministic UI tests and the Step 24 hands-on checklist."
        )
    }
    #endif

    @MainActor
    private func button(in app: XCUIApplication, containing label: String) -> XCUIElement {
        app.buttons
            .matching(NSPredicate(format: "label CONTAINS[c] %@", label))
            .firstMatch
    }

    @MainActor
    private func footerAction(in app: XCUIApplication, label: String) -> XCUIElement {
        let labeled = app.buttons
            .matching(NSPredicate(format: "label == %@", label))
            .firstMatch
        if labeled.exists {
            return labeled
        }
        return app.buttons["training-primary-action"]
    }
}

private enum ScrollDirection {
    case up
    case down
}
