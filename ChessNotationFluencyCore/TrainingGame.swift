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

/// A selected and validated consecutive slice of a real game.
public struct TrainingSessionInput: Equatable, Sendable {
    public let game: TrainingGame
    public let configuration: TrainingSessionConfiguration
    public let firstLearnerPly: Int
    public let exercises: [ValidatedTrainingPly]

    /// The opponent move replayed immediately before the first exercise, if one exists.
    public let orientationMove: ValidatedTrainingPly?

    internal let exerciseIndices: [Int]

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
        guard let firstIndex = game.plies.firstIndex(where: { $0.record.ply == selectedFirstPly }) else {
            throw TrainingSessionInputError.firstLearnerPlyOutOfRange(selectedFirstPly)
        }
        guard game.plies[firstIndex].record.side == learnerColor else {
            throw TrainingSessionInputError.firstPlyBelongsToOpponent(
                ply: selectedFirstPly,
                expected: learnerColor,
                actual: game.plies[firstIndex].record.side
            )
        }

        let indices = game.plies.indices
            .dropFirst(firstIndex)
            .filter { game.plies[$0].record.side == learnerColor }
            .prefix(configuration.moveCount.rawValue)
        let selectedIndices = Array(indices)
        guard selectedIndices.count == configuration.moveCount.rawValue else {
            throw TrainingSessionInputError.insufficientLearnerMoves(
                requested: configuration.moveCount.rawValue,
                available: selectedIndices.count
            )
        }

        let orientationMove: ValidatedTrainingPly?
        if firstIndex > 0 {
            let predecessor = game.plies[firstIndex - 1]
            guard predecessor.record.side == learnerColor.opposite else {
                throw TrainingSessionInputError.missingPrecedingOpponentMove(selectedFirstPly)
            }
            orientationMove = predecessor
        } else {
            orientationMove = nil
        }

        self.game = game
        self.configuration = configuration
        self.firstLearnerPly = selectedFirstPly
        self.exercises = selectedIndices.map { game.plies[$0] }
        self.orientationMove = orientationMove
        self.exerciseIndices = selectedIndices
    }
}

/// Validation failures for a requested game slice.
public enum TrainingSessionInputError: Error, Equatable, Sendable {
    case noMovesForPerspective(TrainingPerspective)
    case firstLearnerPlyOutOfRange(Int)
    case firstPlyBelongsToOpponent(ply: Int, expected: PieceColor, actual: PieceColor)
    case missingPrecedingOpponentMove(Int)
    case insufficientLearnerMoves(requested: Int, available: Int)
}
