import ChessCore

/// Objective notation and move features used for coverage and measurement.
public enum SANFeature: String, CaseIterable, Codable, Hashable, Sendable {
    /// An ordinary move that is not a capture, check, mate, castle, or promotion.
    case quiet
    case capture
    case check
    case mate
    case castling
    case promotion
    case enPassant
    case disambiguation
}

/// Canonical SAN and the objective features present in one legal move.
public struct SANFeatureAnalysis: Equatable, Sendable {
    public let canonicalSAN: String
    public let features: Set<SANFeature>

    public init(canonicalSAN: String, features: Set<SANFeature>) {
        self.canonicalSAN = canonicalSAN
        self.features = features
    }
}

/// Failures produced when a target move cannot be analyzed in its supplied position.
public enum SANFeatureAnalyzerError: Error, Equatable, Sendable {
    case illegalTargetMove(Move)
}

/// Derives objective SAN features from a legal move and its pre-move position.
public struct SANFeatureAnalyzer: Sendable {
    public init() {}

    public func analyze(move: Move, in preMovePosition: Position) throws -> SANFeatureAnalysis {
        let game = Game(position: preMovePosition)
        guard game.legalMoves.contains(move) else {
            throw SANFeatureAnalyzerError.illegalTargetMove(move)
        }

        let canonicalSAN = SANSerializer().san(for: move, in: game)
        guard let movingPiece = preMovePosition.board[move.from] else {
            throw SANFeatureAnalyzerError.illegalTargetMove(move)
        }

        var features = Set<SANFeature>()
        let isEnPassant = movingPiece.kind == .pawn
            && move.from.file != move.to.file
            && move.to == preMovePosition.state.enPassant
            && preMovePosition.board[move.to] == nil
        let isCapture = preMovePosition.board[move.to] != nil || isEnPassant
        let isCastling = movingPiece.kind == .king && abs(move.from.file - move.to.file) == 2

        if isCapture { features.insert(.capture) }
        if isEnPassant { features.insert(.enPassant) }
        if isCastling { features.insert(.castling) }
        if move.promotion != nil { features.insert(.promotion) }

        if canonicalSAN.hasSuffix("#") {
            // Mate is also a checking move, which lets coverage reports answer
            // either question without discarding the more specific mate tag.
            features.insert(.check)
            features.insert(.mate)
        } else if canonicalSAN.hasSuffix("+") {
            features.insert(.check)
        }

        if movingPiece.kind != .pawn {
            let competingMoveExists = game.legalMoves.contains { candidate in
                candidate != move
                    && candidate.to == move.to
                    && preMovePosition.board[candidate.from]?.kind == movingPiece.kind
            }
            if competingMoveExists {
                features.insert(.disambiguation)
            }
        }

        if features.isDisjoint(with: [.capture, .check, .mate, .castling, .promotion]) {
            features.insert(.quiet)
        }

        return SANFeatureAnalysis(canonicalSAN: canonicalSAN, features: features)
    }
}
