import Foundation

/// The persisted form of the learner's first submitted answer. Coordinate move
/// text uses ChessCore's stable long-coordinate notation rather than encoding
/// the package's internal `Move` representation.
public struct FluencySubmittedAnswer: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Equatable, Sendable {
        case san
        case coordinateMove
    }

    public let kind: Kind
    public let value: String

    public init(kind: Kind, value: String) {
        self.kind = kind
        self.value = value
    }
}

/// Stable diagnostic categories retained with an exercise record.
public enum FluencyErrorCategory: String, Codable, CaseIterable, Hashable, Sendable {
    case piece
    case capture
    case destination
    case disambiguation
    case pawnFile
    case castling
    case promotion
    case check
    case mate
    case caseMismatch
    case malformed
    case wrongBoardMove
    case illegalBoardMove
}

/// The durable resolution of an exercise. Revealing an answer never becomes a
/// successful answer during encoding, aggregation, or migration.
public enum FluencyExerciseResolution: String, Codable, Equatable, Sendable {
    case answeredCorrectly
    case answerRevealed
}

/// The durable reason that a session ended.
public enum FluencySessionCompletionReason: String, Codable, Equatable, Sendable {
    case requestedExercisesCompleted
    case stoppedEarly
}

/// Context shared by every exercise recorded during one source-game session.
public struct FluencyProfileSessionContext: Codable, Equatable, Sendable {
    public let id: UUID
    public let gameIdentifier: String
    public let checkpointIdentifier: String
    public let selectedPhase: TrainingPhase
    public let configuration: TrainingSessionConfiguration
    public let startedAt: Date

    public init(
        id: UUID = UUID(),
        gameIdentifier: String,
        checkpointIdentifier: String,
        selectedPhase: TrainingPhase,
        configuration: TrainingSessionConfiguration,
        startedAt: Date = Date()
    ) {
        self.id = id
        self.gameIdentifier = gameIdentifier
        self.checkpointIdentifier = checkpointIdentifier
        self.selectedPhase = selectedPhase
        self.configuration = configuration
        self.startedAt = startedAt
    }
}

/// One completed exercise in a schema-versioned Fluency Profile.
public struct FluencyExerciseRecord: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let sessionIdentifier: UUID
    public let completedAt: Date
    public let gameIdentifier: String
    public let checkpointIdentifier: String
    public let sourcePly: Int
    public let sessionMode: TrainingMode
    public let sessionLength: TrainingSessionLength
    public let selectedPhase: TrainingPhase
    public let perspective: TrainingPerspective
    public let direction: TrainingDirection
    public let answerMethod: TrainingAnswerMethod
    public let canonicalAnswer: String
    public let firstSubmittedAnswer: FluencySubmittedAnswer?
    public let resolution: FluencyExerciseResolution
    public let firstAttemptWasCorrect: Bool
    public let attemptCount: Int
    public let responseTimeSeconds: Double
    public let featureTags: [SANFeature]
    public let errorCategories: [FluencyErrorCategory]

    public var correctedAfterRetry: Bool {
        resolution == .answeredCorrectly && !firstAttemptWasCorrect && attemptCount > 1
    }

    public init(
        id: String,
        sessionIdentifier: UUID,
        completedAt: Date,
        gameIdentifier: String,
        checkpointIdentifier: String,
        sourcePly: Int,
        sessionMode: TrainingMode,
        sessionLength: TrainingSessionLength,
        selectedPhase: TrainingPhase,
        perspective: TrainingPerspective,
        direction: TrainingDirection,
        answerMethod: TrainingAnswerMethod,
        canonicalAnswer: String,
        firstSubmittedAnswer: FluencySubmittedAnswer?,
        resolution: FluencyExerciseResolution,
        firstAttemptWasCorrect: Bool,
        attemptCount: Int,
        responseTimeSeconds: Double,
        featureTags: [SANFeature],
        errorCategories: [FluencyErrorCategory]
    ) {
        self.id = id
        self.sessionIdentifier = sessionIdentifier
        self.completedAt = completedAt
        self.gameIdentifier = gameIdentifier
        self.checkpointIdentifier = checkpointIdentifier
        self.sourcePly = sourcePly
        self.sessionMode = sessionMode
        self.sessionLength = sessionLength
        self.selectedPhase = selectedPhase
        self.perspective = perspective
        self.direction = direction
        self.answerMethod = answerMethod
        self.canonicalAnswer = canonicalAnswer
        self.firstSubmittedAnswer = firstSubmittedAnswer
        self.resolution = resolution
        self.firstAttemptWasCorrect = firstAttemptWasCorrect
        self.attemptCount = attemptCount
        self.responseTimeSeconds = responseTimeSeconds
        self.featureTags = featureTags
        self.errorCategories = errorCategories
    }

    public init(
        result: TrainingExerciseResult,
        context: FluencyProfileSessionContext,
        completedAt: Date,
        responseTimeSeconds: Double
    ) {
        let firstSubmittedAnswer = result.firstAttempt.map { attempt in
            switch attempt.answer {
            case let .san(value):
                FluencySubmittedAnswer(kind: .san, value: value)
            case let .boardMove(move):
                FluencySubmittedAnswer(kind: .coordinateMove, value: move.description)
            }
        }
        let errors = Set(result.attempts.flatMap { attempt -> [FluencyErrorCategory] in
            switch attempt.outcome {
            case .correct:
                []
            case let .incorrectSAN(categories):
                categories.map(FluencyErrorCategory.init)
            case .wrongBoardMove:
                [.wrongBoardMove]
            case .illegalBoardMove:
                [.illegalBoardMove]
            }
        })

        self.init(
            id: Self.identifier(sessionID: context.id, exerciseID: result.exercise.id),
            sessionIdentifier: context.id,
            completedAt: completedAt,
            gameIdentifier: context.gameIdentifier,
            checkpointIdentifier: context.checkpointIdentifier,
            sourcePly: result.exercise.record.ply,
            sessionMode: context.configuration.mode,
            sessionLength: context.configuration.length,
            selectedPhase: context.selectedPhase,
            perspective: context.configuration.perspective,
            direction: result.direction,
            answerMethod: result.answerMethod,
            canonicalAnswer: result.exercise.record.canonicalSAN,
            firstSubmittedAnswer: firstSubmittedAnswer,
            resolution: FluencyExerciseResolution(result.resolution),
            firstAttemptWasCorrect: result.firstAttemptWasCorrect,
            attemptCount: result.attempts.count,
            responseTimeSeconds: max(0, responseTimeSeconds),
            featureTags: result.exercise.features.sorted { $0.rawValue < $1.rawValue },
            errorCategories: errors.sorted { $0.rawValue < $1.rawValue }
        )
    }

    public static func identifier(sessionID: UUID, exerciseID: String) -> String {
        "\(sessionID.uuidString.lowercased())#\(exerciseID)"
    }
}

/// One recent-session summary. Detailed exercise records remain the source of
/// truth for statistics; this type supports concise recent-history presentation.
public struct FluencySessionRecord: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let gameIdentifier: String
    public let checkpointIdentifier: String
    public let configuration: TrainingSessionConfiguration
    public let selectedPhase: TrainingPhase
    public let startedAt: Date
    public let completedAt: Date
    public let completionReason: FluencySessionCompletionReason
    public let requestedRoundCount: Int
    public let completedRoundCount: Int
    public let requestedExerciseCount: Int
    public let exerciseRecordIdentifiers: [String]

    public var completedExerciseCount: Int { exerciseRecordIdentifiers.count }

    public init(
        context: FluencyProfileSessionContext,
        completion: TrainingSessionCompletion,
        completedAt: Date
    ) {
        id = context.id
        gameIdentifier = context.gameIdentifier
        checkpointIdentifier = context.checkpointIdentifier
        configuration = context.configuration
        selectedPhase = context.selectedPhase
        startedAt = context.startedAt
        self.completedAt = completedAt
        completionReason = FluencySessionCompletionReason(completion.reason)
        requestedRoundCount = completion.requestedRoundCount
        completedRoundCount = completion.completedRoundCount
        requestedExerciseCount = completion.requestedExerciseCount
        exerciseRecordIdentifiers = completion.results.map {
            FluencyExerciseRecord.identifier(sessionID: context.id, exerciseID: $0.exercise.id)
        }
    }
}

/// One reproducible performance slice derived from detailed exercise records.
public struct FluencyPerformanceStatistics: Equatable, Sendable {
    public let completedExerciseCount: Int
    public let answeredCorrectlyCount: Int
    public let revealedCount: Int
    public let firstTryCount: Int
    public let correctedAfterRetryCount: Int
    public let totalAttemptCount: Int
    public let medianResponseTimeSeconds: Double?

    public var firstTryRate: Double? {
        guard completedExerciseCount > 0 else { return nil }
        return Double(firstTryCount) / Double(completedExerciseCount)
    }

    public init(records: [FluencyExerciseRecord]) {
        completedExerciseCount = records.count
        answeredCorrectlyCount = records.count { $0.resolution == .answeredCorrectly }
        revealedCount = records.count { $0.resolution == .answerRevealed }
        firstTryCount = records.count { $0.firstAttemptWasCorrect }
        correctedAfterRetryCount = records.count { $0.correctedAfterRetry }
        totalAttemptCount = records.reduce(0) { $0 + $1.attemptCount }
        medianResponseTimeSeconds = Self.median(records.map(\.responseTimeSeconds))
    }

    private static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let midpoint = sorted.count / 2
        if sorted.count.isMultiple(of: 2) {
            return (sorted[midpoint - 1] + sorted[midpoint]) / 2
        }
        return sorted[midpoint]
    }
}

/// Reproducible statistics derived only from detailed exercise records.
public struct FluencyProfileStatistics: Equatable, Sendable {
    public let completedExerciseCount: Int
    public let answeredCorrectlyCount: Int
    public let revealedCount: Int
    public let firstTryCount: Int
    public let correctedAfterRetryCount: Int
    public let totalAttemptCount: Int
    public let medianResponseTimeSeconds: Double?
    public let directionCounts: [TrainingDirection: Int]
    public let answerMethodCounts: [TrainingAnswerMethod: Int]
    public let perspectiveCounts: [TrainingPerspective: Int]
    public let sessionModeCounts: [TrainingMode: Int]
    public let selectedPhaseCounts: [TrainingPhase: Int]
    public let featureCounts: [SANFeature: Int]
    public let errorCategoryCounts: [FluencyErrorCategory: Int]
    public let directionPerformance: [TrainingDirection: FluencyPerformanceStatistics]
    public let answerMethodPerformance: [TrainingAnswerMethod: FluencyPerformanceStatistics]
    public let perspectivePerformance: [TrainingPerspective: FluencyPerformanceStatistics]
    public let sessionModePerformance: [TrainingMode: FluencyPerformanceStatistics]
    public let selectedPhasePerformance: [TrainingPhase: FluencyPerformanceStatistics]
    public let featurePerformance: [SANFeature: FluencyPerformanceStatistics]

    public init(records: [FluencyExerciseRecord]) {
        completedExerciseCount = records.count
        answeredCorrectlyCount = records.count { $0.resolution == .answeredCorrectly }
        revealedCount = records.count { $0.resolution == .answerRevealed }
        firstTryCount = records.count { $0.firstAttemptWasCorrect }
        correctedAfterRetryCount = records.count { $0.correctedAfterRetry }
        totalAttemptCount = records.reduce(0) { $0 + $1.attemptCount }
        medianResponseTimeSeconds = Self.median(records.map(\.responseTimeSeconds))
        directionCounts = Self.counts(records.map(\.direction))
        answerMethodCounts = Self.counts(
            records.filter { $0.direction == .boardToSAN }.map(\.answerMethod)
        )
        perspectiveCounts = Self.counts(records.map(\.perspective))
        sessionModeCounts = Self.counts(records.map(\.sessionMode))
        selectedPhaseCounts = Self.counts(records.map(\.selectedPhase))
        featureCounts = Self.counts(records.flatMap(\.featureTags))
        errorCategoryCounts = Self.counts(records.flatMap(\.errorCategories))
        directionPerformance = Self.performance(records, by: \.direction)
        answerMethodPerformance = Self.performance(
            records.filter { $0.direction == .boardToSAN },
            by: \.answerMethod
        )
        perspectivePerformance = Self.performance(records, by: \.perspective)
        sessionModePerformance = Self.performance(records, by: \.sessionMode)
        selectedPhasePerformance = Self.performance(records, by: \.selectedPhase)
        featurePerformance = Self.featurePerformance(records)
    }

    private static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let midpoint = sorted.count / 2
        if sorted.count.isMultiple(of: 2) {
            return (sorted[midpoint - 1] + sorted[midpoint]) / 2
        }
        return sorted[midpoint]
    }

    private static func counts<Value: Hashable>(_ values: [Value]) -> [Value: Int] {
        values.reduce(into: [:]) { result, value in
            result[value, default: 0] += 1
        }
    }

    private static func performance<Value: Hashable>(
        _ records: [FluencyExerciseRecord],
        by keyPath: KeyPath<FluencyExerciseRecord, Value>
    ) -> [Value: FluencyPerformanceStatistics] {
        Dictionary(grouping: records, by: { $0[keyPath: keyPath] })
            .mapValues(FluencyPerformanceStatistics.init(records:))
    }

    private static func featurePerformance(
        _ records: [FluencyExerciseRecord]
    ) -> [SANFeature: FluencyPerformanceStatistics] {
        var grouped: [SANFeature: [FluencyExerciseRecord]] = [:]
        for record in records {
            for feature in record.featureTags {
                grouped[feature, default: []].append(record)
            }
        }
        return grouped.mapValues(FluencyPerformanceStatistics.init(records:))
    }
}

public enum FluencyProfileValidationError: Error, Equatable, Sendable {
    case emptyDisplayName
    case duplicateExerciseIdentifier(String)
    case duplicateSessionIdentifier(UUID)
    case invalidExerciseRecord(String)
    case invalidSessionRecord(UUID)
    case missingExerciseRecord(String)
}

public enum FluencyProfileCodingError: Error, Equatable, Sendable {
    case unsupportedSchemaVersion(Int)
}

public enum FluencyProfileMutationError: Error, Equatable, Sendable {
    case conflictingExerciseIdentifier(String)
    case conflictingSessionIdentifier(UUID)
    case staleProfileConfirmation
    case practiceSessionActive
    case latestProfileUnavailable
    case unresolvedConflict
    case readOnlyProfile
    case generationOverflow
}

public enum FluencyProfileResetReadiness: Equatable, Sendable {
    case verified(maximumHistoryGeneration: UInt64)
    case unavailable
    case unresolvedConflict
    case readOnly
}

public enum FluencyProfileResetOutcome: Equatable, Sendable {
    case unchanged
    case reset(newHistoryGeneration: UInt64)
}

/// A schema-versioned, storage-location-independent Fluency Profile.
///
/// Step 18 owns this document's domain and encoding contract. File placement,
/// coordinated writes, and conflict-version discovery are supplied by Steps 19
/// and 20 rather than being hidden inside this value type.
public struct FluencyProfile: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 2

    public private(set) var schemaVersion: Int
    public let identifier: UUID
    public private(set) var displayName: String
    public let createdAt: Date
    public private(set) var modifiedAt: Date
    /// The last app-recorded change to practice history. Unlike `modifiedAt`,
    /// changing remembered practice choices does not advance this value. Step
    /// 19 uses it to choose between independently created local and iCloud
    /// profiles without mistaking a settings change for newer learning data.
    public private(set) var historyModifiedAt: Date
    public private(set) var historyGeneration: UInt64
    public private(set) var rememberedPracticeConfiguration: TrainingSessionConfiguration
    public private(set) var exerciseRecords: [FluencyExerciseRecord]
    public private(set) var recentSessions: [FluencySessionRecord]

    public var statistics: FluencyProfileStatistics {
        FluencyProfileStatistics(records: exerciseRecords)
    }

    public var hasPracticeHistory: Bool {
        !exerciseRecords.isEmpty || !recentSessions.isEmpty
    }

    public init(
        identifier: UUID = UUID(),
        displayName: String,
        createdAt: Date = Date(),
        historyModifiedAt: Date? = nil,
        historyGeneration: UInt64 = 0,
        rememberedPracticeConfiguration: TrainingSessionConfiguration,
        exerciseRecords: [FluencyExerciseRecord] = [],
        recentSessions: [FluencySessionRecord] = []
    ) throws {
        schemaVersion = Self.currentSchemaVersion
        self.identifier = identifier
        self.displayName = displayName
        self.createdAt = createdAt
        modifiedAt = createdAt
        self.historyModifiedAt = historyModifiedAt ?? Self.latestHistoryDate(
            createdAt: createdAt,
            exerciseRecords: exerciseRecords,
            recentSessions: recentSessions
        )
        self.historyGeneration = historyGeneration
        self.rememberedPracticeConfiguration = rememberedPracticeConfiguration
        self.exerciseRecords = exerciseRecords
        self.recentSessions = recentSessions
        try validate()
    }

    public mutating func updateRememberedPracticeConfiguration(
        _ configuration: TrainingSessionConfiguration,
        at date: Date = Date()
    ) {
        rememberedPracticeConfiguration = configuration
        modifiedAt = date
    }

    public mutating func recordExercise(
        _ record: FluencyExerciseRecord,
        at date: Date = Date()
    ) throws {
        if let existing = exerciseRecords.first(where: { $0.id == record.id }) {
            guard existing == record else {
                throw FluencyProfileMutationError.conflictingExerciseIdentifier(record.id)
            }
            return
        }
        try Self.validate(record)
        exerciseRecords.append(record)
        modifiedAt = date
        historyModifiedAt = date
    }

    public mutating func recordSession(
        _ session: FluencySessionRecord,
        at date: Date = Date()
    ) throws {
        // A session without a completed exercise has no durable learning facts.
        // Treat it as a cancellation rather than creating a zero-of-zero entry.
        guard session.completedExerciseCount > 0 else { return }
        if let existing = recentSessions.first(where: { $0.id == session.id }) {
            guard existing == session else {
                throw FluencyProfileMutationError.conflictingSessionIdentifier(session.id)
            }
            return
        }
        try Self.validate(session)
        let recordIdentifiers = Set(exerciseRecords.map(\.id))
        for identifier in session.exerciseRecordIdentifiers where !recordIdentifiers.contains(identifier) {
            throw FluencyProfileValidationError.missingExerciseRecord(identifier)
        }
        try Self.validate(session, against: exerciseRecords)
        recentSessions.append(session)
        modifiedAt = date
        historyModifiedAt = date
    }

    @discardableResult
    public mutating func resetStatistics(
        expectedProfileIdentifier: UUID,
        isPracticeSessionActive: Bool,
        readiness: FluencyProfileResetReadiness,
        at date: Date = Date()
    ) throws -> FluencyProfileResetOutcome {
        guard expectedProfileIdentifier == identifier else {
            throw FluencyProfileMutationError.staleProfileConfirmation
        }
        guard !isPracticeSessionActive else {
            throw FluencyProfileMutationError.practiceSessionActive
        }
        guard hasPracticeHistory else { return .unchanged }

        let maximumGeneration: UInt64
        switch readiness {
        case let .verified(generation):
            maximumGeneration = max(generation, historyGeneration)
        case .unavailable:
            throw FluencyProfileMutationError.latestProfileUnavailable
        case .unresolvedConflict:
            throw FluencyProfileMutationError.unresolvedConflict
        case .readOnly:
            throw FluencyProfileMutationError.readOnlyProfile
        }
        guard maximumGeneration < UInt64.max else {
            throw FluencyProfileMutationError.generationOverflow
        }

        historyGeneration = maximumGeneration + 1
        exerciseRecords.removeAll()
        recentSessions.removeAll()
        modifiedAt = date
        historyModifiedAt = date
        return .reset(newHistoryGeneration: historyGeneration)
    }

    public func validate() throws {
        guard !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw FluencyProfileValidationError.emptyDisplayName
        }
        var exerciseIdentifiers = Set<String>()
        for record in exerciseRecords {
            guard exerciseIdentifiers.insert(record.id).inserted else {
                throw FluencyProfileValidationError.duplicateExerciseIdentifier(record.id)
            }
            try Self.validate(record)
        }

        var sessionIdentifiers = Set<UUID>()
        for session in recentSessions {
            guard sessionIdentifiers.insert(session.id).inserted else {
                throw FluencyProfileValidationError.duplicateSessionIdentifier(session.id)
            }
            try Self.validate(session)
            for identifier in session.exerciseRecordIdentifiers where !exerciseIdentifiers.contains(identifier) {
                throw FluencyProfileValidationError.missingExerciseRecord(identifier)
            }
            try Self.validate(session, against: exerciseRecords)
        }
    }

    private static func validate(_ record: FluencyExerciseRecord) throws {
        let hasFirstSubmission = record.firstSubmittedAnswer != nil
        let validAttemptShape = record.attemptCount >= 0
            && (record.attemptCount == 0 ? !hasFirstSubmission : hasFirstSubmission)
        let validResolution = switch record.resolution {
        case .answeredCorrectly:
            record.firstAttemptWasCorrect
                ? record.attemptCount == 1
                : record.attemptCount > 1
        case .answerRevealed:
            !record.firstAttemptWasCorrect
        }
        let validFirstAnswerKind = switch (record.direction, record.firstSubmittedAnswer?.kind) {
        case (_, nil), (.boardToSAN, .san), (.sanToBoard, .coordinateMove):
            true
        case (.boardToSAN, .coordinateMove), (.sanToBoard, .san):
            false
        }
        guard !record.id.isEmpty,
              record.id.hasPrefix(record.sessionIdentifier.uuidString.lowercased() + "#"),
              !record.gameIdentifier.isEmpty,
              !record.checkpointIdentifier.isEmpty,
              record.sourcePly > 0,
              record.selectedPhase != .any,
              !record.canonicalAnswer.isEmpty,
              record.responseTimeSeconds.isFinite,
              record.responseTimeSeconds >= 0,
              validAttemptShape,
              validResolution,
              validFirstAnswerKind,
              Set(record.featureTags).count == record.featureTags.count,
              Set(record.errorCategories).count == record.errorCategories.count
        else {
            throw FluencyProfileValidationError.invalidExerciseRecord(record.id)
        }
    }

    private static func validate(_ session: FluencySessionRecord) throws {
        let validCompletion = switch session.completionReason {
        case .requestedExercisesCompleted:
            session.completedExerciseCount == session.requestedExerciseCount
                && session.completedRoundCount == session.requestedRoundCount
        case .stoppedEarly:
            true
        }
        guard !session.gameIdentifier.isEmpty,
              !session.checkpointIdentifier.isEmpty,
              session.selectedPhase != .any,
              session.completedAt >= session.startedAt,
              session.requestedRoundCount >= 0,
              session.completedRoundCount >= 0,
              session.completedRoundCount <= session.requestedRoundCount,
              session.requestedExerciseCount >= 0,
              session.completedExerciseCount <= session.requestedExerciseCount,
              validCompletion,
              Set(session.exerciseRecordIdentifiers).count == session.exerciseRecordIdentifiers.count
        else {
            throw FluencyProfileValidationError.invalidSessionRecord(session.id)
        }
    }

    private static func validate(
        _ session: FluencySessionRecord,
        against records: [FluencyExerciseRecord]
    ) throws {
        let recordsByIdentifier = Dictionary(uniqueKeysWithValues: records.map { ($0.id, $0) })
        for identifier in session.exerciseRecordIdentifiers {
            guard let record = recordsByIdentifier[identifier],
                  record.sessionIdentifier == session.id,
                  record.completedAt >= session.startedAt,
                  record.completedAt <= session.completedAt,
                  record.gameIdentifier == session.gameIdentifier,
                  record.checkpointIdentifier == session.checkpointIdentifier,
                  record.sessionMode == session.configuration.mode,
                  record.sessionLength == session.configuration.length,
                  record.selectedPhase == session.selectedPhase,
                  record.perspective == session.configuration.perspective,
                  (record.direction == .boardToSAN
                      ? record.answerMethod == session.configuration.answerMethod
                      : record.answerMethod == .typed)
            else {
                throw FluencyProfileValidationError.invalidSessionRecord(session.id)
            }
        }
    }

    private enum CodingKeys: String, CodingKey {
        case schemaVersion
        case identifier
        case displayName
        case createdAt
        case modifiedAt
        case historyModifiedAt
        case historyGeneration
        case rememberedPracticeConfiguration
        case exerciseRecords
        case recentSessions
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedVersion = try container.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 0
        guard (0...Self.currentSchemaVersion).contains(decodedVersion) else {
            throw FluencyProfileCodingError.unsupportedSchemaVersion(decodedVersion)
        }

        schemaVersion = Self.currentSchemaVersion
        identifier = try container.decode(UUID.self, forKey: .identifier)
        displayName = try container.decode(String.self, forKey: .displayName)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        modifiedAt = try container.decodeIfPresent(Date.self, forKey: .modifiedAt) ?? createdAt
        historyGeneration = try container.decodeIfPresent(UInt64.self, forKey: .historyGeneration) ?? 0
        rememberedPracticeConfiguration = try container.decode(
            TrainingSessionConfiguration.self,
            forKey: .rememberedPracticeConfiguration
        )
        exerciseRecords = try container.decodeIfPresent(
            [FluencyExerciseRecord].self,
            forKey: .exerciseRecords
        ) ?? []
        recentSessions = try container.decodeIfPresent(
            [FluencySessionRecord].self,
            forKey: .recentSessions
        ) ?? []
        historyModifiedAt = try container.decodeIfPresent(Date.self, forKey: .historyModifiedAt)
            ?? Self.latestHistoryDate(
                createdAt: createdAt,
                exerciseRecords: exerciseRecords,
                recentSessions: recentSessions
            )
        try validate()
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(Self.currentSchemaVersion, forKey: .schemaVersion)
        try container.encode(identifier, forKey: .identifier)
        try container.encode(displayName, forKey: .displayName)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(modifiedAt, forKey: .modifiedAt)
        try container.encode(historyModifiedAt, forKey: .historyModifiedAt)
        try container.encode(historyGeneration, forKey: .historyGeneration)
        try container.encode(rememberedPracticeConfiguration, forKey: .rememberedPracticeConfiguration)
        try container.encode(exerciseRecords, forKey: .exerciseRecords)
        try container.encode(recentSessions, forKey: .recentSessions)
    }

    private static func latestHistoryDate(
        createdAt: Date,
        exerciseRecords: [FluencyExerciseRecord],
        recentSessions: [FluencySessionRecord]
    ) -> Date {
        (exerciseRecords.map(\.completedAt) + recentSessions.map(\.completedAt)).max()
            ?? createdAt
    }
}

private extension FluencyErrorCategory {
    init(_ category: SANErrorCategory) {
        self = switch category {
        case .piece: .piece
        case .capture: .capture
        case .destination: .destination
        case .disambiguation: .disambiguation
        case .pawnFile: .pawnFile
        case .castling: .castling
        case .promotion: .promotion
        case .check: .check
        case .mate: .mate
        case .caseMismatch: .caseMismatch
        case .malformed: .malformed
        }
    }
}

private extension FluencyExerciseResolution {
    init(_ resolution: TrainingExerciseResolution) {
        self = switch resolution {
        case .answeredCorrectly: .answeredCorrectly
        case .answerRevealed: .answerRevealed
        }
    }
}

private extension FluencySessionCompletionReason {
    init(_ reason: TrainingCompletionReason) {
        self = switch reason {
        case .requestedExercisesCompleted: .requestedExercisesCompleted
        case .stoppedEarly: .stoppedEarly
        }
    }
}
