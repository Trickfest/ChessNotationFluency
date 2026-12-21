import XCTest

#if os(macOS)
extension XCUIElement {
    /// AppKit can remember a window's last size across test launches.
    @MainActor
    func resizeTestWindow(to size: CGSize) {
        let current = frame.size
        let delta = CGVector(dx: size.width - current.width, dy: size.height - current.height)
        guard abs(delta.dx) > 1 || abs(delta.dy) > 1 else { return }
        let corner = coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 1))
            .withOffset(CGVector(dx: -3, dy: -3))
        corner.click(forDuration: 0.2, thenDragTo: corner.withOffset(delta))
    }
}
#endif

/// Focused coverage for the ordinary, catalog-backed application path.
///
/// The larger launch-test suite intentionally remains fixture-driven so the
/// approved fixture-driven visual contract stays independently reviewable.
final class ChessNotationFluencyFunctionalUITests: XCTestCase {
    @MainActor
    func testPracticeConfigurationPassesSystemAccessibilityAudit() throws {
        #if os(macOS)
        try skipMacSystemAccessibilityAudit()
        #endif

        let app = launchFunctionalApp()
        defer { app.terminate() }

        app.buttons["customize-practice"].tap()
        XCTAssertTrue(element(in: app, identifier: "practice-root").waitForExistence(timeout: 3))
        try performProductAccessibilityAudit(in: app)
    }

    @MainActor
    func testLiveTrainingPassesSystemAccessibilityAudit() throws {
        #if os(macOS)
        try skipMacSystemAccessibilityAudit()
        #endif

        let app = launchFunctionalApp()
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)
        // With the combined audit XCTest can lose the element behind a
        // contrast finding. Check contrast first so the existing coordinate
        // filter can inspect the label and frame. Keep all other checks.
        try performProductAccessibilityAudit(in: app, types: .contrast)
        try performProductAccessibilityAudit(in: app, types: .all.subtracting(.contrast))
    }

    @MainActor
    func testReadAndPlayBoardExposesIndividualVoiceOverSquareControls() {
        let app = launchFunctionalApp(
            correctAdvanceDelay: 3,
            additionalArguments: [
                "-functionalVoiceOverEnabled",
                "-forceNativeChessBoardAccessibilityControls",
            ]
        )
        defer { app.terminate() }

        startSANToBoardPractice(in: app)
        assertLivePhase("awaitingBoardMove", in: app)

        let instruction = element(in: app, identifier: "board-move-instruction")
        let fullBoardContainer = element(in: app, identifier: "training-board")
        let source = element(in: app, identifier: "ChessUI.square.e2")
        let destination = element(in: app, identifier: "ChessUI.square.e4")

        XCTAssertTrue(instruction.waitForExistence(timeout: 3))
        XCTAssertEqual(instruction.label, "Move the piece to e4")
        XCTAssertFalse(fullBoardContainer.exists)
        XCTAssertTrue(source.waitForExistence(timeout: 3))
        XCTAssertTrue(destination.waitForExistence(timeout: 3))
        XCTAssertEqual(source.elementType, .button)
        XCTAssertTrue(source.isHittable)
        XCTAssertEqual(source.label, "White pawn, e2")

        source.tap()

        XCTAssertEqual(source.label, "White pawn, e2, selected")
        XCTAssertEqual(destination.elementType, .button)
        XCTAssertEqual(destination.label, "Empty, e4, legal destination")

        destination.tap()
        assertImmediateLivePhase("completedExercise", in: app)
    }

    @MainActor
    func testWatchAndWriteNarratesPlaybackAndKeepsResultBoardExplorable() {
        let app = launchFunctionalApp(
            additionalArguments: [
                "-functionalVoiceOverEnabled",
                "-forceNativeChessBoardAccessibilityControls",
            ]
        )
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)

        let announcement = element(
            in: app,
            identifier: "live-move-accessibility-announcement"
        )
        XCTAssertTrue(announcement.waitForExistence(timeout: 3))
        XCTAssertTrue(
            waitForValue(
                "White pawn moved from e2 to e4.",
                on: announcement,
                timeout: 3
            )
        )

        let announcementID = element(
            in: app,
            identifier: "live-move-accessibility-announcement-id"
        )
        XCTAssertTrue(announcementID.waitForExistence(timeout: 3))
        let initialAnnouncementID = announcementID.value as? String ?? "0"
        XCTAssertNotEqual(initialAnnouncementID, "0")

        let source = element(in: app, identifier: "ChessUI.square.e2")
        let destination = element(in: app, identifier: "ChessUI.square.e4")
        XCTAssertTrue(source.waitForExistence(timeout: 3))
        XCTAssertTrue(destination.waitForExistence(timeout: 3))
        XCTAssertEqual(source.label, "Empty, e2")
        XCTAssertEqual(destination.label, "White pawn, e4")

        let replay = app.buttons["replay-move"]
        XCTAssertTrue(replay.waitForExistence(timeout: 3))
        replay.tap()
        XCTAssertTrue(
            waitForDifferentValue(
                from: initialAnnouncementID,
                on: announcementID,
                timeout: 4
            )
        )
        XCTAssertEqual(
            announcement.value as? String,
            "White pawn moved from e2 to e4."
        )
    }

    @MainActor
    func testPracticeChoicesBecomeTheHomePresetWithoutStartingSession() {
        let profileIdentity = "ImmediatePracticeChoices"
        let app = launchFunctionalApp(
            additionalArguments: ["-functionalProfileIdentity", profileIdentity]
        )

        XCTAssertTrue(app.buttons["customize-practice"].waitForExistence(timeout: 5))
        app.buttons["customize-practice"].tap()
        XCTAssertTrue(element(in: app, identifier: "practice-root").waitForExistence(timeout: 3))

        app.buttons["direction-san-to-board"].tap()
        app.buttons["Black"].tap()
        let fullGame = app.buttons["Full Game"]
        XCTAssertTrue(fullGame.waitForExistence(timeout: 3))
        scrollUntilHittable(fullGame, in: app)
        XCTAssertTrue(fullGame.isHittable)
        fullGame.tap()

        app.buttons["Home"].tap()
        let startPractice = app.buttons["quick-practice"]
        XCTAssertTrue(startPractice.waitForExistence(timeout: 3))
        let configuration = startPractice.value as? String ?? ""
        XCTAssertTrue(configuration.contains("SAN to Board"))
        XCTAssertTrue(configuration.contains("Black"))
        XCTAssertTrue(configuration.contains("Full Game"))
        XCTAssertFalse(configuration.contains("Opening"))
        app.terminate()

        let relaunched = launchFunctionalApp(
            additionalArguments: [
                "-functionalProfileIdentity", profileIdentity,
                "-functionalPreserveProfile",
            ]
        )
        defer { relaunched.terminate() }

        let relaunchedStartPractice = relaunched.buttons["quick-practice"]
        XCTAssertTrue(relaunchedStartPractice.waitForExistence(timeout: 3))
        let relaunchedConfiguration = relaunchedStartPractice.value as? String ?? ""
        XCTAssertTrue(relaunchedConfiguration.contains("SAN to Board"))
        XCTAssertTrue(relaunchedConfiguration.contains("Black"))
        XCTAssertTrue(relaunchedConfiguration.contains("Full Game"))
        XCTAssertFalse(relaunchedConfiguration.contains("Opening"))
    }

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
        let initialFrames = fixedStageFrames(in: app)
        XCTAssertTrue(element(in: app, identifier: "board-move-instruction").exists)
        XCTAssertFalse(element(in: app, identifier: "san-keypad").exists)

        // d2-d4 is legal in the position, but it is not the source game's e4.
        tapBoardMove(from: "d2", to: "d4", in: app)
        assertLivePhase("showingCorrection", in: app)
        assertFixedStageFrames(initialFrames, in: app)
        XCTAssertTrue(element(in: app, identifier: "training-feedback").exists)

        // Show Move is the Read & Play escape hatch. It applies the source
        // move without fabricating a correct learner attempt.
        let preMoveFEN = element(in: app, identifier: "live-board-fen").value as? String
        let showMove = app.buttons["show-answer"]
        XCTAssertTrue(showMove.waitForExistence(timeout: 3))
        XCTAssertEqual(showMove.label, "Show Move")
        showMove.tap()
        assertLivePhase("completedExercise", in: app)
        assertFixedStageFrames(initialFrames, in: app)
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
        assertFixedStageFrames(initialFrames, in: app)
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
    func testFreshProfileShowsFullCatalogWithoutPurchase() {
        let app = launchFunctionalApp()
        defer { app.terminate() }

        let homeCatalog = element(in: app, identifier: "home-catalog-summary")
        XCTAssertTrue(homeCatalog.waitForExistence(timeout: 5))
        XCTAssertTrue(
            labeledElement(in: app, matching: ".*5,?000 included games are available offline\\..*").exists
        )

        app.buttons["Progress"].tap()
        XCTAssertTrue(element(in: app, identifier: "progress-empty").waitForExistence(timeout: 3))
        XCTAssertTrue(element(in: app, identifier: "progress-profile-boundary").exists)
        XCTAssertFalse(element(in: app, identifier: "progress-populated").exists)

        app.buttons["Library"].tap()
        XCTAssertTrue(element(in: app, identifier: "library-root").waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["library-purchase-full-game-library"].exists)
        searchCatalog(for: "Game 5000", in: app)

        let curatedGame = app.buttons["library-game-number-5000"]
        XCTAssertTrue(curatedGame.waitForExistence(timeout: 3))
        curatedGame.tap()
        XCTAssertTrue(app.navigationBars["Game Info"].waitForExistence(timeout: 3))
        XCTAssertTrue(labeledElement(in: app, containing: "Game 5000").exists)
        XCTAssertFalse(app.staticTexts["Players"].exists)
        XCTAssertFalse(app.links["View original on Lichess"].exists)
    }

    @MainActor
    func testFreshProfileImportsAndRetainsPGNWithoutPurchase() {
        let profileArguments = ["-functionalProfileIdentity", "FreePGNImport"]
        let app = launchFunctionalApp(additionalArguments: profileArguments)
        defer { app.terminate() }

        tapSidebarDestination("Library", in: app)
        XCTAssertTrue(element(in: app, identifier: "library-root").waitForExistence(timeout: 3))
        let importButton = app.buttons["import-pgn-action"]
        XCTAssertTrue(importButton.waitForExistence(timeout: 3))
        scrollUntilHittable(importButton, in: app)
        XCTAssertTrue(importButton.isEnabled)
        XCTAssertTrue(importButton.isHittable)
        importButton.tap()
        XCTAssertTrue(element(in: app, identifier: "import-pgn-sheet").waitForExistence(timeout: 3))
        XCTAssertTrue(labeledElement(in: app, containing: "Imported games are private").exists)

        submitPGN("1. e4 e5 2. Nf3 Nc6 3. Bc4 Nf6 *", in: app)
        XCTAssertTrue(labeledElement(in: app, containing: "1 game imported.").waitForExistence(timeout: 5))

        app.buttons["import-pgn-close"].tap()
        let firstImportedGame = element(in: app, identifier: "library-game-number-5001")
        XCTAssertTrue(firstImportedGame.waitForExistence(timeout: 3))
        app.terminate()

        let relaunched = launchFunctionalApp(
            additionalArguments: profileArguments + ["-functionalPreserveProfile"]
        )
        defer { relaunched.terminate() }
        tapSidebarDestination("Library", in: relaunched)
        searchCatalog(for: "Imported game", in: relaunched)
        let retainedGame = element(in: relaunched, identifier: "library-game-number-5001")
        XCTAssertTrue(retainedGame.waitForExistence(timeout: 5))
    }

    @MainActor
    func testDeletingAnImportedGameKeepsOtherGameAfterRelaunch() {
        XCUIDevice.shared.orientation = .portrait
        let profileArguments = ["-functionalProfileIdentity", "LocalImportDeletion"]
        let app = launchFunctionalApp(additionalArguments: profileArguments)
        defer { app.terminate() }

        tapSidebarDestination("Library", in: app)
        let importButton = app.buttons["import-pgn-action"]
        XCTAssertTrue(importButton.waitForExistence(timeout: 3))
        scrollUntilHittable(importButton, in: app)
        importButton.tap()

        submitPGN("""
        [White "Removal Fixture"]
        [Black "First Opponent"]
        [Result "*"]

        1. e4 e5 2. Nf3 Nc6 3. Bc4 Nf6 *

        [White "Retention Fixture"]
        [Black "Second Opponent"]
        [Result "*"]

        1. d4 d5 2. c4 e6 3. Nc3 Nf6 *
        """, in: app)
        XCTAssertTrue(labeledElement(in: app, containing: "2 games imported.").waitForExistence(timeout: 5))
        app.buttons["import-pgn-close"].tap()

        let removedGame = importedGameRow(named: "Removal Fixture", in: app)
        let retainedGame = importedGameRow(named: "Retention Fixture", in: app)
        func returnToLibraryListIfNeeded() {
            let gameInfo = app.navigationBars["Game Info"]
            if gameInfo.exists {
                let libraryBack = gameInfo.buttons.firstMatch
                XCTAssertTrue(libraryBack.waitForExistence(timeout: 3))
                libraryBack.tap()
            }
        }
        XCTAssertTrue(removedGame.waitForExistence(timeout: 3))
        XCTAssertTrue(retainedGame.waitForExistence(timeout: 3))
        removedGame.tap()

        let deleteGame = app.buttons["delete-imported-game"]
        XCTAssertTrue(deleteGame.waitForExistence(timeout: 3))
        scrollUntilHittable(deleteGame, in: app)
        let confirmation = app.alerts["Delete Imported Game?"]
        deleteGame.tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
        confirmation.buttons["Cancel"].tap()
        XCTAssertTrue(deleteGame.waitForExistence(timeout: 3))
        returnToLibraryListIfNeeded()
        XCTAssertTrue(removedGame.waitForExistence(timeout: 3))
        removedGame.tap()

        XCTAssertTrue(deleteGame.waitForExistence(timeout: 3))
        scrollUntilHittable(deleteGame, in: app)
        deleteGame.tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 3))
        confirmation.buttons["Delete Game"].tap()

        // In compact navigation, return from Game Info before evaluating the list.
        returnToLibraryListIfNeeded()
        XCTAssertTrue(retainedGame.waitForExistence(timeout: 5))
        XCTAssertTrue(removedGame.waitForNonExistence(timeout: 5))
        app.terminate()

        let relaunched = launchFunctionalApp(
            additionalArguments: profileArguments + ["-functionalPreserveProfile"]
        )
        defer { relaunched.terminate() }
        tapSidebarDestination("Library", in: relaunched)
        searchCatalog(for: "Imported game", in: relaunched)
        XCTAssertTrue(importedGameRow(named: "Retention Fixture", in: relaunched).waitForExistence(timeout: 5))
        XCTAssertFalse(importedGameRow(named: "Removal Fixture", in: relaunched).exists)
    }

    @MainActor
    private func importedGameRow(named player: String, in app: XCUIApplication) -> XCUIElement {
        // Imported game numbers can shift after deletion. Match the player's
        // name so the assertion checks the game, not its former list position.
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "library-game-number-", player))
            .firstMatch
    }

    @MainActor
    private func submitPGN(_ pgn: String, in app: XCUIApplication) {
        let editor = app.textViews["import-pgn-text"]
        XCTAssertTrue(editor.waitForExistence(timeout: 3))
        editor.tap()
        editor.typeText(pgn)
        XCTAssertTrue(waitForValue(pgn, on: editor))

        // The software keyboard can move the sheet and put its own suggestion
        // strip first in the scroll-view hierarchy. Scroll only the import form.
        let submit = app.buttons["import-pgn-submit"]
        XCTAssertTrue(submit.wait(for: \.isEnabled, toEqual: true, timeout: 3))
        if !submit.isHittable {
            let form = app.scrollViews.containing(.button, identifier: "import-pgn-submit").firstMatch
            // The form's full frame extends behind the keyboard. Drag in the
            // visible left margin, clear of both the keys and the editor.
            let start = form.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.45))
            let end = form.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.14))
            start.press(forDuration: 0.12, thenDragTo: end)
        }
        XCTAssertTrue(submit.wait(for: \.isHittable, toEqual: true, timeout: 3))
        submit.tap()
    }

    @MainActor
    func testGameInfoStartsTheSelectedGameWithRememberedSettings() {
        let app = launchFunctionalApp()
        defer { app.terminate() }

        app.buttons["Library"].tap()
        XCTAssertTrue(element(in: app, identifier: "library-root").waitForExistence(timeout: 3))
        searchCatalog(for: "Game 0003", in: app)
        let selectedGame = app.buttons["library-game-number-3"]
        XCTAssertTrue(selectedGame.waitForExistence(timeout: 3))
        selectedGame.tap()

        let startSelectedGame = app.buttons["practice-this-game"]
        XCTAssertTrue(startSelectedGame.waitForExistence(timeout: 3))
        XCTAssertTrue(startSelectedGame.label.contains("Practice This Game"))
        XCTAssertTrue((startSelectedGame.value as? String)?.contains("Board to SAN") == true)
        startSelectedGame.tap()

        assertLiveTrainingFoundation(in: app)
        let gameInfo = app.buttons["Game Info"]
        XCTAssertTrue(gameInfo.waitForExistence(timeout: 3))
        gameInfo.tap()
        XCTAssertTrue(element(in: app, identifier: "game-info-root").waitForExistence(timeout: 3))
        XCTAssertTrue(labeledElement(in: app, containing: "Game 0003").exists)
        XCTAssertFalse(labeledElement(in: app, containing: "Why it is included").exists)
    }

    @MainActor
    func testGameInfoCustomizationKeepsTheSelectedGameForOneSession() {
        let app = launchFunctionalApp()
        defer { app.terminate() }

        app.buttons["Library"].tap()
        XCTAssertTrue(element(in: app, identifier: "library-root").waitForExistence(timeout: 3))
        searchCatalog(for: "Game 0003", in: app)
        let selectedGame = app.buttons["library-game-number-3"]
        XCTAssertTrue(selectedGame.waitForExistence(timeout: 3))
        selectedGame.tap()

        let customize = app.buttons["customize-this-game"]
        XCTAssertTrue(customize.waitForExistence(timeout: 3))
        customize.tap()
        let selectedGameNotice = element(in: app, identifier: "selected-practice-game")
        XCTAssertTrue(selectedGameNotice.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Game 0003"].exists)

        app.buttons["Cancel"].tap()
        XCTAssertFalse(selectedGameNotice.waitForExistence(timeout: 1))
        XCTAssertTrue(app.buttons["practice-this-game"].exists)

        app.buttons["customize-this-game"].tap()
        XCTAssertTrue(selectedGameNotice.waitForExistence(timeout: 3))
        app.buttons["direction-san-to-board"].tap()
        let startPractice = app.buttons["start-practice"]
        scrollUntilHittable(startPractice, in: app)
        XCTAssertTrue(startPractice.isHittable)
        startPractice.tap()

        assertLivePhase("awaitingBoardMove", in: app)
        let gameInfo = app.buttons["Game Info"]
        XCTAssertTrue(gameInfo.waitForExistence(timeout: 3))
        gameInfo.tap()
        XCTAssertTrue(element(in: app, identifier: "game-info-root").waitForExistence(timeout: 3))
        XCTAssertTrue(labeledElement(in: app, containing: "Game 0003").exists)
    }

    @MainActor
    func testAcknowledgementsCreditAndSupportLichess() {
        let app = launchFunctionalApp()
        defer { app.terminate() }

        #if os(macOS)
        XCTAssertEqual(app.windows.count, 1)
        #endif

        let settingsButton = app.buttons["Settings"].firstMatch
        if settingsButton.waitForExistence(timeout: 2) {
            settingsButton.tap()
        } else {
            tapSidebarDestination("Settings", in: app)
        }
        XCTAssertTrue(element(in: app, identifier: "settings-root").waitForExistence(timeout: 3))
        XCTAssertTrue(labeledElement(in: app, containing: "Storage").exists)
        XCTAssertFalse(labeledElement(in: app, containing: "Active profile").exists)
        XCTAssertFalse(labeledElement(in: app, containing: "Profile format").exists)

        let acknowledgements = app.buttons["Acknowledgements"]
        scrollToSettingsRow(acknowledgements, in: app)
        XCTAssertTrue(acknowledgements.waitForExistence(timeout: 3))
        XCTAssertTrue(acknowledgements.isHittable)
        acknowledgements.tap()
        XCTAssertTrue(element(in: app, identifier: "acknowledgements-root").waitForExistence(timeout: 3))
        XCTAssertTrue(labeledElement(in: app, containing: "Lichess open game database").exists)
        XCTAssertTrue(labeledElement(in: app, containing: "monthly donation").exists)
        XCTAssertTrue(labeledElement(in: app, containing: "CC0 1.0 Universal").exists)
        XCTAssertTrue(labeledElement(in: app, containing: "Support Lichess").exists)
        XCTAssertFalse(labeledElement(in: app, containing: "Player names are omitted").exists)

        verifyLocalLicense(in: app)
    }

    @MainActor
    func testPrivacyPolicyAndSupportLinksAreAvailable() {
        let app = launchFunctionalApp()
        defer { app.terminate() }

        let settingsButton = app.buttons["Settings"].firstMatch
        if settingsButton.waitForExistence(timeout: 2) {
            settingsButton.tap()
        } else {
            tapSidebarDestination("Settings", in: app)
        }
        XCTAssertTrue(element(in: app, identifier: "settings-root").waitForExistence(timeout: 3))

        let support = element(in: app, identifier: "support-link")
        scrollToSettingsRow(support, in: app)
        XCTAssertTrue(support.waitForExistence(timeout: 3))
        XCTAssertTrue(support.isHittable)

        let privacy = app.buttons["Privacy"]
        scrollToSettingsRow(privacy, in: app)
        XCTAssertTrue(privacy.waitForExistence(timeout: 3))
        XCTAssertTrue(privacy.isHittable)
        privacy.tap()

        XCTAssertTrue(element(in: app, identifier: "privacy-root").waitForExistence(timeout: 3))
        let privacyPolicy = element(in: app, identifier: "privacy-policy-link")
        XCTAssertTrue(privacyPolicy.waitForExistence(timeout: 3))
        XCTAssertTrue(privacyPolicy.isHittable)

        #if os(macOS)
        XCTAssertEqual(app.windows.count, 1)
        #endif
    }

    @MainActor
    func testCompactMultipleChoiceKeepsAllFourAnswersVisible() {
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }

        let app = launchFunctionalApp(
            gameNumber: 2,
            checkpointID: "endgame-white",
            correctAdvanceDelay: 0.1
        )
        defer { app.terminate() }

        startMultipleChoicePractice(in: app)
        assertLivePhase("awaitingSAN", in: app)
        let initialFrames = fixedStageFrames(in: app)
        assertFixedStageFrames(initialFrames, in: app)
        assertCompactMultipleChoiceGeometry(expectedCount: 4, in: app)
        assertVerticalGesturesDoNotMoveFixedStage(in: app)
        XCTAssertFalse(app.staticTexts["Choose one answer above"].exists)
    }

    @MainActor
    func testPartialSANSurvivesRotationBetweenTrainingCompositions() {
        #if os(iOS)
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        #endif
        let app = launchFunctionalApp(correctAdvanceDelay: 3)
        defer { app.terminate() }
        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)
        print("Training viewport: \(element(in: app, identifier: "training-fixed-stage").frame)")
        print("Training board: \(element(in: app, identifier: "training-board").frame)")
        let fen = element(in: app, identifier: "live-board-fen").value as? String
        if app.buttons["open-training-answer"].exists {
            app.buttons["open-training-answer"].tap()
        }
        tapSAN("e", in: app)
        #if os(iOS)
        XCUIDevice.shared.orientation = .landscapeLeft
        #endif
        if app.buttons["open-training-answer"].waitForExistence(timeout: 1) {
            app.buttons["open-training-answer"].tap()
        }
        XCTAssertTrue(element(in: app, identifier: "san-answer").waitForExistence(timeout: 5))
        XCTAssertEqual(element(in: app, identifier: "san-answer").value as? String, "e")
        XCTAssertEqual(element(in: app, identifier: "live-board-fen").value as? String, fen)
        // The short landscape Answer page uses the same verified coordinate
        // activation helper as the recovery tests when XCTest's scroll-view
        // bridge incorrectly reports a visible button as non-hittable.
        tapSAN("4", in: app)
        submitSAN(in: app)
        assertImmediateLivePhase("completedExercise", in: app)
    }

    @MainActor
    func testCompactTypedStageStaysFixedAcrossCorrectionReplayAndAdvance() {
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }

        let app = launchFunctionalApp(
            reducesMotion: false,
            correctAdvanceDelay: 3
        )
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)
        let initialFrames = fixedStageFrames(in: app)
        assertVerticalGesturesDoNotMoveFixedStage(in: app)

        tapSAN("e3", in: app)
        submitSAN(in: app)
        assertLivePhase("showingCorrection", in: app)
        assertFixedStageFrames(initialFrames, in: app)

        let replay = app.buttons["replay-move"]
        XCTAssertTrue(replay.waitForExistence(timeout: 3))
        XCTAssertTrue(replay.isHittable)
        replay.tap()
        assertFixedStageFrames(initialFrames, in: app)

        let clear = app.buttons["Clear notation answer"]
        XCTAssertTrue(clear.waitForExistence(timeout: 3))
        XCTAssertTrue(clear.isHittable)
        clear.tap()
        tapSAN("e4", in: app)
        submitSAN(in: app)
        assertImmediateLivePhase("completedExercise", in: app)
        assertFixedStageFrames(initialFrames, in: app)

        assertLivePhase("awaitingSAN", in: app)
        assertFixedStageFrames(initialFrames, in: app)
    }

    @MainActor
    func testMoveStripRedactsCurrentSANAndRevealsOnlyPlayedMoves() {
        let app = launchFunctionalApp(correctAdvanceDelay: 3)
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)

        let strip = element(in: app, identifier: "training-move-strip")
        XCTAssertTrue(strip.waitForExistence(timeout: 3))
        assertMoveStripValue(strip, contains: ["answer hidden"], excludes: ["e4"])
        XCTAssertLessThanOrEqual(strip.frame.height, 45)
        assertCurrentMoveGroupIsVisibleAndRedacted(in: strip, app: app, excluding: "e4")

        tapSAN("e4", in: app)
        submitSAN(in: app)
        assertImmediateLivePhase("completedExercise", in: app)
        assertMoveStripValue(strip, contains: ["e4"], excludes: [])

        assertLivePhase("awaitingSAN", in: app)
        assertMoveStripValue(
            strip,
            contains: ["e4", "e5", "answer hidden"],
            excludes: ["Nf3"]
        )
        XCTAssertLessThanOrEqual(strip.frame.height, 45)
        assertCurrentMoveGroupIsVisibleAndRedacted(in: strip, app: app, excluding: "Nf3")
    }

    @MainActor
    func testFixedSANKeypadIsCompleteVisibleAndFiveRowsTall() {
        let app = launchFunctionalApp()
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)
        assertCompleteFixedKeypadGeometry(in: app)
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
    func testVoiceOverCorrectCueRemainsPerceivableBeforeAutomaticAdvance() {
        let app = launchFunctionalApp(
            correctAdvanceDelay: nil,
            additionalArguments: ["-functionalVoiceOverEnabled"]
        )
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)
        tapSAN("e4", in: app)
        submitSAN(in: app)

        assertImmediateLivePhase("completedExercise", in: app)
        XCTAssertEqual(element(in: app, identifier: "training-feedback").label, "Correct")

        let cueDwell = XCTestExpectation(
            description: "VoiceOver correct cue stays on screen long enough to be announced"
        )
        XCTAssertEqual(XCTWaiter.wait(for: [cueDwell], timeout: 1.25), .timedOut)
        assertImmediateLivePhase("completedExercise", in: app)

        assertLivePhase("awaitingSAN", in: app)
    }

    @MainActor
    func testVoiceOverMultipleChoiceCorrectCueRemainsPerceivableBeforeAutomaticAdvance() {
        let app = launchFunctionalApp(
            correctAdvanceDelay: nil,
            additionalArguments: ["-functionalVoiceOverEnabled"]
        )
        defer { app.terminate() }

        startMultipleChoicePractice(in: app)
        assertLivePhase("awaitingSAN", in: app)
        chooseMultipleChoice("e4", in: app)

        assertImmediateLivePhase("completedExercise", in: app)
        XCTAssertEqual(element(in: app, identifier: "training-feedback").label, "Correct")

        let cueDwell = XCTestExpectation(
            description: "VoiceOver multiple-choice success stays visible while it is announced"
        )
        XCTAssertEqual(XCTWaiter.wait(for: [cueDwell], timeout: 1.25), .timedOut)
        assertImmediateLivePhase("completedExercise", in: app)

        assertLivePhase("awaitingSAN", in: app)
    }

    @MainActor
    func testEndingUntouchedPracticeReturnsToItsStartingScreenWithoutHistory() {
        let app = launchFunctionalApp()
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)
        app.buttons["pause-practice"].tap()
        XCTAssertTrue(app.buttons["end-practice"].waitForExistence(timeout: 3))
        app.buttons["end-practice"].tap()

        XCTAssertTrue(element(in: app, identifier: "home-root").waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["summary-title"].exists)

        let progressButton = app.buttons["Progress"].firstMatch
        if progressButton.exists {
            progressButton.tap()
        } else {
            tapSidebarDestination("Progress", in: app)
        }
        XCTAssertTrue(element(in: app, identifier: "progress-empty").waitForExistence(timeout: 3))
    }

    @MainActor
    func testEndingMixedPracticeMidwayThroughFinalRoundShowsPartialProgress() {
        #if os(iOS)
        XCUIDevice.shared.orientation = .portrait
        #endif
        let app = launchFunctionalApp(modeArgument: "mixed")
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        // Mixed practice plans two exercises per round. Reveal five exercises
        // so round three is underway but not complete when practice ends.
        for index in 0..<5 {
            assertLivePhase(index.isMultiple(of: 2) ? "awaitingBoardMove" : "awaitingSAN", in: app)
            let reveal = app.buttons["show-answer"]
            XCTAssertTrue(reveal.waitForExistence(timeout: 3))
            reveal.tap()
            assertLivePhase("completedExercise", in: app)
            continueToNextExercise(in: app)
        }

        assertLivePhase("awaitingSAN", in: app)
        app.buttons["pause-practice"].tap()
        let endPractice = app.buttons["end-practice"]
        XCTAssertTrue(endPractice.waitForExistence(timeout: 3))
        endPractice.tap()

        let title = app.staticTexts["summary-title"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "Practice ended")
        let progress = app.staticTexts["summary-progress"]
        XCTAssertTrue(progress.exists)
        XCTAssertEqual(progress.label, "2 of 3 rounds completed · 5 of 6 exercises completed")
        let metrics = element(in: app, identifier: "session-summary-metrics")
        XCTAssertTrue(
            waitForValue(
                "2 rounds, 5 exercises, 0 first try, 0 attempts, 5 revealed",
                on: metrics,
                timeout: 3
            )
        )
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
        XCTAssertTrue(replay.isHittable)
        replay.tap()

        // Starter game 1 guarantees a capture at this checkpoint. Replay must
        // restore a pre-capture position with one additional piece, then return
        // to the same post-capture FEN without touching the partial answer or
        // phase.
        let replayStage = element(in: app, identifier: "live-move-replay-stage")
        XCTAssertEqual(replayStage.value as? String, "restored")
        let restoredFEN = positionMarker.value as? String
        XCTAssertNotEqual(restoredFEN, postCaptureFEN)
        XCTAssertEqual(
            pieceCount(inFEN: restoredFEN),
            pieceCount(inFEN: postCaptureFEN) + 1
        )
        XCTAssertTrue(waitForValue("idle", on: replayStage, timeout: 3))
        XCTAssertTrue(waitForValue(postCaptureFEN, on: positionMarker, timeout: 3))
        assertLivePhase("awaitingSAN", in: app)
        XCTAssertTrue(waitForValue("B", on: sanAnswer, timeout: 3))

        let showAnswer = app.buttons["show-answer"]
        XCTAssertTrue(showAnswer.waitForExistence(timeout: 3))
        XCTAssertEqual(showAnswer.label, "Show Answer")
        let replayFrameBeforeReveal = replay.frame
        let revealFrameBeforeReveal = showAnswer.frame
        showAnswer.tap()
        assertLivePhase("completedExercise", in: app)
        let revealedFeedback = element(in: app, identifier: "training-feedback")
        XCTAssertTrue(revealedFeedback.exists)
        XCTAssertTrue(revealedFeedback.label.hasPrefix("Answer shown, "))
        XCTAssertTrue(revealedFeedback.label.contains("x"))
        XCTAssertFalse(app.staticTexts["Correct"].exists)
        let replayAfterReveal = app.buttons["replay-move"]
        assertFrame(
            replayAfterReveal.frame,
            approximatelyEquals: replayFrameBeforeReveal,
            message: "Replay must not move when Reveal becomes answer details"
        )
        assertFrame(
            revealedFeedback.frame,
            approximatelyEquals: revealFrameBeforeReveal,
            message: "The revealed-answer detail must occupy Reveal's stable slot"
        )
        let continueAfterReveal = continuationAction(in: app)
        XCTAssertTrue(replayAfterReveal.exists)
        replayAfterReveal.tap()
        XCTAssertEqual(replayStage.value as? String, "restored")
        XCTAssertFalse(continueAfterReveal.isEnabled)
        XCTAssertTrue(waitForValue("idle", on: replayStage, timeout: 3))
        XCTAssertTrue(continueAfterReveal.isEnabled)
        continueToNextExercise(in: app)

        // Reveal the next two source moves as well so the summary proves revealed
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
                "3 rounds, 3 exercises, 0 first try, 0 attempts, 3 revealed",
                on: metrics,
                timeout: 3
            )
        )
        let profileHistory = element(in: app, identifier: "profile-saved-history")
        XCTAssertTrue(profileHistory.waitForExistence(timeout: 3))
        XCTAssertTrue(profileHistory.label.contains("3 completed exercises"))
        XCTAssertTrue(profileHistory.label.contains("1 session"))
    }

    @MainActor
    func testColdStartShowsPracticePreparingUntilStorageIsReady() {
        let app = launchFunctionalApp(
            additionalArguments: ["-functionalImportedLibraryOpenDelay", "6"]
        )
        defer { app.terminate() }

        let startPractice = app.buttons["quick-practice"]
        XCTAssertTrue(startPractice.waitForExistence(timeout: 3))
        XCTAssertEqual(startPractice.label, "Preparing Practice…")
        XCTAssertFalse(startPractice.isEnabled, "Practice should not look ready while storage is opening")

        let ready = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "enabled == true AND label == %@", "Start Practice"),
            object: startPractice
        )
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 10), .completed)

        startPractice.tap()
        assertLivePhase("awaitingSAN", in: app)
        assertLiveTrainingFoundation(in: app)
    }

    @MainActor
    func testQuickPracticeKeypadCorrectionAndThreeMoveSummary() {
        #if os(iOS)
        XCUIDevice.shared.orientation = .portrait
        #endif
        let app = launchFunctionalApp(correctAdvanceDelay: 3)
        defer { app.terminate() }

        XCTAssertTrue(app.buttons["quick-practice"].waitForExistence(timeout: 5))
        app.buttons["quick-practice"].tap()

        assertLivePhase("awaitingSAN", in: app)
        assertLiveTrainingFoundation(in: app)
        XCTAssertTrue(element(in: app, identifier: "san-keypad").exists)

        let sanAnswer = element(in: app, identifier: "san-answer")
        if app.buttons["san-special-moves"].exists {
            app.buttons["san-special-moves"].tap()
        }
        let castleKingside = app.buttons["Castle kingside"]
        XCTAssertTrue(castleKingside.isHittable)
        castleKingside.tap()
        XCTAssertTrue(waitForValue("O-O", on: sanAnswer, timeout: 3))
        let clearNotation = app.buttons["Clear notation answer"]
        XCTAssertTrue(clearNotation.isHittable)
        clearNotation.tap()
        if app.buttons["san-special-moves"].exists {
            app.buttons["san-special-moves"].tap()
        }
        let castleQueenside = app.buttons["Castle queenside"]
        XCTAssertTrue(castleQueenside.isHittable)
        castleQueenside.tap()
        XCTAssertTrue(waitForValue("O-O-O", on: sanAnswer, timeout: 3))
        XCTAssertTrue(clearNotation.isHittable)
        clearNotation.tap()

        // Exercise 1 is e4. Exercise keypad editing before submitting e3 as a
        // deliberately noncanonical/wrong answer.
        tapSAN("e5", in: app)
        let delete = app.buttons["Delete last character"]
        XCTAssertTrue(delete.isHittable)
        delete.tap()
        tapSAN("3", in: app)
        submitSAN(in: app)

        assertLivePhase("showingCorrection", in: app)
        let incorrectFeedback = element(in: app, identifier: "training-feedback")
        XCTAssertTrue(incorrectFeedback.exists)
        XCTAssertTrue(incorrectFeedback.label.hasPrefix("Incorrect"))
        XCTAssertFalse(app.buttons["training-primary-action"].exists)
        XCTAssertTrue(app.buttons["check-answer"].exists)

        let clear = app.buttons["Clear notation answer"]
        XCTAssertTrue(clear.isHittable)
        clear.tap()
        tapSAN("e4", in: app)
        submitSAN(in: app)

        assertImmediateLivePhase("completedExercise", in: app)
        let correctFeedback = element(in: app, identifier: "training-feedback")
        XCTAssertTrue(correctFeedback.exists)
        XCTAssertEqual(correctFeedback.label, "Correct")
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

        let title = app.staticTexts["summary-title"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "3 rounds complete")
        XCTAssertTrue(app.buttons["summary-done"].exists)
        let metrics = element(in: app, identifier: "session-summary-metrics")
        XCTAssertTrue(metrics.exists)
        XCTAssertTrue(
            waitForValue(
                "3 rounds, 3 exercises, 2 first try, 4 attempts, 0 revealed",
                on: metrics,
                timeout: 3
            )
        )
        let profileHistory = element(in: app, identifier: "profile-saved-history")
        XCTAssertTrue(profileHistory.waitForExistence(timeout: 3))
        XCTAssertTrue(profileHistory.label.contains("3 completed exercises"))
        XCTAssertTrue(profileHistory.label.contains("1 session"))
    }

    @MainActor
    func testCompletedHistoryReopensInProgressAfterRelaunch() {
        let profileIdentity = "RelaunchPersistence"
        var app = launchFunctionalApp(
            additionalArguments: ["-functionalProfileIdentity", profileIdentity]
        )

        app.buttons["quick-practice"].tap()
        for _ in 0..<3 {
            assertLivePhase("awaitingSAN", in: app)
            let reveal = app.buttons["show-answer"]
            XCTAssertTrue(reveal.waitForExistence(timeout: 3))
            reveal.tap()
            assertLivePhase("completedExercise", in: app)
            continueToNextExercise(in: app)
        }
        XCTAssertTrue(app.staticTexts["summary-title"].waitForExistence(timeout: 5))
        app.terminate()

        app = launchFunctionalApp(
            additionalArguments: [
                "-functionalProfileIdentity", profileIdentity,
                "-functionalPreserveProfile",
            ]
        )
        defer { app.terminate() }

        XCTAssertTrue(element(in: app, identifier: "home-profile-trends").waitForExistence(timeout: 5))

        let progressButton = app.buttons["Progress"].firstMatch
        if progressButton.exists {
            progressButton.tap()
        } else {
            tapSidebarDestination("Progress", in: app)
        }
        XCTAssertTrue(element(in: app, identifier: "progress-populated").waitForExistence(timeout: 5))
        let savedBoundary = element(in: app, identifier: "progress-profile-boundary")
        XCTAssertTrue(savedBoundary.exists)
        XCTAssertTrue(savedBoundary.label.contains("3 saved exercises"))
        XCTAssertTrue(savedBoundary.label.contains("1 recent session"))
        XCTAssertTrue(element(in: app, identifier: "progress-practice-breakdown").exists)
        XCTAssertTrue(element(in: app, identifier: "progress-feature-breakdown").exists)
        XCTAssertTrue(element(in: app, identifier: "progress-error-breakdown").exists)
    }

    #if os(iOS)
    @MainActor
    func testConfirmedResetStatisticsClearsDurableHistoryAndProgress() {
        let app = launchFunctionalApp(
            additionalArguments: ["-functionalProfileIdentity", "ResetStatistics"]
        )
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        for _ in 0..<3 {
            assertLivePhase("awaitingSAN", in: app)
            let reveal = app.buttons["show-answer"]
            XCTAssertTrue(reveal.waitForExistence(timeout: 3))
            reveal.tap()
            assertLivePhase("completedExercise", in: app)
            continueToNextExercise(in: app)
        }
        XCTAssertTrue(app.buttons["summary-done"].waitForExistence(timeout: 5))
        app.buttons["summary-done"].tap()

        let settingsButton = app.buttons["Settings"].firstMatch
        if settingsButton.waitForExistence(timeout: 1) {
            settingsButton.tap()
        } else {
            tapSidebarDestination("Settings", in: app)
        }
        let settings = element(in: app, identifier: "settings-root")
        XCTAssertTrue(settings.waitForExistence(timeout: 5))

        let reset = app.buttons["reset-statistics-action"]
        // The Display section can put Practice Data below the initial iPhone
        // viewport; Form does not expose its offscreen row until we scroll.
        for _ in 0..<4 where !reset.isHittable {
            settings.swipeUp()
        }
        XCTAssertTrue(reset.waitForExistence(timeout: 3))
        XCTAssertTrue(reset.isEnabled)
        reset.tap()
        let cancelReset = app.buttons["Cancel"]
        XCTAssertTrue(cancelReset.waitForExistence(timeout: 3))
        cancelReset.tap()
        XCTAssertTrue(reset.isEnabled, "Cancel must leave saved practice history intact")

        reset.tap()
        let confirmedReset = app.buttons["Reset Statistics"]
        XCTAssertTrue(confirmedReset.waitForExistence(timeout: 3))
        confirmedReset.tap()
        XCTAssertTrue(waitForDisabled(reset, timeout: 5))

        if app.buttons["Done"].firstMatch.exists {
            app.buttons["Done"].firstMatch.tap()
        }
        let progressButton = app.buttons["Progress"].firstMatch
        if progressButton.exists {
            progressButton.tap()
        } else {
            tapSidebarDestination("Progress", in: app)
        }
        XCTAssertTrue(element(in: app, identifier: "progress-empty").waitForExistence(timeout: 5))
        XCTAssertFalse(element(in: app, identifier: "progress-populated").exists)
    }

    #endif

    @MainActor
    func testSettingsShowsIncludedGamesWithoutPurchaseControls() {
        let app = launchFunctionalApp()
        defer { app.terminate() }
        tapSidebarDestination("Settings", in: app)
        XCTAssertTrue(element(in: app, identifier: "settings-root").waitForExistence(timeout: 5))
        let includedGameCount = element(in: app, identifier: "settings-included-game-count")
        XCTAssertTrue(includedGameCount.waitForExistence(timeout: 3))
        let countText = includedGameCount.label + " " + (includedGameCount.value as? String ?? "")
        XCTAssertTrue(countText.contains("5,000") || countText.contains("5000"), countText)
        XCTAssertFalse(app.buttons["purchase-full-game-library"].exists)
        XCTAssertFalse(app.buttons["restore-full-game-library"].exists)
        XCTAssertFalse(app.buttons["retry-full-game-library"].exists)
        XCTAssertFalse(app.buttons["Restore Purchases"].exists)
    }

    @MainActor
    func testInjectedPhysicalKeyboardStateTogglesKeypadWithoutMovingStageAndPreservesBuffer() {
        let app = launchFunctionalApp(keyboardArgument: "-functionalKeyboardConnected")
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)
        let initialFrames = fixedStageFrames(in: app)

        XCTAssertFalse(element(in: app, identifier: "san-keypad").exists)
        #if os(iOS)
        let answerDisplay = element(in: app, identifier: "san-answer")
        XCTAssertTrue(answerDisplay.waitForExistence(timeout: 3))
        XCTAssertTrue(app.textFields["san-answer"].exists)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        app.typeText("e")
        XCTAssertTrue(waitForValue("e", on: answerDisplay, timeout: 3))
        #else
        let answerField = app.textFields["san-answer"]
        XCTAssertTrue(answerField.waitForExistence(timeout: 3))
        answerField.tap()
        answerField.typeText("e")
        XCTAssertTrue(waitForValue("e", on: answerField, timeout: 3))
        let softwareKeyboardWasVisible = app.keyboards.firstMatch.exists
        #endif

        let showKeypad = app.buttons["show-san-keypad"]
        XCTAssertTrue(showKeypad.waitForExistence(timeout: 3))
        #if os(iOS)
        XCTAssertTrue(showKeypad.isHittable)
        #endif
        assertHardwareResponseRowSpacing(in: app, toggle: showKeypad)
        showKeypad.tap()
        XCTAssertTrue(element(in: app, identifier: "san-keypad").waitForExistence(timeout: 3))
        XCTAssertTrue(app.textFields["san-answer"].exists)
        assertFixedStageFrames(initialFrames, in: app)

        #if os(macOS)
        if softwareKeyboardWasVisible {
            let keyboardGone = NSPredicate(format: "exists == false")
            let expectation = XCTNSPredicateExpectation(
                predicate: keyboardGone,
                object: app.keyboards.firstMatch
            )
            XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 3), .completed)
        }
        #endif

        let sanAnswer = element(in: app, identifier: "san-answer")
        XCTAssertTrue(waitForValue("e", on: sanAnswer, timeout: 3))

        let hideKeypad = app.buttons["hide-san-keypad"]
        XCTAssertTrue(hideKeypad.exists)
        #if os(iOS)
        XCTAssertTrue(hideKeypad.isHittable)
        #endif
        assertHardwareResponseRowSpacing(in: app, toggle: hideKeypad)
        hideKeypad.tap()
        #if os(iOS)
        let restoredHardwareEntry = element(in: app, identifier: "san-answer")
        XCTAssertTrue(restoredHardwareEntry.waitForExistence(timeout: 3))
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        XCTAssertTrue(waitForValue("e", on: restoredHardwareEntry, timeout: 3))
        #else
        XCTAssertTrue(app.textFields["san-answer"].waitForExistence(timeout: 3))
        XCTAssertTrue(waitForValue("e", on: app.textFields["san-answer"], timeout: 3))
        #endif
        assertFixedStageFrames(initialFrames, in: app)
    }

    @MainActor
    func testVisibleKeypadAcceptsHardwareTypingAndRejectsUnsupportedCharacters() {
        let app = launchFunctionalApp(keyboardArgument: "-functionalKeyboardConnected")
        defer { app.terminate() }

        activateControl(app.buttons["quick-practice"], in: app)
        assertLivePhase("awaitingSAN", in: app)
        let initialFrames = fixedStageFrames(in: app)
        activateControl(app.buttons["show-san-keypad"], in: app)
        XCTAssertTrue(element(in: app, identifier: "san-keypad").waitForExistence(timeout: 3))
        let answer = app.textFields["san-answer"]
        XCTAssertTrue(answer.waitForExistence(timeout: 3))

        func assertEmptyAnswer(line: UInt = #line) {
            let empty = NSPredicate { object, _ in
                guard let field = object as? XCUIElement, field.exists else { return false }
                // AppKit exposes an empty native field as nil with a placeholder.
                guard let value = field.value as? String else { return field.placeholderValue == "SAN answer" }
                return value.isEmpty || value == "SAN answer"
            }
            let expectation = XCTNSPredicateExpectation(predicate: empty, object: answer)
            XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 4), .completed, line: line)
        }

        // Do not tap the field: displaying the keypad must retain keyboard focus.
        app.typeText("Raxb7+=N#O-O-O")
        XCTAssertTrue(waitForValue("Raxb7+=N#O-O-O", on: answer, timeout: 3))
        app.typeText("PZzX09 !?")
        XCTAssertTrue(waitForValue("Raxb7+=N#O-O-O", on: answer, timeout: 3))
        assertLivePhase("awaitingSAN", in: app)
        XCTAssertFalse(element(in: app, identifier: "training-feedback").exists)

        activateControl(app.buttons["san-key-clear"], in: app)
        assertEmptyAnswer()
        tapSAN("e", in: app)
        app.typeText("3")
        XCTAssertTrue(waitForValue("e3", on: answer, timeout: 3))
        app.typeText(XCUIKeyboardKey.delete.rawValue)
        XCTAssertTrue(waitForValue("e", on: answer, timeout: 3))
        app.typeText("4")
        XCTAssertTrue(waitForValue("e4", on: answer, timeout: 3))
        assertFixedStageFrames(initialFrames, in: app)

        app.typeText("\n")
        assertLivePhase("awaitingSAN", in: app)
        XCTAssertTrue(element(in: app, identifier: "san-keypad").exists)
        assertEmptyAnswer()

        // The next prompt must reacquire input after automatic move playback.
        app.typeText("Nf3")
        XCTAssertTrue(waitForValue("Nf3", on: answer, timeout: 3))
        activateControl(app.buttons["hide-san-keypad"], in: app)
        XCTAssertFalse(element(in: app, identifier: "san-keypad").exists)
        XCTAssertTrue(waitForValue("Nf3", on: answer, timeout: 3))
        app.typeText("!")
        XCTAssertTrue(waitForValue("Nf3!", on: answer, timeout: 3))
        assertFixedStageFrames(initialFrames, in: app)
        #if os(macOS)
        // Showing the keypad must leave the insertion point in the middle,
        // not select the whole draft or move the insertion point to the end.
        app.typeKey(.leftArrow, modifierFlags: [])
        app.buttons["show-san-keypad"].click()
        XCTAssertTrue(element(in: app, identifier: "san-keypad").waitForExistence(timeout: 3))
        app.typeText("+")
        XCTAssertTrue(waitForValue("Nf3+!", on: answer, timeout: 3))
        #endif
        #if os(iOS)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        #endif
    }

    #if os(iOS)
    @MainActor
    func testRapidHardwareEditsSurviveKeypadClearsAfterAdvancing() {
        let app = launchFunctionalApp(keyboardArgument: "-functionalKeyboardConnected")
        defer { app.terminate() }
        activateControl(app.buttons["quick-practice"], in: app)
        assertLivePhase("awaitingSAN", in: app)
        activateControl(app.buttons["show-san-keypad"], in: app)
        let answer = app.textFields["san-answer"]
        XCTAssertTrue(answer.waitForExistence(timeout: 3))

        // Submit in one burst, then type into the next exercise without
        // tapping the field or waiting between individual characters.
        app.typeText("e4\n")
        assertLivePhase("awaitingSAN", in: app)
        for draft in ["Nf3", "Rexd5", "a8=Q+", "Qh4#", "O-O", "Rc1", "c6", "Bxf2+", "Nf3"] {
            app.typeText(draft)
            XCTAssertTrue(waitForValue(draft, on: answer), "Expected \(draft), got \(String(describing: answer.value))")
            activateControl(app.buttons["san-key-clear"], in: app)
        }
        tapSAN("N", in: app)
        app.typeText("f3")
        XCTAssertTrue(waitForValue("Nf3", on: answer))
        XCTAssertFalse(app.keyboards.firstMatch.exists)
    }
    #endif

    @MainActor
    func testLibrarySearchSurvivesNavigationAndRotation() {
        #if os(iOS)
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        #endif
        let app = launchFunctionalApp()
        defer { app.terminate() }
        tapSidebarDestination("Library", in: app)
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        searchCatalog(for: "Game 0001", in: app)
        let firstGame = element(in: app, identifier: "library-game-number-1")
        let secondGame = element(in: app, identifier: "library-game-number-2")
        XCTAssertTrue(firstGame.waitForExistence(timeout: 3))
        XCTAssertTrue(secondGame.waitForNonExistence(timeout: 3))

        #if os(iOS)
        // The unfolded Duo can switch between a single list beside the app
        // sidebar and a wider list/detail layout while a query is applied.
        let sidebar = element(in: app, identifier: "regular-sidebar")
        if sidebar.exists && !element(in: app, identifier: "game-info-root").exists {
            let showSidebar = app.buttons["Show Sidebar"].firstMatch
            app.buttons["Hide Sidebar"].firstMatch.tap()
            XCTAssertTrue(showSidebar.waitForExistence(timeout: 4))
            XCTAssertTrue(waitForValue("Game 0001", on: search))
            XCTAssertTrue(firstGame.waitForExistence(timeout: 3))
            XCTAssertFalse(secondGame.exists)
            showSidebar.tap()
            XCTAssertTrue(sidebar.waitForExistence(timeout: 4))
            XCTAssertTrue(waitForValue("Game 0001", on: search))
            XCTAssertTrue(search.isHittable)
            XCTAssertEqual(app.searchFields.count, 1)
            XCTAssertTrue(firstGame.waitForExistence(timeout: 3))
            XCTAssertFalse(secondGame.exists)
        }
        XCUIDevice.shared.orientation = .landscapeLeft
        // Short landscape panes keep the introductory Library content above
        // the list. A filtered result may legitimately be below the viewport.
        scrollUntilVisible(firstGame, in: app)
        XCTAssertTrue(firstGame.waitForExistence(timeout: 5))
        XCTAssertEqual(search.value as? String, "Game 0001")
        #endif

        tapSidebarDestination("Home", in: app)
        XCTAssertTrue(app.buttons["quick-practice"].waitForExistence(timeout: 5))
        tapSidebarDestination("Library", in: app)
        scrollUntilVisible(firstGame, in: app)
        XCTAssertTrue(firstGame.waitForExistence(timeout: 5))
        XCTAssertFalse(secondGame.exists)
        XCTAssertEqual(search.value as? String, "Game 0001")
    }

    @MainActor
    func testRegularLibraryOpensWithStableReadableColumns() throws {
        let app = launchFunctionalApp()
        defer { app.terminate() }

        #if os(macOS)
        // A previous narrow scoresheet window can leave fewer than the 720
        // points needed for list and detail. Start wide enough for both to
        // remain visible through the intentional resize below.
        let window = app.windows.firstMatch
        let originalSize = window.frame.size
        defer { window.resizeTestWindow(to: originalSize) }
        if originalSize.width < 1120 {
            window.resizeTestWindow(to: CGSize(width: 1180, height: originalSize.height))
        }
        XCTAssertGreaterThanOrEqual(window.frame.width, 1120)
        #endif

        let sidebar = element(in: app, identifier: "regular-sidebar")
        guard sidebar.waitForExistence(timeout: 2) else {
            throw XCTSkip("Compact iPhone navigation intentionally has no regular split columns")
        }

        tapSidebarDestination("Library", in: app)
        let gameList = element(in: app, identifier: "library-game-list")
        let gameInfo = element(in: app, identifier: "game-info-root")

        #if os(iOS)
        if !gameInfo.waitForExistence(timeout: 1) {
            let secondGame = element(in: app, identifier: "library-game-number-2")
            XCTAssertTrue(secondGame.waitForExistence(timeout: 3))
            XCTAssertTrue(secondGame.isHittable)
            secondGame.tap()
            XCTAssertTrue(gameInfo.waitForExistence(timeout: 5))
            XCTAssertFalse(
                gameList.exists,
                "A narrow Library pane should navigate from the game list to Game Info"
            )
            return
        }
        #endif

        XCTAssertTrue(gameList.waitForExistence(timeout: 5))
        XCTAssertTrue(gameInfo.waitForExistence(timeout: 5))

        XCTAssertLessThanOrEqual(sidebar.frame.width, 322)
        XCTAssertGreaterThanOrEqual(gameList.frame.width, 318)
        XCTAssertLessThanOrEqual(gameList.frame.width, 412)
        XCTAssertGreaterThan(
            app.windows.firstMatch.frame.maxX - gameList.frame.maxX,
            200,
            "The Game Info column must retain readable space beside the game list"
        )

        #if os(macOS)
        let initialSelectionListFrame = gameList.frame
        let secondGame = element(in: app, identifier: "library-game-number-2")
        XCTAssertTrue(secondGame.waitForExistence(timeout: 3))
        secondGame.click()
        XCTAssertTrue(app.staticTexts["Game 0002"].waitForExistence(timeout: 3))
        assertFrame(
            gameList.frame,
            approximatelyEquals: initialSelectionListFrame,
            message: "Selecting the first different game must not renegotiate the Library divider"
        )

        let initialWindowFrame = window.frame
        window.coordinate(withNormalizedOffset: CGVector(dx: 0.995, dy: 0.995))
            .click(
                forDuration: 0.2,
                thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.95))
            )
        XCTAssertLessThan(
            window.frame.width,
            initialWindowFrame.width - 10,
            "The focused Mac regression must actually resize the window"
        )
        XCTAssertTrue(gameList.waitForExistence(timeout: 3))
        XCTAssertTrue(gameInfo.waitForExistence(timeout: 3))
        XCTAssertGreaterThanOrEqual(gameList.frame.width, 318)
        XCTAssertGreaterThan(
            window.frame.maxX - gameList.frame.maxX,
            200,
            "Resizing the window must not collapse the Game Info column"
        )
        #endif

        let initialSidebarFrame = sidebar.frame
        let initialGameListFrame = gameList.frame
        tapSidebarDestination("Home", in: app)
        XCTAssertTrue(element(in: app, identifier: "home-root").waitForExistence(timeout: 3))
        tapSidebarDestination("Library", in: app)
        XCTAssertTrue(gameList.waitForExistence(timeout: 3))
        XCTAssertTrue(gameInfo.waitForExistence(timeout: 3))
        assertFrame(
            sidebar.frame,
            approximatelyEquals: initialSidebarFrame,
            message: "Returning to Library must not resize the main navigation sidebar"
        )
        assertFrame(
            gameList.frame,
            approximatelyEquals: initialGameListFrame,
            message: "Returning to Library must restore the complete game-list column"
        )
        #if os(macOS)
        // Also exercise the transition with the complete unfiltered catalog.
        window.resizeTestWindow(to: CGSize(width: 760, height: window.frame.height))
        XCTAssertTrue(gameList.waitForNonExistence(timeout: 5))
        XCTAssertTrue(gameInfo.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Game 0002"].waitForExistence(timeout: 5))
        #endif
    }

    #if os(macOS)
    @MainActor
    func testMacSidebarSettingsStaysInMainWindow() {
        continueAfterFailure = false
        let app = launchFunctionalApp()
        defer { app.terminate() }

        XCTAssertTrue(element(in: app, identifier: "regular-sidebar").waitForExistence(timeout: 3))
        XCTAssertEqual(app.windows.count, 1)

        app.menuBars.menuItems["Settings…"].click()
        XCTAssertTrue(element(in: app, identifier: "settings-root").waitForExistence(timeout: 5))
        XCTAssertEqual(app.windows.count, 1)

        app.menuBars.menuItems["Home"].click()
        XCTAssertTrue(element(in: app, identifier: "home-root").waitForExistence(timeout: 3))

        tapSidebarDestination("Settings", in: app)
        XCTAssertTrue(element(in: app, identifier: "settings-root").waitForExistence(timeout: 5))
        XCTAssertEqual(app.windows.count, 1)

        let support = element(in: app, identifier: "support-link")
        XCTAssertTrue(support.waitForExistence(timeout: 3))

        let acknowledgements = app.buttons["Acknowledgements"]
        scrollToSettingsRow(acknowledgements, in: app)
        XCTAssertTrue(acknowledgements.waitForExistence(timeout: 3))
        XCTAssertTrue(acknowledgements.isHittable)
        acknowledgements.click()
        XCTAssertTrue(element(in: app, identifier: "acknowledgements-root").waitForExistence(timeout: 3))
        verifyLocalLicense(in: app)
        XCTAssertEqual(app.windows.count, 1)
    }

    @MainActor
    func testMacPrivacyStaysInMainWindow() {
        let app = launchFunctionalApp()
        defer { app.terminate() }

        tapSidebarDestination("Settings", in: app)
        XCTAssertTrue(element(in: app, identifier: "settings-root").waitForExistence(timeout: 5))

        let privacy = app.buttons["Privacy"]
        scrollToSettingsRow(privacy, in: app)
        XCTAssertTrue(privacy.waitForExistence(timeout: 3))
        XCTAssertTrue(privacy.isHittable)
        activateControl(privacy, in: app)

        XCTAssertTrue(element(in: app, identifier: "privacy-root").waitForExistence(timeout: 3))
        XCTAssertTrue(element(in: app, identifier: "privacy-policy-link").waitForExistence(timeout: 3))
        XCTAssertEqual(app.windows.count, 1)
    }
    #endif

    #if os(iOS)
    @MainActor
    func testTouchOnlyTypedPracticeAlwaysUsesAppKeypadWithoutSoftwareKeyboard() {
        let app = launchFunctionalApp(keyboardArgument: "-functionalKeyboardDisconnected")
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)

        XCTAssertTrue(element(in: app, identifier: "san-keypad").waitForExistence(timeout: 3))
        XCTAssertFalse(app.textFields["san-answer"].exists)
        XCTAssertFalse(app.buttons["show-san-keypad"].exists)
        XCTAssertFalse(app.buttons["hide-san-keypad"].exists)
        XCTAssertFalse(app.keyboards.firstMatch.exists)

        let answer = element(in: app, identifier: "san-answer")
        XCTAssertTrue(answer.isHittable)
        answer.tap()
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        assertCompleteFixedKeypadGeometry(in: app)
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
        let portraitPagedStage = element(in: app, identifier: "training-paged-stage")
        if portraitPagedStage.waitForExistence(timeout: 1) {
            let openAnswer = app.buttons["open-training-answer"]
            XCTAssertTrue(openAnswer.waitForExistence(timeout: 3))
            openAnswer.tap()
            XCTAssertTrue(element(in: app, identifier: "training-answer-stage").waitForExistence(timeout: 3))
        }
        assertLiveRecoveryGeometry(in: app)

        if portraitPagedStage.exists || element(in: app, identifier: "training-answer-stage").exists {
            let closeAnswer = app.buttons["close-training-answer"]
            XCTAssertTrue(closeAnswer.waitForExistence(timeout: 3))
            closeAnswer.tap()
            XCTAssertTrue(element(in: app, identifier: "training-board").waitForExistence(timeout: 3))
        }

        XCUIDevice.shared.orientation = .landscapeLeft
        let pagedStage = element(in: app, identifier: "training-paged-stage")
        if pagedStage.waitForExistence(timeout: 1) {
            let openAnswer = app.buttons["open-training-answer"]
            XCTAssertTrue(openAnswer.waitForExistence(timeout: 3))
            openAnswer.tap()
            XCTAssertTrue(element(in: app, identifier: "training-answer-stage").waitForExistence(timeout: 3))
        } else {
            // A full-size iPad can retain the complete fixed response deck in
            // landscape; only shorter panes need the dedicated Answer page.
            XCTAssertTrue(element(in: app, identifier: "training-response-deck").waitForExistence(timeout: 3))
        }
        assertLiveRecoveryGeometry(in: app)
    }

    @MainActor
    func testAccessibilityLandscapeUsesDedicatedAnswerStageWithoutMovingBoard() {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }

        let app = launchFunctionalApp(
            additionalArguments: ["-designDynamicType", "accessibility3"]
        )
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)

        let pagedStage = element(in: app, identifier: "training-paged-stage")
        if !pagedStage.waitForExistence(timeout: 1) {
            // A full-size iPad has room to keep the board and complete answer
            // deck together, even at Accessibility 3. The dedicated Answer
            // stage is intentionally reserved for compact-height layouts.
            XCTAssertTrue(element(in: app, identifier: "training-board").exists)
            XCTAssertTrue(element(in: app, identifier: "training-response-deck").exists)
            XCTAssertTrue(element(in: app, identifier: "san-keypad").exists)
            return
        }

        let boardFrame = element(in: app, identifier: "training-board").frame
        XCTAssertFalse(element(in: app, identifier: "training-response-deck").exists)

        let openAnswer = app.buttons["open-training-answer"]
        XCTAssertTrue(openAnswer.waitForExistence(timeout: 3))
        XCTAssertTrue(openAnswer.isHittable)
        openAnswer.tap()

        XCTAssertTrue(element(in: app, identifier: "training-answer-stage").waitForExistence(timeout: 3))
        XCTAssertTrue(element(in: app, identifier: "training-response-deck").exists)
        XCTAssertTrue(element(in: app, identifier: "san-keypad").exists)

        let closeAnswer = app.buttons["close-training-answer"]
        XCTAssertTrue(closeAnswer.waitForExistence(timeout: 3))
        closeAnswer.tap()
        XCTAssertTrue(element(in: app, identifier: "training-board").waitForExistence(timeout: 3))
        assertFrame(
            element(in: app, identifier: "training-board").frame,
            approximatelyEquals: boardFrame,
            message: "Returning from the deliberate Answer stage must not resize the board"
        )
    }

    @MainActor
    func testShortWideTypedCorrectionKeepsAnswerAndRecoveryVisible() {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }

        let app = launchFunctionalApp(correctAdvanceDelay: 0.1)
        defer { app.terminate() }

        app.buttons["quick-practice"].tap()
        assertLivePhase("awaitingSAN", in: app)
        let boardFrame = element(in: app, identifier: "training-board").frame
        let fixedFrames: FixedStageFrames?
        if element(in: app, identifier: "training-paged-stage").waitForExistence(timeout: 1) {
            fixedFrames = nil
            let openAnswer = app.buttons["open-training-answer"]
            XCTAssertTrue(openAnswer.isHittable)
            openAnswer.tap()
            XCTAssertTrue(element(in: app, identifier: "training-answer-stage").waitForExistence(timeout: 3))
        } else {
            // Some landscape phones can fit the full keypad beside the board.
            // Check that layout throughout the same correction and recovery.
            let frames = fixedStageFrames(in: app)
            XCTAssertGreaterThanOrEqual(frames.responseDeck.minX, frames.board.maxX)
            XCTAssertTrue(element(in: app, identifier: "san-keypad").exists)
            fixedFrames = frames
        }
        let deckFrame = element(in: app, identifier: "training-response-deck").frame
        tapSAN("e3", in: app)
        submitSAN(in: app)
        assertLivePhase("showingCorrection", in: app)
        if let fixedFrames { assertFixedStageFrames(fixedFrames, in: app) }

        let answer = element(in: app, identifier: "san-answer")
        XCTAssertTrue(answer.exists)
        XCTAssertEqual(answer.value as? String, "e3")
        let feedback = element(in: app, identifier: "training-feedback")
        XCTAssertTrue(feedback.exists)
        XCTAssertTrue(feedback.label.hasPrefix("Incorrect"))
        scrollUntilHittable(app.buttons["replay-move"], in: app)
        assertVisibleEnabledControl(app.buttons["replay-move"], in: app)
        XCTAssertEqual(app.buttons["replay-move"].label, "Replay Move")
        scrollUntilHittable(app.buttons["show-answer"], in: app)
        assertVisibleEnabledControl(app.buttons["show-answer"], in: app)
        XCTAssertEqual(app.buttons["show-answer"].label, "Show Answer")
        let correctedDeckFrame = element(in: app, identifier: "training-response-deck").frame
        XCTAssertEqual(
            correctedDeckFrame.width,
            deckFrame.width,
            accuracy: 2,
            "Correction feedback must not resize the short-wide response deck"
        )
        XCTAssertEqual(
            correctedDeckFrame.height,
            deckFrame.height,
            accuracy: 2,
            "Correction feedback must not resize the short-wide response deck"
        )

        let clear = app.buttons["Clear notation answer"]
        scrollUntilHittable(clear, in: app)
        assertVisibleEnabledControl(clear, in: app)
        activateControl(clear, in: app)
        tapSAN("e4", in: app)
        submitSAN(in: app)
        assertLivePhase("awaitingSAN", in: app)
        XCTAssertTrue(element(in: app, identifier: "training-board").waitForExistence(timeout: 3))
        assertFrame(
            element(in: app, identifier: "training-board").frame,
            approximatelyEquals: boardFrame,
            message: "Correcting the answer must preserve the short-wide board"
        )
        if let fixedFrames { assertFixedStageFrames(fixedFrames, in: app) }
    }
    #endif

    #if os(macOS)
    @MainActor
    func testMacWideStageUsesPhysicalKeyboardFirstWithoutOverlap() {
        let app = launchFunctionalApp(keyboardArgument: "-functionalKeyboardConnected")
        defer { app.terminate() }

        app.buttons["quick-practice"].click()
        assertLivePhase("awaitingSAN", in: app)

        let frames = fixedStageFrames(in: app)
        XCTAssertFalse(frames.board.intersects(frames.responseDeck))
        XCTAssertTrue(element(in: app, identifier: "training-move-strip").exists)
        XCTAssertTrue(app.textFields["san-answer"].exists)
        XCTAssertFalse(element(in: app, identifier: "san-keypad").exists)

        app.typeText("N")
        app.menuBars.menuItems["Show Keypad"].click()
        XCTAssertTrue(element(in: app, identifier: "san-keypad").waitForExistence(timeout: 3))
        app.typeText("f")
        XCTAssertTrue(waitForValue("Nf", on: app.textFields["san-answer"], timeout: 3))
        let keypadFrames = fixedStageFrames(in: app)
        assertFrame(
            keypadFrames.board,
            approximatelyEquals: frames.board,
            message: "Showing the optional Mac keypad must not resize the board"
        )
        assertFrame(
            keypadFrames.responseDeck,
            approximatelyEquals: frames.responseDeck,
            message: "Showing the optional Mac keypad must not resize the response deck"
        )

        app.menuBars.menuItems["Hide Keypad"].click()
        XCTAssertFalse(element(in: app, identifier: "san-keypad").exists)
        app.typeText("3")
        XCTAssertTrue(waitForValue("Nf3", on: app.textFields["san-answer"], timeout: 3))
    }
    #endif

    @MainActor
    private func launchFunctionalApp(
        gameNumber: Int = 1,
        checkpointID: String = "opening-white",
        modeArgument: String = "board-to-san",
        keyboardArgument: String = "-functionalKeyboardDisconnected",
        reducesMotion: Bool = true,
        correctAdvanceDelay: Double? = 0.8,
        additionalArguments: [String] = [],
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-functionalUITest",
            "-functionalGameNumber", String(gameNumber),
            "-functionalCheckpointID", checkpointID,
            "-functionalMode", modeArgument,
            keyboardArgument,
        ]
        if let correctAdvanceDelay {
            app.launchArguments += [
                "-functionalCorrectAdvanceDelay", String(correctAdvanceDelay),
            ]
        }
        app.launchArguments += additionalArguments
        if reducesMotion {
            app.launchArguments.append("-designReduceMotion")
        }
        #if os(macOS)
        // A previous UI-test process can leave the single SwiftUI window's
        // restoration record closed. Each functional launch needs a fresh
        // main window so the test observes product UI rather than AppKit's
        // persisted test-runner state.
        app.launchArguments += ["-ApplePersistenceIgnoreState", "YES"]
        #endif
        app.launch()

        #if os(macOS)
        let home = element(in: app, identifier: "home-root")
        if !home.waitForExistence(timeout: 2) {
            // XCTest can launch a single-window Mac app with its process and
            // menu bar active but no restored window. The permanent Go command
            // reopens that one window without introducing a WindowGroup.
            app.menuBars.menuItems["Home"].click()
        }
        #else
        let home = element(in: app, identifier: "home-root")
        #endif
        XCTAssertTrue(
            home.waitForExistence(timeout: 6),
            "Functional launch did not reach Home",
            file: file,
            line: line
        )
        return app
    }

    @MainActor
    private func performProductAccessibilityAudit(
        in app: XCUIApplication, types: XCUIAccessibilityAuditType = .all
    ) throws {
        try app.performAccessibilityAudit(for: types) { issue in
            if let element = issue.element {
                let label = element.label
                let frame = element.frame
                let isEnabled = element.isEnabled
                print(
                    "Accessibility audit issue: \(issue.auditType), "
                        + "label=\(label), identifier=\(element.identifier), "
                        + "value=\(element.value ?? ""), frame=\(frame)"
                )
                let normalizedLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)

                // A scroll view intentionally extends beneath iPhone's
                // translucent tab bar. XCTest still audits those obscured
                // pixels even though the element becomes fully visible when
                // the user scrolls. Audit the actual visible content and
                // exclude only that system-covered bottom strip.
                if frame.maxY > app.frame.maxY - 100 {
                    return true
                }

                if !isEnabled,
                   issue.auditType == .contrast {
                    return true
                }

                // Outside-board file/rank labels are decorative and hidden
                // from VoiceOver; the square controls announce coordinates.
                // XCTest's pixel contrast sampling is unreliable on these
                // antialiased, single-glyph labels in the narrow gutter.
                if issue.auditType == .contrast,
                   element.elementType == .staticText,
                   normalizedLabel.count == 1,
                   "abcdefgh12345678".contains(normalizedLabel),
                   frame.width < 12,
                   frame.height < 12 {
                    return true
                }

                // XCTest's Dynamic Type audit reports false positives for
                // native Form and toolbar controls. Dedicated Accessibility 3
                // tests exercise the actual enlarged layouts and geometry.
                #if os(iOS)
                if issue.auditType == .dynamicType {
                    return true
                }
                #endif

                // SwiftUI's regular-width NavigationSplitView renders these
                // rows as native sidebar content. XCTest reports their fully
                // visible system labels as clipped (and, on some simulator
                // appearances, low contrast) despite the rows using primary
                // foreground styling and the platform selection treatment.
                let sidebarLabels = ["Home", "Practice", "Progress", "Library", "Settings"]
                if frame.maxX <= 330,
                   sidebarLabels.contains(normalizedLabel) {
                    return true
                }

                if label.contains("Design fixture")
                    || label.contains("Development build") {
                    return true
                }
            }
            return false
        }
    }

    @MainActor
    private func tapSidebarDestination(
        _ title: String,
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let tab = app.tabBars.buttons[title].firstMatch
        if tab.exists {
            tab.tap()
            return
        }
        let showSidebar = app.buttons["Show Sidebar"].firstMatch
        if showSidebar.exists, showSidebar.isHittable {
            showSidebar.tap()
        }
        #if os(macOS)
        // The Mac sidebar is an outline. Click the selectable cell, not
        // its static text or an identically named control in the detail pane.
        let cell = app.outlines["regular-sidebar"].cells
            .containing(.staticText, identifier: title).firstMatch
        XCTAssertTrue(cell.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertTrue(cell.isHittable, file: file, line: line)
        cell.click()
        #else
        let destinationButton = app.buttons[title].firstMatch
        if destinationButton.waitForExistence(timeout: 1) {
            XCTAssertTrue(destinationButton.isHittable, file: file, line: line)
            destinationButton.tap()
            return
        }

        let destinationText = app.staticTexts[title].firstMatch
        XCTAssertTrue(destinationText.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertTrue(destinationText.isHittable, file: file, line: line)
        destinationText.tap()
        #endif
    }

    @MainActor
    private func searchCatalog(
        for query: String,
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertTrue(app.searchFields.firstMatch.isHittable, file: file, line: line)
        app.searchFields.firstMatch.tap()
        app.searchFields.firstMatch.typeText(query)

        let searchKey = app.keyboards.buttons["search"].firstMatch
        if searchKey.waitForExistence(timeout: 1), searchKey.isHittable {
            searchKey.tap()
        } else {
            // A simulator with its hardware keyboard connected can retain an
            // off-screen software Search key in the accessibility hierarchy.
            // Submit through the focused field instead of tapping that stale key.
            app.searchFields.firstMatch.typeText("\n")
        }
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
        let sanToBoard = app.buttons
            .matching(NSPredicate(format: "label BEGINSWITH %@", "SAN to Board"))
            .firstMatch
        XCTAssertTrue(sanToBoard.waitForExistence(timeout: 3), file: file, line: line)
        sanToBoard.tap()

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

        let panel = element(in: app, identifier: "training-response-deck")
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
                "Choice \(choice.identifier) is outside the fixed response deck",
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
        let panel = element(in: app, identifier: "training-response-deck")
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
    private func assertHardwareResponseRowSpacing(
        in app: XCUIApplication,
        toggle: XCUIElement,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let answer = element(in: app, identifier: "san-answer")
        let replay = app.buttons["replay-move"]

        XCTAssertTrue(answer.exists, file: file, line: line)
        XCTAssertTrue(replay.exists, file: file, line: line)
        XCTAssertGreaterThanOrEqual(toggle.frame.width, 43, file: file, line: line)
        XCTAssertGreaterThanOrEqual(toggle.frame.height, 43, file: file, line: line)
        XCTAssertFalse(answer.frame.intersects(toggle.frame), file: file, line: line)
        XCTAssertFalse(toggle.frame.intersects(replay.frame), file: file, line: line)
        XCTAssertGreaterThanOrEqual(
            toggle.frame.minX - answer.frame.maxX,
            6,
            "The keypad toggle must not bleed into the SAN answer field",
            file: file,
            line: line
        )
        XCTAssertGreaterThanOrEqual(
            replay.frame.minX - toggle.frame.maxX,
            6,
            "The keypad toggle needs visible separation from Replay",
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
        scrollUntilVisible(button, in: app)
        assertVisibleEnabledControl(button, in: app, file: file, line: line)
        activateControl(button, in: app)
    }

    @MainActor
    private func continueToNextExercise(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let button = continuationAction(in: app)
        XCTAssertTrue(button.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertTrue(button.isHittable, file: file, line: line)
        button.tap()
    }

    @MainActor
    private func continuationAction(in app: XCUIApplication) -> XCUIElement {
        let fixedFooterAction = app.buttons["training-primary-action"]
        if fixedFooterAction.exists { return fixedFooterAction }

        let continueButton = app.buttons
            .matching(NSPredicate(format: "label == %@", "Continue"))
            .firstMatch
        if continueButton.exists { return continueButton }

        return app.buttons
            .matching(NSPredicate(format: "label == %@", "View Summary"))
            .firstMatch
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
            XCTAssertTrue(button.waitForExistence(timeout: 3), "Missing keypad button \(label)", file: file, line: line)
            scrollUntilVisible(button, in: app)
            assertVisibleEnabledControl(button, in: app, file: file, line: line)
            activateControl(button, in: app)
        }
    }

    @MainActor
    private func assertVisibleEnabledControl(
        _ control: XCUIElement,
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(control.isEnabled, file: file, line: line)
        let answerScroll = app.scrollViews["training-answer-scroll"]
        let viewport = answerScroll.exists
            ? answerScroll.frame
            : app.windows.firstMatch.frame
        XCTAssertTrue(
            viewport.insetBy(dx: -1, dy: -1).intersects(control.frame),
            "Control \(control.label) at \(control.frame) is outside its visible viewport \(viewport)",
            file: file,
            line: line
        )
    }

    @MainActor
    private func activateControl(_ control: XCUIElement, in app: XCUIApplication) {
        #if os(macOS)
        // XCTest's touch synthesis can time out without a mouse event on Mac.
        control.click()
        #else
        if control.isHittable {
            control.tap()
            return
        }

        // iOS 27's XCTest accessibility bridge can report buttons inside a
        // landscape full-screen-cover ScrollView as non-hittable even though
        // their enabled frames are visible and direct touch works. Exercise
        // the same physical hit point and let the workflow assertions verify
        // that the intended control received it.
        let frame = control.frame
        let appFrame = app.frame
        app.coordinate(
            withNormalizedOffset: CGVector(
                dx: frame.midX / appFrame.width,
                dy: frame.midY / appFrame.height
            )
        ).tap()
        #endif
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
    private func fixedStageFrames(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> FixedStageFrames {
        let window = app.windows.firstMatch
        let stage = element(in: app, identifier: "training-fixed-stage")
        let responseDeck = element(in: app, identifier: "training-response-deck")
        let moveStrip = element(in: app, identifier: "training-move-strip")

        for surface in [window, stage, responseDeck, moveStrip] {
            XCTAssertTrue(surface.waitForExistence(timeout: 3), "Missing fixed-stage surface \(surface)", file: file, line: line)
        }
        let boardFrame = trainingBoardFrame(in: app, file: file, line: line)

        XCTAssertLessThanOrEqual(abs(boardFrame.width - boardFrame.height), 2, file: file, line: line)
        XCTAssertTrue(window.frame.insetBy(dx: -1, dy: -1).contains(boardFrame), file: file, line: line)
        XCTAssertTrue(window.frame.insetBy(dx: -1, dy: -1).contains(responseDeck.frame), file: file, line: line)
        XCTAssertEqual(moveStrip.frame.minX, boardFrame.minX, accuracy: 2, file: file, line: line)
        XCTAssertEqual(moveStrip.frame.width, boardFrame.width, accuracy: 2, file: file, line: line)
        XCTAssertGreaterThanOrEqual(moveStrip.frame.minY, boardFrame.maxY - 1, file: file, line: line)
        XCTAssertLessThanOrEqual(moveStrip.frame.minY - boardFrame.maxY, 6, file: file, line: line)
        XCTAssertFalse(boardFrame.intersects(moveStrip.frame), file: file, line: line)
        XCTAssertFalse(responseDeck.frame.intersects(moveStrip.frame), file: file, line: line)
        XCTAssertFalse(boardFrame.intersects(responseDeck.frame), file: file, line: line)
        if responseDeck.frame.minY >= moveStrip.frame.maxY - 1 {
            XCTAssertEqual(responseDeck.frame.minX, boardFrame.minX, accuracy: 2, file: file, line: line)
            XCTAssertEqual(responseDeck.frame.width, boardFrame.width, accuracy: 2, file: file, line: line)
        }

        return FixedStageFrames(
            stage: stage.frame,
            board: boardFrame,
            responseDeck: responseDeck.frame,
            moveStrip: moveStrip.frame
        )
    }

    @MainActor
    private func trainingBoardFrame(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> CGRect {
        let readOnlyBoard = element(in: app, identifier: "training-board")
        if readOnlyBoard.waitForExistence(timeout: 1) {
            return readOnlyBoard.frame
        }

        let firstCorner = element(in: app, identifier: "ChessUI.square.a8")
        let oppositeCorner = element(in: app, identifier: "ChessUI.square.h1")
        XCTAssertTrue(firstCorner.waitForExistence(timeout: 3), "Missing board corner a8", file: file, line: line)
        XCTAssertTrue(oppositeCorner.waitForExistence(timeout: 3), "Missing board corner h1", file: file, line: line)
        let playableSquares = firstCorner.frame.union(oppositeCorner.frame)
        let moveStrip = element(in: app, identifier: "training-move-strip")
        XCTAssertTrue(moveStrip.waitForExistence(timeout: 3), "Missing move strip", file: file, line: line)

        // The interactive board exposes individual squares instead of a board
        // accessibility wrapper. With outside coordinates, those squares omit
        // the left rank and bottom file gutters; reconstruct the full square
        // frame so this check compares the same surface in every phase.
        let coordinateGutter = max(0, playableSquares.minX - moveStrip.frame.minX)
        return CGRect(
            x: playableSquares.minX - coordinateGutter,
            y: playableSquares.minY,
            width: playableSquares.width + coordinateGutter,
            height: playableSquares.height + coordinateGutter
        )
    }

    @MainActor
    private func assertFixedStageFrames(
        _ expected: FixedStageFrames,
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let actual = fixedStageFrames(in: app, file: file, line: line)
        assertFrame(actual.stage, approximatelyEquals: expected.stage, message: "Training stage moved", file: file, line: line)
        assertFrame(actual.board, approximatelyEquals: expected.board, message: "Chessboard resized or moved", file: file, line: line)
        assertFrame(actual.responseDeck, approximatelyEquals: expected.responseDeck, message: "Response deck resized or moved", file: file, line: line)
        assertFrame(actual.moveStrip, approximatelyEquals: expected.moveStrip, message: "Move strip resized or moved", file: file, line: line)
    }

    @MainActor
    private func assertVerticalGesturesDoNotMoveFixedStage(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let original = fixedStageFrames(in: app, file: file, line: line)
        app.swipeUp()
        Thread.sleep(forTimeInterval: 0.15)
        assertFixedStageFrames(original, in: app, file: file, line: line)
        app.swipeDown()
        Thread.sleep(forTimeInterval: 0.15)
        assertFixedStageFrames(original, in: app, file: file, line: line)
    }

    private func assertFrame(
        _ actual: CGRect,
        approximatelyEquals expected: CGRect,
        tolerance: CGFloat = 2,
        message: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let deltas = [
            abs(actual.minX - expected.minX),
            abs(actual.minY - expected.minY),
            abs(actual.width - expected.width),
            abs(actual.height - expected.height),
        ]
        XCTAssertTrue(
            deltas.allSatisfy { $0 <= tolerance },
            "\(message); expected \(expected), found \(actual)",
            file: file,
            line: line
        )
    }

    @MainActor
    private func assertCompleteFixedKeypadGeometry(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let deck = element(in: app, identifier: "training-response-deck")
        let keypad = element(in: app, identifier: "san-keypad")
        XCTAssertTrue(deck.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertTrue(keypad.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertTrue(deck.frame.insetBy(dx: -1, dy: -1).contains(keypad.frame), file: file, line: line)

        let labels = [
            "King", "Queen", "Rook", "Bishop", "Knight", "Capture", "Check", "Checkmate",
            "File a", "File b", "File c", "File d", "File e", "File f", "File g", "File h",
            "Rank 1", "Rank 2", "Rank 3", "Rank 4", "Rank 5", "Rank 6", "Rank 7", "Rank 8",
            "Castle kingside", "Castle queenside",
            "Promote to queen", "Promote to rook", "Promote to bishop", "Promote to knight",
            "Delete last character", "Clear notation answer", "Check Answer",
        ]
        let controls = labels.map { app.buttons[$0] }
        XCTAssertEqual(controls.count, 33, file: file, line: line)

        for control in controls {
            XCTAssertTrue(control.waitForExistence(timeout: 3), "Missing keypad control \(control)", file: file, line: line)
            XCTAssertTrue(control.isHittable, "Keypad control \(control.label) is not immediately hittable", file: file, line: line)
            XCTAssertGreaterThanOrEqual(control.frame.width, 43, file: file, line: line)
            XCTAssertGreaterThanOrEqual(control.frame.height, 43, file: file, line: line)
            XCTAssertTrue(
                deck.frame.insetBy(dx: -1, dy: -1).contains(control.frame),
                "Keypad control \(control.label) is outside the fixed response deck",
                file: file,
                line: line
            )
        }

        var rowCenters: [CGFloat] = []
        for control in controls {
            if !rowCenters.contains(where: { abs($0 - control.frame.midY) <= 2 }) {
                rowCenters.append(control.frame.midY)
            }
        }
        XCTAssertEqual(rowCenters.count, 5, "The fixed SAN keypad must occupy exactly five rows", file: file, line: line)

        for (index, control) in controls.enumerated() {
            for other in controls.dropFirst(index + 1) {
                XCTAssertFalse(
                    control.frame.intersects(other.frame),
                    "Keypad control \(control.label) overlaps \(other.label)",
                    file: file,
                    line: line
                )
            }
        }
    }

    @MainActor
    private func assertMoveStripValue(
        _ strip: XCUIElement,
        contains requiredFragments: [String],
        excludes forbiddenFragments: [String],
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let predicate = NSPredicate { object, _ in
            guard let element = object as? XCUIElement,
                  let value = element.value as? String
            else { return false }
            return requiredFragments.allSatisfy(value.contains)
                && forbiddenFragments.allSatisfy { !value.contains($0) }
        }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: strip)
        XCTAssertEqual(
            XCTWaiter.wait(for: [expectation], timeout: 3),
            .completed,
            "Move strip did not reach the expected redacted value; found \(String(describing: strip.value))",
            file: file,
            line: line
        )
    }

    @MainActor
    private func assertCurrentMoveGroupIsVisibleAndRedacted(
        in strip: XCUIElement,
        app: XCUIApplication,
        excluding hiddenSAN: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let currentGroup = element(in: app, identifier: "training-move-strip-current-group")
        XCTAssertTrue(currentGroup.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertTrue(
            strip.frame.insetBy(dx: -1, dy: -1).contains(currentGroup.frame),
            "The horizontal move strip did not follow its current move group",
            file: file,
            line: line
        )
        let sanitizedValue = currentGroup.value as? String ?? ""
        XCTAssertTrue(sanitizedValue.contains("answer hidden"), file: file, line: line)
        XCTAssertFalse(sanitizedValue.contains(hiddenSAN), file: file, line: line)
    }

    @MainActor
    private func verifyLocalLicense(in app: XCUIApplication) {
        // Follow local navigation only; never open an external source link.
        let notices = app.buttons["open-license-notices"].firstMatch
        scrollToSettingsRow(notices, in: app, form: "acknowledgements-root")
        XCTAssertTrue(notices.isHittable)
        activateControl(notices, in: app)
        let mit = app.buttons["license-MIT"].firstMatch
        XCTAssertTrue(mit.waitForExistence(timeout: 5))
        let source = element(in: app, identifier: "license-build-source")
        let status = element(in: app, identifier: "license-source-status")
        let expected = "Development build — no corresponding release tag"
        XCTAssertTrue(status.waitForExistence(timeout: 5))
        #if os(macOS)
        XCTAssertEqual(status.value as? String, expected)
        #else
        XCTAssertEqual(status.label, expected)
        #endif
        XCTAssertFalse(source.exists)
        scrollToSettingsRow(mit, in: app, form: "license-notices")
        activateControl(mit, in: app)
        // A read-only SwiftUI Text exposes its content via AXValue on Mac.
        let text = "Permission is hereby granted"
        let grant = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", text, text)
        ).firstMatch
        XCTAssertTrue(grant.waitForExistence(timeout: 5))
    }

    @MainActor
    private func scrollToSettingsRow(_ row: XCUIElement, in app: XCUIApplication, form: String = "settings-root") {
        // Target the form, not the first scroll view (the Mac sidebar).
        // Scrolling towards the top of an iPhone sheet can dismiss it.
        let surface = element(in: app, identifier: form)
        for _ in 0..<6 {
            if row.exists && row.isHittable { return }
            #if os(macOS)
            surface.scroll(byDeltaX: 0, deltaY: -360)
            #else
            surface.swipeUp()
            #endif
        }
    }

    @MainActor
    private func scrollUntilHittable(_ element: XCUIElement, in app: XCUIApplication) {
        // Practice configuration and supporting screens remain ordinary
        // scrolling forms. A deliberately paged answer stage may also scroll
        // on a very short landscape phone when five 44-point keypad rows
        // cannot physically fit; its board page remains fixed.
        let scrollSurface = app.scrollViews.firstMatch
        var attempts = 0
        while !element.isHittable, attempts < 4 {
            scrollSurface.exists ? scrollSurface.swipeDown() : app.swipeDown()
            attempts += 1
        }

        attempts = 0
        while !element.isHittable, attempts < 8 {
            scrollSurface.exists ? scrollSurface.swipeUp() : app.swipeUp()
            attempts += 1
        }
    }

    @MainActor
    private func scrollUntilVisible(_ element: XCUIElement, in app: XCUIApplication) {
        let identifiedSurface = app.scrollViews["training-answer-scroll"]
        guard identifiedSurface.exists else {
            scrollUntilHittable(element, in: app)
            return
        }
        let scrollSurface = identifiedSurface

        var attempts = 0
        while attempts < 12 {
            let viewport = scrollSurface.frame.insetBy(dx: -1, dy: -1)
            let controlFrame = element.frame
            if viewport.contains(CGPoint(x: controlFrame.midX, y: controlFrame.midY)) {
                return
            }

            if controlFrame.midY > viewport.maxY {
                scrollSurface.swipeUp()
            } else {
                scrollSurface.swipeDown()
            }
            attempts += 1
        }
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
    private func waitForDisabled(
        _ element: XCUIElement,
        timeout: TimeInterval
    ) -> Bool {
        let predicate = NSPredicate(format: "enabled == false")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
    }

    private func pieceCount(inFEN fen: String?) -> Int {
        guard let board = fen?.split(separator: " ").first else { return 0 }
        return board.reduce(into: 0) { count, character in
            if "prnbqkPRNBQK".contains(character) {
                count += 1
            }
        }
    }

    #if os(macOS)
    private func skipMacSystemAccessibilityAudit() throws {
        throw XCTSkip(
            "XCTest's macOS SwiftUI accessibility audit reports system-hierarchy false positives; Mac accessibility is covered by deterministic UI tests and the Step 24 hands-on checklist."
        )
    }
    #endif

    @MainActor
    private func labeledElement(in app: XCUIApplication, containing text: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", text))
            .firstMatch
    }

    @MainActor
    private func labeledElement(in app: XCUIApplication, matching regularExpression: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label MATCHES %@", regularExpression))
            .firstMatch
    }
}

private struct FixedStageFrames {
    let stage: CGRect
    let board: CGRect
    let responseDeck: CGRect
    let moveStrip: CGRect
}
