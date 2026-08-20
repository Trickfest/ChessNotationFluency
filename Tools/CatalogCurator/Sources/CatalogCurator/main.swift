import ChessCore
import Foundation

private struct Options {
    let databasePath: String
    let outputDirectory: String
    let requestedCount: Int
    let minimumRating: Int

    init(arguments: [String]) throws {
        guard arguments.count >= 3 else {
            throw CuratorError.usage
        }
        databasePath = arguments[0]
        outputDirectory = arguments[1]
        requestedCount = Int(arguments[2]) ?? 0
        minimumRating = arguments.count > 3 ? (Int(arguments[3]) ?? 1600) : 1600
        guard requestedCount > 0 else { throw CuratorError.usage }
    }
}

private enum CuratorError: Error, CustomStringConvertible {
    case usage
    case insufficientCandidates(requested: Int, found: Int)

    var description: String {
        switch self {
        case .usage:
            "Usage: CatalogCurator <database.pgn> <output-directory> <count> [minimum-rating]"
        case let .insufficientCandidates(requested, found):
            "Only found \(found) suitable games; \(requested) were requested."
        }
    }
}

private struct MaterialSnapshot {
    let queens: Int
    let nonPawnNonKingPieces: Int
    let pawns: Int

    init(_ position: Position) {
        let pieces = position.board.enumeratedPieces().map(\.1)
        queens = pieces.count { $0.kind == .queen }
        nonPawnNonKingPieces = pieces.count { ![.pawn, .king].contains($0.kind) }
        pawns = pieces.count { $0.kind == .pawn }
    }
}

private struct Candidate {
    let id: String
    let resourceName: String
    let pgn: String
    let sourceURL: String
    let opening: String
    let plyCount: Int
    let middlePly: Int
    let middleFEN: String
    let endPly: Int
    let endFEN: String
    let features: [String]
    let occurrences: [[String: Any]]

    var manifestObject: [String: Any] {
        [
            "id": id,
            "pgnResource": resourceName,
            "sourceURL": sourceURL,
            "sourceLicense": "CC0-1.0",
            "summary": "A \(opening) game with curated middlegame and clear queenless endgame starts across \(plyCount) plies.",
            "featureTags": features,
            "featureOccurrences": occurrences,
            "checkpoints": [
                checkpoint(id: "opening-white", phase: "opening", perspective: "white", ply: 1),
                checkpoint(id: "opening-black", phase: "opening", perspective: "black", ply: 2),
                checkpoint(id: "middlegame-white", phase: "middlegame", perspective: "white", ply: middlePly),
                checkpoint(id: "middlegame-black", phase: "middlegame", perspective: "black", ply: middlePly + 1),
                checkpoint(id: "endgame-white", phase: "endgame", perspective: "white", ply: endPly),
                checkpoint(id: "endgame-black", phase: "endgame", perspective: "black", ply: endPly + 1),
            ],
        ]
    }

    private func checkpoint(
        id: String,
        phase: String,
        perspective: String,
        ply: Int
    ) -> [String: Any] {
        [
            "id": id,
            "phase": phase,
            "perspective": perspective,
            "startingPly": ply,
            "sessionLengths": [3, 5, 10],
        ]
    }
}

@main
private enum CatalogCurator {
    static func main() async throws {
        do {
            let options = try Options(arguments: Array(CommandLine.arguments.dropFirst()))
            try await curate(options)
        } catch {
            FileHandle.standardError.write(Data("\(error)\n".utf8))
            Foundation.exit(2)
        }
    }

    private static func curate(_ options: Options) async throws {
        let serializer = PGNSerializer()
        var candidates = [Candidate]()
        var openingCounts = [String: Int]()
        var seenSites = Set<String>()

        func consider(_ source: String) {
            let pgn = source.trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
            guard pgn.contains("[Termination \"Normal\"]"),
                  !pgn.contains("[Variant ")
            else { return }

            let parsed: PGNGame
            do {
                parsed = try serializer.game(from: pgn)
            } catch {
                return
            }

            guard parsed.initialPosition == .standard,
                  let sourceURL = parsed.tagValue(for: "Site"),
                  sourceURL.hasPrefix("https://lichess.org/"),
                  seenSites.insert(sourceURL).inserted,
                  let whiteRating = Int(parsed.tagValue(for: "WhiteElo") ?? ""),
                  let blackRating = Int(parsed.tagValue(for: "BlackElo") ?? ""),
                  min(whiteRating, blackRating) >= options.minimumRating,
                  (72...180).contains(parsed.moveRecords.count)
            else { return }

            let opening = parsed.tagValue(for: "Opening") ?? "Standard chess"
            guard openingCounts[opening, default: 0] < 2 else { return }

            guard let analysis = analyze(parsed) else { return }
            let sourceID = sourceURL.split(separator: "/").last.map(String.init) ?? UUID().uuidString
            let stableID = "lichess-\(sourceID.lowercased())"
            let candidate = Candidate(
                id: stableID,
                resourceName: "\(stableID).pgn",
                pgn: pgn,
                sourceURL: sourceURL,
                opening: opening,
                plyCount: parsed.moveRecords.count,
                middlePly: analysis.middle.ply,
                middleFEN: FENSerializer().fen(from: analysis.middle.position),
                endPly: analysis.end.ply,
                endFEN: FENSerializer().fen(from: analysis.end.position),
                features: analysis.features.sorted(),
                occurrences: analysis.occurrences
            )
            candidates.append(candidate)
            openingCounts[opening, default: 0] += 1
        }

        let inputURL = URL(fileURLWithPath: options.databasePath)
        let input = try FileHandle(forReadingFrom: inputURL)
        defer { try? input.close() }
        var gameLines = [String]()

        for try await line in input.bytes.lines {
            if line.hasPrefix("[Event "), !gameLines.isEmpty {
                consider(gameLines.joined(separator: "\n"))
                if candidates.count == options.requestedCount { break }
                gameLines = [line]
            } else {
                if !line.hasPrefix("["), gameLines.last?.hasPrefix("[") == true {
                    // FileHandle's async line sequence omits the empty PGN
                    // separator, so restore it before the first movetext line.
                    gameLines.append("")
                }
                gameLines.append(line)
            }
        }
        if candidates.count < options.requestedCount, !gameLines.isEmpty {
            consider(gameLines.joined(separator: "\n"))
        }

        guard candidates.count == options.requestedCount else {
            throw CuratorError.insufficientCandidates(
                requested: options.requestedCount,
                found: candidates.count
            )
        }

        let outputURL = URL(fileURLWithPath: options.outputDirectory, isDirectory: true)
        try FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)
        let pgnDirectory = outputURL.appending(path: "pgn", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: pgnDirectory, withIntermediateDirectories: true)

        for candidate in candidates {
            try candidate.pgn.write(
                to: pgnDirectory.appending(path: candidate.resourceName),
                atomically: true,
                encoding: .utf8
            )
        }

        let additions = candidates.map(\.manifestObject)
        let json = try JSONSerialization.data(
            withJSONObject: additions,
            options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        )
        try json.write(to: outputURL.appending(path: "catalog-additions.json"), options: .atomic)

        let report = candidates.enumerated().map { index, candidate in
            """
            \(index + 1). **\(candidate.id)** — \(candidate.opening), \(candidate.plyCount) plies
               - Source: \(candidate.sourceURL)
               - Middlegame starts: \(candidate.middlePly)/\(candidate.middlePly + 1), `\(candidate.middleFEN)`
               - Endgame starts: \(candidate.endPly)/\(candidate.endPly + 1), `\(candidate.endFEN)`
            """
        }.joined(separator: "\n")
        try ("# Catalog Curation Report\n\n" + report + "\n").write(
            to: outputURL.appending(path: "report.md"),
            atomically: true,
            encoding: .utf8
        )
        print("Selected \(candidates.count) games into \(outputURL.path())")
    }

    private static func analyze(
        _ parsed: PGNGame
    ) -> (
        middle: (ply: Int, position: Position),
        end: (ply: Int, position: Position),
        features: Set<String>,
        occurrences: [[String: Any]]
    )? {
        let game = Game(position: parsed.initialPosition)
        var positionsBeforePly = [Int: Position]()
        var allFeatures = Set<String>()
        var firstRareOccurrence = [String: Int]()

        for record in parsed.moveRecords {
            positionsBeforePly[record.ply] = game.position
            let features = analyzeFeatures(record, game: game)
            allFeatures.formUnion(features)
            for feature in features where ["mate", "castling", "promotion", "enPassant", "disambiguation"].contains(feature) {
                firstRareOccurrence[feature] = firstRareOccurrence[feature] ?? record.ply
            }
            do {
                try game.applyLegal(move: record.move)
            } catch {
                return nil
            }
        }

        let maximumWhiteStart = parsed.moveRecords.count - 21
        let middleCandidates = stride(from: 25, through: min(45, maximumWhiteStart), by: 2)
            .compactMap { ply -> (Int, Position, MaterialSnapshot)? in
                guard let position = positionsBeforePly[ply] else { return nil }
                return (ply, position, MaterialSnapshot(position))
            }
            .filter { candidate in
                candidate.2.queens == 2 && candidate.2.nonPawnNonKingPieces >= 8
            }
        guard let middle = middleCandidates.min(by: {
            abs($0.0 - 31) < abs($1.0 - 31)
        }) else { return nil }

        let endCandidates = stride(from: 41, through: maximumWhiteStart, by: 2)
            .compactMap { ply -> (Int, Position, MaterialSnapshot)? in
                guard let position = positionsBeforePly[ply] else { return nil }
                return (ply, position, MaterialSnapshot(position))
            }
            .filter { candidate in
                candidate.2.queens == 0
                    && (1...4).contains(candidate.2.nonPawnNonKingPieces)
                    && candidate.2.pawns >= 4
            }
        guard let end = endCandidates.first else { return nil }

        let occurrences = Dictionary(grouping: firstRareOccurrence, by: \.value)
            .map { ply, pairs in
                [
                    "ply": ply,
                    "features": pairs.map(\.key).sorted(),
                ] as [String: Any]
            }
            .sorted { ($0["ply"] as? Int ?? 0) < ($1["ply"] as? Int ?? 0) }

        return (
            middle: (middle.0, middle.1),
            end: (end.0, end.1),
            features: allFeatures,
            occurrences: occurrences
        )
    }

    private static func analyzeFeatures(_ record: PGNMoveRecord, game: Game) -> Set<String> {
        guard let movingPiece = game.position.board[record.move.from] else { return [] }
        var features = Set<String>()
        let isEnPassant = movingPiece.kind == .pawn
            && record.move.from.file != record.move.to.file
            && record.move.to == game.position.state.enPassant
            && game.position.board[record.move.to] == nil
        let isCapture = game.position.board[record.move.to] != nil || isEnPassant
        let isCastling = movingPiece.kind == .king
            && abs(record.move.from.file - record.move.to.file) == 2

        if isCapture { features.insert("capture") }
        if isEnPassant { features.insert("enPassant") }
        if isCastling { features.insert("castling") }
        if record.move.promotion != nil { features.insert("promotion") }
        if record.san.hasSuffix("#") {
            features.formUnion(["check", "mate"])
        } else if record.san.hasSuffix("+") {
            features.insert("check")
        }
        if movingPiece.kind != .pawn,
           game.legalMoves.contains(where: { candidate in
               candidate != record.move
                   && candidate.to == record.move.to
                   && game.position.board[candidate.from]?.kind == movingPiece.kind
           }) {
            features.insert("disambiguation")
        }
        if features.isDisjoint(with: ["capture", "check", "mate", "castling", "promotion"]) {
            features.insert("quiet")
        }
        return features
    }
}
