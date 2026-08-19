import ChessCore
import Foundation

/// An app-owned, display-ready move record independent of PGN annotations.
public struct TrainingMoveRecord: Identifiable, Equatable, Sendable {
    public let ply: Int
    public let fullMoveNumber: Int
    public let side: PieceColor
    public let move: Move
    public let canonicalSAN: String

    public var id: Int { ply }

    public init(
        ply: Int,
        fullMoveNumber: Int,
        side: PieceColor,
        move: Move,
        canonicalSAN: String
    ) {
        self.ply = ply
        self.fullMoveNumber = fullMoveNumber
        self.side = side
        self.move = move
        self.canonicalSAN = canonicalSAN
    }

    public init(_ record: PGNMoveRecord) {
        self.init(
            ply: record.ply,
            fullMoveNumber: record.moveNumber,
            side: record.color,
            move: record.move,
            canonicalSAN: record.san
        )
    }

    public init(_ record: ChessMoveRecord) {
        self.init(
            ply: record.ply,
            fullMoveNumber: record.fullMoveNumber,
            side: record.side,
            move: record.move,
            canonicalSAN: record.san
        )
    }
}

/// A validated ply together with the exact position needed to grade and replay it.
public struct ValidatedTrainingPly: Identifiable, Equatable, Sendable {
    public let record: TrainingMoveRecord
    public let preMovePosition: Position
    public let features: Set<SANFeature>

    public var id: Int { record.ply }

    public init(
        record: TrainingMoveRecord,
        preMovePosition: Position,
        features: Set<SANFeature>
    ) {
        self.record = record
        self.preMovePosition = preMovePosition
        self.features = features
    }
}

/// Validation failures for app-owned game input.
public enum TrainingGameValidationError: Error, Equatable, Sendable {
    case emptyIdentifier
    case emptyMainline
    case unexpectedPly(expected: Int, actual: Int)
    case unexpectedMoveNumber(ply: Int, expected: Int, actual: Int)
    case unexpectedSide(ply: Int, expected: PieceColor, actual: PieceColor)
    case illegalMove(ply: Int, move: Move)
    case noncanonicalSAN(ply: Int, expected: String, actual: String)
    case finalPositionMismatch
}

/// A real-game mainline that has been replayed and checked at the app boundary.
///
/// Even `PGNGame` input is validated again here so downstream session code can
/// treat every position, move, and canonical SAN string as trusted.
public struct TrainingGame: Equatable, Sendable {
    public let identifier: String
    public let initialPosition: Position
    public let plies: [ValidatedTrainingPly]
    public let finalPosition: Position

    public var records: [TrainingMoveRecord] {
        plies.map(\.record)
    }

    public init(identifier: String, pgnGame: PGNGame) throws {
        try self.init(
            identifier: identifier,
            initialPosition: pgnGame.initialPosition,
            records: pgnGame.moveRecords.map(TrainingMoveRecord.init),
            expectedFinalPosition: pgnGame.finalPosition
        )
    }

    public init(
        identifier: String,
        initialPosition: Position,
        records: [PGNMoveRecord]
    ) throws {
        try self.init(
            identifier: identifier,
            initialPosition: initialPosition,
            records: records.map(TrainingMoveRecord.init)
        )
    }

    public init(
        identifier: String,
        initialPosition: Position,
        records: [ChessMoveRecord]
    ) throws {
        try self.init(
            identifier: identifier,
            initialPosition: initialPosition,
            records: records.map(TrainingMoveRecord.init)
        )
    }

    public init(
        identifier: String,
        initialPosition: Position,
        records: [TrainingMoveRecord]
    ) throws {
        try self.init(
            identifier: identifier,
            initialPosition: initialPosition,
            records: records,
            expectedFinalPosition: nil
        )
    }

    private init(
        identifier: String,
        initialPosition: Position,
        records: [TrainingMoveRecord],
        expectedFinalPosition: Position?
    ) throws {
        guard !identifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw TrainingGameValidationError.emptyIdentifier
        }
        guard !records.isEmpty else {
            throw TrainingGameValidationError.emptyMainline
        }

        let game = Game(position: initialPosition)
        let serializer = SANSerializer()
        let analyzer = SANFeatureAnalyzer()
        var validatedPlies: [ValidatedTrainingPly] = []
        validatedPlies.reserveCapacity(records.count)

        for (offset, record) in records.enumerated() {
            let expectedPly = offset + 1
            guard record.ply == expectedPly else {
                throw TrainingGameValidationError.unexpectedPly(
                    expected: expectedPly,
                    actual: record.ply
                )
            }
            guard record.fullMoveNumber == game.position.counter.fullMoves else {
                throw TrainingGameValidationError.unexpectedMoveNumber(
                    ply: record.ply,
                    expected: game.position.counter.fullMoves,
                    actual: record.fullMoveNumber
                )
            }
            guard record.side == game.position.state.turn else {
                throw TrainingGameValidationError.unexpectedSide(
                    ply: record.ply,
                    expected: game.position.state.turn,
                    actual: record.side
                )
            }
            guard game.legalMoves.contains(record.move) else {
                throw TrainingGameValidationError.illegalMove(
                    ply: record.ply,
                    move: record.move
                )
            }

            let canonicalSAN = serializer.san(for: record.move, in: game)
            guard record.canonicalSAN == canonicalSAN else {
                throw TrainingGameValidationError.noncanonicalSAN(
                    ply: record.ply,
                    expected: canonicalSAN,
                    actual: record.canonicalSAN
                )
            }

            let positionBeforeMove = game.position
            let featureAnalysis = try analyzer.analyze(
                move: record.move,
                in: positionBeforeMove
            )
            validatedPlies.append(
                ValidatedTrainingPly(
                    record: record,
                    preMovePosition: positionBeforeMove,
                    features: featureAnalysis.features
                )
            )
            game.apply(move: record.move)
        }

        if let expectedFinalPosition, expectedFinalPosition != game.position {
            throw TrainingGameValidationError.finalPositionMismatch
        }

        self.identifier = identifier
        self.initialPosition = initialPosition
        self.plies = validatedPlies
        self.finalPosition = game.position
    }
}

/// One graded source-game ply in the session plan. Direction is attached to
/// the exercise rather than the whole session so Mixed can alternate naturally.
public struct PlannedTrainingExercise: Identifiable, Equatable, Sendable {
    public let ply: ValidatedTrainingPly
    public let direction: TrainingDirection
    public let answerMethod: TrainingAnswerMethod
    public let roundNumber: Int
    public let isSelectedSide: Bool

    public var id: Int { ply.id }
    public var record: TrainingMoveRecord { ply.record }
    public var preMovePosition: Position { ply.preMovePosition }
    public var features: Set<SANFeature> { ply.features }
}

/// A selected and validated consecutive slice of a real game.
public struct TrainingSessionInput: Equatable, Sendable {
    public let game: TrainingGame
    public let configuration: TrainingSessionConfiguration
    public let firstLearnerPly: Int
    public let exercises: [PlannedTrainingExercise]
    public let requestedRoundCount: Int
    public let sourceRoundCount: Int

    /// The source move replayed immediately before the first exercise, if one exists.
    public let orientationMove: ValidatedTrainingPly?

    internal let exerciseIndices: [Int]
    internal let sessionEndIndex: Int
    internal let roundEndIndices: [Int]

    public init(
        game: TrainingGame,
        configuration: TrainingSessionConfiguration,
        firstLearnerPly: Int? = nil
    ) throws {
        let learnerColor = configuration.perspective.pieceColor
        guard let selectedFirstPly = firstLearnerPly
            ?? game.plies.first(where: { $0.record.side == learnerColor })?.record.ply
        else {
            throw TrainingSessionInputError.noMovesForPerspective(configuration.perspective)
        }
        guard let firstLearnerIndex = game.plies.firstIndex(where: {
            $0.record.ply == selectedFirstPly
        }) else {
            throw TrainingSessionInputError.firstLearnerPlyOutOfRange(selectedFirstPly)
        }
        guard game.plies[firstLearnerIndex].record.side == learnerColor else {
            throw TrainingSessionInputError.firstPlyBelongsToOpponent(
                ply: selectedFirstPly,
                expected: learnerColor,
                actual: game.plies[firstLearnerIndex].record.side
            )
        }

        let roundStartIndex: Int
        let requestedRoundCount: Int
        switch configuration.length {
        case .fullGame:
            roundStartIndex = 0
            requestedRoundCount = Set(game.plies.map { $0.record.fullMoveNumber }).count
        case let .rounds(count):
            if game.plies[firstLearnerIndex].record.side == .white {
                roundStartIndex = firstLearnerIndex
            } else {
                guard firstLearnerIndex > 0,
                      game.plies[firstLearnerIndex - 1].record.side == .white,
                      game.plies[firstLearnerIndex - 1].record.fullMoveNumber
                        == game.plies[firstLearnerIndex].record.fullMoveNumber
                else {
                    throw TrainingSessionInputError.invalidRoundStart(selectedFirstPly)
                }
                roundStartIndex = firstLearnerIndex - 1
            }
            requestedRoundCount = count.rawValue
        }

        let availableRoundNumbers = game.plies[roundStartIndex...].reduce(into: [Int]()) {
            if $0.last != $1.record.fullMoveNumber {
                $0.append($1.record.fullMoveNumber)
            }
        }
        let selectedRoundNumbers: [Int]
        switch configuration.length {
        case .fullGame:
            selectedRoundNumbers = availableRoundNumbers
        case .rounds:
            selectedRoundNumbers = Array(availableRoundNumbers.prefix(requestedRoundCount))
            guard selectedRoundNumbers.count == requestedRoundCount else {
                throw TrainingSessionInputError.insufficientRounds(
                    requested: requestedRoundCount,
                    available: selectedRoundNumbers.count
                )
            }
        }

        let selectedRoundSet = Set(selectedRoundNumbers)
        let sessionIndices = game.plies.indices.filter { index in
            index >= roundStartIndex
                && selectedRoundSet.contains(game.plies[index].record.fullMoveNumber)
        }
        guard let sessionEndIndex = sessionIndices.last else {
            throw TrainingSessionInputError.noExercises
        }

        let exerciseIndices: [Int]
        switch configuration.mode {
        case .mixed:
            exerciseIndices = sessionIndices
        case .boardToSAN, .sanToBoard:
            exerciseIndices = sessionIndices.filter {
                game.plies[$0].record.side == learnerColor
            }
        }
        guard !exerciseIndices.isEmpty else {
            throw TrainingSessionInputError.noExercises
        }

        let firstRoundNumber = selectedRoundNumbers[0]
        let exercises = exerciseIndices.map { index -> PlannedTrainingExercise in
            let ply = game.plies[index]
            let isSelectedSide = ply.record.side == learnerColor
            let direction: TrainingDirection = switch configuration.mode {
            case .mixed:
                isSelectedSide ? .sanToBoard : .boardToSAN
            case .boardToSAN:
                .boardToSAN
            case .sanToBoard:
                .sanToBoard
            }
            return PlannedTrainingExercise(
                ply: ply,
                direction: direction,
                answerMethod: direction == .boardToSAN ? configuration.answerMethod : .typed,
                roundNumber: ply.record.fullMoveNumber - firstRoundNumber + 1,
                isSelectedSide: isSelectedSide
            )
        }

        let firstExerciseIndex = exerciseIndices[0]
        let orientationMove = firstExerciseIndex > 0
            ? game.plies[firstExerciseIndex - 1]
            : nil

        self.game = game
        self.configuration = configuration
        self.firstLearnerPly = selectedFirstPly
        self.exercises = exercises
        self.requestedRoundCount = requestedRoundCount
        self.sourceRoundCount = selectedRoundNumbers.count
        self.orientationMove = orientationMove
        self.exerciseIndices = exerciseIndices
        self.sessionEndIndex = sessionEndIndex
        self.roundEndIndices = selectedRoundNumbers.compactMap { roundNumber in
            sessionIndices.last(where: {
                game.plies[$0].record.fullMoveNumber == roundNumber
            })
        }
    }
}

/// Validation failures for a requested game slice.
public enum TrainingSessionInputError: Error, Equatable, Sendable {
    case noMovesForPerspective(TrainingPerspective)
    case firstLearnerPlyOutOfRange(Int)
    case firstPlyBelongsToOpponent(ply: Int, expected: PieceColor, actual: PieceColor)
    case missingPrecedingOpponentMove(Int)
    case insufficientLearnerMoves(requested: Int, available: Int)
    case invalidRoundStart(Int)
    case insufficientRounds(requested: Int, available: Int)
    case noExercises
}
