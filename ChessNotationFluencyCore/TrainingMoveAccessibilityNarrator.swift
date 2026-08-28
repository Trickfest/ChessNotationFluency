import ChessCore

/// Produces the nonvisual equivalent of a source-game board animation.
///
/// The narration deliberately describes physical board changes rather than
/// canonical SAN. A Watch & Write learner therefore receives the same source,
/// destination, capture, castling, and promotion information that is visible
/// on the board without having the notation answer dictated to them.
public enum TrainingMoveAccessibilityNarrator {
    public static func narration(
        for record: TrainingMoveRecord,
        in preMovePosition: Position
    ) -> String {
        let move = record.move
        let movingPiece = preMovePosition.board[move.from]
            ?? Piece(kind: .pawn, color: record.side)
        let color = colorName(movingPiece.color)

        if movingPiece.kind == .king,
           abs(move.to.file - move.from.file) == 2 {
            let isKingSide = move.to.file > move.from.file
            let rookFrom = Square(file: isKingSide ? 7 : 0, rank: move.from.rank)
            let rookTo = Square(file: isKingSide ? 5 : 3, rank: move.from.rank)
            return "\(color) king moved from \(move.from.coordinate) to \(move.to.coordinate), "
                + "and the \(color.lowercased()) rook moved from \(rookFrom.coordinate) "
                + "to \(rookTo.coordinate)."
        }

        var result = "\(color) \(pieceName(movingPiece.kind)) moved from "
            + "\(move.from.coordinate) to \(move.to.coordinate)"

        if let capture = capturedPiece(for: move, movingPiece: movingPiece, in: preMovePosition) {
            result += ", capturing the \(colorName(capture.piece.color).lowercased()) "
                + pieceName(capture.piece.kind)
            if capture.square != move.to {
                result += " on \(capture.square.coordinate) en passant"
            }
        }

        if let promotion = move.promotion {
            result += ", and became a \(pieceName(promotion))"
        }

        return result + "."
    }

    private static func capturedPiece(
        for move: Move,
        movingPiece: Piece,
        in position: Position
    ) -> (square: Square, piece: Piece)? {
        if let piece = position.board[move.to], piece.color != movingPiece.color {
            return (move.to, piece)
        }

        guard movingPiece.kind == .pawn,
              move.from.file != move.to.file
        else { return nil }

        let enPassantSquare = Square(file: move.to.file, rank: move.from.rank)
        guard let piece = position.board[enPassantSquare],
              piece.kind == .pawn,
              piece.color != movingPiece.color
        else { return nil }
        return (enPassantSquare, piece)
    }

    private static func colorName(_ color: PieceColor) -> String {
        color == .white ? "White" : "Black"
    }

    private static func pieceName(_ kind: PieceKind) -> String {
        switch kind {
        case .king: "king"
        case .queen: "queen"
        case .rook: "rook"
        case .bishop: "bishop"
        case .knight: "knight"
        case .pawn: "pawn"
        }
    }
}
