import ChessCore
import XCTest
@testable import PlayAndRecord

@MainActor
final class OfflinePlayTests: XCTestCase {
    private final class Speaker: ReplySpeaking {
        var spoken: [String] = []
        func speak(_ phrase: String) { spoken.append(phrase) }
        func stop() {}
    }

    /// Real engine moves are sampled. Test legality and one committed response,
    /// not a prescribed sequence. End by resignation if play is still ongoing.
    func testPlayThroughResultWithRealEngines() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = GameStore(directory: dir)
        let speech = Speaker()
        let app = PlayController(store: store, makeSpeaker: { speech })
        func settled() async throws {
            let deadline = ContinuousClock.now + .seconds(35)
            while app.busy || app.thinking || app.evaluating {
                if let issue = app.error { throw PlayError(issue) }
                guard ContinuousClock.now < deadline else { throw PlayError("Timed out") }
                try await Task.sleep(for: .milliseconds(10))
            }
            if let issue = app.opponentError ?? app.scoreError ?? app.error { throw PlayError(issue) }
        }

        await app.load()
        var settings = GameSettings(speech: true)
        app.start(.black, settings: settings)
        try await settled()
        XCTAssertEqual(app.sheet?.ply, 1)
        XCTAssertEqual(speech.spoken.count, 1)
        app.repeatReply()
        XCTAssertEqual(speech.spoken.first, speech.spoken.last)
        XCTAssertEqual(speech.spoken.count, 2)
        XCTAssertNil(app.score)
        app.review(0)
        XCTAssertFalse(app.acceptsInput)
        app.review(nil)
        settings.otter.rating = 2000
        settings.otter.matchRating = false
        settings.otter.opponentRating = 1100
        settings.otter.variety = .predictable
        settings.score = .onRequest
        app.submit(.settings(settings))
        try await settled()
        XCTAssertNil(app.score)
        app.evaluate()
        try await settled()
        XCTAssertNotNil(app.score)
        settings.score = .live
        app.submit(.settings(settings))
        try await settled()
        for _ in 0..<6 {
            let sheet = try XCTUnwrap(app.sheet)
            if sheet.finished { break }
            XCTAssertTrue(app.acceptsInput)
            XCTAssertNotNil(app.score)
            let game = try sheet.line.game(atPly: sheet.ply)
            let human = try XCTUnwrap(game.legalMoves.sorted { $0.description < $1.description }.first)
            app.submit(.san(SANSerializer().san(for: human, in: game)))
            try await settled()
            let next = try XCTUnwrap(app.sheet)
            if !next.finished {
                XCTAssertEqual(next.ply, sheet.ply + 2)
                XCTAssertEqual(next.turn, .black)
            }
        }
        if app.sheet?.finished == false {
            app.submit(.result(.resignation))
            app.confirmChange(true)
            try await settled()
        }
        guard case .saved(let saved) = try await store.read() else { return XCTFail() }
        XCTAssertTrue(saved.finished)
        XCTAssertNil(app.score)
        XCTAssertEqual(saved.line.moves, app.sheet?.line.moves)
        let pgn = try saved.pgn()
        XCTAssertEqual(try ImportedGameImporter().prepare(pgnText: pgn).games.count, 1)
        print("LAB game \(saved.ply) plies. \(app.metrics.report)")
        app.leave()
    }
}
