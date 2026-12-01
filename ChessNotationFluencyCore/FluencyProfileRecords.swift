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
/// successful answer during encoding or aggregation.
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
