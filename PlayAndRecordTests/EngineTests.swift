import ChessCore
import ChessUCI
import OtterEmbedded
import XCTest
@testable import PlayAndRecord

final class EngineTests: XCTestCase {
    func testOtterConditionsOnBothPlayersRegardlessOfColor() throws {
        let defaults = OtterOpponent.request(for: [], settings: .init())
        XCTAssertEqual(defaults.activeRating, .r1600)
        XCTAssertEqual(defaults.opponentRating, .r1600)
        let settings = OtterSettings(rating: 1400, matchRating: false, customRating: 1000)
        let line = try [Move(string: "e2e4"), Move(string: "e7e5")]
        for ply in 0...2 {
            let request = OtterOpponent.request(for: Array(line.prefix(ply)), settings: settings)
            XCTAssertEqual(request.activeRating, .r1400)
            XCTAssertEqual(request.opponentRating, .below1100)
            XCTAssertTrue(request.useHistory)
            XCTAssertEqual(request.moves, Array(["e2e4", "e7e5"].prefix(ply)))
            XCTAssertEqual(request.clock, .rapid)
        }
        XCTAssertEqual(OtterSettings.Variety.predictable.temperature, 0.8)
        XCTAssertEqual(OtterSettings.Variety.normal.temperature, 1)
        XCTAssertEqual(OtterSettings.Variety.varied.temperature, 1.2)
    }

    func testMoveVarietyChangesWeightsWithoutChangingLegalMoves() async throws {
        // Compare one real prediction, not a random sample of replies.
        let engine = OtterEngine()
        let prediction = try await engine.predict(OtterOpponent.request(for: [], settings: .init()))
        await engine.unload()
        let normal = try prediction.distribution(temperature: OtterSettings.Variety.normal.temperature)
        let predictable = try prediction.distribution(temperature: OtterSettings.Variety.predictable.temperature)
        let varied = try prediction.distribution(temperature: OtterSettings.Variety.varied.temperature)
        XCTAssertEqual(normal, prediction.moves)
        XCTAssertEqual(normal.count, Game().legalMoves.count)
        XCTAssertEqual(predictable.map(\.uci), normal.map(\.uci))
        XCTAssertEqual(varied.map(\.uci), normal.map(\.uci))
        let first = try XCTUnwrap(normal.first).probability
        XCTAssertGreaterThan(try XCTUnwrap(predictable.first).probability, first)
        XCTAssertLessThan(try XCTUnwrap(varied.first).probability, first)
    }

    func testMissingOrCorruptResources() async throws {
        let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        for contents in [nil, Data("wrong model".utf8)] {
            try contents?.write(to: file)
            XCTAssertThrowsError(try ArasanEvaluator.verify(file))
            let otter = OtterOpponent(url: file)
            do {
                _ = try await otter.reply(to: [], settings: .init())
                XCTFail("Accepted invalid model")
            } catch { XCTAssertFalse(error is CancellationError) }
            await otter.unload()
        }
    }

    func testEvaluationIsOptInAndBudgetsMatchTheChosenMode() throws {
        XCTAssertNil(EvaluationRequest(try GameSheet(mode: .white)).milliseconds)
        XCTAssertEqual(try EvaluationRequest(line: GameTimeline(), mode: .live).milliseconds, 1_000)
        XCTAssertEqual(try EvaluationRequest(line: GameTimeline(), mode: .onRequest).milliseconds, 3_000)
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
        let evaluator = ArasanEvaluator.shared
        let otter = OtterOpponent()
        do {
            let start = ContinuousClock.now
            let white = try await otter.reply(to: [], settings: .init())
            print("LAB Otter cold \(start.duration(to: .now))")
            XCTAssertTrue(Game().legalMoves.contains(white))
            await otter.unload()
            let evaluationStart = ContinuousClock.now
            let request = try EvaluationRequest(moves: [white], mode: .live)
            let first = try await evaluator.evaluate(request)
            print("LAB Arasan cold \(evaluationStart.duration(to: .now)): \(first.label)")
            let interrupted = Task { try await evaluator.evaluate(try .init(line: GameTimeline(), mode: .onRequest)) }
            try await Task.sleep(for: .milliseconds(40))
            let cancelledAt = ContinuousClock.now
            interrupted.cancel()
            do {
                _ = try await interrupted.value
                XCTFail("Cancelled search returned a stale result")
            } catch is CancellationError {}
            XCTAssertLessThan(cancelledAt.duration(to: .now), .seconds(2))
            async let score = evaluator.evaluate(request)
            async let reply = otter.reply(to: [white], settings: .init(rating: 2000, variety: .varied))
            let (black, _) = try await (reply, score)
            let legal = try Game.replay(initialPosition: .standard, moves: [white]).legalMoves
            XCTAssertTrue(legal.contains(black))
            let mateLine = try ["f2f3", "e7e5", "g2g4"].map(Move.init(string:))
            let mate = try await evaluator.evaluate(try EvaluationRequest(moves: mateLine, mode: .live))
            XCTAssertEqual(mate, .engine(.mate(moves: 1, side: .black)))
        } catch {
            await evaluator.unload()
            await otter.unload()
            throw error
        }
        await evaluator.unload()
        await otter.unload()
    }
}

private extension EvaluationRequest {
    init(moves: [Move], mode: ScoreMode) throws {
        try self.init(line: GameTimeline(moves: moves), mode: mode)
    }
}
