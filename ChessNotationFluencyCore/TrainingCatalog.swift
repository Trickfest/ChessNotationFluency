import ChessCore
import Foundation

/// A human-curated place where a selected-side practice sequence can begin.
public struct TrainingCheckpoint: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let phase: TrainingPhase
    public let perspective: TrainingPerspective
    public let firstLearnerPly: Int
    public let supportedMoveCounts: Set<TrainingMoveCount>

    public init(
        id: String,
        phase: TrainingPhase,
        perspective: TrainingPerspective,
        firstLearnerPly: Int,
        supportedMoveCounts: Set<TrainingMoveCount>
    ) {
        self.id = id
        self.phase = phase
        self.perspective = perspective
        self.firstLearnerPly = firstLearnerPly
        self.supportedMoveCounts = supportedMoveCounts
    }
}

/// A declared notation feature at a specific one-based source-game ply.
public struct TrainingFeatureOccurrence: Codable, Equatable, Sendable {
    public let ply: Int
    public let features: Set<SANFeature>

    public init(ply: Int, features: Set<SANFeature>) {
        self.ply = ply
        self.features = features
    }
}

/// Catalog breadth available without or with the Full Game Library purchase.
public enum TrainingCatalogAccess: String, Codable, Equatable, Sendable {
    case starter
    case full
}

public enum TrainingCatalogEntitlement: Equatable, Sendable {
    case starter
    case fullLibrary
}

private enum TrainingPGNSource: Equatable, Sendable {
    case inline(String)
    case packed(url: URL, offset: UInt64, length: Int)

    func text() throws -> String {
        switch self {
        case let .inline(text):
            return text
        case let .packed(url, offset, length):
            let handle: FileHandle
            do {
                handle = try FileHandle(forReadingFrom: url)
                defer { try? handle.close() }
                try handle.seek(toOffset: offset)
                let data = try handle.read(upToCount: length) ?? Data()
                guard data.count == length,
                      let text = String(data: data, encoding: .utf8)
                else {
                    throw TrainingCatalogError.unreadableResource(url.lastPathComponent)
                }
                return text
            } catch let error as TrainingCatalogError {
                throw error
            } catch {
                throw TrainingCatalogError.unreadableResource(url.lastPathComponent)
            }
        }
    }
}

/// Display metadata and validated training data for one bundled real game.
public struct TrainingCatalogGame: Identifiable, Equatable, Sendable {
    public let id: String
    public let gameNumber: Int
    public let access: TrainingCatalogAccess
    public let pgnResource: String
    public let sourceURL: URL
    public let sourceLicense: String
    public let summary: String
    public let event: String
    public let date: String
    public let white: String
    public let black: String
    public let whiteRating: String?
    public let blackRating: String?
    public let result: String
    public let opening: String
    public let timeControl: String
    public let featureTags: Set<SANFeature>
    public let featureOccurrences: [TrainingFeatureOccurrence]
    public let checkpoints: [TrainingCheckpoint]
    public let isImported: Bool
    private let pgnSource: TrainingPGNSource

    public var gameNumberLabel: String {
        isImported ? "Imported game" : "Game \(String(format: "%04d", gameNumber))"
    }

    public var displayTitle: String {
        if isImported {
            let players = "\(white) – \(black)"
            return opening == "Imported game" ? players : "\(players) · \(opening)"
        }
        return "\(opening) · \(gameNumberLabel)"
    }

    public var isStarter: Bool { access == .starter }

    var sourcePGN: String {
        (try? pgnSource.text()) ?? ""
    }

    public init(
        id: String,
        gameNumber: Int = 1,
        access: TrainingCatalogAccess = .full,
        pgnResource: String,
        sourceURL: URL,
        sourceLicense: String,
        summary: String,
        event: String,
        date: String,
        white: String,
        black: String,
        whiteRating: String?,
        blackRating: String?,
        result: String,
        opening: String,
        timeControl: String,
        featureTags: Set<SANFeature>,
        featureOccurrences: [TrainingFeatureOccurrence],
        checkpoints: [TrainingCheckpoint],
        sourcePGN: String,
        isImported: Bool = false
    ) {
        self.id = id
        self.gameNumber = gameNumber
        self.access = access
        self.pgnResource = pgnResource
        self.sourceURL = sourceURL
        self.sourceLicense = sourceLicense
        self.summary = summary
        self.event = event
        self.date = date
        self.white = white
        self.black = black
        self.whiteRating = whiteRating
        self.blackRating = blackRating
        self.result = result
        self.opening = opening
        self.timeControl = timeControl
        self.featureTags = featureTags
        self.featureOccurrences = featureOccurrences
        self.checkpoints = checkpoints
        self.isImported = isImported
        pgnSource = .inline(sourcePGN)
    }

    fileprivate init(
        id: String,
        gameNumber: Int,
        access: TrainingCatalogAccess,
        pgnResource: String,
        sourceURL: URL,
        sourceLicense: String,
        summary: String,
        event: String,
        date: String,
        whiteRating: String?,
        blackRating: String?,
        result: String,
        opening: String,
        timeControl: String,
        featureTags: Set<SANFeature>,
        featureOccurrences: [TrainingFeatureOccurrence],
        checkpoints: [TrainingCheckpoint],
        archiveURL: URL,
        pgnOffset: UInt64,
        pgnLength: Int
    ) {
        self.id = id
        self.gameNumber = gameNumber
        self.access = access
        self.pgnResource = pgnResource
        self.sourceURL = sourceURL
        self.sourceLicense = sourceLicense
        self.summary = summary
        self.event = event
        self.date = date
        white = "White"
        black = "Black"
        self.whiteRating = whiteRating
        self.blackRating = blackRating
        self.result = result
        self.opening = opening
        self.timeControl = timeControl
        self.featureTags = featureTags
        self.featureOccurrences = featureOccurrences
        self.checkpoints = checkpoints
        isImported = false
        pgnSource = .packed(url: archiveURL, offset: pgnOffset, length: pgnLength)
    }

    /// Parses and validates this game's PGN only when a session actually uses it.
    ///
    /// Keeping source replay lazy lets a large bundled catalog appear instantly
    /// while the catalog-integrity suite can still audit every complete game.
    public func loadTrainingGame() throws -> TrainingGame {
        let sourcePGN = try pgnSource.text()
        let tags = PGNHeader.tags(in: sourcePGN)
        guard tags["Site"] == sourceURL.absoluteString else {
            throw TrainingCatalogError.sourceMismatch(gameID: id)
        }
        guard tags["White"] == "White", tags["Black"] == "Black" else {
            throw TrainingCatalogError.playerIdentityPresent(gameID: id)
        }
        if let variant = tags["Variant"], variant != "Standard" {
            throw TrainingCatalogError.unsupportedVariant(gameID: id, variant: variant)
        }
        let parsedGame: PGNGame
        do {
            parsedGame = try PGNSerializer().game(from: sourcePGN)
        } catch {
            throw TrainingCatalogError.invalidPGN(
                gameID: id,
                message: error.localizedDescription
            )
        }
        guard parsedGame.initialPosition == .standard else {
            throw TrainingCatalogError.unsupportedVariant(
                gameID: id,
                variant: "nonstandard initial position"
            )
        }
        do {
            return try TrainingGame(identifier: id, pgnGame: parsedGame)
        } catch {
            throw TrainingCatalogError.invalidTrainingGame(
                gameID: id,
                message: String(describing: error)
            )
        }
    }
}

/// The versioned, data-driven collection of bundled training games.
public struct TrainingCatalog: Equatable, Sendable {
    public let schemaVersion: Int
    public let sourceArchiveURL: URL?
    public let minimumRating: Int?
    public let games: [TrainingCatalogGame]

    public init(
        schemaVersion: Int,
        sourceArchiveURL: URL? = nil,
        minimumRating: Int? = nil,
        games: [TrainingCatalogGame]
    ) {
        self.schemaVersion = schemaVersion
        self.sourceArchiveURL = sourceArchiveURL
        self.minimumRating = minimumRating
        self.games = games
    }

    public var starterGames: [TrainingCatalogGame] {
        games.filter(\.isStarter)
    }

    public func available(with entitlement: TrainingCatalogEntitlement) -> TrainingCatalog {
        let availableGames = switch entitlement {
        case .starter:
            starterGames
        case .fullLibrary:
            games
        }
        return TrainingCatalog(
            schemaVersion: schemaVersion,
            sourceArchiveURL: sourceArchiveURL,
            minimumRating: minimumRating,
            games: availableGames
        )
    }

    /// Loads the production catalog from the app-owned framework bundle.
    public static func bundled(bundle: Bundle? = nil) throws -> TrainingCatalog {
        let resourceBundle = bundle ?? Bundle(for: TrainingCatalogBundleToken.self)
        let manifestURL = resourceBundle.url(
            forResource: "catalog",
            withExtension: "json",
            subdirectory: "TrainingCatalog"
        ) ?? resourceBundle.url(forResource: "catalog", withExtension: "json")

        guard let manifestURL else {
            throw TrainingCatalogError.missingResource("catalog.json")
        }
        let data: Data
        do {
            data = try Data(contentsOf: manifestURL)
        } catch {
            throw TrainingCatalogError.unreadableResource("catalog.json")
        }

        let header: ManifestHeader
        do {
            header = try JSONDecoder().decode(ManifestHeader.self, from: data)
        } catch {
            throw TrainingCatalogError.invalidManifest(error.localizedDescription)
        }
        let archiveURL = resourceBundle.url(
            forResource: header.pgnArchive,
            withExtension: nil,
            subdirectory: "TrainingCatalog"
        ) ?? resourceBundle.url(forResource: header.pgnArchive, withExtension: nil)
        guard let archiveURL else {
            throw TrainingCatalogError.missingResource(header.pgnArchive)
        }
        return try decode(manifestData: data, pgnArchiveURL: archiveURL)
    }

    /// Decodes only the packed manifest. Individual PGNs remain lazy byte ranges.
    public static func decode(
        manifestData: Data,
        pgnArchiveURL: URL
    ) throws -> TrainingCatalog {
        let manifest: Manifest
        do {
            manifest = try JSONDecoder().decode(Manifest.self, from: manifestData)
        } catch {
            throw TrainingCatalogError.invalidManifest(error.localizedDescription)
        }

        guard manifest.schemaVersion == 2 else {
            throw TrainingCatalogError.unsupportedSchemaVersion(manifest.schemaVersion)
        }
        guard manifest.pgnArchive == pgnArchiveURL.lastPathComponent else {
            throw TrainingCatalogError.missingResource(manifest.pgnArchive)
        }
        let archiveSize: UInt64
        do {
            let values = try pgnArchiveURL.resourceValues(forKeys: [.fileSizeKey])
            archiveSize = UInt64(values.fileSize ?? 0)
        } catch {
            throw TrainingCatalogError.unreadableResource(manifest.pgnArchive)
        }

        var expectedOffset = 0
        for (index, entry) in manifest.games.enumerated() {
            guard entry.gameNumber == index + 1,
                  entry.pgnOffset == expectedOffset,
                  entry.pgnLength > 0
            else {
                throw TrainingCatalogError.invalidPackedRange(gameID: entry.id)
            }
            expectedOffset += entry.pgnLength
        }
        guard UInt64(expectedOffset) == archiveSize else {
            throw TrainingCatalogError.invalidPackedArchiveSize(
                expected: UInt64(expectedOffset),
                actual: archiveSize
            )
        }

        let catalogGames = try manifest.games.map { entry -> TrainingCatalogGame in
            guard !entry.id.isEmpty else {
                throw TrainingCatalogError.emptyGameIdentifier
            }
            guard let sourceURL = URL(string: entry.sourceURL),
                  sourceURL.scheme == "https"
            else {
                throw TrainingCatalogError.invalidSourceURL(gameID: entry.id)
            }

            guard entry.gameNumber > 0,
                  entry.pgnOffset >= 0,
                  entry.pgnLength > 0,
                  UInt64(entry.pgnOffset) + UInt64(entry.pgnLength) <= archiveSize
            else {
                throw TrainingCatalogError.invalidPackedRange(gameID: entry.id)
            }

            let featureTags = try Set(entry.featureTags.map { rawValue in
                guard let feature = SANFeature(rawValue: rawValue) else {
                    throw TrainingCatalogError.unknownFeature(gameID: entry.id, feature: rawValue)
                }
                return feature
            })
            let occurrences = try entry.featureOccurrences.map { occurrence in
                let features = try Set(occurrence.features.map { rawValue in
                    guard let feature = SANFeature(rawValue: rawValue) else {
                        throw TrainingCatalogError.unknownFeature(gameID: entry.id, feature: rawValue)
                    }
                    return feature
                })
                return TrainingFeatureOccurrence(ply: occurrence.ply, features: features)
            }
            let checkpoints = try entry.checkpoints.map { checkpoint in
                guard let phase = TrainingPhase(rawValue: checkpoint.phase), phase != .any else {
                    throw TrainingCatalogError.invalidCheckpoint(
                        gameID: entry.id,
                        checkpointID: checkpoint.id,
                        reason: "Unknown or nonconcrete phase \(checkpoint.phase)."
                    )
                }
                guard let perspective = TrainingPerspective(rawValue: checkpoint.perspective) else {
                    throw TrainingCatalogError.invalidCheckpoint(
                        gameID: entry.id,
                        checkpointID: checkpoint.id,
                        reason: "Unknown perspective \(checkpoint.perspective)."
                    )
                }
                let moveCounts = try Set(checkpoint.sessionLengths.map { rawValue in
                    guard let count = TrainingMoveCount(rawValue: rawValue) else {
                        throw TrainingCatalogError.invalidCheckpoint(
                            gameID: entry.id,
                            checkpointID: checkpoint.id,
                            reason: "Unsupported session length \(rawValue)."
                        )
                    }
                    return count
                })
                guard !checkpoint.id.isEmpty, !moveCounts.isEmpty else {
                    throw TrainingCatalogError.invalidCheckpoint(
                        gameID: entry.id,
                        checkpointID: checkpoint.id,
                        reason: "Checkpoint identifiers and session lengths cannot be empty."
                    )
                }
                return TrainingCheckpoint(
                    id: checkpoint.id,
                    phase: phase,
                    perspective: perspective,
                    firstLearnerPly: checkpoint.startingPly,
                    supportedMoveCounts: moveCounts
                )
            }

            return TrainingCatalogGame(
                id: entry.id,
                gameNumber: entry.gameNumber,
                access: entry.access,
                pgnResource: manifest.pgnArchive,
                sourceURL: sourceURL,
                sourceLicense: entry.sourceLicense,
                summary: entry.summary,
                event: entry.event,
                date: entry.date,
                whiteRating: entry.whiteRating,
                blackRating: entry.blackRating,
                result: entry.result,
                opening: entry.opening,
                timeControl: entry.timeControl,
                featureTags: featureTags,
                featureOccurrences: occurrences,
                checkpoints: checkpoints,
                archiveURL: pgnArchiveURL,
                pgnOffset: UInt64(entry.pgnOffset),
                pgnLength: entry.pgnLength
            )
        }

        let catalog = TrainingCatalog(
            schemaVersion: manifest.schemaVersion,
            sourceArchiveURL: URL(string: manifest.sourceArchiveURL),
            minimumRating: manifest.minimumRating,
            games: catalogGames
        )
        try TrainingCatalogValidator().validateMetadata(catalog)
        return catalog
    }
}

/// A concrete game/checkpoint choice ready to create a session.
public struct TrainingCatalogSelection: Equatable, Sendable {
    public let game: TrainingCatalogGame
    public let checkpoint: TrainingCheckpoint

    public init(game: TrainingCatalogGame, checkpoint: TrainingCheckpoint) {
        self.game = game
        self.checkpoint = checkpoint
    }

    public func sessionInput(
        configuration: TrainingSessionConfiguration
    ) throws -> TrainingSessionInput {
        if configuration.length.isFullGame {
            let trainingGame = try game.loadTrainingGame()
            return try TrainingSessionInput(
                game: trainingGame,
                configuration: configuration
            )
        }
        guard configuration.perspective == checkpoint.perspective,
              configuration.phase == .any || configuration.phase == checkpoint.phase,
              checkpoint.supportedMoveCounts.contains(configuration.moveCount)
        else {
            throw TrainingCatalogError.selectionConfigurationMismatch(
                checkpointID: checkpoint.id
            )
        }
        let trainingGame = try game.loadTrainingGame()
        return try TrainingSessionInput(
            game: trainingGame,
            configuration: configuration,
            firstLearnerPly: checkpoint.firstLearnerPly
        )
    }
}

/// Deterministically chooses an eligible game while avoiding an immediate repeat.
public struct TrainingCatalogSelector: Sendable {
    public init() {}

    public func eligibleSelections(
        in catalog: TrainingCatalog,
        configuration: TrainingSessionConfiguration
    ) -> [TrainingCatalogSelection] {
        if configuration.length.isFullGame {
            return catalog.games.compactMap { game in
                guard let opening = game.checkpoints.first(where: {
                    $0.phase == .opening && $0.perspective == configuration.perspective
                }) else { return nil }
                return TrainingCatalogSelection(game: game, checkpoint: opening)
            }
        }
        return catalog.games.flatMap { game -> [TrainingCatalogSelection] in
            game.checkpoints.compactMap { checkpoint -> TrainingCatalogSelection? in
                let phaseMatches = configuration.phase == .any
                    || checkpoint.phase == configuration.phase
                guard phaseMatches,
                      checkpoint.perspective == configuration.perspective,
                      checkpoint.supportedMoveCounts.contains(configuration.moveCount)
                else {
                    return nil
                }
                return TrainingCatalogSelection(game: game, checkpoint: checkpoint)
            }
        }
    }

    public func select(
        from catalog: TrainingCatalog,
        configuration: TrainingSessionConfiguration,
        excludingImmediateRepeat gameID: String? = nil,
        seed: UInt64
    ) throws -> TrainingCatalogSelection {
        let eligible = eligibleSelections(in: catalog, configuration: configuration)
        guard !eligible.isEmpty else {
            throw TrainingCatalogError.noEligibleCheckpoint
        }
        let alternatives = gameID.map { excluded in
            eligible.filter { $0.game.id != excluded }
        } ?? eligible
        let pool = alternatives.isEmpty ? eligible : alternatives
        let index = Int(StableCatalogGenerator.mix(seed) % UInt64(pool.count))
        return pool[index]
    }
}

/// Data-integrity checks that keep catalog growth independent of session code.
public struct TrainingCatalogValidator: Sendable {
    public init() {}

    /// Validates the lightweight manifest contract without replaying every PGN.
    /// This is the runtime loading path for the bundled catalog.
    public func validateMetadata(_ catalog: TrainingCatalog) throws {
        guard !catalog.games.isEmpty else {
            throw TrainingCatalogError.emptyCatalog
        }

        let identifiers = catalog.games.map(\.id)
        guard Set(identifiers).count == identifiers.count else {
            throw TrainingCatalogError.duplicateGameIdentifier
        }
        let gameNumbers = catalog.games.map(\.gameNumber)
        guard Set(gameNumbers).count == gameNumbers.count else {
            throw TrainingCatalogError.duplicateGameNumber
        }
        let sourceURLs = catalog.games.map(\.sourceURL)
        guard Set(sourceURLs).count == sourceURLs.count else {
            throw TrainingCatalogError.duplicateSourceGame
        }

        let starterGames = catalog.games.filter(\.isStarter)
        guard starterGames.count == 2 else {
            throw TrainingCatalogError.invalidStarterGameCount(actual: starterGames.count)
        }

        var starterFeatures = Set<SANFeature>()
        var coverage = [CoverageKey: Set<String>]()
        var fullGameCoverage = [TrainingPerspective: Set<String>]()

        for game in catalog.games {
            guard game.sourceLicense == "CC0-1.0" else {
                throw TrainingCatalogError.unsupportedSourceLicense(gameID: game.id)
            }
            let checkpointIDs = game.checkpoints.map(\.id)
            guard Set(checkpointIDs).count == checkpointIDs.count else {
                throw TrainingCatalogError.duplicateCheckpointIdentifier(gameID: game.id)
            }

            guard game.white == "White", game.black == "Black" else {
                throw TrainingCatalogError.playerIdentityPresent(gameID: game.id)
            }
            if game.isStarter {
                starterFeatures.formUnion(game.featureTags)
            }

            for checkpoint in game.checkpoints {
                if checkpoint.phase == .opening {
                    let expectedOpeningPly = checkpoint.perspective == .white ? 1 : 2
                    guard checkpoint.firstLearnerPly == expectedOpeningPly else {
                        throw TrainingCatalogError.invalidCheckpoint(
                            gameID: game.id,
                            checkpointID: checkpoint.id,
                            reason: "Opening must begin at the initial position."
                        )
                    }
                } else if checkpoint.firstLearnerPly <= 1 {
                    throw TrainingCatalogError.invalidCheckpoint(
                        gameID: game.id,
                        checkpointID: checkpoint.id,
                        reason: "Later-phase checkpoints require a preceding opponent move."
                    )
                }
                for moveCount in checkpoint.supportedMoveCounts where game.isStarter {
                    let key = CoverageKey(
                        phase: checkpoint.phase,
                        perspective: checkpoint.perspective,
                        moveCount: moveCount
                    )
                    coverage[key, default: []].insert(game.id)
                }
                if game.isStarter, checkpoint.phase == .opening {
                    fullGameCoverage[checkpoint.perspective, default: []].insert(game.id)
                }
            }
        }

        guard starterFeatures == Set(SANFeature.allCases) else {
            throw TrainingCatalogError.incompleteFeatureCoverage(
                missing: Set(SANFeature.allCases).subtracting(starterFeatures)
            )
        }

        for phase in [TrainingPhase.opening, .middlegame, .endgame] {
            for perspective in TrainingPerspective.allCases {
                for moveCount in TrainingMoveCount.allCases {
                    let key = CoverageKey(
                        phase: phase,
                        perspective: perspective,
                        moveCount: moveCount
                    )
                    let eligibleGameCount = coverage[key]?.count ?? 0
                    guard eligibleGameCount >= 2 else {
                        throw TrainingCatalogError.insufficientDistinctGameCoverage(
                            phase: phase,
                            perspective: perspective,
                            moveCount: moveCount,
                            required: 2,
                            actual: eligibleGameCount
                        )
                    }
                }
            }
        }

        for perspective in TrainingPerspective.allCases {
            let eligibleGameCount = fullGameCoverage[perspective]?.count ?? 0
            guard eligibleGameCount >= 2 else {
                throw TrainingCatalogError.insufficientFullGameCoverage(
                    perspective: perspective,
                    required: 2,
                    actual: eligibleGameCount
                )
            }
        }
    }

    /// Performs the complete provenance/content audit by parsing and replaying
    /// every PGN. Keep this in curator and focused integrity checks rather than
    /// on the app's launch path.
    public func validate(_ catalog: TrainingCatalog) throws {
        try validateMetadata(catalog)

        for game in catalog.games {
            let trainingGame = try game.loadTrainingGame()
            let analyzedFeatures = trainingGame.plies.reduce(into: Set<SANFeature>()) {
                $0.formUnion($1.features)
            }
            guard analyzedFeatures == game.featureTags else {
                throw TrainingCatalogError.featureTagMismatch(
                    gameID: game.id,
                    expected: analyzedFeatures,
                    actual: game.featureTags
                )
            }

            for occurrence in game.featureOccurrences {
                guard let ply = trainingGame.plies.first(where: {
                    $0.record.ply == occurrence.ply
                }) else {
                    throw TrainingCatalogError.featureOccurrenceOutOfRange(
                        gameID: game.id,
                        ply: occurrence.ply
                    )
                }
                guard occurrence.features.isSubset(of: ply.features) else {
                    throw TrainingCatalogError.featureOccurrenceMismatch(
                        gameID: game.id,
                        ply: occurrence.ply
                    )
                }
            }

            for checkpoint in game.checkpoints {
                for moveCount in checkpoint.supportedMoveCounts {
                    let configuration = TrainingSessionConfiguration(
                        direction: .boardToSAN,
                        perspective: checkpoint.perspective,
                        answerMethod: .typed,
                        phase: checkpoint.phase,
                        moveCount: moveCount
                    )
                    do {
                        let input = try TrainingSessionInput(
                            game: trainingGame,
                            configuration: configuration,
                            firstLearnerPly: checkpoint.firstLearnerPly
                        )
                        if checkpoint.phase != .opening, input.orientationMove == nil {
                            throw TrainingCatalogError.invalidCheckpoint(
                                gameID: game.id,
                                checkpointID: checkpoint.id,
                                reason: "Later-phase checkpoints require a preceding opponent move."
                            )
                        }
                        let mixedConfiguration = TrainingSessionConfiguration(
                            mode: .mixed,
                            perspective: checkpoint.perspective,
                            answerMethod: .typed,
                            phase: checkpoint.phase,
                            length: .rounds(moveCount)
                        )
                        _ = try TrainingSessionInput(
                            game: trainingGame,
                            configuration: mixedConfiguration,
                            firstLearnerPly: checkpoint.firstLearnerPly
                        )
                    } catch {
                        if let catalogError = error as? TrainingCatalogError {
                            throw catalogError
                        }
                        throw TrainingCatalogError.invalidCheckpoint(
                            gameID: game.id,
                            checkpointID: checkpoint.id,
                            reason: String(describing: error)
                        )
                    }
                }
            }
        }
    }

    public func validateShippingCatalog(
        _ catalog: TrainingCatalog,
        minimumFullLibraryCount: Int = 3_000,
        targetFullLibraryCount: Int = 5_000
    ) throws {
        try validateMetadata(catalog)
        guard catalog.games.count >= minimumFullLibraryCount else {
            throw TrainingCatalogError.insufficientShippingCatalog(
                minimum: minimumFullLibraryCount,
                actual: catalog.games.count
            )
        }
        guard catalog.games.count <= targetFullLibraryCount else {
            throw TrainingCatalogError.oversizedShippingCatalog(
                maximum: targetFullLibraryCount,
                actual: catalog.games.count
            )
        }
    }
}

public enum TrainingCatalogError: Error, Equatable, Sendable {
    case missingResource(String)
    case unreadableResource(String)
    case invalidManifest(String)
    case unsupportedSchemaVersion(Int)
    case emptyCatalog
    case emptyGameIdentifier
    case duplicateGameIdentifier
    case duplicateGameNumber
    case duplicateSourceGame
    case invalidStarterGameCount(actual: Int)
    case duplicateCheckpointIdentifier(gameID: String)
    case invalidSourceURL(gameID: String)
    case invalidPackedRange(gameID: String)
    case invalidPackedArchiveSize(expected: UInt64, actual: UInt64)
    case sourceMismatch(gameID: String)
    case playerIdentityPresent(gameID: String)
    case unsupportedSourceLicense(gameID: String)
    case unsupportedVariant(gameID: String, variant: String)
    case invalidPGN(gameID: String, message: String)
    case invalidTrainingGame(gameID: String, message: String)
    case unknownFeature(gameID: String, feature: String)
    case featureTagMismatch(gameID: String, expected: Set<SANFeature>, actual: Set<SANFeature>)
    case featureOccurrenceOutOfRange(gameID: String, ply: Int)
    case featureOccurrenceMismatch(gameID: String, ply: Int)
    case invalidCheckpoint(gameID: String, checkpointID: String, reason: String)
    case incompleteFeatureCoverage(missing: Set<SANFeature>)
    case insufficientDistinctGameCoverage(
        phase: TrainingPhase,
        perspective: TrainingPerspective,
        moveCount: TrainingMoveCount,
        required: Int,
        actual: Int
    )
    case insufficientFullGameCoverage(
        perspective: TrainingPerspective,
        required: Int,
        actual: Int
    )
    case insufficientShippingCatalog(minimum: Int, actual: Int)
    case oversizedShippingCatalog(maximum: Int, actual: Int)
    case selectionConfigurationMismatch(checkpointID: String)
    case noEligibleCheckpoint
}

private final class TrainingCatalogBundleToken {}

private struct CoverageKey: Hashable {
    let phase: TrainingPhase
    let perspective: TrainingPerspective
    let moveCount: TrainingMoveCount
}

private enum PGNHeader {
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

private enum StableCatalogGenerator {
    static func mix(_ seed: UInt64) -> UInt64 {
        var value = seed &+ 0x9E37_79B9_7F4A_7C15
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}

private struct ManifestHeader: Decodable {
    let pgnArchive: String
}

private struct Manifest: Decodable {
    let schemaVersion: Int
    let pgnArchive: String
    let sourceArchiveURL: String
    let minimumRating: Int
    let games: [ManifestGame]
}

private struct ManifestGame: Decodable {
    let id: String
    let gameNumber: Int
    let access: TrainingCatalogAccess
    let sourceURL: String
    let sourceLicense: String
    let summary: String
    let event: String
    let date: String
    let whiteRating: String?
    let blackRating: String?
    let result: String
    let opening: String
    let timeControl: String
    let pgnOffset: Int
    let pgnLength: Int
    let featureTags: [String]
    let featureOccurrences: [ManifestFeatureOccurrence]
    let checkpoints: [ManifestCheckpoint]
}

private struct ManifestFeatureOccurrence: Decodable {
    let ply: Int
    let features: [String]
}

private struct ManifestCheckpoint: Decodable {
    let id: String
    let phase: String
    let perspective: String
    let startingPly: Int
    let sessionLengths: [Int]
}
