import ChessCore
import ChessUCI
import XCTest
@testable import PlayAndRecord

/// Deliberately ignores cancellation. Deliveries can outlive their position.
private actor DelayedEngine: Opponent, PositionEvaluator {
    private var moves: [CheckedContinuation<Move, Error>] = []
    private var scores: [CheckedContinuation<UCIWhiteScore, Error>] = []
    private(set) var ratings: [Int] = []
    var waiting: Int { moves.count }
    var scoring: Int { scores.count }

    func reply(to moves: [Move], rating: Int) async throws -> Move {
        ratings.append(rating)
        return try await withCheckedThrowingContinuation { self.moves.append($0) }
    }

    func evaluate(_ moves: [Move], turn: PieceColor) async throws -> UCIWhiteScore {
        try await withCheckedThrowingContinuation { scores.append($0) }
    }

    func deliver(_ uci: String) throws { moves.removeFirst().resume(returning: try Move(string: uci)) }
    func deliverScore(_ cp: Int) { scores.removeFirst().resume(returning: .centipawns(cp)) }
    func unload() {}
}

@MainActor
private final class Speaker: ReplySpeaking {
    var phrases: [String] = []
    func speak(_ phrase: String) { phrases.append(phrase) }
    func stop() {}
}

private actor TestWriter: GameWriting {
    var failPly: Int?
    func fail(at ply: Int) { failPly = ply }

    func write(_ candidate: GameSheet?, replacing revision: GameRevision?) throws {
        if let failPly, candidate?.ply == failPly {
            self.failPly = nil
            throw PlayError("Injected write failure")
        }
    }
}

@MainActor
final class ControllerTests: XCTestCase {
    private func until(_ condition: () async -> Bool) async throws {
        let limit = ContinuousClock.now + .seconds(5)
        while !(await condition()) {
            guard ContinuousClock.now < limit else { throw PlayError("Condition timed out.") }
            try await Task.sleep(for: .milliseconds(5))
        }
    }

    private func controller(
        _ engine: DelayedEngine, writer: TestWriter = TestWriter(), speaker: Speaker = Speaker()
    ) async -> PlayController {
        let store = GameStore(directory: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
        let model = PlayController(store: store, writer: writer, makeOpponent: { engine },
                                   makeEvaluator: { engine }, makeSpeaker: { speaker })
        await model.load()
        return model
    }

    func testDoubleSubmitLateReplyAndFailedSaveRetainSameSample() async throws {
        let engine = DelayedEngine()
        let writer = TestWriter()
        let speaker = Speaker()
        let app = await controller(engine, writer: writer, speaker: speaker)
        app.start(.white, settings: .init(speech: true))
        try await until { app.acceptsInput }
        app.submit(.san("e4"))
        app.submit(.san("d4"))
        try await until { await engine.waiting == 1 }
        XCTAssertEqual(app.sheet?.line.moveRecords.first?.san, "e4")
        app.submit(.takeBack)
        try await until { app.acceptsInput }
        app.submit(.settings(.init(rating: 1900, speech: true)))
        try await until { app.acceptsInput }
        app.submit(.san("d4"))
        try await until { await engine.waiting == 2 }
        try await engine.deliver("c7c5")
        await writer.fail(at: 2)
        try await engine.deliver("d7d5")
        try await until { app.failedSave }
        XCTAssertEqual(app.sheet?.ply, 1)
        XCTAssertTrue(speaker.phrases.isEmpty)
        app.retrySave()
        try await until { app.acceptsInput }
        XCTAssertEqual(app.sheet?.line.moveRecords.map(\.san), ["d4", "d5"])
        let ratings = await engine.ratings
        XCTAssertEqual(ratings, [1600, 1900])
        XCTAssertEqual(speaker.phrases, ["Pawn to D5"])
        app.repeatReply()
        XCTAssertEqual(speaker.phrases.count, 2)
        app.leave()
        try await until { !app.playing }
        app.resume()
        try await until { app.acceptsInput }
        XCTAssertEqual(speaker.phrases.count, 2)
        XCTAssertFalse(app.thinking)
    }

    func testBackgroundReviewAndLateEvaluation() async throws {
        let engine = DelayedEngine()
        let app = await controller(engine)
        app.start(.black, settings: .init(score: .onRequest))
        try await until { await engine.waiting == 1 }
        app.evaluate()
        try await until { await engine.scoring == 1 }
        app.submit(.settings(.init(score: .off)))
        try await until { !app.busy }
        await engine.deliverScore(42)
        XCTAssertTrue(app.thinking)
        app.review(0)
        try await engine.deliver("e2e4")
        app.review(nil)
        try await until { await engine.waiting == 1 }
        app.sceneActive(false)
        try await engine.deliver("c2c4")
        app.sceneActive(true)
        try await until { await engine.waiting == 1 }
        try await engine.deliver("d2d4")
        try await until { app.acceptsInput }
        XCTAssertEqual(app.sheet?.latestReply?.san, "d4")
        XCTAssertNil(app.score)
        app.submit(.settings(.init(score: .live)))
        try await until { await engine.scoring == 1 }
        await engine.deliverScore(-53)
        try await until { app.score != nil }
        XCTAssertEqual(app.score, "-0.53 · Black")
        app.submit(.san("d5"))
        XCTAssertNil(app.score)
        try await until { await engine.waiting == 1 }
        app.submit(.settings(.init(score: .off)))
        try await until { !app.busy }
        if await engine.scoring > 0 { await engine.deliverScore(15) }
        app.leave()
        try await engine.deliver("c2c4")
        try await until { !app.playing }
        XCTAssertEqual(app.sheet?.ply, 2)
    }

    func testRecorderWithoutServicesAndConfirmationBeforeLoss() async throws {
        let writer = TestWriter()
        let engine = DelayedEngine()
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let app = PlayController(store: GameStore(directory: dir), writer: writer,
                                 makeOpponent: { XCTFail(); return engine },
                                 makeEvaluator: { XCTFail(); return engine },
                                 makeSpeaker: { XCTFail(); return Speaker() })
        await app.load()
        app.start(.record, settings: .init())
        try await until { app.acceptsInput }
        await writer.fail(at: 1)
        app.input.replaceAnswer(with: "e4")
        app.submit(.san(app.input.answer))
        try await until { app.failedSave }
        XCTAssertEqual(app.sheet?.ply, 0)
        XCTAssertEqual(app.input.answer, "e4")
        app.discard()
        app.submit(.san("e4"))
        try await until { app.acceptsInput }
        app.submit(.board(try Move(string: "e7e5")))
        try await until { app.acceptsInput }
        app.submit(.undo)
        try await until { app.acceptsInput }
        app.submit(.san("c5"))
        XCTAssertTrue(app.replacing)
        app.confirmChange(false)
        XCTAssertEqual(app.sheet?.forward.count, 1)
        app.submit(.redo)
        try await until { app.acceptsInput }
        app.review(1)
        app.submit(.replace(after: 1, san: "c5"))
        XCTAssertTrue(app.replacing)
        app.confirmChange(true)
        try await until { app.acceptsInput }
        XCTAssertEqual(app.sheet?.line.moveRecords.last?.san, "c5")
        app.evaluate()
        app.repeatReply()
        app.abandon()
        app.confirmChange(true)
        try await until { !app.playing }
        XCTAssertNil(app.sheet)
    }
}
