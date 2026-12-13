#if DEBUG
import ChessCore

extension DesignScenario {
    /// Use real validated positions, but never request an engine reply in a fixture.
    var previewGame: GameSheet? {
        guard self == .otterSheet || self == .gameRecorder || self == .recordedResult else {
            return nil
        }
        do {
            var game = try GameSheet(mode: self == .otterSheet ? .white : .record)
            for (white, black, move) in [
                ("e4", "e5", "e7e5"), ("Nf3", "Nc6", "b8c6"),
                ("Bb5", "a6", "a7a6"), ("Ba4", "Nf6", "g8f6")
            ] {
                game = try game.applying(.san(white))
                game = try game.applying(game.needsReply ? .opponent(Move(string: move)) : .san(black))
            }
            return self == .recordedResult ? try game.applying(.result(.agreement)) : game
        } catch {
            assertionFailure("Invalid scoresheet fixture: \(error)")
            return nil
        }
    }
}
#endif
