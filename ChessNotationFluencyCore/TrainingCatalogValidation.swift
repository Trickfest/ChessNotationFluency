import Foundation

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

private struct CoverageKey: Hashable {
    let phase: TrainingPhase
    let perspective: TrainingPerspective
    let moveCount: TrainingMoveCount
}
