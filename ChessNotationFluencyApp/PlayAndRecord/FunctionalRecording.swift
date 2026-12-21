#if DEBUG
import ChessCore

extension GameStore {
    /// Prepopulate only the empty store of a functional UI test. Use ordinary
    /// SAN validation and the normal on-disk format, never a design preview.
    func prepareTestRecording(_ moves: String, draw: Bool, board: Bool) throws {
        guard case .empty = try read() else { return }
        let initial = try GameSheet(mode: .record, settings: GameSettings(boardEntry: board))
        let game = Game()
        for token in moves.split(whereSeparator: \.isWhitespace) {
            let move = try initial.settings.style.resolve(String(token), in: game)
            try game.applyLegal(move: move)
        }
        var snapshot = initial.snapshot
        snapshot.moves = game.moveHistory.map { $0.description.lowercased() }
        let played = try GameSheet(restoring: snapshot)
        try write(played, replacing: nil)
        if draw {
            try write(played.applying(.result(.agreement)), replacing: played.revision)
        }
    }
}
#endif
