import Foundation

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
    public static let currentSchemaVersion = 1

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
        let decodedVersion = try container.decode(Int.self, forKey: .schemaVersion)
        guard decodedVersion == Self.currentSchemaVersion else {
            throw FluencyProfileCodingError.unsupportedSchemaVersion(decodedVersion)
        }

        schemaVersion = Self.currentSchemaVersion
        identifier = try container.decode(UUID.self, forKey: .identifier)
        displayName = try container.decode(String.self, forKey: .displayName)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        modifiedAt = try container.decode(Date.self, forKey: .modifiedAt)
        historyModifiedAt = try container.decode(Date.self, forKey: .historyModifiedAt)
        historyGeneration = try container.decode(UInt64.self, forKey: .historyGeneration)
        rememberedPracticeConfiguration = try container.decode(
            TrainingSessionConfiguration.self,
            forKey: .rememberedPracticeConfiguration
        )
        exerciseRecords = try container.decode(
            [FluencyExerciseRecord].self,
            forKey: .exerciseRecords
        )
        recentSessions = try container.decode(
            [FluencySessionRecord].self,
            forKey: .recentSessions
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
