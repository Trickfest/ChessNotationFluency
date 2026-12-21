import ChessCore
import Foundation

nonisolated extension ChessMoveRecord {
    var moveLabel: String { "\(fullMoveNumber)\(side == .white ? "." : "…")\(san)" }
}

nonisolated extension GameSheet {
    /// Used both by the draft summary and by ordinary recording when a
    /// different continuation or a declared result retires the redo line.
    func recordingLoss(removingMarks: Int? = nil) -> String {
        let count = forward.count
        let lost = removingMarks ?? marks.keys.filter { $0 > ply }.count
        var parts: [String] = []
        if count > 0 { parts.append("\(count) redo move\(count == 1 ? "" : "s")") }
        if lost > 0 { parts.append("\(lost) annotation\(lost == 1 ? "" : "s")") }
        return parts.isEmpty ? "" : "Saving removes " + parts.joined(separator: " and ") + "."
    }
}

/// A move is always chosen from its pre-move position, even when review was
/// opened on the last ply. One preview serves the board, keypad and keyboard.
nonisolated struct EditPosition: Sendable {
    struct Preview: Equatable, Sendable {
        let move: Move
        let san: String
        let position: Position
    }

    let before: Position
    let style: EntryStyle
    let previous: ChessMoveRecord?

    func preview(san: String) throws -> Preview {
        try preview(move: style.resolve(san, in: Game(position: before)))
    }

    func preview(move: Move) throws -> Preview {
        let game = Game(position: before)
        guard game.legalMoves.contains(move) else { throw PlayError("Choose a legal move.") }
        let san = SANSerializer().san(for: move, in: game)
        game.apply(move: move)
        return Preview(move: move, san: san, position: game.position)
    }
}

/// Value-only, memory-only edit history. Operations use one-based draft
/// indices, never the displayed row number. An empty turn has no stored move.
nonisolated struct RecordingDraft: Sendable {
    struct Entry: Identifiable, Sendable {
        let id: UUID
        let originalPly: Int?
        let side: PieceColor
        let piece: PieceKind
        let move: Move
        var san: String
        var mark: MoveAnnotation?

        func matches(_ proposed: Move, piece moving: Piece?) -> Bool {
            move == proposed && moving?.color == side && moving?.kind == piece
        }
    }

    struct Issue: Equatable, Sendable {
        enum Kind: Sendable { case gap, illegal, ended }
        let ply: Int
        let kind: Kind
        let reason: String
    }

    enum Operation: Sendable {
        case correct(Int, Move), insert(Int, Move), replaceFrom(Int, Move)
        case delete(Int), removeRemaining(Int), annotate(Int, MoveAnnotation?)

        var ply: Int {
            switch self {
            case .correct(let ply, _), .insert(let ply, _), .replaceFrom(let ply, _),
                 .delete(let ply), .removeRemaining(let ply), .annotate(let ply, _): ply
            }
        }
    }

    enum ResultChoice: Sendable { case keep, reopen }

    let original: GameSheet
    private let originalEntries: [Entry]
    private(set) var entries: [Entry]
    private(set) var prefix: GameSheet
    private(set) var issue: Issue?
    private(set) var focusPly: Int
    private var history: [(entries: [Entry], focus: Int)] = []

    init(_ sheet: GameSheet, selected: Int = 1) throws {
        guard sheet.mode == .record, !sheet.paused, selected > 0, selected <= sheet.ply else {
            throw PlayError("Select a move in a recording.")
        }
        original = sheet
        prefix = sheet
        focusPly = selected
        let game = Game()
        originalEntries = try sheet.line.moveRecords.map { record in
            guard let piece = game.position.board[record.move.from] else {
                throw PlayError("The recorded move could not be identified.")
            }
            game.apply(move: record.move)
            return Entry(id: UUID(), originalPly: record.ply, side: record.side, piece: piece.kind,
                         move: record.move, san: record.san, mark: sheet.marks[record.ply])
        }
        entries = originalEntries
    }

    var canUndo: Bool { !history.isEmpty }
    var changedLine: Bool { issue != nil || prefix.line.moves != original.line.moves }
    var changed: Bool { changedLine || prefix.marks != original.marks }
    var waitingCount: Int {
        guard let issue else { return 0 }
        return entries.count - issue.ply + (issue.kind == .gap ? 1 : 0)
    }
    var requiresResultChoice: Bool {
        guard issue == nil, changedLine, let ending = original.declared, !prefix.finished else { return false }
        return ending.claim.map { prefix.claims.contains($0) } ?? true
    }

    func isEdited(_ entry: Entry) -> Bool {
        guard let ply = entry.originalPly else { return true }
        let saved = originalEntries[ply - 1]
        return saved.move != entry.move || saved.piece != entry.piece || saved.side != entry.side
    }

    var revisitPly: Int? {
        entries.prefix(prefix.ply).lastIndex(where: isEdited).map { $0 + 1 }
    }

    var singleCorrection: ChessMoveRecord? {
        guard issue == nil, entries.count == original.ply else { return nil }
        let edits = entries.indices.filter {
            entries[$0].move != originalEntries[$0].move || entries[$0].piece != originalEntries[$0].piece
        }
        guard edits.count == 1, let index = edits.first else { return nil }
        return prefix.line.moveRecords[index]
    }

    func position(before ply: Int) throws -> EditPosition {
        guard ply > 0, ply <= prefix.ply + 1 else { throw PlayError("Repair the earlier move first.") }
        let game = try prefix.line.game(atPly: ply - 1)
        guard game.outcome == nil else { throw PlayError("The game has already ended.") }
        return EditPosition(before: game.position, style: original.settings.style,
                            previous: ply > 1 ? prefix.line.moveRecords[ply - 2] : nil)
    }

    mutating func apply(_ operation: Operation) throws {
        let ply = operation.ply
        let unavailable = PlayError("Choose a recorded move or the first problem.")
        guard ply > 0, ply <= prefix.ply + 1, ply <= entries.count else { throw unavailable }
        let index = ply - 1
        let current = entries[index]
        var updated = entries
        switch operation {
        case .delete:
            updated.remove(at: index)
        case .removeRemaining:
            updated.removeSubrange(index...)
        case .annotate(_, let mark):
            guard ply <= prefix.ply else { throw unavailable }
            guard mark != current.mark else { return }
            updated[index].mark = mark
        case .insert(_, let move), .correct(_, let move), .replaceFrom(_, let move):
            let context = try position(before: ply)
            let preview = try context.preview(move: move)
            guard let piece = context.before.board[move.from] else { throw unavailable }
            let inserting: Bool
            if case .insert = operation { inserting = true } else { inserting = false }
            if case .correct = operation {
                guard current.side == piece.color else { throw unavailable }
            }
            let sameMove = !inserting && current.matches(move, piece: piece)
            let restored = sameMove ? current : previousEntry(for: move, piece: piece, at: index, inserting: inserting)
            let replacement = Entry(id: inserting ? restored?.id ?? UUID() : current.id,
                                    originalPly: inserting ? restored?.originalPly : current.originalPly,
                                    side: piece.color, piece: piece.kind, move: move,
                                    san: preview.san, mark: restored?.mark)
            if case .replaceFrom = operation {
                updated.replaceSubrange(index..., with: [replacement])
            } else if inserting {
                updated.insert(replacement, at: index)
            } else {
                guard !sameMove else { return }
                updated[index] = replacement
            }
        }
        let previous = (entries, focusPly)
        try replay(updated, focus: ply)
        history.append(previous)
    }

    /// Returning to an earlier move also restores its last chosen mark. Only
    /// recognize a reinsertion between the same two neighbors. A move made
    /// again much later in the game must not inherit another move's mark.
    private func previousEntry(for move: Move, piece: Piece, at index: Int, inserting: Bool) -> Entry? {
        let id = entries[index].id
        for state in history.reversed() {
            guard let slot = state.entries.firstIndex(where: { $0.id == id }) else { continue }
            let target = inserting ? slot - 1 : slot
            guard target >= 0 else { continue }
            let candidate = state.entries[target]
            guard candidate.matches(move, piece: piece) else { continue }
            if inserting {
                let left = index == 0 ? nil : entries[index - 1].id
                let previousLeft = target == 0 ? nil : state.entries[target - 1].id
                guard left == previousLeft, !entries.contains(where: { $0.id == candidate.id }) else { continue }
            }
            return candidate
        }
        return nil
    }

    mutating func undo() throws {
        guard let previous = history.last else { return }
        try replay(previous.entries, focus: previous.focus)
        history.removeLast()
    }

    /// The prefix is the only line that can be displayed as positions. Save
    /// additionally requires the *whole* draft to replay against its base.
    func candidate(replacing sheet: GameSheet, result: ResultChoice? = nil) throws -> GameSheet {
        guard sheet.revision == original.revision else { throw GameStore.Conflict() }
        guard changed, issue == nil, !entries.isEmpty else { throw PlayError("Resolve all moves before saving.") }
        guard !requiresResultChoice || result != nil else {
            throw PlayError("Keep the result or reopen the game.")
        }
        guard result != .keep || requiresResultChoice else {
            throw PlayError("The original result no longer applies.")
        }
        let checked = Self.validate(entries)
        guard checked.issue == nil else { throw PlayError("The line cannot be replayed.") }
        return try sheet.edited(moves: checked.moves, marks: checked.marks, keepingResult: result == .keep)
    }

    private mutating func replay(_ proposed: [Entry], focus: Int) throws {
        let checked = Self.validate(proposed)
        let line = try original.edited(moves: checked.moves, marks: checked.marks)
        var refreshed = proposed
        for record in line.line.moveRecords { refreshed[record.ply - 1].san = record.san }
        entries = refreshed
        prefix = line
        issue = checked.issue
        focusPly = checked.issue?.ply ?? min(focus, max(1, entries.count))
    }

    private struct Replay {
        var moves: [Move] = []
        var marks: [Int: MoveAnnotation] = [:]
        var issue: Issue?
    }

    private static func validate(_ entries: [Entry]) -> Replay {
        let game = Game()
        var checked = Replay()
        for (index, entry) in entries.enumerated() {
            let ply = index + 1
            let position = game.position
            if game.outcome != nil {
                checked.issue = Issue(ply: ply, kind: .ended, reason: "The game ended before this move.")
                break
            }
            guard entry.side == position.state.turn else {
                checked.issue = Issue(ply: ply, kind: .gap,
                                      reason: "\(position.state.turn.displayName) needs a move before \(entry.san).")
                break
            }
            let piece = position.board[entry.move.from]
            guard piece?.kind == entry.piece, piece?.color == entry.side,
                  game.legalMoves.contains(entry.move) else {
                let message: String
                if entry.piece == .pawn, let previous = checked.moves.lastIndex(of: entry.move) {
                    message = "The pawn already moved to \(entry.move.to.coordinate) on move \(previous / 2 + 1)."
                } else {
                    message = reason(for: entry, in: position)
                }
                checked.issue = Issue(ply: ply, kind: .illegal, reason: message)
                break
            }
            game.apply(move: entry.move)
            checked.moves.append(entry.move)
            checked.marks[ply] = entry.mark
        }
        return checked
    }

    private static func reason(for entry: Entry, in position: Position) -> String {
        let from = entry.move.from
        let piece = ChessMoveRecord.name(entry.piece).lowercased()
        if position.board[from]?.kind != entry.piece || position.board[from]?.color != entry.side {
            return "There’s no \(entry.side.displayName) \(piece) on \(from.coordinate)."
        }
        if entry.san.hasPrefix("O-O") {
            let rank = entry.side == .white ? "1" : "8"
            for file in entry.san.hasPrefix("O-O-O") ? ["d", "c", "b"] : ["f", "g"] {
                let coordinate = file + rank
                if let blocker = position.board[Square(coordinate: coordinate)] {
                    return "The \(ChessMoveRecord.name(blocker.kind).lowercased()) on \(coordinate) blocks castling."
                }
            }
            return "Castling is no longer legal in this position."
        }
        return "The \(piece) on \(from.coordinate) can’t move to \(entry.move.to.coordinate) here."
    }
}
