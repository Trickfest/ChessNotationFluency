import ChessCore
import CryptoKit
import Foundation

public enum ImportedGameValidationError: Error, Equatable, Sendable {
    case emptyInput
    case emptyGame(index: Int)
    case unsupportedInitialPosition(index: Int)
    case unsupportedVariant(index: Int, variant: String)
    case invalidPGN(String)
}

extension ImportedGameValidationError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .emptyInput:
            "Paste PGN text or choose a PGN file first."
        case let .emptyGame(index):
            "Game \(index) does not contain any moves."
        case let .unsupportedInitialPosition(index):
            "Game \(index) does not begin from the standard chess position."
        case let .unsupportedVariant(index, variant):
            "Game \(index) uses the unsupported \(variant) variant."
        case let .invalidPGN(message):
            "The PGN could not be imported. \(message)"
        }
    }
}

/// One normalized, semantically validated learner-supplied game.
///
/// Imported games intentionally live outside the Fluency Profile so Reset
/// Statistics cannot remove personal content. The stored training PGN replaces
/// player and source tags only at the internal catalog boundary; display
/// metadata retains the learner's private source values.
public struct ImportedGameRecord: Codable, Equatable, Identifiable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public let id: String
    public let importedAt: Date
    public let event: String
    public let site: String
    public let date: String
    public let white: String
    public let black: String
    public let whiteRating: String?
    public let blackRating: String?
    public let result: String
    public let opening: String
    public let timeControl: String
    public let normalizedPGN: String
    public let trainingPGN: String
    public let featureTags: Set<SANFeature>
    public let featureOccurrences: [TrainingFeatureOccurrence]
    public let checkpoints: [TrainingCheckpoint]
    // Absent in existing documents. Only the document store advances this
    // when an explicit import has observed a deletion of the same game.
    private(set) var reimportGeneration: UInt64?

    public init(
        schemaVersion: Int = currentSchemaVersion,
        id: String,
        importedAt: Date,
        event: String,
        site: String,
        date: String,
        white: String,
        black: String,
        whiteRating: String?,
        blackRating: String?,
        result: String,
        opening: String,
        timeControl: String,
        normalizedPGN: String,
        trainingPGN: String,
        featureTags: Set<SANFeature>,
        featureOccurrences: [TrainingFeatureOccurrence],
        checkpoints: [TrainingCheckpoint]
    ) {
        self.schemaVersion = schemaVersion
        self.id = id
        self.importedAt = importedAt
        self.event = event
        self.site = site
        self.date = date
        self.white = white
        self.black = black
        self.whiteRating = whiteRating
        self.blackRating = blackRating
        self.result = result
        self.opening = opening
        self.timeControl = timeControl
        self.normalizedPGN = normalizedPGN
        self.trainingPGN = trainingPGN
        self.featureTags = featureTags
        self.featureOccurrences = featureOccurrences
        self.checkpoints = checkpoints
        self.reimportGeneration = nil
    }

    func withReimportGeneration(_ generation: UInt64) -> Self {
        var record = self
        record.reimportGeneration = generation == 0 ? nil : generation
        return record
    }

    public func validate() throws {
        guard schemaVersion == Self.currentSchemaVersion,
              id.hasPrefix("imported-"),
              !normalizedPGN.isEmpty,
              !trainingPGN.isEmpty,
              !checkpoints.isEmpty
        else {
            throw ImportedGameValidationError.invalidPGN("The saved imported-game record is invalid.")
        }
        let parsed = try PGNSerializer().game(from: trainingPGN)
        guard parsed.initialPosition == .standard else {
            throw ImportedGameValidationError.unsupportedInitialPosition(index: 1)
        }
        if let variant = parsed.tagPairs.first(where: { $0.name == "Variant" })?.value,
           variant != "Standard" {
            throw ImportedGameValidationError.unsupportedVariant(index: 1, variant: variant)
        }
        _ = try TrainingGame(identifier: id, pgnGame: parsed)
    }

    public func catalogGame(gameNumber: Int) -> TrainingCatalogGame {
        let internalURL = URL(string: "https://imported.chessnotationfluency.invalid/\(id)")!
        return TrainingCatalogGame(
            id: id,
            gameNumber: gameNumber,
            access: .full,
            pgnResource: "\(id).json",
            sourceURL: internalURL,
            sourceLicense: "User supplied",
            summary: "Imported personal game.",
            event: event,
            date: date,
            white: white,
            black: black,
            whiteRating: whiteRating,
            blackRating: blackRating,
            result: result,
            opening: opening,
            timeControl: timeControl,
            featureTags: featureTags,
            featureOccurrences: featureOccurrences,
            checkpoints: checkpoints,
            sourcePGN: trainingPGN,
            isImported: true
        )
    }
}

public struct ImportedGameImportResult: Equatable, Sendable {
    public let games: [ImportedGameRecord]

    public init(games: [ImportedGameRecord]) {
        self.games = games
    }
}

/// Converts PGN text into normalized app-owned records without writing data.
/// Saving remains a separate operation at the document store.
public struct ImportedGameImporter: Sendable {
    public init() {}

    public func prepare(
        pgnText: String,
        importedAt: Date = Date()
    ) throws -> ImportedGameImportResult {
        guard !pgnText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ImportedGameValidationError.emptyInput
        }

        let serializer = PGNSerializer()
        let parsedGames: [PGNGame]
        do {
            parsedGames = try serializer.games(from: pgnText)
        } catch {
            throw ImportedGameValidationError.invalidPGN(error.localizedDescription)
        }
        guard !parsedGames.isEmpty else {
            throw ImportedGameValidationError.emptyInput
        }

        let records = try parsedGames.enumerated().map { offset, parsed in
            let index = offset + 1
            guard parsed.initialPosition == .standard else {
                throw ImportedGameValidationError.unsupportedInitialPosition(index: index)
            }
            guard !parsed.moveRecords.isEmpty else {
                throw ImportedGameValidationError.emptyGame(index: index)
            }

            let tags = Dictionary(
                parsed.tagPairs.map { ($0.name, $0.value) },
                uniquingKeysWith: { _, latest in latest }
            )
            if let variant = tags["Variant"], variant != "Standard" {
                throw ImportedGameValidationError.unsupportedVariant(
                    index: index,
                    variant: variant
                )
            }

            let normalizedPGN: String
            do {
                normalizedPGN = try serializer.pgn(from: parsed)
            } catch {
                throw ImportedGameValidationError.invalidPGN(error.localizedDescription)
            }
            let digest = SHA256.hash(data: Data(normalizedPGN.utf8))
                .map { String(format: "%02x", $0) }
                .joined()
            let identifier = "imported-\(digest)"

            let trainingGame = try TrainingGame(identifier: identifier, pgnGame: parsed)
            let featureOccurrences = firstFeatureOccurrences(in: trainingGame)
            let featureTags = trainingGame.plies.reduce(into: Set<SANFeature>()) {
                $0.formUnion($1.features)
            }
            let checkpoints = deriveCheckpoints(in: trainingGame)
            let internalSite = "https://imported.chessnotationfluency.invalid/\(identifier)"
            let trainingTags = sanitizedTags(
                parsed.tagPairs,
                site: internalSite,
                result: parsed.result.rawValue
            )
            let internalGame = PGNGame(
                tagPairs: trainingTags,
                initialPosition: parsed.initialPosition,
                moveRecords: parsed.moveRecords,
                result: parsed.result,
                finalPosition: parsed.finalPosition,
                finalStatus: parsed.finalStatus
            )
            let trainingPGN = try serializer.pgn(from: internalGame)

            return ImportedGameRecord(
                id: identifier,
                importedAt: importedAt,
                event: meaningful(tags["Event"], fallback: "Imported game"),
                site: meaningful(tags["Site"], fallback: "Imported PGN"),
                date: meaningful(tags["Date"], fallback: "Unknown date"),
                white: meaningful(tags["White"], fallback: "White"),
                black: meaningful(tags["Black"], fallback: "Black"),
                whiteRating: optionalMeaningful(tags["WhiteElo"]),
                blackRating: optionalMeaningful(tags["BlackElo"]),
                result: parsed.result.rawValue,
                opening: meaningful(tags["Opening"], fallback: "Imported game"),
                timeControl: meaningful(tags["TimeControl"], fallback: "Unknown"),
                normalizedPGN: normalizedPGN,
                trainingPGN: trainingPGN,
                featureTags: featureTags,
                featureOccurrences: featureOccurrences,
                checkpoints: checkpoints
            )
        }
        return ImportedGameImportResult(games: records)
    }

    private func sanitizedTags(
        _ tags: [PGNTagPair],
        site: String,
        result: String
    ) -> [PGNTagPair] {
        let replacements = ["White": "White", "Black": "Black", "Site": site, "Result": result]
        var seen = Set<String>()
        var output = tags.compactMap { pair -> PGNTagPair? in
            guard seen.insert(pair.name).inserted else { return nil }
            if let replacement = replacements[pair.name] {
                return PGNTagPair(name: pair.name, value: replacement)
            }
            return pair
        }
        for name in ["White", "Black", "Site", "Result"] where !seen.contains(name) {
            output.append(PGNTagPair(name: name, value: replacements[name]!))
        }
        return output
    }

    private func firstFeatureOccurrences(
        in game: TrainingGame
    ) -> [TrainingFeatureOccurrence] {
        var firstPly = [SANFeature: Int]()
        for ply in game.plies {
            for feature in ply.features where firstPly[feature] == nil {
                firstPly[feature] = ply.record.ply
            }
        }
        return Dictionary(grouping: firstPly, by: \.value)
            .map { ply, pairs in
                TrainingFeatureOccurrence(ply: ply, features: Set(pairs.map(\.key)))
            }
            .sorted { $0.ply < $1.ply }
    }

    private func deriveCheckpoints(in game: TrainingGame) -> [TrainingCheckpoint] {
        var phaseStarts = [(TrainingPhase, Int)]()
        if game.plies.indices.contains(0) {
            phaseStarts.append((.opening, 1))
        }

        if let middle = candidatePly(
            in: game,
            minimumPly: 25,
            maximumPly: min(45, game.plies.count),
            predicate: { snapshot in
                snapshot.queens == 2 && snapshot.nonPawnNonKingPieces >= 8
            }
        ) {
            phaseStarts.append((.middlegame, middle))
        }

        if let end = candidatePly(
            in: game,
            minimumPly: 41,
            maximumPly: game.plies.count,
            predicate: { snapshot in
                snapshot.queens == 0
                    && (1...4).contains(snapshot.nonPawnNonKingPieces)
                    && snapshot.pawns >= 4
            }
        ) {
            phaseStarts.append((.endgame, end))
        }

        return phaseStarts.flatMap { phase, whitePly in
            TrainingPerspective.allCases.compactMap { perspective in
                let firstPly = perspective == .white ? whitePly : whitePly + 1
                guard firstPly <= game.plies.count,
                      game.plies[firstPly - 1].record.side == perspective.pieceColor
                else { return nil }
                let supported = Set(TrainingMoveCount.allCases.filter { count in
                    supports(
                        game: game,
                        phase: phase,
                        perspective: perspective,
                        firstPly: firstPly,
                        count: count
                    )
                })
                guard phase == .opening || !supported.isEmpty else { return nil }
                return TrainingCheckpoint(
                    id: "\(phase.rawValue)-\(perspective.rawValue)",
                    phase: phase,
                    perspective: perspective,
                    firstLearnerPly: firstPly,
                    supportedMoveCounts: supported
                )
            }
        }
    }

    private func supports(
        game: TrainingGame,
        phase: TrainingPhase,
        perspective: TrainingPerspective,
        firstPly: Int,
        count: TrainingMoveCount
    ) -> Bool {
        for mode in TrainingMode.allCases {
            let configuration = TrainingSessionConfiguration(
                mode: mode,
                perspective: perspective,
                answerMethod: .typed,
                phase: phase,
                length: .rounds(count)
            )
            guard (try? TrainingSessionInput(
                game: game,
                configuration: configuration,
                firstLearnerPly: firstPly
            )) != nil else { return false }
        }
        return true
    }

    private func candidatePly(
        in game: TrainingGame,
        minimumPly: Int,
        maximumPly: Int,
        predicate: (MaterialSnapshot) -> Bool
    ) -> Int? {
        guard minimumPly <= maximumPly else { return nil }
        return stride(from: minimumPly, through: maximumPly, by: 2).first { ply in
            guard game.plies.indices.contains(ply - 1) else { return false }
            return predicate(MaterialSnapshot(game.plies[ply - 1].preMovePosition))
        }
    }

    private func meaningful(_ value: String?, fallback: String) -> String {
        optionalMeaningful(value) ?? fallback
    }

    private func optionalMeaningful(_ value: String?) -> String? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty,
              value != "?"
        else { return nil }
        return value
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
