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

    func testBoardToSANRevealRecordsNoFalseAttemptOrCredit() throws {
        var engine = try makeEngine(direction: .boardToSAN, perspective: .white)
        try engine.advancePresentation()
        let observedPosition = engine.position

        XCTAssertTrue(engine.canRevealAnswer)
        XCTAssertEqual(try engine.revealAnswer(), "e4")
        XCTAssertEqual(engine.phase, .completedExercise)
        XCTAssertEqual(engine.position, observedPosition)
        XCTAssertEqual(engine.scoresheet.last?.displayedSAN, "e4")
        XCTAssertEqual(engine.results.count, 1)
        XCTAssertEqual(engine.results[0].resolution, .answerRevealed)
        XCTAssertTrue(engine.results[0].attempts.isEmpty)
        XCTAssertNil(engine.results[0].firstAttempt)
        XCTAssertFalse(engine.results[0].firstAttemptWasCorrect)
        XCTAssertFalse(engine.results[0].requiredCorrection)
        XCTAssertFalse(engine.results[0].correctedAfterRetry)
        XCTAssertTrue(engine.results[0].answerWasRevealed)
        XCTAssertEqual(engine.feedback, .answerRevealed(canonicalSAN: "e4"))
    }

    func testRevealAfterIncorrectMultipleChoicePreservesTheRealAttempt() throws {
        var engine = try makeEngine(
            direction: .boardToSAN,
            perspective: .white,
            answerMethod: .multipleChoice
        )
        try engine.advancePresentation()
        _ = try engine.submitSAN("e3")

        XCTAssertEqual(try engine.revealAnswer(), "e4")
        let result = try XCTUnwrap(engine.results.first)
        XCTAssertEqual(result.answerMethod, .multipleChoice)
        XCTAssertEqual(result.resolution, .answerRevealed)
        XCTAssertEqual(result.attempts.count, 1)
        XCTAssertEqual(result.attempts[0].answer, .san("e3"))
        XCTAssertTrue(result.requiredCorrection)
        XCTAssertFalse(result.correctedAfterRetry)
        XCTAssertFalse(result.firstAttemptWasCorrect)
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

    func testSANToBoardRevealAppliesOnlyTheCanonicalMoveAndPreservesWrongAttempts() throws {
        var engine = try makeEngine(direction: .sanToBoard, perspective: .white)
        try engine.advancePresentation()
        let originalPosition = engine.position

        _ = try engine.submitBoardMove(CoreTestSupport.move("d2d4"))
        _ = try engine.submitBoardMove(CoreTestSupport.move("e2e5"))
        XCTAssertEqual(try engine.revealAnswer(), "e4")

        let expectedGame = Game(position: originalPosition)
        expectedGame.apply(move: try CoreTestSupport.move("e2e4"))
        XCTAssertEqual(engine.position, expectedGame.position)
        XCTAssertEqual(engine.phase, .completedExercise)
        XCTAssertEqual(engine.results[0].resolution, .answerRevealed)
        XCTAssertEqual(engine.results[0].attempts.map(\.outcome), [
            .wrongBoardMove,
            .illegalBoardMove,
        ])
        XCTAssertEqual(engine.feedback, .answerRevealed(canonicalSAN: "e4"))

        try engine.advancePresentation()
        XCTAssertEqual(engine.phase, .replayingOpponent)
        XCTAssertEqual(engine.presentationMove?.canonicalSAN, "e5")
    }

    func testRevealRejectsInvalidAndPausedStatesWithoutDuplicatingResults() throws {
        var engine = try makeEngine(direction: .boardToSAN, perspective: .white)
        XCTAssertFalse(engine.canRevealAnswer)
        XCTAssertThrowsError(try engine.revealAnswer()) { error in
            XCTAssertEqual(
                error as? TrainingSessionEngineError,
                .invalidTransition(action: "revealAnswer", phase: .presentingLearnerMove)
            )
        }

        try engine.advancePresentation()
        try engine.pause()
        XCTAssertThrowsError(try engine.revealAnswer())
        XCTAssertTrue(engine.results.isEmpty)

        try engine.resume()
        _ = try engine.revealAnswer()
        XCTAssertThrowsError(try engine.revealAnswer())
        XCTAssertEqual(engine.results.count, 1)
    }

    func testFinalRevealedExerciseWaitsForContinueBeforeCompletingSession() throws {
        var engine = try makeEngine(direction: .boardToSAN, perspective: .white)

        for canonicalSAN in ["e4", "Nf3"] {
            try engine.advancePresentation()
            try engine.submitSAN(canonicalSAN)
            try engine.advancePresentation()
            try engine.advancePresentation()
        }

        try engine.advancePresentation()
        XCTAssertEqual(try engine.revealAnswer(), "Bc4")
        XCTAssertEqual(engine.phase, .completedExercise)
        XCTAssertNil(engine.completion)
        XCTAssertEqual(engine.results.map(\.resolution), [
            .answeredCorrectly,
            .answeredCorrectly,
            .answerRevealed,
        ])

        try engine.advancePresentation()
        XCTAssertEqual(engine.phase, .replayingOpponent)
        XCTAssertEqual(engine.presentationMove?.canonicalSAN, "Nf6")

        try engine.advancePresentation()
        XCTAssertEqual(engine.phase, .completed)
        XCTAssertEqual(engine.completion?.reason, .requestedExercisesCompleted)
        XCTAssertEqual(engine.completion?.completedExerciseCount, 3)
    }

    func testBlackPerspectiveCanRevealAfterItsOrientationMove() throws {
        var engine = try makeEngine(direction: .boardToSAN, perspective: .black)
        XCTAssertThrowsError(try engine.revealAnswer())
        try engine.advancePresentation()
        XCTAssertThrowsError(try engine.revealAnswer())
        try engine.advancePresentation()

        XCTAssertEqual(try engine.revealAnswer(), "e5")
        XCTAssertEqual(engine.results[0].resolution, .answerRevealed)
        XCTAssertEqual(engine.results[0].exercise.record.side, .black)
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
        XCTAssertFalse(engine.hasLearnerActivity)
        try engine.advancePresentation()
        XCTAssertFalse(engine.hasLearnerActivity)
        try engine.submitSAN("e4")
        XCTAssertTrue(engine.hasLearnerActivity)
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

    func testMixedSessionAlternatesReadPlayAndWatchWriteWithoutTimelineGaps() throws {
        let input = try TrainingSessionInput(
            game: CoreTestSupport.trainingGame(),
            configuration: CoreTestSupport.configuration(
                mode: .mixed,
                perspective: .white,
                answerMethod: .typed,
                length: .rounds(.three)
            )
        )
        var engine = TrainingSessionEngine(input: input)

        while engine.phase != .completed {
            switch engine.phase {
            case .presentingLearnerMove, .completedExercise, .replayingOpponent, .orienting:
                try engine.advancePresentation()
            case .awaitingBoardMove:
                XCTAssertEqual(engine.currentExercise?.record.side, .white)
                XCTAssertEqual(engine.currentDirection, .sanToBoard)
                _ = try engine.submitBoardMove(try XCTUnwrap(engine.currentExercise?.record.move))
            case .awaitingSAN:
                XCTAssertEqual(engine.currentExercise?.record.side, .black)
                XCTAssertEqual(engine.currentDirection, .boardToSAN)
                _ = try engine.submitSAN(try XCTUnwrap(engine.currentExercise?.record.canonicalSAN))
            case .showingCorrection, .paused:
                XCTFail("Unexpected mixed-session phase \(engine.phase)")
                return
            case .completed:
                break
            }
        }

        XCTAssertEqual(engine.results.map(\.direction), [
            .sanToBoard, .boardToSAN,
            .sanToBoard, .boardToSAN,
            .sanToBoard, .boardToSAN,
        ])
        XCTAssertEqual(engine.completion?.requestedRoundCount, 3)
        XCTAssertEqual(engine.completion?.completedRoundCount, 3)
        XCTAssertEqual(engine.completion?.requestedExerciseCount, 6)
        XCTAssertEqual(engine.completion?.completedExerciseCount, 6)
    }

    func testFocusedSessionCountsRoundsAfterAutomatedOpponentReplies() throws {
        var engine = try makeEngine(direction: .boardToSAN, perspective: .white)

        try engine.advancePresentation()
        try engine.submitSAN("e4")
        XCTAssertEqual(engine.completedRoundCount, 0)
        try engine.advancePresentation()
        try engine.advancePresentation()
        XCTAssertEqual(engine.completedRoundCount, 1)
    }

    func testUnresolvedFinalWatchAndWriteDoesNotCompleteMixedSession() throws {
        let input = try TrainingSessionInput(
            game: CoreTestSupport.trainingGame(),
            configuration: CoreTestSupport.configuration(mode: .mixed)
        )
        var engine = TrainingSessionEngine(input: input)
        try advanceToFinalExercise(&engine)
        XCTAssertEqual(engine.phase, .awaitingSAN)
        XCTAssertEqual(engine.currentExercise?.record.canonicalSAN, "Nf6")
        XCTAssertEqual(engine.completedRoundCount, 2)

        // Neither an unanswered move nor a wrong attempt should finish it.
        var incorrect = engine
        XCTAssertFalse(try incorrect.submitSAN("Nh6").isCorrect)

        for var stopped in [engine, incorrect] {
            try stopped.pause()
            stopped.finishEarly()
            let completion = try XCTUnwrap(stopped.completion)
            XCTAssertEqual(completion.reason, .stoppedEarly)
            XCTAssertEqual(completion.completedRoundCount, 2)
            XCTAssertEqual(completion.requestedRoundCount, 3)
            XCTAssertEqual(completion.completedExerciseCount, 5)
            XCTAssertEqual(completion.requestedExerciseCount, 6)
        }

        XCTAssertTrue(try engine.submitSAN("Nf6").isCorrect)
        XCTAssertEqual(engine.phase, .completedExercise)
        try engine.pause()
        engine.finishEarly()

        XCTAssertEqual(engine.completion?.reason, .requestedExercisesCompleted)
        XCTAssertEqual(engine.completion?.completedRoundCount, 3)
        XCTAssertEqual(engine.completion?.completedExerciseCount, 6)
    }

    func testEndingAfterFinalFocusedAnswerFinishesPendingAutomaticReply() throws {
        var engine = try makeEngine(direction: .boardToSAN, perspective: .white)
        try advanceToFinalExercise(&engine)
        XCTAssertTrue(try engine.submitSAN("Bc4").isCorrect)
        XCTAssertEqual(engine.phase, .completedExercise)
        XCTAssertEqual(engine.completedRoundCount, 2)

        var naturalCompletion = engine
        try completeBoardToSANSession(&naturalCompletion)

        try engine.pause()
        engine.finishEarly()
        XCTAssertEqual(engine.completion, naturalCompletion.completion)
        XCTAssertEqual(engine.position, naturalCompletion.position)
        XCTAssertEqual(engine.completion?.reason, .requestedExercisesCompleted)
        XCTAssertEqual(engine.completion?.completedRoundCount, 3)
    }

    func testFullGameFinalRevealCompletesPartialRoundWithoutCorrectnessCredit() throws {
        let game = try TrainingGame(
            identifier: "white-only-final-round",
            pgnGame: PGNSerializer().game(from: "1. e4 e5 2. Nf3 *")
        )
        let input = try TrainingSessionInput(
            game: game,
            configuration: CoreTestSupport.configuration(mode: .mixed, perspective: .black, length: .fullGame)
        )
        var engine = TrainingSessionEngine(input: input)
        try advanceToFinalExercise(&engine)
        XCTAssertEqual(engine.phase, .awaitingSAN)
        XCTAssertEqual(engine.completedRoundCount, 1)

        var unanswered = engine
        unanswered.finishEarly()
        XCTAssertEqual(unanswered.completion?.reason, .stoppedEarly)
        XCTAssertEqual(unanswered.completion?.completedRoundCount, 1)
        XCTAssertEqual(unanswered.completion?.completedExerciseCount, 2)

        XCTAssertEqual(try engine.revealAnswer(), "Nf3")
        engine.finishEarly()
        XCTAssertEqual(engine.completion?.reason, .requestedExercisesCompleted)
        XCTAssertEqual(engine.completion?.completedRoundCount, 2)
        XCTAssertEqual(engine.completion?.completedExerciseCount, 3)
        XCTAssertEqual(engine.completion?.results.last?.resolution, .answerRevealed)
        XCTAssertEqual(engine.completion?.results.last?.firstAttemptWasCorrect, false)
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
        perspective: TrainingPerspective,
        answerMethod: TrainingAnswerMethod = .typed
    ) throws -> TrainingSessionEngine {
        let input = try TrainingSessionInput(
            game: CoreTestSupport.trainingGame(),
            configuration: CoreTestSupport.configuration(
                direction: direction,
                perspective: perspective,
                answerMethod: answerMethod
            )
        )
        return TrainingSessionEngine(input: input)
    }

    private func advanceToFinalExercise(_ engine: inout TrainingSessionEngine) throws {
        while true {
            switch engine.phase {
            case .presentingLearnerMove, .completedExercise, .replayingOpponent, .orienting:
                try engine.advancePresentation()
            case .awaitingSAN, .awaitingBoardMove:
                if engine.results.count + 1 == engine.requestedExerciseCount { return }
                let exercise = try XCTUnwrap(engine.currentExercise)
                if engine.phase == .awaitingSAN {
                    XCTAssertTrue(try engine.submitSAN(exercise.record.canonicalSAN).isCorrect)
                } else {
                    XCTAssertEqual(try engine.submitBoardMove(exercise.record.move), .correct)
                }
            default:
                XCTFail("Unexpected phase \(engine.phase)")
                return
            }
        }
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
