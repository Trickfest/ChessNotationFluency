import ChessCore

/// The translation skill practiced by a training session.
public enum TrainingDirection: String, CaseIterable, Codable, Hashable, Sendable {
    /// Observe a move on the board, then supply its canonical SAN.
    case boardToSAN

    /// Read canonical SAN, then make the represented move on the board.
    case sanToBoard
}

/// The product-level practice mode. Unlike `TrainingDirection`, which describes
/// one exercise, a mixed session deliberately alternates directions by ply.
public enum TrainingMode: String, CaseIterable, Codable, Hashable, Sendable {
    case mixed
    case boardToSAN
    case sanToBoard
}

/// The side whose moves the learner is responsible for during a session.
public enum TrainingPerspective: String, CaseIterable, Codable, Hashable, Sendable {
    case white
    case black

    /// The matching ChessCore color used for move sequencing and board orientation.
    public var pieceColor: PieceColor {
        switch self {
        case .white: .white
        case .black: .black
        }
    }
}

/// The response style used for Board-to-SAN exercises.
public enum TrainingAnswerMethod: String, CaseIterable, Codable, Hashable, Sendable {
    /// Recall SAN using a physical keyboard or the app-owned SAN keypad.
    case typed

    /// Recognize SAN from a deterministic set of plausible choices.
    case multipleChoice
}

/// The catalog phase from which a session starts.
///
/// Phase classification remains curated content metadata. The pure session
/// engine receives an already selected and validated first learner ply.
public enum TrainingPhase: String, CaseIterable, Codable, Hashable, Sendable {
    case any
    case opening
    case middlegame
    case endgame
}

/// The supported number of full-move rounds in a short version 1 session.
public enum TrainingMoveCount: Int, CaseIterable, Codable, Hashable, Sendable {
    case three = 3
    case five = 5
    case ten = 10
}

/// A session either covers a fixed number of complete White/Black rounds or
/// follows one source game from its initial position to its real result.
public enum TrainingSessionLength: Equatable, Hashable, Sendable {
    case rounds(TrainingMoveCount)
    case fullGame

    public var roundCount: TrainingMoveCount? {
        guard case let .rounds(count) = self else { return nil }
        return count
    }

    public var isFullGame: Bool { self == .fullGame }
}

extension TrainingSessionLength: Codable {
    private enum CodingKeys: String, CodingKey {
        case kind
        case rounds
    }

    private enum Kind: String, Codable {
        case rounds
        case fullGame
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(Kind.self, forKey: .kind) {
        case .rounds:
            self = .rounds(try container.decode(TrainingMoveCount.self, forKey: .rounds))
        case .fullGame:
            self = .fullGame
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .rounds(count):
            try container.encode(Kind.rounds, forKey: .kind)
            try container.encode(count, forKey: .rounds)
        case .fullGame:
            try container.encode(Kind.fullGame, forKey: .kind)
        }
    }
}

/// Immutable choices that define a training session.
public struct TrainingSessionConfiguration: Codable, Equatable, Sendable {
    public let mode: TrainingMode
    public let perspective: TrainingPerspective
    public let answerMethod: TrainingAnswerMethod
    public let phase: TrainingPhase
    public let length: TrainingSessionLength

    /// Compatibility for focused-session callers while Step 16 migrates the
    /// app. Mixed exercise code must use each exercise's own direction.
    public var direction: TrainingDirection {
        mode == .sanToBoard ? .sanToBoard : .boardToSAN
    }

    /// Compatibility for the existing checkpoint manifest, whose 3/5/10
    /// values now mean rounds. Full-game code must use `length` directly.
    public var moveCount: TrainingMoveCount {
        length.roundCount ?? .three
    }

    public init(
        mode: TrainingMode,
        perspective: TrainingPerspective,
        answerMethod: TrainingAnswerMethod,
        phase: TrainingPhase,
        length: TrainingSessionLength
    ) {
        self.mode = mode
        self.perspective = perspective
        self.answerMethod = answerMethod
        self.phase = length.isFullGame ? .any : phase
        self.length = length
    }

    public init(
        direction: TrainingDirection,
        perspective: TrainingPerspective,
        answerMethod: TrainingAnswerMethod,
        phase: TrainingPhase,
        moveCount: TrainingMoveCount
    ) {
        self.init(
            mode: direction == .boardToSAN ? .boardToSAN : .sanToBoard,
            perspective: perspective,
            answerMethod: answerMethod,
            phase: phase,
            length: .rounds(moveCount)
        )
    }
}
