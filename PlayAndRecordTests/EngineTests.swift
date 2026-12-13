import ChessCore
import ChessUCI
import XCTest
@testable import PlayAndRecord

final class EngineTests: XCTestCase {
    func testMaiaConditionsOnBothPlayersRegardlessOfColor() throws {
        let defaults = MaiaOpponent.request(for: [], settings: .init())
        XCTAssertEqual(defaults.selfRating, 1600)
        XCTAssertEqual(defaults.opponentRating, 1600)
        let settings = MaiaSettings(rating: 1400, matchRating: false, customRating: 1000)
        let line = try [Move(string: "e2e4"), Move(string: "e7e5")]
        for ply in 0...2 {
            let request = MaiaOpponent.request(for: Array(line.prefix(ply)), settings: settings)
            XCTAssertEqual(request.selfRating, 1400)
            XCTAssertEqual(request.opponentRating, 1000)
            XCTAssertTrue(request.useHistory)
            XCTAssertEqual(request.moves, Array(["e2e4", "e7e5"].prefix(ply)))
            try request.validate()
        }
        XCTAssertEqual(MaiaSettings.Variety.predictable.temperature, 0.8)
        XCTAssertEqual(MaiaSettings.Variety.normal.temperature, 1)
        XCTAssertEqual(MaiaSettings.Variety.varied.temperature, 1.2)
    }

    func testMissingOrCorruptResources() async throws {
        let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        for contents in [nil, Data("wrong model".utf8)] {
            try contents?.write(to: file)
            XCTAssertThrowsError(try StockfishEvaluator.verify(file))
            let maia = MaiaOpponent(url: file)
            do {
                _ = try await maia.reply(to: [], settings: .init())
                XCTFail("Accepted invalid model")
            } catch { XCTAssertFalse(error is CancellationError) }
            await maia.unload()
        }
    }

    func testOnlyExactWhiteRelativeMainScores() throws {
        func score(_ line: String) -> UCIWhiteScore? {
            guard case .info(let info) = UCIParser().parse("info depth 14 " + line) else { return nil }
            return .exactScore(info, turn: .black)
        }
        XCTAssertEqual(score("score cp 31"), .centipawns(-31))
        XCTAssertEqual(score("score mate -3"), .mate(moves: 3, side: .white))
        XCTAssertNil(score("multipv 2 score cp 30"))
        XCTAssertNil(score("score cp 301 lowerbound"))
        XCTAssertNil(score("score cp -100 upperbound"))
    }

    func testBundledEnginesSeparatelyAndTogether() async throws {
        let evaluator = StockfishEvaluator.shared
        let maia = MaiaOpponent()
        do {
            let start = ContinuousClock.now
            let white = try await maia.reply(to: [], settings: .init())
            print("LAB Maia cold \(start.duration(to: .now))")
            XCTAssertTrue(Game().legalMoves.contains(white))
            await maia.unload()
            let sfStart = ContinuousClock.now
            let first = try await evaluator.evaluate([white], turn: .black)
            print("LAB Stockfish cold \(sfStart.duration(to: .now)): \(first.label)")
            let interrupted = Task { try await evaluator.evaluate([], turn: .white) }
            try await Task.sleep(for: .milliseconds(40))
            interrupted.cancel()
            async let score = evaluator.evaluate([white], turn: .black)
            async let reply = maia.reply(to: [white], settings: .init(rating: 2100, variety: .varied))
            let (black, _) = try await (reply, score)
            _ = await interrupted.result
            let legal = try Game.replay(initialPosition: .standard, moves: [white]).legalMoves
            XCTAssertTrue(legal.contains(black))
            let mateLine = try ["f2f3", "e7e5", "g2g4"].map(Move.init(string:))
            let mate = try await evaluator.evaluate(mateLine, turn: .black)
            XCTAssertEqual(mate, .mate(moves: 1, side: .black))
        } catch {
            await evaluator.unload()
            await maia.unload()
            throw error
        }
        await evaluator.unload()
        await maia.unload()
    }
}
