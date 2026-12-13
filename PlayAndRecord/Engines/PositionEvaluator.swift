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
    let moves: [Move]?
    let mode: ScoreMode

    init(_ game: GameSheet, mode: ScoreMode? = nil) {
        self.init(position: game.position, moves: game.line.moves, mode: mode ?? game.settings.score)
    }

    init(position: Position, moves: [Move]? = nil, mode: ScoreMode) {
        self.position = position
        self.moves = moves
        self.mode = mode
    }

    var milliseconds: Int? {
        switch mode {
        case .off: nil
        case .onRequest: 3_000
        case .live: 1_000
        }
    }

    var positionCommand: UCICommand {
        if let moves { return .position(.startpos, moves: moves) }
        return .position(.fen(FENSerializer().fen(from: position)))
    }
}

nonisolated enum PositionEvaluation: Equatable, Sendable {
    case engine(UCIWhiteScore)

    var label: String {
        switch self {
        case .engine(let score): score.label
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

    init(url: URL) throws {
        let settings = ArasanEngine.Configuration(nnueURL: url, useOpeningBook: false)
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
        send(request.positionCommand)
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

    /// Always consume to a protocol boundary, including after stop. Never play
    /// or expose the bestmove; only the last exact main-line score escapes.
    private func readUntil(poll: () -> Void = {}, _ accept: (UCIParsedLine) -> Bool) throws {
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
