import ChessCore

/// Explicit states in the deterministic training lifecycle.
public enum TrainingSessionPhase: String, CaseIterable, Equatable, Sendable {
    case orienting
    case presentingLearnerMove
    case awaitingSAN
    case awaitingBoardMove
    case showingCorrection
    case completedExercise
    case replayingOpponent
    case paused
    case completed
}

/// Why a training session reached its terminal state.
public enum TrainingCompletionReason: String, Equatable, Sendable {
    case requestedExercisesCompleted
    case stoppedEarly
}

/// The stable, UI-independent description of one graded source-game task.
public struct TrainingExercise: Identifiable, Equatable, Sendable {
    public let gameIdentifier: String
    public let record: TrainingMoveRecord
    public let preMovePosition: Position
    public let features: Set<SANFeature>
    public let direction: TrainingDirection
    public let answerMethod: TrainingAnswerMethod
    public let roundNumber: Int
    public let isSelectedSide: Bool

    public var id: String {
        "\(gameIdentifier)#\(record.ply)"
    }

    init(gameIdentifier: String, plan: PlannedTrainingExercise) {
        self.gameIdentifier = gameIdentifier
        self.record = plan.record
        self.preMovePosition = plan.preMovePosition
        self.features = plan.features
        self.direction = plan.direction
        self.answerMethod = plan.answerMethod
        self.roundNumber = plan.roundNumber
        self.isSelectedSide = plan.isSelectedSide
    }
}

/// The value supplied by the learner on one attempt.
public enum TrainingAttemptAnswer: Equatable, Sendable {
    case san(String)
    case boardMove(Move)
}

/// The result of one attempt without any timeline mutation implied.
public enum TrainingAttemptOutcome: Equatable, Sendable {
    case correct
    case incorrectSAN([SANErrorCategory])
    case wrongBoardMove
    case illegalBoardMove
}

/// How an exercise ended. Revealing an answer is intentionally distinct from
/// solving it so summaries and future progress records never award false credit.
public enum TrainingExerciseResolution: String, Equatable, Sendable {
    case answeredCorrectly
    case answerRevealed
}

/// One answer or board-move attempt made during an exercise.
public struct TrainingAttempt: Equatable, Sendable {
    public let answer: TrainingAttemptAnswer
    public let outcome: TrainingAttemptOutcome

    public init(answer: TrainingAttemptAnswer, outcome: TrainingAttemptOutcome) {
        self.answer = answer
        self.outcome = outcome
    }
}

/// Durable facts produced when an exercise is solved or its answer is revealed.
public struct TrainingExerciseResult: Identifiable, Equatable, Sendable {
    public let exercise: TrainingExercise
    public let direction: TrainingDirection
    public let answerMethod: TrainingAnswerMethod
    public let resolution: TrainingExerciseResolution
    public let attempts: [TrainingAttempt]

    public var id: String { exercise.id }
    public var firstAttempt: TrainingAttempt? { attempts.first }
    public var firstAttemptWasCorrect: Bool {
        resolution == .answeredCorrectly && firstAttempt?.outcome == .correct
    }
    public var requiredCorrection: Bool {
        attempts.contains { attempt in
            switch attempt.outcome {
            case .correct:
                false
            case .incorrectSAN, .wrongBoardMove, .illegalBoardMove:
                true
            }
        }
    }
    public var correctedAfterRetry: Bool {
        resolution == .answeredCorrectly && requiredCorrection
    }
    public var answerWasRevealed: Bool { resolution == .answerRevealed }

    public init(
        exercise: TrainingExercise,
        direction: TrainingDirection,
        answerMethod: TrainingAnswerMethod,
        resolution: TrainingExerciseResolution = .answeredCorrectly,
        attempts: [TrainingAttempt]
    ) {
        switch resolution {
        case .answeredCorrectly:
            precondition(attempts.last?.outcome == .correct)
        case .answerRevealed:
            precondition(!attempts.contains { $0.outcome == .correct })
        }
        self.exercise = exercise
        self.direction = direction
        self.answerMethod = answerMethod
        self.resolution = resolution
        self.attempts = attempts
    }
}

/// Feedback for the current exercise. Incorrect feedback never reveals or applies
/// a different source move.
public enum TrainingFeedback: Equatable, Sendable {
    case sanCorrection(SANAssessment)
    case wrongBoardMove(Move)
    case illegalBoardMove(Move)
    case correct(canonicalSAN: String)
    case answerRevealed(canonicalSAN: String)
}

/// Terminal session facts available to a summary or persistence layer.
public struct TrainingSessionCompletion: Equatable, Sendable {
    public let reason: TrainingCompletionReason
    public let requestedRoundCount: Int
    public let completedRoundCount: Int
    public let requestedExerciseCount: Int
    public let results: [TrainingExerciseResult]

    public var completedExerciseCount: Int { results.count }

    public init(
        reason: TrainingCompletionReason,
        requestedRoundCount: Int,
        completedRoundCount: Int,
        requestedExerciseCount: Int,
        results: [TrainingExerciseResult]
    ) {
        self.reason = reason
        self.requestedRoundCount = requestedRoundCount
        self.completedRoundCount = completedRoundCount
        self.requestedExerciseCount = requestedExerciseCount
        self.results = results
    }
}

/// A scoresheet cell whose SAN may be deliberately hidden during recall.
public struct TrainingScoresheetEntry: Identifiable, Equatable, Sendable {
    public let record: TrainingMoveRecord
    public let displayedSAN: String?
    public let isLearnerMove: Bool
    public let isCurrent: Bool

    public var id: Int { record.ply }

    public init(
        record: TrainingMoveRecord,
        displayedSAN: String?,
        isLearnerMove: Bool,
        isCurrent: Bool
    ) {
        self.record = record
        self.displayedSAN = displayedSAN
        self.isLearnerMove = isLearnerMove
        self.isCurrent = isCurrent
    }
}

/// Result of a concrete board attempt in SAN-to-Board practice.
public enum TrainingBoardMoveAssessment: Equatable, Sendable {
    case correct
    case wrong
    case illegal
}

/// Invalid calls against the explicit session state machine.
public enum TrainingSessionEngineError: Error, Equatable, Sendable {
    case invalidTransition(action: String, phase: TrainingSessionPhase)
    case sourceTimelineMismatch(ply: Int)
}

/// A value-semantic, deterministic real-game training state machine.
///
/// SwiftUI, clocks, persistence, animation timing, and random catalog selection
/// intentionally live outside this type. A UI advances presentation states only
/// after its corresponding animation or feedback presentation is complete.
public struct TrainingSessionEngine: Sendable {
    public let input: TrainingSessionInput

    public private(set) var phase: TrainingSessionPhase
    public private(set) var position: Position
    public private(set) var results: [TrainingExerciseResult]
    public private(set) var feedback: TrainingFeedback?
    public private(set) var completion: TrainingSessionCompletion?

    private var currentExerciseOffset: Int
    private var appliedRecordCount: Int
    private var attemptsForCurrentExercise: [TrainingAttempt]
    private var resumePhase: TrainingSessionPhase?

    public var configuration: TrainingSessionConfiguration { input.configuration }
    public var boardOrientation: PieceColor { configuration.perspective.pieceColor }

    public var canRevealAnswer: Bool {
        phase == .awaitingSAN || phase == .awaitingBoardMove || phase == .showingCorrection
    }

    public var currentExercise: TrainingExercise? {
        guard phase != .completed else { return nil }
        let plan = input.exercises[currentExerciseOffset]
        return TrainingExercise(gameIdentifier: input.game.identifier, plan: plan)
    }

    public var currentDirection: TrainingDirection? { currentExercise?.direction }
    public var requestedRoundCount: Int { input.requestedRoundCount }
    public var requestedExerciseCount: Int { input.exercises.count }
    public var hasLearnerActivity: Bool {
        !results.isEmpty || !attemptsForCurrentExercise.isEmpty
    }
    public var completedRoundCount: Int {
        // Watch & Write applies the source move before the learner answers.
        // A round needs both its source moves and all of its exercise results.
        let firstUnresolvedPlyIndex = input.exerciseIndices.dropFirst(results.count).first
        let completedPrefix = min(appliedRecordCount, firstUnresolvedPlyIndex ?? appliedRecordCount)
        return input.roundEndIndices.prefix(while: { $0 < completedPrefix }).count
    }

    /// The move the UI should currently animate, or `nil` while awaiting input.
    public var presentationMove: TrainingMoveRecord? {
        switch phase {
        case .orienting:
            input.orientationMove?.record
        case .presentingLearnerMove:
            currentExercise?.direction == .boardToSAN ? currentExercise?.record : nil
        case .replayingOpponent:
            nextAutomaticRecord()?.record
        default:
            nil
        }
    }

    /// Cumulative source-game context with future moves omitted and Board-to-SAN
    /// answers redacted until the exercise is complete.
    public var scoresheet: [TrainingScoresheetEntry] {
        guard !input.game.plies.isEmpty else { return [] }
        let currentTargetIndex = input.exerciseIndices[currentExerciseOffset]
        let activeIndex: Int?
        let upperBound: Int

        let presentationPhase = phase == .paused ? resumePhase ?? .paused : phase
        switch presentationPhase {
        case .orienting:
            activeIndex = currentTargetIndex - 1
            upperBound = currentTargetIndex - 1
        case .replayingOpponent:
            activeIndex = min(appliedRecordCount, input.game.plies.count - 1)
            upperBound = activeIndex ?? currentTargetIndex
        case .completed:
            activeIndex = nil
            upperBound = max(0, appliedRecordCount - 1)
        default:
            activeIndex = currentTargetIndex
            upperBound = currentTargetIndex
        }

        guard upperBound >= 0 else { return [] }
        let completedPlyIDs = Set(results.map { $0.exercise.record.ply })
        return input.game.plies[0...upperBound].enumerated().map { index, ply in
            let isLearnerMove = ply.record.side == boardOrientation
            let shouldHideCurrentBoardToSAN = currentExercise?.direction == .boardToSAN
                && index == currentTargetIndex
                && !completedPlyIDs.contains(ply.record.ply)
            return TrainingScoresheetEntry(
                record: ply.record,
                displayedSAN: shouldHideCurrentBoardToSAN ? nil : ply.record.canonicalSAN,
                isLearnerMove: isLearnerMove,
                isCurrent: index == activeIndex
            )
        }
    }

    public init(input: TrainingSessionInput) {
        self.input = input
        self.currentExerciseOffset = 0
        self.results = []
        self.feedback = nil
        self.completion = nil
        self.attemptsForCurrentExercise = []
        self.resumePhase = nil

        let firstTargetIndex = input.exerciseIndices[0]
        if let orientationMove = input.orientationMove {
            self.phase = .orienting
            self.position = orientationMove.preMovePosition
            self.appliedRecordCount = firstTargetIndex - 1
        } else {
            self.phase = .presentingLearnerMove
            self.position = input.exercises[0].preMovePosition
            self.appliedRecordCount = firstTargetIndex
        }
    }

    /// Advances an automatic presentation or acknowledged correct-answer state.
    public mutating func advancePresentation() throws {
        switch phase {
        case .orienting:
            let targetIndex = input.exerciseIndices[currentExerciseOffset]
            try applySourceRecord(at: targetIndex - 1)
            phase = .presentingLearnerMove

        case .presentingLearnerMove:
            feedback = nil
            if currentExercise?.direction == .boardToSAN {
                try applySourceRecord(at: input.exerciseIndices[currentExerciseOffset])
                phase = .awaitingSAN
            } else {
                phase = .awaitingBoardMove
            }

        case .completedExercise:
            feedback = nil
            transitionAfterCompletedExercise()

        case .replayingOpponent:
            guard appliedRecordCount <= input.sessionEndIndex else {
                complete(reason: .requestedExercisesCompleted)
                return
            }
            try applySourceRecord(at: appliedRecordCount)
            transitionAfterAutomaticMove()

        default:
            throw TrainingSessionEngineError.invalidTransition(
                action: "advancePresentation",
                phase: phase
            )
        }
    }

    /// Grades an exact SAN submission without advancing on an incorrect answer.
    @discardableResult
    public mutating func submitSAN(_ submission: String) throws -> SANAssessment {
        guard currentExercise?.direction == .boardToSAN,
              phase == .awaitingSAN || phase == .showingCorrection,
              let exercise = currentExercise
        else {
            throw TrainingSessionEngineError.invalidTransition(action: "submitSAN", phase: phase)
        }

        let assessment = CanonicalSANGrader().assess(
            submission: submission,
            against: exercise.record.canonicalSAN
        )
        let outcome: TrainingAttemptOutcome = assessment.isCorrect
            ? .correct
            : .incorrectSAN(assessment.diagnostics.map(\.category))
        attemptsForCurrentExercise.append(
            TrainingAttempt(answer: .san(submission), outcome: outcome)
        )

        if assessment.isCorrect {
            finishCurrentExercise(exercise, resolution: .answeredCorrectly)
        } else {
            feedback = .sanCorrection(assessment)
            phase = .showingCorrection
        }
        return assessment
    }

    /// Compares a concrete learner move with the source move without mutating the
    /// board for wrong or illegal attempts.
    @discardableResult
    public mutating func submitBoardMove(_ move: Move) throws -> TrainingBoardMoveAssessment {
        guard currentExercise?.direction == .sanToBoard,
              phase == .awaitingBoardMove || phase == .showingCorrection,
              let exercise = currentExercise
        else {
            throw TrainingSessionEngineError.invalidTransition(
                action: "submitBoardMove",
                phase: phase
            )
        }

        let game = Game(position: position)
        guard game.legalMoves.contains(move) else {
            attemptsForCurrentExercise.append(
                TrainingAttempt(answer: .boardMove(move), outcome: .illegalBoardMove)
            )
            feedback = .illegalBoardMove(move)
            phase = .showingCorrection
            return .illegal
        }

        guard move == exercise.record.move else {
            attemptsForCurrentExercise.append(
                TrainingAttempt(answer: .boardMove(move), outcome: .wrongBoardMove)
            )
            feedback = .wrongBoardMove(move)
            phase = .showingCorrection
            return .wrong
        }

        attemptsForCurrentExercise.append(
            TrainingAttempt(answer: .boardMove(move), outcome: .correct)
        )
        try applySourceRecord(at: input.exerciseIndices[currentExerciseOffset])
        finishCurrentExercise(exercise, resolution: .answeredCorrectly)
        return .correct
    }

    /// Reveals the source game's canonical answer without crediting a correct
    /// learner response. Existing wrong attempts remain attached to the result.
    /// SAN-to-Board also applies the source move so the board ends in the same
    /// position as a correctly played exercise.
    @discardableResult
    public mutating func revealAnswer() throws -> String {
        guard canRevealAnswer, let exercise = currentExercise else {
            throw TrainingSessionEngineError.invalidTransition(
                action: "revealAnswer",
                phase: phase
            )
        }

        if exercise.direction == .sanToBoard {
            try applySourceRecord(at: input.exerciseIndices[currentExerciseOffset])
        }
        finishCurrentExercise(exercise, resolution: .answerRevealed)
        return exercise.record.canonicalSAN
    }

    public mutating func pause() throws {
        guard phase != .paused, phase != .completed else {
            throw TrainingSessionEngineError.invalidTransition(action: "pause", phase: phase)
        }
        resumePhase = phase
        phase = .paused
    }

    public mutating func resume() throws {
        guard phase == .paused, let resumePhase else {
            throw TrainingSessionEngineError.invalidTransition(action: "resume", phase: phase)
        }
        phase = resumePhase
        self.resumePhase = nil
    }

    /// Safely terminates from any nonterminal state and preserves completed results.
    public mutating func finishEarly() {
        guard phase != .completed else { return }
        guard results.count == requestedExerciseCount else {
            complete(reason: .stoppedEarly)
            return
        }

        // The learner has done everything asked. Finish any automatic reply
        // without making them wait for it when they end from the feedback state.
        do {
            while appliedRecordCount <= input.sessionEndIndex {
                try applySourceRecord(at: appliedRecordCount)
            }
            complete(reason: .requestedExercisesCompleted)
        } catch {
            complete(reason: .stoppedEarly)
        }
    }

    private mutating func finishCurrentExercise(
        _ exercise: TrainingExercise,
        resolution: TrainingExerciseResolution
    ) {
        results.append(
            TrainingExerciseResult(
                exercise: exercise,
                direction: exercise.direction,
                answerMethod: exercise.answerMethod,
                resolution: resolution,
                attempts: attemptsForCurrentExercise
            )
        )
        feedback = switch resolution {
        case .answeredCorrectly:
            .correct(canonicalSAN: exercise.record.canonicalSAN)
        case .answerRevealed:
            .answerRevealed(canonicalSAN: exercise.record.canonicalSAN)
        }
        phase = .completedExercise
    }

    private mutating func applySourceRecord(at index: Int) throws {
        guard input.game.plies.indices.contains(index), appliedRecordCount == index else {
            throw TrainingSessionEngineError.sourceTimelineMismatch(
                ply: input.game.plies.indices.contains(index) ? input.game.plies[index].record.ply : 0
            )
        }
        let ply = input.game.plies[index]
        guard position == ply.preMovePosition else {
            throw TrainingSessionEngineError.sourceTimelineMismatch(ply: ply.record.ply)
        }

        let game = Game(position: position)
        guard game.legalMoves.contains(ply.record.move) else {
            throw TrainingSessionEngineError.sourceTimelineMismatch(ply: ply.record.ply)
        }
        game.apply(move: ply.record.move)
        position = game.position
        appliedRecordCount = index + 1
    }

    private mutating func transitionAfterCompletedExercise() {
        let nextOffset = currentExerciseOffset + 1
        if input.exercises.indices.contains(nextOffset) {
            let nextExerciseIndex = input.exerciseIndices[nextOffset]
            if appliedRecordCount < nextExerciseIndex {
                phase = .replayingOpponent
            } else {
                currentExerciseOffset = nextOffset
                attemptsForCurrentExercise = []
                phase = .presentingLearnerMove
            }
        } else if appliedRecordCount <= input.sessionEndIndex {
            phase = .replayingOpponent
        } else {
            complete(reason: .requestedExercisesCompleted)
        }
    }

    private mutating func transitionAfterAutomaticMove() {
        let nextOffset = currentExerciseOffset + 1
        if input.exercises.indices.contains(nextOffset),
           input.exerciseIndices[nextOffset] == appliedRecordCount {
            currentExerciseOffset = nextOffset
            attemptsForCurrentExercise = []
            feedback = nil
            phase = .presentingLearnerMove
        } else if !input.exercises.indices.contains(nextOffset),
                  appliedRecordCount > input.sessionEndIndex {
            complete(reason: .requestedExercisesCompleted)
        } else {
            feedback = nil
            phase = .replayingOpponent
        }
    }

    private func nextAutomaticRecord() -> ValidatedTrainingPly? {
        guard input.game.plies.indices.contains(appliedRecordCount),
              appliedRecordCount <= input.sessionEndIndex
        else { return nil }
        return input.game.plies[appliedRecordCount]
    }

    private mutating func complete(reason: TrainingCompletionReason) {
        completion = TrainingSessionCompletion(
            reason: reason,
            requestedRoundCount: input.requestedRoundCount,
            completedRoundCount: completedRoundCount,
            requestedExerciseCount: input.exercises.count,
            results: results
        )
        feedback = nil
        resumePhase = nil
        phase = .completed
    }
}
