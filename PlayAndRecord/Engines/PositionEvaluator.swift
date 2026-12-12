import ChessCore
import ChessUCI
import CryptoKit
import Foundation
import SFEngine
import Synchronization

nonisolated protocol PositionEvaluator: Sendable {
    func evaluate(_ moves: [Move], turn: PieceColor) async throws -> UCIWhiteScore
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
/// including shutdown, which can block. Callbacks arrive on SFEngine's own queue.
nonisolated final class StockfishEvaluator: PositionEvaluator, @unchecked Sendable {
    static let shared = StockfishEvaluator()
    static let filename = "nn-6abd563d6cfa.nnue"
    private let queue = DispatchQueue(label: "PlayAndRecord.Stockfish", qos: .utility)
    private var engine: SearchSession?
    private init() {}

    func evaluate(_ moves: [Move], turn: PieceColor) async throws -> UCIWhiteScore {
        let cancelled = Mutex(false)
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                queue.async { [self] in
                    let isCancelled = { cancelled.withLock { $0 } }
                    do {
                        guard !isCancelled() else { throw CancellationError() }
                        if engine == nil {
                            guard let url = Bundle.main.url(forResource: Self.filename, withExtension: nil)
                            else { throw PlayError("The Stockfish network is missing from the app.") }
                            try Self.verify(url)
                            guard !isCancelled() else { throw CancellationError() }
                            engine = try SearchSession(url: url)
                        }
                        guard let engine, !isCancelled() else { throw CancellationError() }
                        let score = try engine.search(moves: moves, turn: turn, isCancelled: isCancelled)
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
        guard count == 138_360_528,
              digest == "6abd563d6cfaffd0d648c21bfd0417a90984907ea824c45cf21da6d211a708df"
        else { throw PlayError("The bundled Stockfish network failed verification.") }
    }
}

private nonisolated final class SearchSession {
    private let wrapper: SFEngine
    private let lines = Lines()

    init(url: URL) throws {
        wrapper = SFEngine(networkFileURL: url) { [lines] line in lines.push(line) }
        wrapper.start()
        send(.uci)
        try readUntil { $0 == .uciOK }
        send(.setOption(name: "Threads", value: 1))
        send(.setOption(name: "Hash", value: 16))
        send(.setOption(name: "MultiPV", value: 1))
        send(.isReady)
        try readUntil { $0 == .readyOK }
    }

    deinit { wrapper.stop() }

    private func send(_ command: UCICommand) {
        wrapper.sendCommand(command.string)
    }

    func search(moves: [Move], turn: PieceColor, isCancelled: () -> Bool) throws -> UCIWhiteScore {
        send(.position(.startpos, moves: moves))
        send(.go(.moveTime(milliseconds: 250)))
        var score: UCIWhiteScore?
        var stopping = false
        try readUntil { line in
            if case .bestMove = line { return true }
            if isCancelled(), !stopping {
                stopping = true
                send(.stop)
            }
            if case .info(let info) = line, let exact = UCIWhiteScore.exactScore(info, turn: turn) {
                score = exact
            }
            return false
        }
        guard !isCancelled() else { throw CancellationError() }
        guard let score else { throw PlayError("No exact score. Evaluate again to retry.") }
        return score
    }

    /// Always consume to a protocol boundary, including after stop. Never play
    /// or expose the bestmove; only the last exact main-line score escapes.
    private func readUntil(_ accept: (UCIParsedLine) -> Bool) throws {
        let deadline = DispatchTime.now() + .seconds(12)
        let parser = UCIParser()
        while let line = lines.next(until: deadline) {
            if line.hasPrefix("info string StockfishEmbedded error") {
                throw PlayError("Stockfish could not start with the bundled network.")
            }
            if accept(parser.parse(line)) { return }
        }
        throw PlayError("Stockfish timed out. You can keep playing.")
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
