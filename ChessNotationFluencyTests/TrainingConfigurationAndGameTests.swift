import ChessCore
import XCTest
@testable import ChessNotationFluencyCore

final class TrainingConfigurationAndGameTests: XCTestCase {
    func testConfigurationEnumsHaveStableCodableValuesAndSupportedCounts() throws {
        XCTAssertEqual(TrainingDirection.allCases, [.boardToSAN, .sanToBoard])
        XCTAssertEqual(TrainingMode.allCases, [.mixed, .boardToSAN, .sanToBoard])
        XCTAssertEqual(TrainingPerspective.allCases, [.white, .black])
        XCTAssertEqual(TrainingAnswerMethod.allCases, [.typed, .multipleChoice])
        XCTAssertEqual(TrainingPhase.allCases, [.any, .opening, .middlegame, .endgame])
        XCTAssertEqual(TrainingMoveCount.allCases.map(\.rawValue), [3, 5, 10])
        XCTAssertEqual(TrainingPerspective.white.pieceColor, .white)
        XCTAssertEqual(TrainingPerspective.black.pieceColor, .black)

        let configuration = CoreTestSupport.configuration(
            direction: .sanToBoard,
            perspective: .black,
            answerMethod: .multipleChoice,
            phase: .endgame,
            moveCount: .ten
        )
        let encoded = try JSONEncoder().encode(configuration)
        XCTAssertEqual(
            try JSONDecoder().decode(TrainingSessionConfiguration.self, from: encoded),
            configuration
        )

        let mixed = CoreTestSupport.configuration(
            mode: .mixed,
            answerMethod: .multipleChoice,
            length: .fullGame
        )
        XCTAssertEqual(mixed.phase, .any)
        XCTAssertEqual(
            try JSONDecoder().decode(
                TrainingSessionConfiguration.self,
                from: JSONEncoder().encode(mixed)
            ),
            mixed
        )
    }

    func testTrainingGameRevalidatesPGNAndCapturesEveryPreMovePosition() throws {
        let pgnGame = try PGNSerializer().game(from: CoreTestSupport.openingPGN)
        let trainingGame = try TrainingGame(identifier: "validated", pgnGame: pgnGame)

        XCTAssertEqual(trainingGame.plies.count, 20)
        XCTAssertEqual(trainingGame.plies.first?.record.canonicalSAN, "e4")
        XCTAssertEqual(trainingGame.plies.first?.preMovePosition, .standard)
        XCTAssertEqual(trainingGame.plies[8].record.canonicalSAN, "O-O")
        XCTAssertTrue(trainingGame.plies[8].features.contains(.castling))
        XCTAssertEqual(trainingGame.finalPosition, pgnGame.finalPosition)
    }

    func testTrainingGameAcceptsChessMoveRecords() throws {
        let moves = [
            try CoreTestSupport.move("e2e4"),
            try CoreTestSupport.move("e7e5"),
            try CoreTestSupport.move("g1f3"),
        ]
        let records = try ChessMoveRecordBuilder().records(
            initialPosition: .standard,
            moves: moves
        )
        let game = try TrainingGame(
            identifier: "records",
            initialPosition: .standard,
            records: records
        )
        XCTAssertEqual(game.records.map(\.canonicalSAN), ["e4", "e5", "Nf3"])
    }

    func testTrainingGameRejectsUntrustedRecordFields() throws {
        let valid = try CoreTestSupport.trainingGame()
        var records = valid.records
        let first = records[0]
        records[0] = TrainingMoveRecord(
            ply: first.ply,
            fullMoveNumber: first.fullMoveNumber,
            side: first.side,
            move: first.move,
            canonicalSAN: "e4+"
        )

        XCTAssertThrowsError(
            try TrainingGame(
                identifier: "tampered",
                initialPosition: .standard,
                records: records
            )
        ) { error in
            XCTAssertEqual(
                error as? TrainingGameValidationError,
                .noncanonicalSAN(ply: 1, expected: "e4", actual: "e4+")
            )
        }

        XCTAssertThrowsError(
            try TrainingGame(
                identifier: "  ",
                initialPosition: .standard,
                records: valid.records
            )
        ) { error in
            XCTAssertEqual(error as? TrainingGameValidationError, .emptyIdentifier)
        }
    }

    func testSessionInputSelectsPerspectiveAndPrecedingOrientationMove() throws {
        let game = try CoreTestSupport.trainingGame()
        let blackInput = try TrainingSessionInput(
            game: game,
            configuration: CoreTestSupport.configuration(perspective: .black)
        )

        XCTAssertEqual(blackInput.firstLearnerPly, 2)
        XCTAssertEqual(blackInput.orientationMove?.record.ply, 1)
        XCTAssertEqual(blackInput.exercises.map(\.record.ply), [2, 4, 6])

        let laterWhiteInput = try TrainingSessionInput(
            game: game,
            configuration: CoreTestSupport.configuration(phase: .middlegame),
            firstLearnerPly: 7
        )
        XCTAssertEqual(laterWhiteInput.orientationMove?.record.ply, 6)
        XCTAssertEqual(laterWhiteInput.exercises.map(\.record.ply), [7, 9, 11])
    }

    func testSessionInputRejectsWrongPerspectiveAndInsufficientTail() throws {
        let game = try CoreTestSupport.trainingGame()
        XCTAssertThrowsError(
            try TrainingSessionInput(
                game: game,
                configuration: CoreTestSupport.configuration(perspective: .white),
                firstLearnerPly: 2
            )
        ) { error in
            XCTAssertEqual(
                error as? TrainingSessionInputError,
                .firstPlyBelongsToOpponent(ply: 2, expected: .white, actual: .black)
            )
        }

        XCTAssertThrowsError(
            try TrainingSessionInput(
                game: game,
                configuration: CoreTestSupport.configuration(
                    perspective: .white,
                    moveCount: .ten
                ),
                firstLearnerPly: 3
            )
        ) { error in
            XCTAssertEqual(
                error as? TrainingSessionInputError,
                .insufficientRounds(requested: 10, available: 9)
            )
        }
    }

    func testMixedSessionPlansBothDirectionsAcrossCompleteRounds() throws {
        let input = try TrainingSessionInput(
            game: CoreTestSupport.trainingGame(),
            configuration: CoreTestSupport.configuration(
                mode: .mixed,
                perspective: .white,
                answerMethod: .multipleChoice,
                length: .rounds(.three)
            )
        )

        XCTAssertEqual(input.requestedRoundCount, 3)
        XCTAssertEqual(input.exercises.map(\.record.ply), [1, 2, 3, 4, 5, 6])
        XCTAssertEqual(input.exercises.map(\.roundNumber), [1, 1, 2, 2, 3, 3])
        XCTAssertEqual(input.exercises.map(\.direction), [
            .sanToBoard, .boardToSAN,
            .sanToBoard, .boardToSAN,
            .sanToBoard, .boardToSAN,
        ])
        XCTAssertEqual(input.exercises.map(\.answerMethod), [
            .typed, .multipleChoice,
            .typed, .multipleChoice,
            .typed, .multipleChoice,
        ])
    }

    func testFullGameStartsAtInitialPositionAndAllowsWhiteOnlyFinalRound() throws {
        let pgn = """
        [Event "White Final Move"]
        [Result "*"]

        1. e4 e5 2. Nf3 *
        """
        let game = try TrainingGame(
            identifier: "white-final",
            pgnGame: PGNSerializer().game(from: pgn)
        )
        let input = try TrainingSessionInput(
            game: game,
            configuration: CoreTestSupport.configuration(
                mode: .mixed,
                perspective: .black,
                length: .fullGame
            )
        )

        XCTAssertNil(input.orientationMove)
        XCTAssertEqual(input.requestedRoundCount, 2)
        XCTAssertEqual(input.exercises.map(\.record.canonicalSAN), ["e4", "e5", "Nf3"])
        XCTAssertEqual(input.exercises.map(\.roundNumber), [1, 1, 2])
        XCTAssertEqual(input.exercises.map(\.direction), [.boardToSAN, .sanToBoard, .boardToSAN])
    }
}
