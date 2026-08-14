import XCTest
@testable import ChessNotationFluencyCore

final class SANInputStateTests: XCTestCase {
    func testAutomaticVisibilityFollowsPhysicalKeyboardConnection() {
        var state = SANInputState()
        XCTAssertTrue(state.isAppKeypadVisible)

        state.setPhysicalKeyboardConnected(true)
        XCTAssertFalse(state.isAppKeypadVisible)

        state.setPhysicalKeyboardConnected(false)
        XCTAssertTrue(state.isAppKeypadVisible)
    }

    func testManualOverridesWinAndAutomaticCanBeRestored() {
        var state = SANInputState(isPhysicalKeyboardConnected: true)
        state.setVisibilityOverride(.forcedShown)
        XCTAssertTrue(state.isAppKeypadVisible)

        state.setPhysicalKeyboardConnected(false)
        state.setVisibilityOverride(.forcedHidden)
        XCTAssertFalse(state.isAppKeypadVisible)

        state.setVisibilityOverride(.automatic)
        XCTAssertTrue(state.isAppKeypadVisible)
    }

    func testVisibilityTransitionsPreservePartialAnswer() {
        var state = SANInputState(answer: "Nf")
        state.setPhysicalKeyboardConnected(true)
        state.setVisibilityOverride(.forcedShown)
        state.setVisibilityOverride(.automatic)
        XCTAssertEqual(state.answer, "Nf")
    }

    func testKeypadAndPhysicalKeyboardShareEditingBuffer() {
        var state = SANInputState()
        state.append(.rook)
        state.append(.capture)
        state.appendPhysicalKeyboardText("e7")
        state.append(.check)
        XCTAssertEqual(state.answer, "Rxe7+")

        state.backspace()
        XCTAssertEqual(state.answer, "Rxe7")
        state.clear()
        XCTAssertEqual(state.answer, "")
        state.backspace()
        XCTAssertEqual(state.answer, "")
    }

    func testShortcutTokensInsertVisibleCanonicalText() {
        var state = SANInputState()
        state.append(.castleKingSide)
        XCTAssertEqual(state.answer, "O-O")
        state.clear()
        state.append(.castleQueenSide)
        XCTAssertEqual(state.answer, "O-O-O")
        state.clear()
        state.append(.fileA)
        state.append(.rank8)
        state.append(.promoteToKnight)
        state.append(.mate)
        XCTAssertEqual(state.answer, "a8=N#")
    }

    func testPhysicalInputIsNotNormalizedBeforeStrictGrading() {
        var state = SANInputState()
        state.appendPhysicalKeyboardText("0-0 ")
        XCTAssertEqual(state.answer, "0-0 ")
    }

    func testEditableReplacementAndVisibilityTransitionsShareOneExactBuffer() {
        var state = SANInputState(answer: "Rxe")
        state.replaceAnswer(with: "Rxe7 ")
        state.setPhysicalKeyboardConnected(true)
        state.setVisibilityOverride(.forcedShown)

        XCTAssertEqual(state.answer, "Rxe7 ")
        XCTAssertTrue(state.isAppKeypadVisible)
    }
}
