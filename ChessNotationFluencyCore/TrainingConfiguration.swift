import ChessCore

/// The translation skill practiced by a training session.
public enum TrainingDirection: String, CaseIterable, Codable, Hashable, Sendable {
    /// Observe a move on the board, then supply its canonical SAN.
    case boardToSAN

    /// Read canonical SAN, then make the represented move on the board.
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

/// The supported number of selected-side exercises in a version 1 session.
public enum TrainingMoveCount: Int, CaseIterable, Codable, Hashable, Sendable {
    case three = 3
    case five = 5
    case ten = 10
}

/// Immutable choices that define a training session.
public struct TrainingSessionConfiguration: Codable, Equatable, Sendable {
    public let direction: TrainingDirection
    public let perspective: TrainingPerspective
    public let answerMethod: TrainingAnswerMethod
    public let phase: TrainingPhase
    public let moveCount: TrainingMoveCount

    public init(
        direction: TrainingDirection,
        perspective: TrainingPerspective,
        answerMethod: TrainingAnswerMethod,
        phase: TrainingPhase,
        moveCount: TrainingMoveCount
    ) {
        self.direction = direction
        self.perspective = perspective
        self.answerMethod = answerMethod
        self.phase = phase
        self.moveCount = moveCount
    }
}
