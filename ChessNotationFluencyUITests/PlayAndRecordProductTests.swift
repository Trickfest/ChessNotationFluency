import XCTest
#if os(iOS)
import UIKit
#endif

/// Use the real Home route and the shipping adapters, with private throwaway
/// profile and local scoresheet directories unique to each test.
@MainActor
final class PlayAndRecordProductTests: XCTestCase {
    // XCTest derives heights from fractional endpoints. Use the same
    // rounding allowance as the scoresheet geometry checks below.
    private let minimumTapHeight: CGFloat = 44 - 0.001

    private let longRecording = """
        e4 e5 Nf3 Nc6 Bb5 a6 Ba4 Nf6 O-O Be7 Re1 b5 Bb3 d6 c3 O-O d4 Bg4 Be3 exd4
        cxd4 Na5 Bc2 c5 Nbd2 Nc6 dxc5 dxc5 e5 Nd5 Be4 Nxe3 Rxe3 Rc8 Qc2 g6 Rd1 Qc7
        Bxc6 Qxc6 Ne4 Bf5 Qe2 Rfd8 Rxd8+ Rxd8 Nc3 Be6 h3 c4 Ne4 Bd5 Nc3 Be6 a3 Bc5
        Re4 Bf5 Rf4 Bd3 Qd2 Be7 Rd4 Rxd4 Nxd4 Qc5 Qe3 Bf8 Ne4 Qxe5 f3 Bd6 Nxd6 Qxd6
        Kf2 b4 axb4 Qxb4 Qc1 a5 Qc3 Qxc3 bxc3 a4 Nb5 f5 Ke3 g5 g3 h5 f4 g4 Na3 Kf7
        Kd4 Ke6 Kc5 Be2 Nxc4 Bxc4
        """

    private func recording(_ moves: String, extra: [String] = []) -> XCUIApplication {
        // XCTest launch arguments must carry the entire SAN line as one value.
        let line = moves.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let app = launch(additionalArguments: ["-functionalRecordedMoves", line] + extra)
        tap(app.buttons["game-resume"])
        return app
    }

    private func jump(_ number: Int, in app: XCUIApplication) {
        #if os(iOS)
        XCTAssertTrue(app.buttons["game-go-to"].waitForExistence(timeout: 6))
        XCTAssertGreaterThanOrEqual(app.buttons["game-go-to"].frame.height, minimumTapHeight)
        #endif
        tap(app.buttons["game-go-to"])
        tap(app.buttons["game-go-\(number)"])
        XCTAssertFalse(app.buttons["game-correct"].exists)
    }

    private func checkText(_ identifier: String, contains value: String, in app: XCUIApplication,
                           line: UInt = #line) {
        let element = app.descendants(matching: .any)[identifier].firstMatch
        let match = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", value, value), object: element
        )
        XCTAssertEqual(XCTWaiter.wait(for: [match], timeout: 6), .completed,
                       "\(identifier) should contain \(value): \(element)", line: line)
    }

    func testFiftyMoveCorrectionAndImmediateAnnotations() {
        let app = recording(longRecording, extra: ["-functionalAgreedDraw"])
        defer { app.terminate() }
        XCTAssertTrue(app.buttons["game-move-100"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.buttons["game-move-100"].isHittable)
        XCTAssertTrue(app.staticTexts["game-review-hint"].exists)
        checkText("game-move-range", contains: "of 50", in: app)
        capture("50 moves before editing", app)
        jump(25, in: app)
        XCTAssertTrue(app.buttons["game-move-50"].isHittable)
        capture("Go to Move 25", app)
        tap(app.buttons["game-move-49"])
        tap(app.buttons["game-correct"])
        checkText("game-preview-caption", contains: "After 24…Be6", in: app)
        tap(app.buttons["san-key-token-h"])
        tap(app.buttons["san-key-token-4"])
        checkText("game-preview-caption", contains: "Preview · 25.h4", in: app)
        capture("25 h4 notation preview", app)
        #if os(iOS)
        tap(app.segmentedControls.buttons["Board"].firstMatch)
        checkText("game-preview-caption", contains: "Preview · 25.h4", in: app)
        capture("25 h4 board preview", app)
        tap(app.buttons["game-reenter"])
        checkText("game-preview-caption", contains: "White to move", in: app)
        tap(app.buttons["game-flip-board"])
        checkBoard(app, whiteAtBottom: false)
        let squares = app.descendants(matching: .any)
        squares["ChessUI.square.h2"].firstMatch.press(forDuration: 0.3,
                                                      thenDragTo: squares["ChessUI.square.h4"].firstMatch)
        checkText("game-preview-caption", contains: "Preview · 25.h4", in: app)
        tap(app.buttons["game-edit-review"])
        #else
        tap(app.buttons["game-submit"])
        #endif
        checkText("game-edit-summary", contains: "51 later half-moves", in: app)
        XCTAssertFalse(app.buttons["game-edit-save"].isEnabled)
        tap(app.buttons["game-keep-result"])
        capture("Review 51 preserved half-moves", app)
        tap(app.buttons["game-edit-save"])
        XCTAssertTrue(app.buttons["game-move-100"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.buttons["game-move-100"].isHittable)
        #if os(iOS)
        XCTAssertGreaterThanOrEqual(app.buttons["game-view-saved"].frame.height, minimumTapHeight)
        #endif
        tap(app.buttons["game-view-saved"])
        tap(app.buttons["game-move-49"])
        checkBoard(app, whiteAtBottom: true)
        for value in [5, 3] {
            tap(app.buttons["game-annotate"])
            tap(app.buttons["game-mark-\(value)"])
            XCTAssertTrue(app.buttons["game-annotation-undo"].waitForExistence(timeout: 6))
            XCTAssertFalse(app.buttons["game-edit-save"].exists)
        }
        capture("Saved annotation", app)
        #if os(iOS)
        XCTAssertGreaterThanOrEqual(app.buttons["game-annotation-undo"].frame.height, minimumTapHeight)
        #endif
        tap(app.buttons["game-annotation-undo"])
        checkText("game-review-turn", contains: "Interesting move", in: app)
        tap(app.buttons["game-review-back"])
        XCTAssertFalse(app.staticTexts["game-review-hint"].exists)
        #if os(iOS)
        tap(app.buttons["game-copy-pgn"])
        checkText("game-copy-report", contains: "PGN copied", in: app)
        #endif
        app.terminate()
        enter(app)
        tap(app.buttons["game-resume"])
        XCTAssertFalse(app.staticTexts["game-review-hint"].exists)
        jump(25, in: app)
        checkText("game-move-49", contains: "Interesting move", in: app)
        checkText("game-move-49", contains: "h4", in: app)
    }

    private func distantConflict(extra: [String] = []) -> XCUIApplication {
        let app = recording(longRecording, extra: ["-functionalRecordingBoard", "-appAppearance", "dark"] + extra)
        checkBoard(app, whiteAtBottom: true)
        XCTAssertTrue(app.buttons["game-move-100"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.buttons["game-move-100"].isHittable)
        capture("50 moves live", app)
        jump(25, in: app)
        checkText("game-turn", contains: "White to move", in: app)
        tap(app.buttons["game-move-49"])
        tap(app.buttons["game-correct"])
        let squares = app.descendants(matching: .any)
        tap(squares["ChessUI.square.g2"].firstMatch)
        tap(squares["ChessUI.square.g3"].firstMatch)
        tap(app.buttons["game-edit-review"])
        checkText("game-edit-summary", contains: "Cannot replay 45.g3", in: app)
        checkText("game-edit-summary", contains: "11 later half-moves", in: app)
        XCTAssertFalse(app.buttons["game-edit-save"].exists)
        XCTAssertTrue(app.buttons["game-edit-fix"].isHittable)
        return app
    }

    func testDistantConflictOffersFixRevisitAndUndoOnLiveBoard() {
        let app = distantConflict()
        defer { app.terminate() }
        let squares = app.descendants(matching: .any)
        #if os(iOS)
        if app.scrollViews["game-edit-scroll"].firstMatch.exists {
            revealConflictRow(app)
        }
        #endif
        XCTAssertTrue(app.buttons["game-move-89"].isHittable)
        capture("First conflict at 45 g3", app)
        jump(50, in: app)
        checkText("game-move-100", contains: "Waiting", in: app)
        tap(app.buttons["game-edit-revisit"])
        checkText("game-preview-caption", contains: "After 24…Be6", in: app)
        tap(app.buttons["game-entry-cancel"])
        tap(app.buttons["game-edit-fix"])
        checkText("game-preview-caption", contains: "After 44…g5", in: app)
        tap(squares["ChessUI.square.h2"].firstMatch)
        tap(squares["ChessUI.square.h4"].firstMatch)
        tap(app.buttons["game-edit-review"])
        XCTAssertTrue(app.buttons["game-edit-save"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["game-keep-result"].exists)
        tap(app.buttons["game-edit-undo"])
        checkText("game-edit-summary", contains: "Cannot replay 45.g3", in: app)
        tap(app.buttons["game-edit-cancel"])
        #if os(macOS)
        let discardDialog = app.sheets.buttons
        #else
        let discardDialog = app.alerts.buttons
        #endif
        tap(discardDialog["Keep Editing"].firstMatch)
        tap(app.buttons["game-edit-cancel"])
        tap(discardDialog["game-edit-discard"].firstMatch)
        checkText("game-review-turn", contains: "h3", in: app)
        tap(app.buttons["game-review-back"])
        checkText("game-move-49", contains: "h3", in: app)
    }

    #if os(iOS)
    private func revealConflictRow(_ app: XCUIApplication) {
        let scroll = app.scrollViews["game-edit-scroll"].firstMatch
        let row = app.buttons["game-move-89"]
        for _ in 0..<3 where !row.isHittable { scroll.swipeUp() }
        XCTAssertTrue(row.isHittable)
        XCTAssertTrue(app.buttons["game-edit-fix"].isHittable)
    }

    func testLargeTypeLongGameKeepsFixReachableWhileScrolling() {
        let app = distantConflict(extra: ["-designDynamicType", "accessibility3"])
        defer { app.terminate() }
        let scroll = app.scrollViews["game-edit-scroll"].firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: 5))
        let fix = app.buttons["game-edit-fix"]
        let frame = fix.frame
        XCTAssertGreaterThanOrEqual(frame.height, minimumTapHeight)
        XCTAssertLessThanOrEqual(scroll.frame.maxY, frame.minY)
        capture("Large text conflict explanation", app)
        revealConflictRow(app)
        XCTAssertEqual(fix.frame, frame)
        capture("Large text blocked move", app)
        tap(fix)
        checkText("game-preview-caption", contains: "After 44…g5", in: app)
    }

    func testLargeTypeResultKeepsSelectedRowThroughRotation() {
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = recording(longRecording, extra: ["-functionalAgreedDraw", "-designDynamicType", "accessibility3"])
        defer { app.terminate() }
        let range = app.staticTexts["game-move-range"]
        let goTo = app.buttons["game-go-to"]
        XCTAssertTrue(app.buttons["game-move-100"].wait(for: \.isHittable, toEqual: true, timeout: 6))
        XCTAssertTrue(range.isHittable)
        XCTAssertFalse(range.frame.intersects(goTo.frame))
        XCTAssertGreaterThanOrEqual(goTo.frame.height, minimumTapHeight)
        // Tap above the label's center. Padding must be actionable too.
        goTo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap()
        tap(app.buttons["game-go-25"])
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            let white = app.buttons["game-move-49"]
            let black = app.buttons["game-move-50"]
            XCTAssertTrue(white.wait(for: \.isHittable, toEqual: true, timeout: 6))
            XCTAssertTrue(black.isHittable)
            XCTAssertFalse(white.frame.intersects(black.frame))
            XCTAssertFalse(range.frame.intersects(goTo.frame))
            XCTAssertFalse(app.buttons["game-correct"].exists)
        }
        tap(app.buttons["game-move-50"])
        checkText("game-review-turn", contains: "c4", in: app)
    }

    func testGapReinsertionAndDeliberateTruncation() {
        let app = recording("e4 e5 Nf3 Nc6 Bb5 a6 Ba4 Nf6")
        defer { app.terminate() }
        tap(app.buttons["game-move-6"])
        tap(app.buttons["game-edit-more"])
        tap(app.buttons["game-edit-delete"].firstMatch)
        checkText("game-edit-summary", contains: "Missing Black move", in: app)
        XCTAssertFalse(app.buttons["game-edit-save"].exists)
        checkText("game-move-6", contains: "White", in: app)
        capture("Missing Black move", app)
        tap(app.buttons["game-gap-6"])
        submit("a6", in: app)
        checkText("game-edit-summary", contains: "No changes", in: app)
        tap(app.buttons["game-edit-done"])
        tap(app.buttons["game-annotate"])
        tap(app.buttons["game-mark-1"])
        XCTAssertTrue(app.buttons["game-annotation-undo"].waitForExistence(timeout: 5))
        tap(app.buttons["game-edit-more"])
        tap(app.buttons["game-edit-replace"].firstMatch)
        checkText("game-replace-warning", contains: "2 later half-moves", in: app)
        submit("d6", in: app)
        checkText("game-edit-summary", contains: "1 annotation", in: app)
        tap(app.buttons["game-move-5"])
        tap(app.buttons["game-annotate"])
        XCTAssertTrue(app.staticTexts["In draft"].firstMatch.waitForExistence(timeout: 5))
        tap(app.buttons["game-mark-5"])
        checkText("game-review-turn", contains: "Interesting move", in: app)
        XCTAssertFalse(app.buttons["game-annotation-undo"].exists)
        tap(app.buttons["game-review-back"])
        tap(app.buttons["game-edit-save"])
        checkText("game-move-6", contains: "d6", in: app)
        checkText("game-move-5", contains: "Interesting move", in: app)
        XCTAssertFalse(app.buttons["game-move-7"].exists)
        app.terminate()
        enter(app)
        tap(app.buttons["game-resume"])
        checkText("game-move-5", contains: "Interesting move", in: app)
        XCTAssertFalse(app.buttons["game-move-7"].exists)
    }

    func testTwentiethRowJumpAndRotationKeepLiveInput() {
        let original = XCUIDevice.shared.orientation
        XCUIDevice.shared.orientation = .portrait
        let first = longRecording.split(whereSeparator: \.isWhitespace).prefix(38).joined(separator: " ")
        // A focused hardware field must relinquish focus on entry to
        // review without re-entering SwiftUI or losing the live input.
        let app = recording(first, extra: ["-functionalKeyboardConnected"])
        defer {
            app.terminate()
            if original.isLandscape || original.isPortrait { XCUIDevice.shared.orientation = original }
        }
        XCTAssertTrue(app.buttons["game-move-38"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["game-go-to"].exists)
        submit("Bxc6", in: app)
        XCTAssertTrue(app.buttons["game-go-to"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["game-move-40"].exists)
        tap(app.buttons["san-key-token-Q"])
        jump(1, in: app)
        tap(app.buttons["game-move-1"])
        tap(app.buttons["game-correct"])
        submit("e5", in: app)
        XCTAssertTrue(app.staticTexts["game-edit-error"].waitForExistence(timeout: 5))
        tap(app.buttons["san-key-clear"])
        tap(app.buttons["san-key-token-d"])
        tap(app.buttons["san-key-token-4"])
        XCUIDevice.shared.orientation = .landscapeLeft
        checkText("game-preview-caption", contains: "Preview · 1.d4", in: app)
        capture("Landscape correction", app)
        XCUIDevice.shared.orientation = .portrait
        tap(app.buttons["game-entry-cancel"])
        tap(app.buttons["game-review-back"])
        checkText("game-san", contains: "Q", in: app)
        XCTAssertTrue(app.buttons["game-move-1"].isHittable)
        jump(20, in: app)
        XCTAssertTrue(app.buttons["game-move-39"].isHittable)
    }

    func testMovePickerScrollsPastOneHundredMoves() {
        let cycle = String(repeating: "Nf3 Nf6 Ng1 Ng8 ", count: 3)
        let steps = ["a3 a6", "a4 a5", "b3 b6", "b4 b5", "c3 c6", "c4 c5", "d3 d6",
                     "d4 d5", "e3 e6", "e4 e5", "h3 h6", "h4 h5", "g3 g6", "g4 g5"]
        let moves = steps.map { cycle + $0 }.joined(separator: " ") + " " + cycle
        let app = recording(moves)
        defer { app.terminate() }
        XCTAssertTrue(app.buttons["game-move-208"].waitForExistence(timeout: 6))
        tap(app.buttons["game-go-to"])
        XCTAssertTrue(app.buttons["game-go-104"].waitForExistence(timeout: 6))
        let picker = app.scrollViews.containing(.button, identifier: "game-go-104").firstMatch
        picker.swipeDown()
        tap(app.buttons["Cancel"].firstMatch)
        jump(101, in: app)
        XCTAssertTrue(app.buttons["game-move-201"].isHittable)
        XCTAssertTrue(app.buttons["game-move-202"].isHittable)
    }

    func testTwoInsertionsSurviveBackgroundAndShiftTheMark() {
        let app = recording("e4 e5 Nf3 Nc6")
        defer { app.terminate() }
        tap(app.buttons["game-move-1"])
        tap(app.buttons["game-annotate"])
        tap(app.buttons["game-mark-5"])
        XCTAssertTrue(app.buttons["game-annotation-undo"].waitForExistence(timeout: 5))
        tap(app.buttons["game-edit-more"])
        tap(app.buttons["game-edit-insert"].firstMatch)
        submit("h3", in: app)
        checkText("game-edit-summary", contains: "Missing Black move", in: app)
        tap(app.buttons["game-edit-fix"])
        tap(app.buttons["san-key-token-h"])
        XCUIDevice.shared.press(.home)
        app.activate()
        checkText("game-san", contains: "h", in: app)
        submit("6", in: app)
        tap(app.buttons["game-edit-save"])
        checkText("game-move-3", contains: "Interesting move", in: app)
        tap(app.buttons["game-undo"])
        checkText("game-move-5", contains: "Nf3", in: app)
        tap(app.buttons["game-redo"])
        checkText("game-move-6", contains: "Nc6", in: app)
    }

    func testForcedEndRequiresExplicitRemovalAndUnconfirmedDraftNeverReplacesTheSave() {
        let moves = String(repeating: "Nf3 Nf6 Ng1 Ng8 ", count: 3) + "Nf3 Nf6 Ng1 Nh5 e4 e5"
        let app = recording(moves)
        defer { app.terminate() }
        tap(app.buttons["game-move-17"])
        tap(app.buttons["game-annotate"])
        tap(app.buttons["game-mark-2"])
        XCTAssertTrue(app.buttons["game-annotation-undo"].waitForExistence(timeout: 5))
        tap(app.buttons["game-review-previous"])
        tap(app.buttons["game-correct"])
        submit("Ng8", in: app)
        checkText("game-edit-summary", contains: "Fivefold repetition", in: app)
        XCTAssertFalse(app.buttons["game-edit-fix"].exists)
        XCTAssertFalse(app.buttons["game-edit-save"].exists)
        XCTAssertTrue(app.buttons["game-edit-revisit"].exists)
        tap(app.buttons["game-edit-more"])
        tap(app.buttons["game-edit-cut"])
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts.matching(NSPredicate(format: "label CONTAINS '1 annotation'")).firstMatch.exists)
        tap(alert.buttons["game-edit-cut-confirm"].firstMatch)
        checkText("game-edit-summary", contains: "Fivefold repetition", in: app)
        XCTAssertTrue(app.buttons["game-edit-save"].isEnabled)
        app.terminate()
        enter(app)
        tap(app.buttons["game-resume"])
        checkText("game-move-17", contains: "Mistake", in: app)
        checkText("game-move-18", contains: "e5", in: app)
    }

    func testLargeTypeCorrectionAndAnnotationRemainReachable() {
        let app = recording("e4 e5 Nc3 Nc6", extra: [
            "-designDynamicType", "accessibility3", "-functionalKeyboardDisconnected"
        ])
        defer { app.terminate() }
        capture("Large text live", app)
        let white = app.buttons["game-move-3"]
        let black = app.buttons["game-move-4"]
        XCTAssertTrue(white.waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(white.frame.height, minimumTapHeight)
        XCTAssertLessThanOrEqual(white.frame.maxX, black.frame.minX)
        let verify = app.buttons["game-verify"]
        XCTAssertFalse(white.frame.intersects(verify.frame))
        XCTAssertFalse(black.frame.intersects(verify.frame))
        tap(app.buttons["game-move-3"])
        capture("Large text selected move", app)
        checkText("game-review-turn", contains: "Nc3", in: app)
        tap(app.buttons["game-correct"])
        for token in ["N", "f", "3"] { tap(app.buttons["san-key-token-\(token)"]) }
        capture("Large text correction", app)
        checkText("game-preview-caption", contains: "Preview · 2.Nf3", in: app)
        let submit = app.buttons["game-submit"]
        XCTAssertTrue(submit.isHittable)
        XCTAssertGreaterThanOrEqual(submit.frame.height, minimumTapHeight)
        XCTAssertLessThanOrEqual(submit.frame.maxY, app.windows.firstMatch.frame.maxY)
        tap(app.buttons["san-key-delete"])
        checkText("game-preview-caption", contains: "White to move", in: app)
        tap(app.buttons["san-key-token-3"])
        tap(submit)
        let save = app.buttons["game-edit-save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertTrue(save.isHittable)
        capture("Large text review", app)
        tap(save)
        tap(app.buttons["game-view-saved"])
        tap(app.buttons["game-move-3"])
        tap(app.buttons["game-annotate"])
        tap(app.buttons["game-mark-1"])
        checkText("game-review-turn", contains: "Good move", in: app)
        tap(app.buttons["game-annotate"])
        tap(app.buttons["game-mark-remove"])
        tap(app.buttons["game-annotation-undo"])
        checkText("game-review-turn", contains: "Good move", in: app)
    }

    func testBoardUnderpromotionUsesCanonicalNotation() {
        let app = recording("a4 h5 a5 h4 a6 h3 axb7 hxg2 bxa8=Q", extra: ["-functionalRecordingBoard"])
        defer { app.terminate() }
        tap(app.buttons["game-move-9"])
        tap(app.buttons["game-correct"])
        let squares = app.descendants(matching: .any)
        tap(squares["ChessUI.square.b7"].firstMatch)
        tap(squares["ChessUI.square.a8"].firstMatch)
        tap(app.buttons["ChessUI.promotion.knight"])
        checkText("game-preview-caption", contains: "Preview · 5.bxa8=N", in: app)
        tap(app.buttons["game-edit-review"])
        tap(app.buttons["game-edit-save"])
        checkText("game-move-9", contains: "bxa8=N", in: app)
    }

    func testRejectedCastleRequiresResubmissionAfterCorrection() {
        let app = recording("e4 e5 Nc3 Nc6 Bb5 a6 Ba4 Nf6", extra: ["-functionalKeyboardDisconnected"])
        defer { app.terminate() }
        func castle() {
            if app.buttons["san-special-moves"].exists {
                tap(app.buttons["san-special-moves"])
                tap(app.buttons["san-special-O-O"])
            } else {
                tap(app.buttons["san-key-castle-kingside"])
            }
            tap(app.buttons["game-submit"])
        }
        castle()
        XCTAssertTrue(app.descendants(matching: .any)["game-input-error"].firstMatch.waitForExistence(timeout: 5))
        tap(app.buttons["game-verify"])
        for _ in 0..<5 { tap(app.buttons["game-review-previous"]) }
        checkText("game-review-turn", contains: "Nc3", in: app)
        tap(app.buttons["game-correct"])
        submit("Nf3", in: app)
        checkText("game-edit-summary", contains: "5 later half-moves", in: app)
        tap(app.buttons["game-edit-save"])
        XCTAssertTrue(app.buttons["game-view-saved"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["game-submit"].isEnabled)
        XCTAssertFalse(app.buttons["game-move-9"].exists)
        castle()
        checkText("game-move-9", contains: "O-O", in: app)
        checkText("game-turn", contains: "Black to move", in: app)
    }
    #else
    func testMarkedRecordingSurvivesLibraryWindowChanges() {
        let app = recording("e4 e5 Nf3 Nc6 Bb5 a6", extra: ["-functionalAgreedDraw"])
        defer { app.terminate() }
        tap(app.buttons["game-move-5"])
        tap(app.buttons["game-annotate"])
        tap(app.buttons["game-mark-5"])
        checkText("game-review-turn", contains: "Interesting move", in: app)
        tap(app.buttons["game-review-back"])
        tap(app.buttons["game-library"])
        tap(app.sheets.buttons["game-library-confirm"].firstMatch)
        checkText("game-copy-report", contains: "Saved to Library", in: app)
        tap(app.buttons["game-done"])
        tap(app.buttons["game-home"])

        let window = app.windows.firstMatch
        let originalSize = narrow(window)
        defer { window.resizeTestWindow(to: originalSize) }
        tap(app.outlines["regular-sidebar"].cells.containing(.staticText, identifier: "Library").firstMatch)
        tap(app.radioButtons["Imported"].firstMatch)
        let copy = app.descendants(matching: .any)["library-game-number-5001"].firstMatch
        let list = app.outlines["library-game-list"]
        XCTAssertTrue(copy.waitForExistence(timeout: 5))
        XCTAssertFalse(list.exists)
        window.resizeTestWindow(to: CGSize(width: 1180, height: originalSize.height))
        XCTAssertTrue(list.waitForExistence(timeout: 5))
        XCTAssertTrue(copy.waitForExistence(timeout: 5))
        _ = narrow(window)
        XCTAssertTrue(list.waitForNonExistence(timeout: 5))
        XCTAssertTrue(copy.waitForExistence(timeout: 5))
        tap(copy)
        XCTAssertTrue(app.descendants(matching: .any)["game-info-root"].firstMatch.waitForExistence(timeout: 5))
    }

    func testHardwareKeyboardCorrectionInNarrowWindow() {
        let app = recording("e4 e5 Nc3 Nc6")
        defer { app.terminate() }
        let window = app.windows.firstMatch
        let originalSize = narrow(window)
        defer { window.resizeTestWindow(to: originalSize) }
        tap(app.buttons["game-move-3"])
        tap(app.buttons["game-correct"])
        let field = app.textFields["game-san"].firstMatch
        tap(field)
        field.typeText("Nf3")
        checkText("game-preview-caption", contains: "Preview · 2.Nf3", in: app)
        XCTAssertTrue(window.frame.contains(app.buttons["game-submit"].frame))
        capture("Narrow window preview", window)
        field.typeKey(.return, modifierFlags: [])
        tap(app.buttons["game-edit-save"])
        checkText("game-move-3", contains: "Nf3", in: app)
        checkText("game-move-4", contains: "Nc6", in: app)
    }

    private func narrow(_ window: XCUIElement) -> CGSize {
        // The minimum content width on macOS is 760 points.
        let original = window.frame.size
        if original.width > 800 {
            window.resizeTestWindow(to: CGSize(width: 760, height: 572))
        }
        XCTAssertLessThanOrEqual(window.frame.width, 800)
        return original
    }
    #endif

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
        let originalSize = narrow(window)
        defer { window.resizeTestWindow(to: originalSize) }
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
        XCTAssertGreaterThanOrEqual(button.height, minimumTapHeight, "\(state): \(button) in \(bounds)")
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
        tap(app.buttons["game-review-next"])
        tap(app.buttons["game-correct"])
        submit("c5", in: app)
        tap(app.buttons["game-edit-save"])
        XCTAssertTrue(app.staticTexts["game-turn"].wait(for: \.label, toEqual: "White to move", timeout: 5))
        checkOpening("Sicilian Defense · B20", in: app)
        tap(app.buttons["game-finish"])
        tap(app.buttons["Draw by agreement"].firstMatch)
        tap(app.alerts.buttons["game-confirm"].firstMatch)
        XCTAssertTrue(app.buttons["game-export"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["game-copy-pgn"].exists)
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
