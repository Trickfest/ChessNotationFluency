import ChessCore
import Foundation

nonisolated enum EntryStyle: String, CaseIterable, Codable, Sendable {
    case relaxed = "Relaxed"
    case strict = "Strict"

    /// ChessCore's general importer tolerates spellings that are deliberately
    /// not allowed here, e.g. zeroes in castling or an incorrect check marker.
    func resolve(_ token: String, in game: Game) throws -> Move {
        let serializer = SANSerializer()
        let enteredMove = token.dropLast(token.last == "+" || token.last == "#" ? 1 : 0)
        var matches: [Move] = []
        var suffixIssue: String?
        for move in game.legalMoves {
            // Formatting SAN may itself regenerate the legal set for piece
            // disambiguation. Only castles omit their destination square.
            if token.first == "O" {
                guard game.position.board[move.from]?.kind == .king else { continue }
            } else if !token.contains(move.to.coordinate) { continue }
            let canonical = serializer.san(for: move, in: game)
            let hasSuffix = canonical.last == "+" || canonical.last == "#"
            if token == canonical || (self == .relaxed && hasSuffix && token == canonical.dropLast()) {
                matches.append(move)
                continue
            }
            if enteredMove == canonical.dropLast(hasSuffix ? 1 : 0) {
                switch canonical.last {
                case "+": suffixIssue = "That move gives check. End it with +."
                case "#": suffixIssue = "That move is checkmate. End it with #."
                default: suffixIssue = "That move doesn't give check. Remove the suffix."
                }
            }
        }
        guard matches.count == 1, let move = matches.first else {
            throw PlayError(suffixIssue ?? "No unique legal move. Check case, origin, captures and promotion.")
        }
        return move
    }
}

nonisolated extension PieceColor {
    var displayName: String { self == .white ? "White" : "Black" }
}

nonisolated extension ChessMoveRecord {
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
