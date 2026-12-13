import ChessCore
import Foundation
import MaiaEmbedded

nonisolated protocol Opponent: Sendable {
    func reply(to moves: [Move], settings: MaiaSettings) async throws -> Move
    func unload() async
}

nonisolated struct PlayError: LocalizedError, Sendable {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

/// The model is part of the signed app, never fetched or replaced at runtime.
/// MaiaSession serializes native work and verifies size, SHA-256 and tensor names.
nonisolated struct MaiaOpponent: Opponent {
    static let filename = "maia3-79m.onnx"
    private let session: MaiaSession

    init(url: URL = (Bundle.main.resourceURL ?? Bundle.main.bundleURL).appending(path: filename)) {
        session = MaiaSession(configuration: .init(modelURL: url))
    }

    static func request(for moves: [Move], settings: MaiaSettings) -> MaiaRequest {
        MaiaRequest(
            initialFEN: "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
            moves: moves.map { $0.description.lowercased() },
            useHistory: true, selfRating: settings.rating, opponentRating: settings.opponentRating
        )
    }

    func reply(to moves: [Move], settings: MaiaSettings) async throws -> Move {
        let request = Self.request(for: moves, settings: settings)
        let options = MaiaSamplingOptions(temperature: settings.variety.temperature)
        try await session.prepare()
        try Task.checkCancellation()
        let selection = try await session.selectMove(request, options: options)
        try Task.checkCancellation()
        guard let coordinate = selection.move else {
            throw PlayError("Maia did not return a move. Retry or take back your move.")
        }
        return try Move(string: coordinate)
    }

    func unload() async {
        await session.unload()
    }
}
