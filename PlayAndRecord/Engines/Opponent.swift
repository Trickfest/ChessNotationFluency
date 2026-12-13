import ChessCore
import Foundation
import OtterEmbedded

nonisolated protocol Opponent: Sendable {
    func reply(to moves: [Move], settings: OtterSettings) async throws -> Move
    func unload() async
}

nonisolated struct PlayError: LocalizedError, Sendable {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

/// The package verifies its signed-bundle model on first use. Supplying a URL
/// is only necessary when exercising missing or damaged assets in tests.
nonisolated struct OtterOpponent: Opponent {
    private let engine: OtterEngine

    init(url: URL? = nil) {
        engine = url.map { OtterEngine(modelURL: $0) } ?? OtterEngine()
    }

    static func request(for moves: [Move], settings: OtterSettings) -> OtterRequest {
        // The active player is always Otter, regardless of board orientation.
        // The network needs time context; games themselves remain untimed.
        OtterRequest(
            moves: moves.map { $0.description.lowercased() },
            activeRating: OtterRating(elo: settings.rating),
            opponentRating: OtterRating(elo: settings.opponentRating),
            useHistory: true, clock: .rapid
        )
    }

    func reply(to moves: [Move], settings: OtterSettings) async throws -> Move {
        try Task.checkCancellation()
        let prediction = try await engine.predict(Self.request(for: moves, settings: settings))
        try Task.checkCancellation()
        let selection = try prediction.sample(temperature: settings.variety.temperature)
        return try Move(string: selection.uci)
    }

    func unload() async {
        await engine.unload()
    }
}
