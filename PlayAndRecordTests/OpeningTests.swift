import ChessCore
import XCTest
@testable import PlayAndRecord

final class OpeningTests: XCTestCase {
    private func recording(_ moves: String) throws -> GameSheet {
        try moves.split(separator: " ").reduce(GameSheet(mode: .record)) {
            try $0.applying(.san(String($1)))
        }
    }

    func testTranspositionAndPositionIdentity() throws {
        XCTAssertEqual(OpeningIndex.shared.count, 3_865)
        let book = try recording("d4 d5 Nf3")
        let transposed = try recording("Nf3 d5 d4")
        XCTAssertEqual(book.opening?.label, "Queen's Pawn Game: Zukertort Variation · D02")
        XCTAssertEqual(transposed.opening, book.opening)
        var position = transposed.position
        XCTAssertNotNil(position.state.enPassant)
        position.counter.fullMoves = 19
        position.state.castlingRights.reverse()
        XCTAssertEqual(OpeningIndex.shared.match(position), book.opening)
        position.state.castlingRights = []
        XCTAssertNil(OpeningIndex.shared.match(position))

        var ep = try FENSerializer().position(from: "r1bqk1nr/pppp2pp/6n1/4Pp2/1bBP4/2N2Q2/PPP2PPP/R1B1K2R w KQkq f6 0 9")
        XCTAssertEqual(OpeningIndex.shared.match(ep)?.eco, "C47")
        ep.state.enPassant = nil
        XCTAssertNil(OpeningIndex.shared.match(ep))
    }

    func testNajdorfRetentionCorrectionAndExport() throws {
        let game = try recording("e4 c5 Nf3 d6 d4 cxd4 Nxd4 Nf6 Nc3 a6")
        XCTAssertNil(game.opening(at: 0))
        XCTAssertEqual(game.opening(at: 2)?.label, "Sicilian Defense · B20")
        XCTAssertEqual(game.opening?.label, "Sicilian Defense: Najdorf Variation · B90")
        let outOfBook = try game.applying(.san("Nb1"))
        XCTAssertNil(OpeningIndex.shared.match(outOfBook.position))
        XCTAssertEqual(outOfBook.opening, game.opening)
        let saved = try GameSheet(restoring: outOfBook.snapshot)
        let pgn = try PGNSerializer().game(from: saved.applying(.result(.agreement)).pgn())
        XCTAssertEqual(pgn.tagValue(for: "ECO"), "B90")
        XCTAssertEqual(pgn.tagValue(for: "Opening"), "Sicilian Defense: Najdorf Variation")
        let repaired = try saved.applying(.replace(after: 1, san: "e5"))
        XCTAssertEqual(repaired.opening?.eco, "C20")
        XCTAssertEqual(try GameSheet(restoring: repaired.snapshot).opening, repaired.opening)
    }


    func testUndoRedoAndBoardInputUseOnlyTheVisibleLine() throws {
        let recorded = try recording("e4").applying(.board(Move(string: "c7c5")))
        let undo = try recorded.applying(.undo)
        XCTAssertEqual(recorded.opening?.eco, "B20")
        XCTAssertEqual(undo.opening?.eco, "B00")
        let restored = try GameSheet(restoring: undo.snapshot)
        XCTAssertEqual(restored.opening, undo.opening)
        XCTAssertEqual(try restored.applying(.redo).opening, recorded.opening)
        XCTAssertEqual(try restored.applying(.san("e5")).opening?.eco, "C20")
    }

    func testOtterAndTakeBackUpdateTheExport() throws {
        let game = try GameSheet(mode: .white).applying(.san("e4")).applying(.opponent(Move(string: "c7c5")))
        let pgn = try PGNSerializer().game(from: game.pgn())
        XCTAssertEqual(pgn.tagValue(for: "Black"), "Otter")
        XCTAssertEqual(pgn.tagValue(for: "ECO"), "B20")
        let reset = try game.applying(.takeBack)
        XCTAssertNil(reset.opening)
        let empty = try PGNSerializer().game(from: reset.pgn())
        XCTAssertNil(empty.tagValue(for: "ECO"))
        XCTAssertNil(empty.tagValue(for: "Opening"))
    }
}
