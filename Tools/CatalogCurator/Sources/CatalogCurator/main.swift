import ChessCore
import Foundation

enum CatalogPGNAnonymizer {
    private static let retainedHeaderTags: Set<String> = [
        "Event", "Site", "Date", "Round", "Result", "UTCDate", "UTCTime",
        "WhiteElo", "BlackElo", "ECO", "Opening", "TimeControl", "Termination",
    ]

    static func anonymize(_ pgn: String) -> String {
        pgn.split(separator: "\n", omittingEmptySubsequences: false)
            .compactMap { rawLine -> String? in
                let line = String(rawLine)
                if line.hasPrefix("[White \"") { return "[White \"White\"]" }
                if line.hasPrefix("[Black \"") { return "[Black \"Black\"]" }
                if line.hasPrefix("["),
                   let separator = line.firstIndex(of: " ") {
                    let name = String(line[line.index(after: line.startIndex)..<separator])
                    guard retainedHeaderTags.contains(name) else { return nil }
                }
                return line
            }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
    }

    static func stableIdentifier(sourceURL: String) -> String {
        let sourceID = sourceURL.split(separator: "/").last.map(String.init) ?? "unknown"
        return "cnf-\(sourceID.lowercased())"
    }
}

private enum CatalogPGNHeader {
    static func tags(in pgn: String) -> [String: String] {
        var tags = [String: String]()
        for line in pgn.split(separator: "\n", omittingEmptySubsequences: false) {
            if line.isEmpty { break }
            guard line.first == "[",
                  line.last == "]",
                  let separator = line.firstIndex(of: " ")
            else { continue }
            let name = String(line[line.index(after: line.startIndex)..<separator])
            let valueStart = line.index(after: separator)
            let rawValue = line[valueStart..<line.index(before: line.endIndex)]
            guard rawValue.first == "\"", rawValue.last == "\"" else { continue }
            tags[name] = String(rawValue.dropFirst().dropLast())
                .replacingOccurrences(of: "\\\"", with: "\"")
                .replacingOccurrences(of: "\\\\", with: "\\")
        }
        return tags
    }
}

private struct Options {
    let databasePath: String
    let outputDirectory: String
    let requestedCount: Int
    let minimumRating: Int
    let sourceArchiveURL: String

    init(arguments: [String]) throws {
        guard arguments.count >= 3 else { throw CuratorError.usage }
        databasePath = arguments[0]
        outputDirectory = arguments[1]
        requestedCount = Int(arguments[2]) ?? 0
        minimumRating = arguments.count > 3 ? (Int(arguments[3]) ?? 1600) : 1600
        sourceArchiveURL = arguments.count > 4
            ? arguments[4]
            : "https://database.lichess.org/standard/lichess_db_standard_rated_2026-07.pgn.zst"
        guard requestedCount >= 2, minimumRating > 0 else { throw CuratorError.usage }
    }
}

private enum CuratorError: Error, CustomStringConvertible {
    case usage
    case insufficientCandidates(requested: Int, found: Int)
    case noStarterPair

    var description: String {
        switch self {
        case .usage:
            "Usage: CatalogCurator <database.pgn|-> <output-directory> <count> [minimum-rating] [source-archive-url]"
        case let .insufficientCandidates(requested, found):
            "Only found \(found) suitable games; \(requested) were requested."
        case .noStarterPair:
            "No two selected games jointly cover every supported SAN feature."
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

private struct Analysis {
    var middlePly: Int
    var middleFEN: String
    let captureMiddlePly: Int?
    let captureMiddleFEN: String?
    let endPly: Int
    let endFEN: String
    let features: Set<String>
    let occurrences: [[String: Any]]
}

private struct Candidate {
    let stableID: String
    let pgn: String
    let sourceURL: String
    let event: String
    let date: String
    let whiteRating: String
    let blackRating: String
    let result: String
    let opening: String
    let timeControl: String
    let plyCount: Int
    let openingSANPrefix: [String]
    var analysis: Analysis
}

private struct PackedCandidate {
    let candidate: Candidate
    let gameNumber: Int
    let access: String
    let offset: Int
    let length: Int

    var manifestObject: [String: Any] {
        [
            "id": candidate.stableID,
            "gameNumber": gameNumber,
            "access": access,
            "sourceURL": candidate.sourceURL,
            "sourceLicense": "CC0-1.0",
            "summary": "Selected for opening, middlegame, endgame, and complete-game notation practice.",
            "event": candidate.event,
            "date": candidate.date,
            "whiteRating": candidate.whiteRating,
            "blackRating": candidate.blackRating,
            "result": candidate.result,
            "opening": candidate.opening,
            "timeControl": candidate.timeControl,
            "pgnOffset": offset,
            "pgnLength": length,
            "featureTags": candidate.analysis.features.sorted(),
            "featureOccurrences": candidate.analysis.occurrences,
            "checkpoints": [
                checkpoint(id: "opening-white", phase: "opening", perspective: "white", ply: 1),
                checkpoint(id: "opening-black", phase: "opening", perspective: "black", ply: 2),
                checkpoint(id: "middlegame-white", phase: "middlegame", perspective: "white", ply: candidate.analysis.middlePly),
                checkpoint(id: "middlegame-black", phase: "middlegame", perspective: "black", ply: candidate.analysis.middlePly + 1),
                checkpoint(id: "endgame-white", phase: "endgame", perspective: "white", ply: candidate.analysis.endPly),
                checkpoint(id: "endgame-black", phase: "endgame", perspective: "black", ply: candidate.analysis.endPly + 1),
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
    private static let requiredFeatures: Set<String> = [
        "capture", "castling", "check", "disambiguation", "enPassant",
        "mate", "promotion", "quiet",
    ]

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
        var scannedGameCount = 0
        let maximumPerOpening = max(50, options.requestedCount / 100)

        func consider(_ source: String) {
            scannedGameCount += 1
            let pgn = source.trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
            let tags = CatalogPGNHeader.tags(in: pgn)
            guard tags["Termination"] == "Normal",
                  tags["Variant"] == nil,
                  let sourceURL = tags["Site"],
                  sourceURL.hasPrefix("https://lichess.org/"),
                  let whiteRatingText = tags["WhiteElo"],
                  let blackRatingText = tags["BlackElo"],
                  let whiteRating = Int(whiteRatingText),
                  let blackRating = Int(blackRatingText),
                  min(whiteRating, blackRating) >= options.minimumRating
            else { return }

            let opening = tags["Opening"] ?? "Standard chess"
            guard openingCounts[opening, default: 0] < maximumPerOpening else { return }

            let parsed: PGNGame
            do {
                parsed = try serializer.game(from: pgn)
            } catch {
                return
            }

            guard parsed.initialPosition == .standard,
                  seenSites.insert(sourceURL).inserted,
                  (72...180).contains(parsed.moveRecords.count)
            else { return }

            guard let analysis = analyze(parsed) else { return }

            let whiteName = tags["White"] ?? ""
            let blackName = tags["Black"] ?? ""
            let sanitizedPGN = CatalogPGNAnonymizer.anonymize(pgn)
            guard (whiteName.isEmpty || !sanitizedPGN.contains(whiteName)),
                  (blackName.isEmpty || !sanitizedPGN.contains(blackName))
            else { return }

            candidates.append(
                Candidate(
                    stableID: CatalogPGNAnonymizer.stableIdentifier(sourceURL: sourceURL),
                    pgn: sanitizedPGN,
                    sourceURL: sourceURL,
                    event: tags["Event"] ?? "Lichess standard game",
                    date: tags["UTCDate"]
                        ?? tags["Date"]
                        ?? "Unknown date",
                    whiteRating: whiteRatingText,
                    blackRating: blackRatingText,
                    result: tags["Result"] ?? "*",
                    opening: opening,
                    timeControl: tags["TimeControl"] ?? "Unknown",
                    plyCount: parsed.moveRecords.count,
                    openingSANPrefix: Array(parsed.moveRecords.prefix(5).map(\.san)),
                    analysis: analysis
                )
            )
            openingCounts[opening, default: 0] += 1
            if candidates.count.isMultiple(of: 500) {
                FileHandle.standardError.write(
                    Data("Qualified \(candidates.count) games after scanning \(scannedGameCount).\n".utf8)
                )
            }
        }

        let input: FileHandle
        let closesInput: Bool
        if options.databasePath == "-" {
            input = .standardInput
            closesInput = false
        } else {
            input = try FileHandle(forReadingFrom: URL(fileURLWithPath: options.databasePath))
            closesInput = true
        }
        defer { if closesInput { try? input.close() } }

        var gameLines = [String]()
        for try await line in input.bytes.lines {
            if line.hasPrefix("[Event "), !gameLines.isEmpty {
                consider(gameLines.joined(separator: "\n"))
                if candidates.count >= options.requestedCount,
                   starterPair(in: candidates) != nil {
                    break
                }
                gameLines = [line]
            } else {
                if !line.hasPrefix("["), gameLines.last?.hasPrefix("[") == true {
                    gameLines.append("")
                }
                gameLines.append(line)
            }
        }
        if candidates.count < options.requestedCount, !gameLines.isEmpty {
            consider(gameLines.joined(separator: "\n"))
        }

        guard candidates.count >= options.requestedCount else {
            throw CuratorError.insufficientCandidates(
                requested: options.requestedCount,
                found: candidates.count
            )
        }
        guard let pair = starterPair(in: candidates) else {
            throw CuratorError.noStarterPair
        }

        var firstStarter = candidates[pair.0]
        if let captureMiddlePly = firstStarter.analysis.captureMiddlePly,
           let captureMiddleFEN = firstStarter.analysis.captureMiddleFEN {
            firstStarter.analysis.middlePly = captureMiddlePly
            firstStarter.analysis.middleFEN = captureMiddleFEN
        }
        var selected = [firstStarter, candidates[pair.1]]
        selected.append(contentsOf: candidates.enumerated().compactMap { index, candidate in
            guard index != pair.0, index != pair.1 else { return nil }
            return candidate
        }.prefix(options.requestedCount - 2))

        let outputURL = URL(fileURLWithPath: options.outputDirectory, isDirectory: true)
        try FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)
        let archiveURL = outputURL.appending(path: "games.pgnpack")
        try Data().write(to: archiveURL, options: .atomic)
        let archive = try FileHandle(forWritingTo: archiveURL)
        defer { try? archive.close() }

        var packed = [PackedCandidate]()
        var offset = 0
        for (index, candidate) in selected.enumerated() {
            let data = Data((candidate.pgn + "\n").utf8)
            try archive.write(contentsOf: data)
            packed.append(
                PackedCandidate(
                    candidate: candidate,
                    gameNumber: index + 1,
                    access: index < 2 ? "starter" : "full",
                    offset: offset,
                    length: data.count
                )
            )
            offset += data.count
        }
        try archive.synchronize()

        let manifest: [String: Any] = [
            "schemaVersion": 2,
            "pgnArchive": "games.pgnpack",
            "sourceArchiveURL": options.sourceArchiveURL,
            "minimumRating": options.minimumRating,
            "games": packed.map(\.manifestObject),
        ]
        let json = try JSONSerialization.data(
            withJSONObject: manifest,
            options: [.sortedKeys, .withoutEscapingSlashes]
        )
        try json.write(to: outputURL.appending(path: "catalog.json"), options: .atomic)

        let starterLines = packed.prefix(2).map { game in
            "- Game \(game.gameNumber): \(game.candidate.opening) — \(game.candidate.sourceURL) — \(game.candidate.analysis.features.sorted().joined(separator: ", "))"
        }.joined(separator: "\n")
        let report = """
        # Catalog Curation Report

        - Source archive: \(options.sourceArchiveURL)
        - Scanned games: \(scannedGameCount)
        - Selected games: \(packed.count)
        - Minimum rating for both players: \(options.minimumRating)
        - Unique openings: \(Set(packed.map(\.candidate.opening)).count)
        - Packed PGN bytes: \(offset)
        - Player usernames in shipped records: omitted

        ## Starter Games

        \(starterLines)
        """
        try (report + "\n").write(
            to: outputURL.appending(path: "report.md"),
            atomically: true,
            encoding: .utf8
        )

        print("Selected \(packed.count) games after scanning \(scannedGameCount) into \(outputURL.path())")
    }

    private static func starterPair(in candidates: [Candidate]) -> (Int, Int)? {
        guard candidates.count >= 2 else { return nil }
        let replayableCandidates = candidates.indices.filter {
            candidates[$0].analysis.captureMiddlePly != nil
        }
        let familiarOpeners = replayableCandidates.filter {
            candidates[$0].openingSANPrefix == ["e4", "e5", "Nf3", "Nc6", "Bc4"]
        }
        let rareCandidates = replayableCandidates.filter {
            !candidates[$0].analysis.features.isDisjoint(with: ["promotion", "enPassant", "mate"])
        }
        let firstIndices = familiarOpeners.isEmpty
            ? (rareCandidates.isEmpty ? replayableCandidates : rareCandidates)
            : familiarOpeners
        for first in firstIndices {
            for second in candidates.indices where second != first {
                if candidates[first].analysis.features
                    .union(candidates[second].analysis.features)
                    .isSuperset(of: requiredFeatures) {
                    return (first, second)
                }
            }
        }
        return nil
    }

    private static func analyze(_ parsed: PGNGame) -> Analysis? {
        let game = Game(position: parsed.initialPosition)
        var positionsBeforePly = [Int: Position]()
        var allFeatures = Set<String>()
        var firstFeatureOccurrence = [String: Int]()

        for record in parsed.moveRecords {
            positionsBeforePly[record.ply] = game.position
            let features = analyzeFeatures(record, game: game)
            allFeatures.formUnion(features)
            for feature in features {
                firstFeatureOccurrence[feature] = firstFeatureOccurrence[feature] ?? record.ply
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
            .filter {
                $0.2.queens == 2
                    && $0.2.nonPawnNonKingPieces >= 8
            }
        guard let middle = middleCandidates.min(by: {
            abs($0.0 - 31) < abs($1.0 - 31)
        }) else { return nil }
        let captureMiddle = middleCandidates
            .filter { parsed.moveRecords[$0.0 - 1].san.contains("x") }
            .min(by: { abs($0.0 - 31) < abs($1.0 - 31) })

        let endCandidates = stride(from: 41, through: maximumWhiteStart, by: 2)
            .compactMap { ply -> (Int, Position, MaterialSnapshot)? in
                guard let position = positionsBeforePly[ply] else { return nil }
                return (ply, position, MaterialSnapshot(position))
            }
            .filter {
                $0.2.queens == 0
                    && (1...4).contains($0.2.nonPawnNonKingPieces)
                    && $0.2.pawns >= 4
            }
        guard let end = endCandidates.first else { return nil }

        let occurrences = Dictionary(grouping: firstFeatureOccurrence, by: \.value)
            .map { ply, pairs in
                [
                    "ply": ply,
                    "features": pairs.map(\.key).sorted(),
                ] as [String: Any]
            }
            .sorted { ($0["ply"] as? Int ?? 0) < ($1["ply"] as? Int ?? 0) }

        return Analysis(
            middlePly: middle.0,
            middleFEN: FENSerializer().fen(from: middle.1),
            captureMiddlePly: captureMiddle?.0,
            captureMiddleFEN: captureMiddle.map { FENSerializer().fen(from: $0.1) },
            endPly: end.0,
            endFEN: FENSerializer().fen(from: end.1),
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
