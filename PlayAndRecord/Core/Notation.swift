import ChessCore
import Foundation

enum EntryStyle: String, CaseIterable, Codable, Sendable {
    case relaxed = "Relaxed"
    case strict = "Strict"

    /// ChessCore's general importer tolerates spellings that are deliberately
    /// not allowed here, e.g. zeroes in castling or an incorrect check marker.
    func resolve(_ token: String, in game: Game) throws -> Move {
        let serializer = SANSerializer()
        let matches = game.legalMoves.filter { move in
            let canonical = serializer.san(for: move, in: game)
            if token == canonical { return true }
            guard self == .relaxed, canonical.last == "+" || canonical.last == "#" else { return false }
            return token == canonical.dropLast()
        }
        guard matches.count == 1, let move = matches.first else {
            let suffix = self == .strict ? " Include check (+) or mate (#)." : ""
            throw PlayError("No unique legal move. Check case, origin, captures and promotion.\(suffix)")
        }
        return move
    }
}

extension PieceColor {
    var displayName: String { self == .white ? "White" : "Black" }
}

extension ChessMoveRecord {
    func spoken(in before: Position) -> String {
        let suffix = san.last == "#" ? ", checkmate" : san.last == "+" ? ", check" : ""
        if san.hasPrefix("O-O") {
            return (san.hasPrefix("O-O-O") ? "Castle queenside" : "Castle kingside") + suffix
        }
        guard let piece = before.board[move.from] else { return san }
        let capture = san.contains("x")
        let destination = move.to.coordinate
        let prefix = san.components(separatedBy: destination)[0]
        let disambiguation = prefix.dropFirst(piece.kind == .pawn ? 0 : 1).filter { $0 != "x" }
        var phrase = Self.name(piece.kind)
        if !disambiguation.isEmpty { phrase += " from " + disambiguation.uppercased() }
        phrase += (capture ? " takes " : " to ") + destination.uppercased()
        if piece.kind == .pawn, capture, before.board[move.to] == nil { phrase += ", en passant" }
        if let promotion = move.promotion { phrase += ", promotes to " + Self.name(promotion) }
        return phrase + suffix
    }

    private static func name(_ kind: PieceKind) -> String {
        switch kind {
        case .king: "King"
        case .queen: "Queen"
        case .rook: "Rook"
        case .bishop: "Bishop"
        case .knight: "Knight"
        case .pawn: "Pawn"
        }
    }
}
