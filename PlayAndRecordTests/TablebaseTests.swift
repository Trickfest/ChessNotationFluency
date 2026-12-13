import ChessCore
import XCTest
@testable import PlayAndRecord

final class TablebaseTests: XCTestCase {
    private func request(_ fen: String, _ moves: [String]) throws -> EvaluationRequest {
        let root = try FENSerializer().position(from: fen)
        let line = try GameTimeline(initialPosition: root, moves: moves.map(Move.init(string:)))
        return try EvaluationRequest(line: line, mode: .live)
    }

    func testRootVerdictTracksColorAndHalfmoveClock() async throws {
        XCTAssertNotNil(Syzygy.bundledDirectory)
        let service = ArasanEvaluator.shared
        let root = "4k3/8/8/8/8/8/7Q/4K2n w - - 0 1"
        // Qxh1 resets the clock. The kings follow separate 6- and 10-step
        // circuits so no position occurs five times during the next 99 plies.
        let black = ["e8d8", "d8d7", "d7e7", "e7f7", "f7f8", "f8e8"]
        let white = ["e1d1", "d1c1", "c1b1", "b1b2", "b2c2", "c2c3", "c3d3", "d3e3", "e3e2", "e2e1"]
        let quiet = (0..<99).map { ply in
            let circuit = ply.isMultiple(of: 2) ? black : white
            return circuit[ply / 2 % circuit.count]
        }
        let win = try await service.evaluate(request(root, ["h2h1"]))
        let same = try await service.evaluate(request(root, ["h2h1", "e8d8"]))
        let nearClaim = try request(root, ["h2h1"] + quiet)
        XCTAssertEqual(nearClaim.position.counter.halfMoves, 99)
        let draw = try await service.evaluate(nearClaim)
        let loss = try await service.evaluate(request("4k2N/7q/8/8/8/8/8/4K3 b - - 0 1", ["h7h8"]))
        await service.unload()
        XCTAssertEqual(win, .tablebase(.win(.white)))
        XCTAssertEqual(same, win)
        XCTAssertEqual(draw, .tablebase(.draw))
        XCTAssertEqual(loss, .tablebase(.win(.black)))
    }

    func testEveryRookAndPawnPromotionHasARealRootProbe() async throws {
        let service = ArasanEvaluator.shared
        for piece in ["q", "r", "b", "n"] {
            let next = try request("4k2r/P7/8/8/8/8/8/R3K3 w - - 0 1", ["a7a8" + piece])
            let result = try await service.evaluate(next)
            guard case .tablebase = result else {
                XCTFail("Missing root probe for promotion to \(piece): \(result)")
                continue
            }
        }
        await service.unload()
    }

    func testUntrustworthyAndNonRootScoresAreNeverTablebaseVerdicts() throws {
        XCTAssertNil(TablebaseVerdict(line: "info score cp 12 tbhits 33", turn: .white))
        XCTAssertNil(TablebaseVerdict(line: "score = +0.00", turn: .white))
        XCTAssertNil(TablebaseVerdict(line: "score = +0.35 (from Syzygy tablebases)", turn: .black))
        XCTAssertEqual(TablebaseVerdict(line: "score = draw (Cursed Loss) (from Syzygy tablebases)", turn: .black), .draw)
        XCTAssertEqual(TablebaseVerdict(line: "score = +0.01 (from Syzygy tablebases)", turn: .white), .draw)
        XCTAssertFalse(try request("4k3/8/8/8/8/8/8/4K2Q w - - 99 51", []).canProbe)
        XCTAssertFalse(try request("4k3/8/8/8/8/8/8/4K2R w K - 0 1", []).canProbe)
        XCTAssertFalse(try request("4k3/8/8/8/8/8/8/4K2R w K - 0 1", ["e1g1"]).canProbe)
        XCTAssertFalse(Syzygy.canProbe(try FENSerializer().position(from: "k7/1Q6/2K5/8/8/8/8/8 b - - 0 1")))
        XCTAssertEqual(PositionEvaluation.tablebase(.win(.white)).label, "White wins · Tablebase")
        XCTAssertEqual(PositionEvaluation.tablebase(.draw).label, "Draw · Tablebase")
    }

    func testFourAndFivePieceProbesAndUncoveredFallback() async throws {
        let service = ArasanEvaluator.shared
        // ...Rh1+ skewers the king and rook. Equal material is no guarantee of a draw.
        let skewer = try await service.evaluate(request("4k2r/8/8/8/8/8/R7/n3K3 w - - 0 1", ["a2a1"]))
        let four = try await service.evaluate(request("7r/8/4k3/8/8/2K5/R7/n7 w - - 0 1", ["a2a1"]))
        let five = try await service.evaluate(request("4k2r/8/8/8/8/8/P7/R3K3 w - - 0 1", ["a2a3"]))
        let other = try await service.evaluate(request("4k2b/8/8/8/8/8/P7/R3K3 w - - 0 1", ["a2a3"]))
        await service.unload()
        XCTAssertEqual(skewer, .tablebase(.win(.black)))
        XCTAssertEqual(four, .tablebase(.draw))
        guard case .tablebase = five else { return XCTFail("Expected rook and pawn vs rook: \(five)") }
        guard case .engine = other else { return XCTFail("Uncovered material was called exact") }
    }
}
