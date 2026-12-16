import ChessCore
import Foundation
import OtterEmbedded

nonisolated enum GameMode: String, Codable, Sendable {
    case white, black, record

    var human: PieceColor? {
        switch self {
        case .white: .white
        case .black: .black
        case .record: nil
        }
    }

    var title: String {
        human.map { "Play as \($0.displayName)" } ?? "Record a Game"
    }
}

nonisolated enum ScoreMode: String, CaseIterable, Codable, Sendable {
    case off = "Off"
    case onRequest = "On Demand"
    case live = "Live"
}

/// Resolve a random choice once per start, not each time the setup view redraws.
nonisolated enum PlaySide: String, CaseIterable, Codable, Sendable {
    case white = "White", black = "Black", random = "Random"

    var resolved: GameMode {
        switch self {
        case .white: .white
        case .black: .black
        case .random: Bool.random() ? .white : .black
        }
    }
}

nonisolated struct OtterSettings: Codable, Equatable, Sendable {
    enum Variety: String, CaseIterable, Codable, Sendable {
        // Raw values are stored in saved games and on-device preferences.
        case predictable = "Predictable", normal = "Normal", varied = "Varied"

        var label: String {
            switch self {
            case .predictable: "Consistent"
            case .normal: "Balanced"
            case .varied: "Adventurous"
            }
        }

        var temperature: Double {
            switch self {
            case .predictable: 0.8
            case .normal: 1.0
            case .varied: 1.2
            }
        }
    }

    // Store the lower boundary of a band; 1000 represents every rating below 1100.
    static let ratingRange = 1000...2000
    static let ratingStep = 100
    var rating = 1600
    var matchRating = true {
        didSet {
            // Start from the displayed rating, but never erase a previous choice.
            if !matchRating, customRating == nil { customRating = rating }
        }
    }
    private(set) var customRating: Int?
    var variety: Variety = .normal

    var opponentRating: Int {
        get { matchRating ? rating : (customRating ?? rating) }
        set { if !matchRating { customRating = newValue } }
    }

    var ratingLabel: String { OtterRating(elo: rating).label }
    var opponentRatingLabel: String { OtterRating(elo: opponentRating).label }

    var isValid: Bool {
        func isBand(_ value: Int) -> Bool {
            Self.ratingRange.contains(value) && value.isMultiple(of: Self.ratingStep)
        }
        return isBand(rating) && isBand(customRating ?? rating)
            && (matchRating || customRating != nil)
    }
}

nonisolated struct GameSettings: Codable, Equatable, Sendable {
    var style: EntryStyle = .relaxed
    var otter = OtterSettings()
    var speech = false
    var score: ScoreMode = .off
    // Absent in 2.0 saves. Otter play always uses notation.
    var boardEntry: Bool?

    func checked(for mode: GameMode) throws -> Self {
        guard otter.isValid,
              mode == .record || boardEntry != true,
              mode != .record || (!speech && score == .off && otter == OtterSettings()) else {
            throw PlayError("Invalid game settings.")
        }
        return self
    }
}

nonisolated enum DeclaredResult: String, Codable, Sendable {
    case resignation, whiteWins, blackWins, agreement, repetition, fifty

    var claim: GameDrawClaim? {
        switch self {
        case .repetition: .threefoldRepetition
        case .fifty: .fiftyMoveRule
        default: nil
        }
    }
}

nonisolated struct GameRevision: Equatable, Codable, Sendable {
    let id: UUID
    var number: Int
}

/// A value-type candidate. A caller can discard a failed write without
/// rolling back a mutable chess game or synthesizing an inverse operation.
nonisolated struct GameSheet: Sendable {
    enum Command: Sendable {
        case san(String), board(Move), opponent(Move)
        case takeBack, undo, redo
        case replace(after: Int, san: String)
        case result(DeclaredResult), reopen
        case settings(GameSettings), flipBoard, pause, resume
    }

    private(set) var revision: GameRevision
    let mode: GameMode
    let created: Date
    private(set) var settings: GameSettings
    private(set) var line: GameTimeline
    // Derived matches only. A branch edit can drop its suffix without
    // rescanning the game. Review at an earlier ply never sees a later name.
    private var openings: [Int: ChessOpening] = [:]
    private(set) var forward: [Move] = []
    private(set) var declared: DeclaredResult?
    private(set) var paused = false
    private(set) var flipped = false
    private(set) var position: Position = .standard
    private(set) var status: GameStatus = .ongoing(drawClaims: [])

    init(mode: GameMode, settings: GameSettings = .init(), created: Date = .now) throws {
        self.mode = mode
        self.created = created
        self.revision = GameRevision(id: UUID(), number: 1)
        self.settings = try settings.checked(for: mode)
        self.line = try GameTimeline()
    }

    var turn: PieceColor { position.state.turn }
    var perspective: PieceColor {
        let initial = mode.human ?? .white
        return flipped ? initial.opposite : initial
    }
    var ply: Int { line.moveCount }
    var opening: ChessOpening? { opening(at: ply) }

    func opening(at target: Int) -> ChessOpening? {
        guard let latest = openings.keys.filter({ $0 <= target }).max() else { return nil }
        return openings[latest]
    }

    var playerTurn: Bool { mode.human == nil || turn == mode.human }
    var needsReply: Bool { !paused && !finished && !playerTurn }
    var latestReply: ChessMoveRecord? {
        guard let human = mode.human else { return nil }
        return line.moveRecords.last { $0.side != human }
    }
    var takeBackPly: Int? {
        guard let human = mode.human else { return nil }
        return line.moveRecords.last { $0.side == human }.map { $0.ply - 1 }
    }

    var result: PGNResult {
        if let forced = PGNResult(terminalStatus: status) { return forced }
        switch declared {
        case .whiteWins: return .whiteWins
        case .blackWins: return .blackWins
        case .resignation: return mode == .white ? .blackWins : .whiteWins
        case .agreement, .repetition, .fifty: return .draw
        case nil: return .unfinished
        }
    }

    var finished: Bool { result != .unfinished }

    var resultLabel: String {
        let reason: String
        switch status {
        case .checkmate: reason = "Checkmate"
        case .draw(let draw):
            switch draw {
            case .stalemate: reason = "Stalemate"
            case .insufficientMaterial: reason = "Insufficient material"
            case .deadPosition: reason = "Dead position"
            case .seventyFiveMoveRule: reason = "75-move rule"
            case .fivefoldRepetition: reason = "Fivefold repetition"
            case .threefoldRepetition: reason = "Threefold repetition"
            case .fiftyMoveRule: reason = "50-move rule"
            }
        case .ongoing:
            switch declared {
            case .resignation: reason = "Resignation"
            case .agreement: reason = "Draw by agreement"
            case .fifty: reason = "50-move claim"
            case .repetition: reason = "Threefold claim"
            case .whiteWins, .blackWins: reason = "Recorded result"
            case nil: return "\(turn.displayName) to move"
            }
        }
        return "\(result.rawValue) · \(reason)"
    }

    var claims: Set<GameDrawClaim> {
        if case .ongoing(let claims) = status, !finished { return claims }
        return []
    }

    func applying(_ command: Command) throws -> Self {
        var next = self
        try next.perform(command)
        next.revision.number += 1
        return next
    }

    private mutating func perform(_ command: Command) throws {
        let unavailable = PlayError("That action isn’t available for this position.")
        switch command {
        case .resume:
            guard paused else { throw unavailable }
            paused = false
            return
        case .pause:
            guard !finished, !paused else { throw unavailable }
            paused = true
            return
        default:
            guard !paused else { throw unavailable }
        }

        switch command {
        case .flipBoard:
            flipped.toggle()
        case .settings(let new):
            guard !finished, playerTurn || new.otter == settings.otter else { throw unavailable }
            settings = try new.checked(for: mode)
        case .san(let text):
            guard playerTurn, !finished else { throw unavailable }
            try append(san: text)
        case .board(let move):
            guard mode == .record, !finished else { throw unavailable }
            try append(move)
        case .opponent(let move):
            guard needsReply else { throw unavailable }
            try append(move)
        case .takeBack:
            guard let target = takeBackPly else { throw unavailable }
            try truncate(after: target)
        case .undo:
            guard mode == .record, let last = line.moves.last else { throw unavailable }
            let redo = [last] + forward
            try truncate(after: ply - 1)
            forward = redo
        case .redo:
            guard mode == .record, !finished, let move = forward.first else { throw unavailable }
            try append(move)
        case .replace(let target, let text):
            guard target >= 0, target < ply else { throw unavailable }
            try truncate(after: target)
            guard playerTurn, !finished else { throw unavailable }
            try append(san: text)
        case .result(let ending):
            guard !finished else { throw unavailable }
            try declare(ending, in: line.game(atPly: ply))
            forward = []
        case .reopen:
            guard mode == .record, declared != nil else { throw unavailable }
            declared = nil
        case .pause, .resume: break
        }
    }

    private mutating func append(san: String) throws {
        // Parsing only needs the current board, counters and castling/EP rights.
        // Use the full timeline for status so repetition history remains intact.
        try append(settings.style.resolve(san, in: Game(position: position)))
    }

    private mutating func append(_ move: Move) throws {
        let game = try line.game(atPly: ply)
        guard game.outcome == nil else { throw PlayError("The game has ended.") }
        try game.applyLegal(move: move)
        try line.append(move)
        openings[ply] = OpeningIndex.shared.match(game.position)
        if forward.first == move { forward.removeFirst() } else { forward = [] }
        position = game.position
        status = game.status
        if needsReply, let claim = automaticClaim {
            try declare(claim, in: game)
        }
    }

    private var automaticClaim: DeclaredResult? {
        if claims.contains(.threefoldRepetition) { return .repetition }
        if claims.contains(.fiftyMoveRule) { return .fifty }
        return nil
    }

    private mutating func truncate(after target: Int) throws {
        try line.replaceContinuation(afterPly: target, with: [])
        openings = openings.filter { $0.key <= target }
        let game = try line.game(atPly: target)
        position = game.position
        status = game.status
        declared = nil
        forward = []
    }

    private mutating func declare(_ ending: DeclaredResult, in game: Game) throws {
        guard game.outcome == nil else { throw PlayError("A forced result cannot be changed.") }
        if let claim = ending.claim {
            try game.claimDraw(claim)
        } else if (ending == .resignation) != (mode != .record) {
            throw PlayError("Not a result for this game mode.")
        }
        declared = ending
    }

    func pgn() throws -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy.MM.dd"
        var tags: [PGNTagPair] = [
            .init(name: "Event", value: mode == .record ? "Casual game" : "Play against Otter"),
            .init(name: "Site", value: "Local"),
            .init(name: "Date", value: formatter.string(from: created)),
            .init(name: "Round", value: "-"),
            .init(name: "White", value: mode == .black ? "Otter" : "White"),
            .init(name: "Black", value: mode == .white ? "Otter" : "Black"),
            .init(name: "Result", value: result.rawValue)
        ]
        if let opening {
            tags.append(.init(name: "ECO", value: opening.eco))
            tags.append(.init(name: "Opening", value: opening.name))
        }
        let serializer = PGNSerializer()
        let pgn = try serializer.pgn(moves: line.moves, tags: tags, result: result)
        let parsed = try serializer.game(from: pgn)
        guard parsed.moveRecords.map(\.move) == line.moves, parsed.result == result else {
            throw PlayError("PGN could not be verified.")
        }
        return pgn
    }

    /// Store no package implementation types. Version 1 always starts at the
    /// standard root. A result inferred by ChessCore is checked on recovery.
    struct Snapshot: Codable, Sendable {
        let revision: GameRevision
        let created: Date
        let mode: GameMode
        let settings: GameSettings
        let models: String?
        var moves: [String]
        var redo: [String]
        let declared: DeclaredResult?
        let result: String
        let paused: Bool
        let flipped: Bool? // Not present in 2.0.
    }

    private var models: String? {
        mode == .record ? nil : "otter-fp16:d9067faf+arasanv11:8c029958"
    }

    var snapshot: Snapshot {
        Snapshot(revision: revision, created: created, mode: mode, settings: settings,
                 models: models, moves: line.moves.map { $0.description.lowercased() },
                 redo: forward.map { $0.description.lowercased() }, declared: declared,
                 result: result.rawValue, paused: paused, flipped: flipped)
    }

    init(restoring saved: Snapshot) throws {
        try self.init(mode: saved.mode, settings: saved.settings, created: saved.created)
        let invalid = PlayError("The recorded continuation or result is invalid.")
        guard saved.revision.number > 0, saved.revision.number < Int.max - 1,
              saved.models == models, saved.mode == .record || saved.redo.isEmpty else { throw invalid }
        let game = Game()
        let moves = try saved.moves.map(Move.init(string:))
        let redo = try saved.redo.map(Move.init(string:))
        // GameTimeline validates legality, but a legal move after an automatic
        // draw (or an automatic Otter claim) is still not a legal continuation.
        for (index, move) in moves.enumerated() {
            guard game.outcome == nil,
                  game.position.state.turn == mode.human || mode == .record || game.drawClaims.isEmpty
            else { throw invalid }
            try game.applyLegal(move: move)
            openings[index + 1] = OpeningIndex.shared.match(game.position)
        }
        revision = saved.revision
        line = try GameTimeline(moves: moves)
        position = game.position
        status = game.status
        if needsReply, let claim = automaticClaim, saved.declared != claim { throw invalid }
        if let ending = saved.declared { try declare(ending, in: game) }
        guard result.rawValue == saved.result, !finished || (!saved.paused && redo.isEmpty) else {
            throw invalid
        }
        for move in redo {
            guard game.outcome == nil else { throw invalid }
            try game.applyLegal(move: move)
        }
        forward = redo
        paused = saved.paused
        flipped = saved.flipped ?? false
    }
}
