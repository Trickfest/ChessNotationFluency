import ChessCore
@testable import ChessNotationFluencyCore

enum CoreTestSupport {
    static let openingPGN = """
    [Event "Core Test"]
    [Result "*"]

    1. e4 e5 2. Nf3 Nc6 3. Bc4 Nf6 4. d3 Be7 5. O-O O-O
    6. Re1 d6 7. c3 Na5 8. Bb5 c6 9. Ba4 b5 10. Bc2 Qc7 *
    """

    static func trainingGame() throws -> TrainingGame {
        try TrainingGame(
            identifier: "core-test-game",
            pgnGame: PGNSerializer().game(from: openingPGN)
        )
    }

    static func configuration(
        direction: TrainingDirection = .boardToSAN,
        perspective: TrainingPerspective = .white,
        answerMethod: TrainingAnswerMethod = .typed,
        phase: TrainingPhase = .opening,
        moveCount: TrainingMoveCount = .three
    ) -> TrainingSessionConfiguration {
        TrainingSessionConfiguration(
            direction: direction,
            perspective: perspective,
            answerMethod: answerMethod,
            phase: phase,
            moveCount: moveCount
        )
    }

    static func configuration(
        mode: TrainingMode,
        perspective: TrainingPerspective = .white,
        answerMethod: TrainingAnswerMethod = .typed,
        phase: TrainingPhase = .opening,
        length: TrainingSessionLength = .rounds(.three)
    ) -> TrainingSessionConfiguration {
        TrainingSessionConfiguration(
            mode: mode,
            perspective: perspective,
            answerMethod: answerMethod,
            phase: phase,
            length: length
        )
    }

    static func position(_ fen: String) throws -> Position {
        try FENSerializer().position(from: fen)
    }

    static func move(_ coordinate: String) throws -> Move {
        try Move(string: coordinate)
    }
}
