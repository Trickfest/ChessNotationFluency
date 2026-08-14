import ChessCore
import XCTest
@testable import ChessNotationFluencyCore

final class TrainingSessionEngineTests: XCTestCase {
    func testWhiteBoardToSANStartsWithoutOrientationAndRedactsCurrentSAN() throws {
        var engine = try makeEngine(direction: .boardToSAN, perspective: .white)
        XCTAssertEqual(engine.phase, .presentingLearnerMove)
        XCTAssertEqual(engine.position, .standard)
        XCTAssertEqual(engine.boardOrientation, .white)
        XCTAssertEqual(engine.presentationMove?.canonicalSAN, "e4")
        XCTAssertEqual(engine.scoresheet.last?.record.ply, 1)
        XCTAssertNil(engine.scoresheet.last?.displayedSAN)

        try engine.advancePresentation()
        XCTAssertEqual(engine.phase, .awaitingSAN)
        XCTAssertEqual(engine.position.state.turn, .black)
        XCTAssertNil(engine.scoresheet.last?.displayedSAN)
    }

    func testBlackSessionReplaysWhitesPrecedingMoveBeforeFirstExercise() throws {
        var engine = try makeEngine(direction: .boardToSAN, perspective: .black)
        XCTAssertEqual(engine.phase, .orienting)
        XCTAssertEqual(engine.position, .standard)
        XCTAssertEqual(engine.presentationMove?.canonicalSAN, "e4")

        try engine.advancePresentation()
        XCTAssertEqual(engine.phase, .presentingLearnerMove)
        XCTAssertEqual(engine.position.state.turn, .black)
        XCTAssertEqual(engine.currentExercise?.record.canonicalSAN, "e5")

        try engine.advancePresentation()
        XCTAssertEqual(engine.phase, .awaitingSAN)
        XCTAssertEqual(engine.position.state.turn, .white)
    }

    func testIncorrectSANDoesNotAdvanceAndCorrectionRecordsFirstAttempt() throws {
        var engine = try makeEngine(direction: .boardToSAN, perspective: .white)
        try engine.advancePresentation()
        let positionAfterObservedMove = engine.position

        let wrong = try engine.submitSAN("e4+")
        XCTAssertFalse(wrong.isCorrect)
        XCTAssertEqual(wrong.primaryError, .check)
        XCTAssertEqual(engine.phase, .showingCorrection)
        XCTAssertEqual(engine.position, positionAfterObservedMove)
        XCTAssertTrue(engine.results.isEmpty)

        let corrected = try engine.submitSAN("e4")
        XCTAssertTrue(corrected.isCorrect)
        XCTAssertEqual(engine.phase, .completedExercise)
        XCTAssertEqual(engine.position, positionAfterObservedMove)
        XCTAssertEqual(engine.results.count, 1)
        XCTAssertFalse(engine.results[0].firstAttemptWasCorrect)
        XCTAssertTrue(engine.results[0].requiredCorrection)
        XCTAssertEqual(engine.results[0].attempts.count, 2)
        XCTAssertEqual(engine.scoresheet.last?.displayedSAN, "e4")
    }

    func testCompletedExerciseThenOpponentReplayMaintainsRealGameRhythm() throws {
        var engine = try makeEngine(direction: .boardToSAN, perspective: .white)
        try engine.advancePresentation()
        try engine.submitSAN("e4")
        try engine.advancePresentation()

        XCTAssertEqual(engine.phase, .replayingOpponent)
        XCTAssertEqual(engine.presentationMove?.canonicalSAN, "e5")
        XCTAssertEqual(engine.position.state.turn, .black)

        try engine.advancePresentation()
        XCTAssertEqual(engine.phase, .presentingLearnerMove)
        XCTAssertEqual(engine.position.state.turn, .white)
        XCTAssertEqual(engine.currentExercise?.record.canonicalSAN, "Nf3")
        XCTAssertEqual(engine.scoresheet.map(\.displayedSAN), ["e4", "e5", nil])
    }

    func testSANToBoardWrongAndIllegalMovesDoNotMutateTimeline() throws {
        var engine = try makeEngine(direction: .sanToBoard, perspective: .white)
        XCTAssertNil(engine.presentationMove, "SAN-to-Board must not animate and reveal the target move.")
        try engine.advancePresentation()
        XCTAssertEqual(engine.phase, .awaitingBoardMove)
        XCTAssertNil(engine.presentationMove)
        XCTAssertEqual(engine.currentExercise?.record.canonicalSAN, "e4")
        XCTAssertEqual(engine.scoresheet.last?.displayedSAN, "e4")

        let originalPosition = engine.position
        let legalWrongMove = try CoreTestSupport.move("d2d4")
        XCTAssertEqual(try engine.submitBoardMove(legalWrongMove), .wrong)
        XCTAssertEqual(engine.phase, .showingCorrection)
        XCTAssertEqual(engine.position, originalPosition)

        let illegalMove = try CoreTestSupport.move("e2e5")
        XCTAssertEqual(try engine.submitBoardMove(illegalMove), .illegal)
        XCTAssertEqual(engine.position, originalPosition)

        let correctMove = try CoreTestSupport.move("e2e4")
        XCTAssertEqual(try engine.submitBoardMove(correctMove), .correct)
        XCTAssertEqual(engine.phase, .completedExercise)
        XCTAssertNotEqual(engine.position, originalPosition)
        XCTAssertEqual(engine.results[0].attempts.map(\.outcome), [
            .wrongBoardMove,
            .illegalBoardMove,
            .correct,
        ])
    }

    func testPauseAndResumePreserveExactActiveStateAndPartialProgress() throws {
        var engine = try makeEngine(direction: .boardToSAN, perspective: .white)
        try engine.advancePresentation()
        let position = engine.position

        try engine.pause()
        XCTAssertEqual(engine.phase, .paused)
        XCTAssertEqual(engine.position, position)
        XCTAssertThrowsError(try engine.advancePresentation())

        try engine.resume()
        XCTAssertEqual(engine.phase, .awaitingSAN)
        XCTAssertEqual(engine.position, position)
        XCTAssertTrue(try engine.submitSAN("e4").isCorrect)
    }

    func testPausePreservesInterruptedOrientationAndOpponentScoresheetContext() throws {
        var blackEngine = try makeEngine(direction: .boardToSAN, perspective: .black)
        let orientationScoresheet = blackEngine.scoresheet
        try blackEngine.pause()
        XCTAssertEqual(blackEngine.scoresheet, orientationScoresheet)
        try blackEngine.resume()

        var whiteEngine = try makeEngine(direction: .boardToSAN, perspective: .white)
        try whiteEngine.advancePresentation()
        try whiteEngine.submitSAN("e4")
        try whiteEngine.advancePresentation()
        XCTAssertEqual(whiteEngine.phase, .replayingOpponent)
        let opponentScoresheet = whiteEngine.scoresheet
        try whiteEngine.pause()
        XCTAssertEqual(whiteEngine.scoresheet, opponentScoresheet)
    }

    func testSafeEarlyCompletionPreservesCompletedResults() throws {
        var engine = try makeEngine(direction: .boardToSAN, perspective: .white)
        try engine.advancePresentation()
        try engine.submitSAN("e4")
        engine.finishEarly()

        XCTAssertEqual(engine.phase, .completed)
        XCTAssertEqual(engine.completion?.reason, .stoppedEarly)
        XCTAssertEqual(engine.completion?.completedExerciseCount, 1)
        XCTAssertEqual(engine.completion?.results.first?.exercise.record.canonicalSAN, "e4")
        engine.finishEarly()
        XCTAssertEqual(engine.completion?.completedExerciseCount, 1)
    }

    func testFullThreeExerciseBoardToSANSessionCompletesDeterministically() throws {
        var first = try makeEngine(direction: .boardToSAN, perspective: .white)
        var second = first

        try completeBoardToSANSession(&first)
        try completeBoardToSANSession(&second)

        XCTAssertEqual(first.phase, .completed)
        XCTAssertEqual(first.completion?.reason, .requestedExercisesCompleted)
        XCTAssertEqual(first.results.map { $0.exercise.record.canonicalSAN }, ["e4", "Nf3", "Bc4"])
        XCTAssertEqual(first.results, second.results)
        XCTAssertEqual(first.position, second.position)
    }

    func testFullThreeExerciseSANToBoardSessionCompletes() throws {
        var engine = try makeEngine(direction: .sanToBoard, perspective: .black)
        // Initial White orientation.
        try engine.advancePresentation()

        while engine.phase != .completed {
            switch engine.phase {
            case .presentingLearnerMove, .completedExercise, .replayingOpponent:
                try engine.advancePresentation()
            case .awaitingBoardMove:
                let move = try XCTUnwrap(engine.currentExercise?.record.move)
                XCTAssertEqual(try engine.submitBoardMove(move), .correct)
            default:
                XCTFail("Unexpected phase \(engine.phase)")
                return
            }
        }

        XCTAssertEqual(engine.completion?.reason, .requestedExercisesCompleted)
        XCTAssertEqual(engine.results.map { $0.exercise.record.canonicalSAN }, ["e5", "Nc6", "Nf6"])
    }

    func testInvalidActionsAreRejectedWithoutMutation() throws {
        var engine = try makeEngine(direction: .boardToSAN, perspective: .white)
        let initial = engine.position
        XCTAssertThrowsError(try engine.submitSAN("e4")) { error in
            XCTAssertEqual(
                error as? TrainingSessionEngineError,
                .invalidTransition(action: "submitSAN", phase: .presentingLearnerMove)
            )
        }
        XCTAssertThrowsError(try engine.submitBoardMove(CoreTestSupport.move("e2e4")))
        XCTAssertEqual(engine.position, initial)
        XCTAssertTrue(engine.results.isEmpty)
    }

    private func makeEngine(
        direction: TrainingDirection,
        perspective: TrainingPerspective
    ) throws -> TrainingSessionEngine {
        let input = try TrainingSessionInput(
            game: CoreTestSupport.trainingGame(),
            configuration: CoreTestSupport.configuration(
                direction: direction,
                perspective: perspective
            )
        )
        return TrainingSessionEngine(input: input)
    }

    private func completeBoardToSANSession(_ engine: inout TrainingSessionEngine) throws {
        while engine.phase != .completed {
            switch engine.phase {
            case .presentingLearnerMove, .completedExercise, .replayingOpponent, .orienting:
                try engine.advancePresentation()
            case .awaitingSAN:
                let canonical = try XCTUnwrap(engine.currentExercise?.record.canonicalSAN)
                XCTAssertTrue(try engine.submitSAN(canonical).isCorrect)
            default:
                XCTFail("Unexpected phase \(engine.phase)")
                return
            }
        }
    }
}
