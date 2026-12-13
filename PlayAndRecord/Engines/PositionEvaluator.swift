import ArasanEmbedded
import ChessCore
import ChessUCI
import CryptoKit
import Foundation
import Synchronization

/// Live and on-demand analysis use the same position, but different budgets.
/// Supplying the complete line preserves repetition information during search.
nonisolated struct EvaluationRequest: Sendable {
    let position: Position
    let line: GameTimeline
    let mode: ScoreMode

    init(_ game: GameSheet, mode: ScoreMode? = nil) {
        self.position = game.position
        self.line = game.line
        self.mode = mode ?? game.settings.score
    }

    init(line: GameTimeline, mode: ScoreMode) throws {
        self.position = try line.position(atPly: line.moveCount)
        self.line = line
        self.mode = mode
    }

    var milliseconds: Int? {
        switch mode {
        case .off: nil
        case .onRequest: 3_000
        case .live: 1_000
        }
    }

    // Arasan 1.8 ignores the clock in a bare FEN. Replay from the start, or
    // rebase an exceptionally long game before its last capture/pawn move to
    // leave headroom in the engine's fixed-size repetition buffer.
    func positionCommand() throws -> UCICommand {
        let start = line.moveCount > 512 ? max(0, line.moveCount - position.counter.halfMoves - 1) : 0
        let base = try line.position(atPly: start)
        let source: UCIPosition = base == .standard ? .startpos : .fen(FENSerializer().fen(from: base))
        return .position(source, moves: Array(line.moves.dropFirst(start)))
    }

    var canProbe: Bool {
        guard Syzygy.canProbe(position) else { return false }
        let quiet = position.counter.halfMoves
        // A capture/pawn move resets any clock inherited from a custom FEN.
        // Castling resets Arasan's internal counter but not the FIDE counter.
        guard quiet < line.moveCount || line.initialPosition == .standard else { return false }
        return !line.moveRecords.suffix(quiet).contains { $0.san.hasPrefix("O-O") }
    }
}

nonisolated enum PositionEvaluation: Equatable, Sendable {
    case engine(UCIWhiteScore)
    case tablebase(TablebaseVerdict)

    var label: String {
        switch self {
        case .engine(let score): score.label
        case .tablebase(let verdict): verdict.label
        }
    }
}

nonisolated protocol PositionEvaluator: Sendable {
    func evaluate(_ request: EvaluationRequest) async throws -> PositionEvaluation
    func unload() async
}

nonisolated extension UCIWhiteScore {
    static func exactScore(_ info: UCIInfoLine, turn: PieceColor) -> Self? {
        guard (info.multipv ?? 1) == 1, info.scoreBound == .exact else { return nil }
        return info.whiteRelativeScore(sideToMove: turn)
    }

    var label: String {
        switch self {
        case .centipawns(let cp):
            if cp == 0 { return "0.00 · Equal" }
            return String(format: "%+.2f", Double(cp) / 100) + (cp > 0 ? " · White" : " · Black")
        case .mate(let moves, let side):
            return (side == .white ? "White" : "Black") + " mates in \(moves)"
        }
    }
}

/// One owner per process. Only the dedicated serial queue touches the wrapper,
/// including shutdown, which can block. Callbacks arrive on ArasanEngine's own queue.
nonisolated final class ArasanEvaluator: PositionEvaluator, @unchecked Sendable {
    static let shared = ArasanEvaluator()
    static let filename = "arasanv11-20261205.nnue"
    private let queue = DispatchQueue(label: "PlayAndRecord.Arasan", qos: .utility)
    private var engine: SearchSession?
    private init() {}

    func evaluate(_ request: EvaluationRequest) async throws -> PositionEvaluation {
        guard let milliseconds = request.milliseconds else { throw CancellationError() }
        let cancelled = Mutex(false)
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                queue.async { [self] in
                    let isCancelled = { cancelled.withLock { $0 } }
                    do {
                        guard !isCancelled() else { throw CancellationError() }
                        if engine == nil {
                            guard let package = Bundle.main.url(forResource: "ArasanEmbedded_ArasanEmbedded", withExtension: "bundle"),
                                  let url = Bundle(url: package)?.url(forResource: Self.filename, withExtension: nil)
                            else { throw PlayError("The Arasan network is missing from the app.") }
                            try Self.verify(url)
                            guard !isCancelled() else { throw CancellationError() }
                            engine = try SearchSession(url: url)
                        }
                        guard let engine, !isCancelled() else { throw CancellationError() }
                        let score = try engine.search(request, milliseconds: milliseconds, isCancelled: isCancelled)
                        continuation.resume(returning: score)
                    } catch {
                        // A cancellation has already drained through bestmove. All
                        // other errors, including timeout, retire the entire session.
                        if !(error is CancellationError) { engine = nil }
                        continuation.resume(throwing: error)
                    }
                }
            }
        } onCancel: {
            cancelled.withLock { $0 = true }
        }
    }

    func unload() async {
        await withCheckedContinuation { continuation in
            queue.async { [self] in
                engine = nil
                continuation.resume()
            }
        }
    }

    static func verify(_ url: URL) throws {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var hash = SHA256()
        var count = 0
        while let bytes = try handle.read(upToCount: 1 << 20), !bytes.isEmpty {
            hash.update(data: bytes)
            count += bytes.count
        }
        let digest = hash.finalize().map { String(format: "%02x", $0) }.joined()
        guard count == 35_217_152,
              digest == "8c0299586f84a3366cbc7e1dd302fcc4faa9f3b238cee3aa5651f6e25400c635"
        else { throw PlayError("The bundled Arasan network failed verification.") }
    }
}

private nonisolated final class SearchSession {
    private let wrapper: ArasanEngine
    private let lines = Lines()
    private let tablebases = Syzygy.bundledDirectory

    init(url: URL) throws {
        let settings = ArasanEngine.Configuration(
            nnueURL: url, useOpeningBook: false,
            useTablebases: tablebases != nil, tablebaseDirectoryURL: tablebases,
            tablebaseProbeDepth: 4, syzygyUses50MoveRule: true
        )
        wrapper = ArasanEngine(configuration: settings) { [lines] line in lines.push(line) }
        // The wrapper sends uci, configures its resources and requests readyok.
        // It enforces a single search thread and rejects changes to Threads.
        try wrapper.start()
        try readUntil { $0 == .readyOK }
        send(.setOption(name: "UCI_LimitStrength", value: false))
        send(.setOption(name: "Hash", value: 16))
        send(.setOption(name: "MultiPV", value: 1))
        send(.isReady)
        try readUntil { $0 == .readyOK }
    }

    deinit { wrapper.stop() }

    private func send(_ command: UCICommand) {
        wrapper.sendCommand(command.string)
    }

    func search(_ request: EvaluationRequest, milliseconds: Int,
                isCancelled: () -> Bool) throws -> PositionEvaluation {
        let position = try request.positionCommand()
        if tablebases != nil, request.canProbe {
            let verdict = try probe(position, turn: request.position.state.turn)
            guard !isCancelled() else { throw CancellationError() }
            if let verdict { return .tablebase(verdict) }
        }
        send(position)
        send(.go(.moveTime(milliseconds: milliseconds)))
        var score: UCIWhiteScore?
        var stopping = false
        try readUntil(poll: {
            if isCancelled(), !stopping {
                stopping = true
                send(.stop)
            }
        }) { line in
            if case .bestMove = line { return true }
            if case .info(let info) = line,
               let exact = UCIWhiteScore.exactScore(info, turn: request.position.state.turn) {
                score = exact
            }
            return false
        }
        guard !isCancelled() else { throw CancellationError() }
        guard let score else { throw PlayError("No exact score. Evaluate again to retry.") }
        return .engine(score)
    }

    /// Arasan's diagnostic eval command probes the root with the halfmove
    /// counter, then flips its internal board. Every search/probe must set a
    /// fresh position; never continue from the diagnostic board.
    private func probe(_ position: UCICommand, turn: PieceColor) throws -> TablebaseVerdict? {
        send(position)
        wrapper.sendCommand("eval")
        send(.isReady)
        var verdict: TablebaseVerdict?
        try readUntil(inspect: { line in
            if let result = TablebaseVerdict(line: line, turn: turn) {
                verdict = result
            }
        }) { $0 == .readyOK }
        return verdict
    }

    /// Always consume to a protocol boundary, including after stop. Never play
    /// or expose the bestmove; only the last exact main-line score escapes.
    private func readUntil(poll: () -> Void = {}, inspect: (String) -> Void = { _ in },
                           _ accept: (UCIParsedLine) -> Bool) throws {
        let deadline = DispatchTime.now() + .seconds(12)
        let parser = UCIParser()
        while DispatchTime.now() < deadline {
            // An engine may be silent between depths. Don't wait for more
            // output to stop an evaluation the player no longer needs.
            poll()
            guard let line = lines.next(until: .now() + .milliseconds(40)) else { continue }
            if line.hasPrefix("info string ArasanEmbedded error") {
                throw PlayError("Arasan could not start with the bundled network.")
            }
            inspect(line)
            if accept(parser.parse(line)) { return }
        }
        throw PlayError("Arasan timed out. You can keep playing.")
    }

    private final class Lines: Sendable {
        private let available = DispatchSemaphore(value: 0)
        private let buffer = Mutex<[String]>([])

        func push(_ line: String) {
            buffer.withLock { $0.append(line) }
            available.signal()
        }

        func next(until deadline: DispatchTime) -> String? {
            guard DispatchTime.now() < deadline, available.wait(timeout: deadline) == .success else { return nil }
            return buffer.withLock { $0.removeFirst() }
        }
    }
}
