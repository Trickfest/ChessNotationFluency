import ChessCore
import Foundation

/// A human-curated place where a selected-side practice sequence can begin.
public struct TrainingCheckpoint: Identifiable, Equatable, Sendable {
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
public struct TrainingFeatureOccurrence: Equatable, Sendable {
    public let ply: Int
    public let features: Set<SANFeature>

    public init(ply: Int, features: Set<SANFeature>) {
        self.ply = ply
        self.features = features
    }
}

/// Display metadata and validated training data for one bundled real game.
public struct TrainingCatalogGame: Identifiable, Equatable, Sendable {
    public let id: String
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
    public let trainingGame: TrainingGame

    public init(
        id: String,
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
        trainingGame: TrainingGame
    ) {
        self.id = id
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
        self.trainingGame = trainingGame
    }
}

/// The versioned, data-driven collection of bundled training games.
public struct TrainingCatalog: Equatable, Sendable {
    public let schemaVersion: Int
    public let games: [TrainingCatalogGame]

    public init(schemaVersion: Int, games: [TrainingCatalogGame]) {
        self.schemaVersion = schemaVersion
        self.games = games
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

        return try decode(manifestData: data) { resourceName in
            let resourceURL = resourceBundle.url(
                forResource: resourceName,
                withExtension: nil,
                subdirectory: "TrainingCatalog"
            ) ?? resourceBundle.url(forResource: resourceName, withExtension: nil)
            guard let resourceURL else {
                throw TrainingCatalogError.missingResource(resourceName)
            }
            do {
                return try String(contentsOf: resourceURL, encoding: .utf8)
            } catch {
                throw TrainingCatalogError.unreadableResource(resourceName)
            }
        }
    }

    /// Decodes a manifest with an injected PGN reader for deterministic tests.
    public static func decode(
        manifestData: Data,
        pgnText: (String) throws -> String
    ) throws -> TrainingCatalog {
        let manifest: Manifest
        do {
            manifest = try JSONDecoder().decode(Manifest.self, from: manifestData)
        } catch {
            throw TrainingCatalogError.invalidManifest(error.localizedDescription)
        }

        guard manifest.schemaVersion == 1 else {
            throw TrainingCatalogError.unsupportedSchemaVersion(manifest.schemaVersion)
        }

        let serializer = PGNSerializer()
        let catalogGames = try manifest.games.map { entry -> TrainingCatalogGame in
            guard !entry.id.isEmpty else {
                throw TrainingCatalogError.emptyGameIdentifier
            }
            guard let sourceURL = URL(string: entry.sourceURL),
                  sourceURL.scheme == "https"
            else {
                throw TrainingCatalogError.invalidSourceURL(gameID: entry.id)
            }

            let sourcePGN = try pgnText(entry.pgnResource)
            let parsedGame: PGNGame
            do {
                parsedGame = try serializer.game(from: sourcePGN)
            } catch {
                throw TrainingCatalogError.invalidPGN(
                    gameID: entry.id,
                    message: error.localizedDescription
                )
            }

            if let variant = parsedGame.tagValue(for: "Variant"), variant != "Standard" {
                throw TrainingCatalogError.unsupportedVariant(gameID: entry.id, variant: variant)
            }
            guard parsedGame.tagValue(for: "Site") == entry.sourceURL else {
                throw TrainingCatalogError.sourceMismatch(gameID: entry.id)
            }

            let game: TrainingGame
            do {
                game = try TrainingGame(identifier: entry.id, pgnGame: parsedGame)
            } catch {
                throw TrainingCatalogError.invalidTrainingGame(
                    gameID: entry.id,
                    message: String(describing: error)
                )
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
                sourceURL: sourceURL,
                sourceLicense: entry.sourceLicense,
                summary: entry.summary,
                event: parsedGame.tagValue(for: "Event") ?? "Chess game",
                date: parsedGame.tagValue(for: "UTCDate")
                    ?? parsedGame.tagValue(for: "Date")
                    ?? "Unknown date",
                white: parsedGame.tagValue(for: "White") ?? "White",
                black: parsedGame.tagValue(for: "Black") ?? "Black",
                whiteRating: parsedGame.tagValue(for: "WhiteElo"),
                blackRating: parsedGame.tagValue(for: "BlackElo"),
                result: parsedGame.result.rawValue,
                opening: parsedGame.tagValue(for: "Opening") ?? "Standard chess",
                timeControl: parsedGame.tagValue(for: "TimeControl") ?? "Unknown",
                featureTags: featureTags,
                featureOccurrences: occurrences,
                checkpoints: checkpoints,
                trainingGame: game
            )
        }

        let catalog = TrainingCatalog(
            schemaVersion: manifest.schemaVersion,
            games: catalogGames
        )
        try TrainingCatalogValidator().validate(catalog)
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
            return try TrainingSessionInput(
                game: game.trainingGame,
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
        return try TrainingSessionInput(
            game: game.trainingGame,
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

    public func validate(_ catalog: TrainingCatalog) throws {
        guard !catalog.games.isEmpty else {
            throw TrainingCatalogError.emptyCatalog
        }

        let identifiers = catalog.games.map(\.id)
        guard Set(identifiers).count == identifiers.count else {
            throw TrainingCatalogError.duplicateGameIdentifier
        }
        let sourceURLs = catalog.games.map(\.sourceURL)
        guard Set(sourceURLs).count == sourceURLs.count else {
            throw TrainingCatalogError.duplicateSourceGame
        }

        var catalogFeatures = Set<SANFeature>()
        var coverage = Set<CoverageKey>()

        for game in catalog.games {
            guard game.sourceLicense == "CC0-1.0" else {
                throw TrainingCatalogError.unsupportedSourceLicense(gameID: game.id)
            }
            let checkpointIDs = game.checkpoints.map(\.id)
            guard Set(checkpointIDs).count == checkpointIDs.count else {
                throw TrainingCatalogError.duplicateCheckpointIdentifier(gameID: game.id)
            }

            let analyzedFeatures = game.trainingGame.plies.reduce(into: Set<SANFeature>()) {
                $0.formUnion($1.features)
            }
            guard analyzedFeatures == game.featureTags else {
                throw TrainingCatalogError.featureTagMismatch(
                    gameID: game.id,
                    expected: analyzedFeatures,
                    actual: game.featureTags
                )
            }
            catalogFeatures.formUnion(analyzedFeatures)

            for occurrence in game.featureOccurrences {
                guard let ply = game.trainingGame.plies.first(where: {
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
                if checkpoint.phase == .opening {
                    let expectedOpeningPly = checkpoint.perspective == .white ? 1 : 2
                    guard checkpoint.firstLearnerPly == expectedOpeningPly else {
                        throw TrainingCatalogError.invalidCheckpoint(
                            gameID: game.id,
                            checkpointID: checkpoint.id,
                            reason: "Opening must begin at the initial position."
                        )
                    }
                }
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
                            game: game.trainingGame,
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
                            game: game.trainingGame,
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
                    coverage.insert(CoverageKey(
                        phase: checkpoint.phase,
                        perspective: checkpoint.perspective,
                        moveCount: moveCount
                    ))
                }
            }
        }

        guard catalogFeatures == Set(SANFeature.allCases) else {
            throw TrainingCatalogError.incompleteFeatureCoverage(
                missing: Set(SANFeature.allCases).subtracting(catalogFeatures)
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
                    guard coverage.contains(key) else {
                        throw TrainingCatalogError.incompleteCheckpointCoverage(
                            phase: phase,
                            perspective: perspective,
                            moveCount: moveCount
                        )
                    }
                }
            }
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
    case duplicateSourceGame
    case duplicateCheckpointIdentifier(gameID: String)
    case invalidSourceURL(gameID: String)
    case sourceMismatch(gameID: String)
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
    case incompleteCheckpointCoverage(
        phase: TrainingPhase,
        perspective: TrainingPerspective,
        moveCount: TrainingMoveCount
    )
    case selectionConfigurationMismatch(checkpointID: String)
    case noEligibleCheckpoint
}

private final class TrainingCatalogBundleToken {}

private struct CoverageKey: Hashable {
    let phase: TrainingPhase
    let perspective: TrainingPerspective
    let moveCount: TrainingMoveCount
}

private enum StableCatalogGenerator {
    static func mix(_ seed: UInt64) -> UInt64 {
        var value = seed &+ 0x9E37_79B9_7F4A_7C15
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}

private struct Manifest: Decodable {
    let schemaVersion: Int
    let games: [ManifestGame]
}

private struct ManifestGame: Decodable {
    let id: String
    let pgnResource: String
    let sourceURL: String
    let sourceLicense: String
    let summary: String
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
