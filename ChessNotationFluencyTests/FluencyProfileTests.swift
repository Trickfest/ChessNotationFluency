import ChessCore
import XCTest
@testable import ChessNotationFluencyCore

final class FluencyProfileTests: XCTestCase {
    private let profileID = UUID(uuidString: "6BECE651-9D8F-41E9-9618-DA279C29FA4D")!
    private let sessionID = UUID(uuidString: "A3553AFD-7DC7-4282-893D-A3A9F0798E87")!
    private let startedAt = Date(timeIntervalSince1970: 1_700_000_000)

    func testCorrectedSANResultMapsStableDetailedFacts() throws {
        let configuration = CoreTestSupport.configuration(direction: .boardToSAN)
        var engine = try makeEngine(configuration: configuration)
        try engine.advancePresentation()
        XCTAssertFalse(try engine.submitSAN("e4+").isCorrect)
        XCTAssertTrue(try engine.submitSAN("e4").isCorrect)

        let context = makeContext(configuration: configuration)
        let completedAt = startedAt.addingTimeInterval(7.25)
        let record = FluencyExerciseRecord(
            result: try XCTUnwrap(engine.results.first),
            context: context,
            completedAt: completedAt,
            responseTimeSeconds: 7.25
        )

        XCTAssertEqual(
            record.id,
            FluencyExerciseRecord.identifier(sessionID: sessionID, exerciseID: "core-test-game#1")
        )
        XCTAssertEqual(record.gameIdentifier, "core-test-game")
        XCTAssertEqual(record.checkpointIdentifier, "opening-white")
        XCTAssertEqual(record.sourcePly, 1)
        XCTAssertEqual(record.sessionMode, .boardToSAN)
        XCTAssertEqual(record.sessionLength, .rounds(.three))
        XCTAssertEqual(record.selectedPhase, .opening)
        XCTAssertEqual(record.perspective, .white)
        XCTAssertEqual(record.direction, .boardToSAN)
        XCTAssertEqual(record.answerMethod, .typed)
        XCTAssertEqual(record.canonicalAnswer, "e4")
        XCTAssertEqual(record.firstSubmittedAnswer, .init(kind: .san, value: "e4+"))
        XCTAssertEqual(record.resolution, .answeredCorrectly)
        XCTAssertFalse(record.firstAttemptWasCorrect)
        XCTAssertTrue(record.correctedAfterRetry)
        XCTAssertEqual(record.attemptCount, 2)
        XCTAssertEqual(record.responseTimeSeconds, 7.25)
        XCTAssertEqual(record.featureTags, [.quiet])
        XCTAssertEqual(record.errorCategories, [.check])
        XCTAssertEqual(record.completedAt, completedAt)
    }

    func testRevealWithoutAttemptRecordsNoAnswerOrFalseAttempt() throws {
        let configuration = CoreTestSupport.configuration(direction: .boardToSAN)
        var engine = try makeEngine(configuration: configuration)
        try engine.advancePresentation()
        XCTAssertEqual(try engine.revealAnswer(), "e4")

        let record = FluencyExerciseRecord(
            result: try XCTUnwrap(engine.results.first),
            context: makeContext(configuration: configuration),
            completedAt: startedAt.addingTimeInterval(3),
            responseTimeSeconds: 3
        )

        XCTAssertEqual(record.resolution, .answerRevealed)
        XCTAssertNil(record.firstSubmittedAnswer)
        XCTAssertEqual(record.attemptCount, 0)
        XCTAssertFalse(record.firstAttemptWasCorrect)
        XCTAssertFalse(record.correctedAfterRetry)
        XCTAssertTrue(record.errorCategories.isEmpty)
    }

    func testBoardAttemptsStoreCoordinateFirstAnswerAndBothFailureCategories() throws {
        let configuration = CoreTestSupport.configuration(direction: .sanToBoard)
        var engine = try makeEngine(configuration: configuration)
        try engine.advancePresentation()
        XCTAssertEqual(try engine.submitBoardMove(CoreTestSupport.move("d2d4")), .wrong)
        XCTAssertEqual(try engine.submitBoardMove(CoreTestSupport.move("e2e5")), .illegal)
        XCTAssertEqual(try engine.submitBoardMove(CoreTestSupport.move("e2e4")), .correct)

        let record = FluencyExerciseRecord(
            result: try XCTUnwrap(engine.results.first),
            context: makeContext(configuration: configuration),
            completedAt: startedAt.addingTimeInterval(5),
            responseTimeSeconds: 5
        )

        XCTAssertEqual(record.direction, .sanToBoard)
        XCTAssertEqual(record.firstSubmittedAnswer, .init(kind: .coordinateMove, value: "d2d4"))
        XCTAssertEqual(record.attemptCount, 3)
        XCTAssertEqual(record.errorCategories, [.illegalBoardMove, .wrongBoardMove])
        XCTAssertTrue(record.correctedAfterRetry)
    }

    func testStatisticsAreExactlyReproducibleFromDetailedRecords() throws {
        let firstTry = try makeFirstTryRecord(responseTime: 2)
        let correctedBoard = try makeCorrectedBoardRecord(
            sessionID: UUID(uuidString: "4891ED5C-3D5E-4C15-980B-DA48B669324C")!,
            responseTime: 4
        )
        let revealed = try makeRevealedRecord(
            sessionID: UUID(uuidString: "4B13B853-6421-4652-9D9E-17A21789A4E7")!,
            responseTime: 10
        )

        let statistics = FluencyProfileStatistics(records: [firstTry, correctedBoard, revealed])

        XCTAssertEqual(statistics.completedExerciseCount, 3)
        XCTAssertEqual(statistics.answeredCorrectlyCount, 2)
        XCTAssertEqual(statistics.revealedCount, 1)
        XCTAssertEqual(statistics.firstTryCount, 1)
        XCTAssertEqual(statistics.correctedAfterRetryCount, 1)
        XCTAssertEqual(statistics.totalAttemptCount, 4)
        XCTAssertEqual(statistics.medianResponseTimeSeconds, 4)
        XCTAssertEqual(statistics.directionCounts, [.boardToSAN: 2, .sanToBoard: 1])
        XCTAssertEqual(statistics.answerMethodCounts, [.typed: 2])
        XCTAssertEqual(statistics.perspectiveCounts, [.white: 3])
        XCTAssertEqual(statistics.sessionModeCounts, [.boardToSAN: 2, .sanToBoard: 1])
        XCTAssertEqual(statistics.selectedPhaseCounts, [.opening: 3])
        XCTAssertEqual(statistics.featureCounts, [.quiet: 3])
        XCTAssertEqual(statistics.errorCategoryCounts, [
            .illegalBoardMove: 1,
            .wrongBoardMove: 1,
        ])
        XCTAssertEqual(statistics.directionPerformance[.boardToSAN]?.completedExerciseCount, 2)
        XCTAssertEqual(statistics.directionPerformance[.boardToSAN]?.firstTryCount, 1)
        XCTAssertEqual(statistics.directionPerformance[.boardToSAN]?.revealedCount, 1)
        XCTAssertEqual(statistics.directionPerformance[.sanToBoard]?.correctedAfterRetryCount, 1)
        XCTAssertEqual(statistics.answerMethodPerformance[.typed]?.completedExerciseCount, 2)
        XCTAssertNil(statistics.answerMethodPerformance[.multipleChoice])
        XCTAssertEqual(statistics.perspectivePerformance[.white]?.completedExerciseCount, 3)
        XCTAssertEqual(statistics.featurePerformance[.quiet]?.completedExerciseCount, 3)
        XCTAssertEqual(statistics.featurePerformance[.quiet]?.medianResponseTimeSeconds, 4)
    }

    func testProfileRoundTripPreservesSchemaAndHistory() throws {
        let configuration = CoreTestSupport.configuration(direction: .boardToSAN)
        let record = try makeFirstTryRecord(responseTime: 2)
        var engine = try makeEngine(configuration: configuration)
        try engine.advancePresentation()
        _ = try engine.submitSAN("e4")
        engine.finishEarly()
        let session = FluencySessionRecord(
            context: makeContext(configuration: configuration),
            completion: try XCTUnwrap(engine.completion),
            completedAt: startedAt.addingTimeInterval(5)
        )
        var profile = try makeProfile(configuration: configuration)
        try profile.recordExercise(record, at: startedAt.addingTimeInterval(2))
        try profile.recordSession(session, at: startedAt.addingTimeInterval(5))

        let encoded = try JSONEncoder().encode(profile)
        let decoded = try JSONDecoder().decode(FluencyProfile.self, from: encoded)

        XCTAssertEqual(decoded, profile)
        XCTAssertEqual(decoded.schemaVersion, FluencyProfile.currentSchemaVersion)
        XCTAssertEqual(decoded.statistics.completedExerciseCount, 1)
        XCTAssertEqual(decoded.recentSessions.first?.exerciseRecordIdentifiers, [record.id])
    }

    func testEmptyEarlyEndedSessionIsDiscarded() throws {
        let configuration = CoreTestSupport.configuration(direction: .boardToSAN)
        var engine = try makeEngine(configuration: configuration)
        engine.finishEarly()
        let session = FluencySessionRecord(
            context: makeContext(configuration: configuration),
            completion: try XCTUnwrap(engine.completion),
            completedAt: startedAt.addingTimeInterval(1)
        )
        var profile = try makeProfile(configuration: configuration)
        let original = profile

        try profile.recordSession(session, at: startedAt.addingTimeInterval(1))

        XCTAssertEqual(session.completedExerciseCount, 0)
        XCTAssertEqual(profile, original)
        XCTAssertFalse(profile.hasPracticeHistory)
    }

    func testMixedSessionStoresActualDirectionsAndOnlyApplicableAnswerMethods() throws {
        let configuration = CoreTestSupport.configuration(
            mode: .mixed,
            answerMethod: .multipleChoice
        )
        var engine = try makeEngine(configuration: configuration)
        while engine.phase != .completed {
            switch engine.phase {
            case .orienting, .presentingLearnerMove, .completedExercise, .replayingOpponent:
                try engine.advancePresentation()
            case .awaitingSAN:
                _ = try engine.submitSAN(try XCTUnwrap(engine.currentExercise?.record.canonicalSAN))
            case .awaitingBoardMove:
                _ = try engine.submitBoardMove(try XCTUnwrap(engine.currentExercise?.record.move))
            case .showingCorrection, .paused, .completed:
                XCTFail("Unexpected mixed-session phase \(engine.phase)")
                return
            }
        }

        let context = makeContext(configuration: configuration)
        var profile = try makeProfile(configuration: configuration)
        for (offset, result) in engine.results.enumerated() {
            try profile.recordExercise(
                FluencyExerciseRecord(
                    result: result,
                    context: context,
                    completedAt: startedAt.addingTimeInterval(Double(offset + 1)),
                    responseTimeSeconds: Double(offset + 1)
                )
            )
        }
        try profile.recordSession(
            FluencySessionRecord(
                context: context,
                completion: try XCTUnwrap(engine.completion),
                completedAt: startedAt.addingTimeInterval(10)
            )
        )

        XCTAssertEqual(profile.statistics.completedExerciseCount, 6)
        XCTAssertEqual(profile.statistics.directionCounts, [.boardToSAN: 3, .sanToBoard: 3])
        XCTAssertEqual(profile.statistics.answerMethodCounts, [.multipleChoice: 3])
        XCTAssertTrue(
            profile.exerciseRecords
                .filter { $0.direction == .sanToBoard }
                .allSatisfy { $0.answerMethod == .typed }
        )
        XCTAssertEqual(profile.recentSessions.count, 1)
    }

    func testMissingSchemaVersionIsRejected() throws {
        let profile = try makeProfile(configuration: CoreTestSupport.configuration(direction: .boardToSAN))
        let encoded = try JSONEncoder().encode(profile)
        var object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: encoded) as? [String: Any]
        )
        object.removeValue(forKey: "schemaVersion")
        let missingVersionData = try JSONSerialization.data(withJSONObject: object)

        XCTAssertThrowsError(try JSONDecoder().decode(FluencyProfile.self, from: missingVersionData))
    }

    func testSchemaZeroIsRejected() throws {
        let profile = try makeProfile(configuration: CoreTestSupport.configuration(direction: .boardToSAN))
        let encoded = try JSONEncoder().encode(profile)
        var object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: encoded) as? [String: Any]
        )
        object["schemaVersion"] = 0
        let schemaZeroData = try JSONSerialization.data(withJSONObject: object)

        XCTAssertThrowsError(try JSONDecoder().decode(FluencyProfile.self, from: schemaZeroData)) {
            XCTAssertEqual($0 as? FluencyProfileCodingError, .unsupportedSchemaVersion(0))
        }
    }

    func testCurrentSchemaRequiresEveryPersistedField() throws {
        let profile = try makeProfile(configuration: CoreTestSupport.configuration(direction: .boardToSAN))
        let encoded = try JSONEncoder().encode(profile)
        var object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: encoded) as? [String: Any]
        )
        object.removeValue(forKey: "historyModifiedAt")
        let incompleteData = try JSONSerialization.data(withJSONObject: object)

        XCTAssertThrowsError(try JSONDecoder().decode(FluencyProfile.self, from: incompleteData))
    }

    func testFutureSchemaIsRejected() throws {
        let profile = try makeProfile(configuration: CoreTestSupport.configuration(direction: .boardToSAN))
        let encoded = try JSONEncoder().encode(profile)
        var object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: encoded) as? [String: Any]
        )
        object["schemaVersion"] = FluencyProfile.currentSchemaVersion + 1
        let futureData = try JSONSerialization.data(withJSONObject: object)

        XCTAssertThrowsError(try JSONDecoder().decode(FluencyProfile.self, from: futureData)) {
            XCTAssertEqual(
                $0 as? FluencyProfileCodingError,
                .unsupportedSchemaVersion(FluencyProfile.currentSchemaVersion + 1)
            )
        }
    }

    func testRecordingIsIdempotentButRejectsConflictingStableIdentifiers() throws {
        let configuration = CoreTestSupport.configuration(direction: .boardToSAN)
        let record = try makeFirstTryRecord(responseTime: 2)
        var profile = try makeProfile(configuration: configuration)

        try profile.recordExercise(record)
        try profile.recordExercise(record)
        XCTAssertEqual(profile.exerciseRecords, [record])

        let conflicting = copy(record, responseTimeSeconds: 3)
        XCTAssertThrowsError(try profile.recordExercise(conflicting)) {
            XCTAssertEqual(
                $0 as? FluencyProfileMutationError,
                .conflictingExerciseIdentifier(record.id)
            )
        }
        XCTAssertEqual(profile.exerciseRecords, [record])
    }

    func testSessionRequiresItsDetailedRecordsAndIsIdempotent() throws {
        let configuration = CoreTestSupport.configuration(direction: .boardToSAN)
        var engine = try makeEngine(configuration: configuration)
        try engine.advancePresentation()
        _ = try engine.submitSAN("e4")
        engine.finishEarly()
        let context = makeContext(configuration: configuration)
        let record = FluencyExerciseRecord(
            result: try XCTUnwrap(engine.results.first),
            context: context,
            completedAt: startedAt.addingTimeInterval(2),
            responseTimeSeconds: 2
        )
        let session = FluencySessionRecord(
            context: context,
            completion: try XCTUnwrap(engine.completion),
            completedAt: startedAt.addingTimeInterval(3)
        )
        var profile = try makeProfile(configuration: configuration)

        XCTAssertThrowsError(try profile.recordSession(session)) {
            XCTAssertEqual($0 as? FluencyProfileValidationError, .missingExerciseRecord(record.id))
        }
        try profile.recordExercise(record)
        try profile.recordSession(session)
        try profile.recordSession(session)
        XCTAssertEqual(profile.recentSessions, [session])
    }

    func testResetClearsOnlyPracticeHistoryAndAdvancesFromVerifiedMaximumGeneration() throws {
        let originalConfiguration = CoreTestSupport.configuration(direction: .boardToSAN)
        let rememberedConfiguration = CoreTestSupport.configuration(
            mode: .mixed,
            perspective: .black,
            answerMethod: .multipleChoice,
            phase: .endgame,
            length: .rounds(.ten)
        )
        var profile = try makeProfile(configuration: originalConfiguration, historyGeneration: 2)
        try profile.recordExercise(makeFirstTryRecord(responseTime: 2))
        profile.updateRememberedPracticeConfiguration(rememberedConfiguration)
        let originalIdentity = profile.identifier
        let originalName = profile.displayName
        let originalCreatedAt = profile.createdAt

        let outcome = try profile.resetStatistics(
            expectedProfileIdentifier: originalIdentity,
            isPracticeSessionActive: false,
            readiness: .verified(maximumHistoryGeneration: 7),
            at: startedAt.addingTimeInterval(20)
        )

        XCTAssertEqual(outcome, .reset(newHistoryGeneration: 8))
        XCTAssertEqual(profile.historyGeneration, 8)
        XCTAssertTrue(profile.exerciseRecords.isEmpty)
        XCTAssertTrue(profile.recentSessions.isEmpty)
        XCTAssertEqual(profile.statistics.completedExerciseCount, 0)
        XCTAssertEqual(profile.identifier, originalIdentity)
        XCTAssertEqual(profile.displayName, originalName)
        XCTAssertEqual(profile.createdAt, originalCreatedAt)
        XCTAssertEqual(profile.rememberedPracticeConfiguration, rememberedConfiguration)
    }

    func testResetGuardsLeaveTheOriginalProfileUnchanged() throws {
        let record = try makeFirstTryRecord(responseTime: 2)
        let baseline = try populatedProfile(record: record)

        try assertResetFailure(
            baseline,
            expectedID: UUID(),
            active: false,
            readiness: .verified(maximumHistoryGeneration: 0),
            error: .staleProfileConfirmation
        )
        try assertResetFailure(
            baseline,
            expectedID: baseline.identifier,
            active: true,
            readiness: .verified(maximumHistoryGeneration: 0),
            error: .practiceSessionActive
        )
        try assertResetFailure(
            baseline,
            expectedID: baseline.identifier,
            active: false,
            readiness: .unavailable,
            error: .latestProfileUnavailable
        )
        try assertResetFailure(
            baseline,
            expectedID: baseline.identifier,
            active: false,
            readiness: .unresolvedConflict,
            error: .unresolvedConflict
        )
        try assertResetFailure(
            baseline,
            expectedID: baseline.identifier,
            active: false,
            readiness: .readOnly,
            error: .readOnlyProfile
        )
    }

    func testResetOnEmptyProfileIsANoOp() throws {
        var profile = try makeProfile(configuration: CoreTestSupport.configuration(direction: .boardToSAN))
        let before = profile

        XCTAssertEqual(
            try profile.resetStatistics(
                expectedProfileIdentifier: profile.identifier,
                isPracticeSessionActive: false,
                readiness: .verified(maximumHistoryGeneration: 42)
            ),
            .unchanged
        )
        XCTAssertEqual(profile, before)
    }

    private func makeEngine(
        configuration: TrainingSessionConfiguration
    ) throws -> TrainingSessionEngine {
        TrainingSessionEngine(input: try TrainingSessionInput(
            game: CoreTestSupport.trainingGame(),
            configuration: configuration
        ))
    }

    private func makeContext(
        configuration: TrainingSessionConfiguration,
        id: UUID? = nil
    ) -> FluencyProfileSessionContext {
        FluencyProfileSessionContext(
            id: id ?? sessionID,
            gameIdentifier: "core-test-game",
            checkpointIdentifier: "opening-white",
            selectedPhase: .opening,
            configuration: configuration,
            startedAt: startedAt
        )
    }

    private func makeProfile(
        configuration: TrainingSessionConfiguration,
        historyGeneration: UInt64 = 0
    ) throws -> FluencyProfile {
        try FluencyProfile(
            identifier: profileID,
            displayName: "Test Fluency Profile",
            createdAt: startedAt,
            historyGeneration: historyGeneration,
            rememberedPracticeConfiguration: configuration
        )
    }

    private func makeFirstTryRecord(responseTime: Double) throws -> FluencyExerciseRecord {
        let configuration = CoreTestSupport.configuration(direction: .boardToSAN)
        var engine = try makeEngine(configuration: configuration)
        try engine.advancePresentation()
        XCTAssertTrue(try engine.submitSAN("e4").isCorrect)
        return FluencyExerciseRecord(
            result: try XCTUnwrap(engine.results.first),
            context: makeContext(configuration: configuration),
            completedAt: startedAt.addingTimeInterval(responseTime),
            responseTimeSeconds: responseTime
        )
    }

    private func makeCorrectedBoardRecord(
        sessionID: UUID,
        responseTime: Double
    ) throws -> FluencyExerciseRecord {
        let configuration = CoreTestSupport.configuration(direction: .sanToBoard)
        var engine = try makeEngine(configuration: configuration)
        try engine.advancePresentation()
        _ = try engine.submitBoardMove(CoreTestSupport.move("d2d4"))
        _ = try engine.submitBoardMove(CoreTestSupport.move("e2e5"))
        _ = try engine.submitBoardMove(CoreTestSupport.move("e2e4"))
        return FluencyExerciseRecord(
            result: try XCTUnwrap(engine.results.first),
            context: makeContext(configuration: configuration, id: sessionID),
            completedAt: startedAt.addingTimeInterval(responseTime),
            responseTimeSeconds: responseTime
        )
    }

    private func makeRevealedRecord(
        sessionID: UUID,
        responseTime: Double
    ) throws -> FluencyExerciseRecord {
        let configuration = CoreTestSupport.configuration(direction: .boardToSAN)
        var engine = try makeEngine(configuration: configuration)
        try engine.advancePresentation()
        _ = try engine.revealAnswer()
        return FluencyExerciseRecord(
            result: try XCTUnwrap(engine.results.first),
            context: makeContext(configuration: configuration, id: sessionID),
            completedAt: startedAt.addingTimeInterval(responseTime),
            responseTimeSeconds: responseTime
        )
    }

    private func copy(
        _ record: FluencyExerciseRecord,
        responseTimeSeconds: Double
    ) -> FluencyExerciseRecord {
        FluencyExerciseRecord(
            id: record.id,
            sessionIdentifier: record.sessionIdentifier,
            completedAt: record.completedAt,
            gameIdentifier: record.gameIdentifier,
            checkpointIdentifier: record.checkpointIdentifier,
            sourcePly: record.sourcePly,
            sessionMode: record.sessionMode,
            sessionLength: record.sessionLength,
            selectedPhase: record.selectedPhase,
            perspective: record.perspective,
            direction: record.direction,
            answerMethod: record.answerMethod,
            canonicalAnswer: record.canonicalAnswer,
            firstSubmittedAnswer: record.firstSubmittedAnswer,
            resolution: record.resolution,
            firstAttemptWasCorrect: record.firstAttemptWasCorrect,
            attemptCount: record.attemptCount,
            responseTimeSeconds: responseTimeSeconds,
            featureTags: record.featureTags,
            errorCategories: record.errorCategories
        )
    }

    private func populatedProfile(record: FluencyExerciseRecord) throws -> FluencyProfile {
        var profile = try makeProfile(
            configuration: CoreTestSupport.configuration(direction: .boardToSAN)
        )
        try profile.recordExercise(record)
        return profile
    }

    private func assertResetFailure(
        _ baseline: FluencyProfile,
        expectedID: UUID,
        active: Bool,
        readiness: FluencyProfileResetReadiness,
        error expectedError: FluencyProfileMutationError,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        var profile = baseline
        XCTAssertThrowsError(
            try profile.resetStatistics(
                expectedProfileIdentifier: expectedID,
                isPracticeSessionActive: active,
                readiness: readiness
            ),
            file: file,
            line: line
        ) {
            XCTAssertEqual($0 as? FluencyProfileMutationError, expectedError, file: file, line: line)
        }
        XCTAssertEqual(profile, baseline, file: file, line: line)
    }
}
