#if os(macOS)
import ChessCore
import XCTest
@testable import PlayAndRecord

/// Replay identical, synthetic positions. Samples are checked for legality,
/// not fed back into the next position. This is not a phone energy benchmark.
final class MeasurementTests: XCTestCase {
    private let script = """
    e4 e5 Nf3 Nc6 Bb5 a6 Ba4 Nf6 O-O Be7 Re1 b5 Bb3 d6 c3 O-O
    h3 Nb8 d4 Nbd7 c4 c6 Nc3 Bb7 a3 Re8 Ba2 Bf8 b4 h6 Bb2 exd4
    """

    func testRecorderBaseline() async throws { try await replay(play: false, live: false) }
    func testOtter() async throws { try await replay(play: true, live: false) }
    func testCombined() async throws { try await replay(play: true, live: true) }

    private func replay(play: Bool, live: Bool) async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = GameStore(directory: dir)
        let otter = play ? OtterOpponent() : nil
        let evaluator = live ? ArasanEvaluator.shared : nil
        let moves = script.split(whereSeparator: \.isWhitespace)
        let name = live ? "Combined" : play ? "Otter" : "Recorder"
        var readings = LabMetrics()
        var revision: GameRevision?
        var report = ["\(name) at start: \(LabMetrics.footprint)"]
        for cycle in 1...10 {
            var game = try GameSheet(mode: .record)
            try await store.write(game, replacing: revision)
            for token in moves.prefix(cycle == 1 ? moves.count : 1) {
                let next = try game.applying(.san(String(token)))
                let writeStart = ContinuousClock.now
                try await store.write(next, replacing: game.revision)
                readings.saved(since: writeStart)
                game = next
                if let otter {
                    let start = ContinuousClock.now
                    async let value = evaluator?.evaluate(EvaluationRequest(next, mode: .live))
                    let sample = try await otter.reply(to: next.line.moves, settings: .init())
                    readings.reply(since: start)
                    XCTAssertTrue(try next.line.game(atPly: next.ply).legalMoves.contains(sample))
                    if try await value != nil { readings.score(since: start) }
                }
            }
            revision = game.revision
            if cycle == 1 { report.append(readings.report) }
            await otter?.unload()
            await evaluator?.unload()
            readings.exited()
            report.append("After \(cycle) exits: \(LabMetrics.footprint)")
        }
        let measurement = XCTAttachment(string: report.joined(separator: "\n"))
        measurement.name = name
        measurement.lifetime = .keepAlways
        add(measurement)
    }
}
#endif
