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

private enum StableCatalogGenerator {
    static func mix(_ seed: UInt64) -> UInt64 {
        var value = seed &+ 0x9E37_79B9_7F4A_7C15
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}
