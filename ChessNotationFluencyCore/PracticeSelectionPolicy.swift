/// Chooses a practice configuration and checkpoint independently of the live
/// session, its persistence, and how the request was launched.
public enum PracticeSelectionPolicy {
    public enum GameReference: Sendable {
        case id(String)
        case number(Int)

        public func resolve(in catalog: TrainingCatalog) -> TrainingCatalogGame? {
            switch self {
            case let .id(id):
                catalog.games.first(where: { $0.id == id })
            case let .number(number):
                catalog.games.first(where: { $0.gameNumber == number })
            }
        }
    }

    public struct PreferredCheckpoint: Sendable {
        public let game: GameReference
        public let checkpointID: String

        public init(game: GameReference, checkpointID: String) {
            self.game = game
            self.checkpointID = checkpointID
        }
    }

    /// For a specifically selected game, try to keep the preferred side before
    /// trying the other one. Within a side, relax phase, then length.
    public static func normalizedConfiguration(
        for game: TrainingCatalogGame,
        preferred: TrainingSessionConfiguration
    ) -> TrainingSessionConfiguration {
        let perspectives = [preferred.perspective] + TrainingPerspective.allCases.filter {
            $0 != preferred.perspective
        }
        let phaseAndLength: [(TrainingPhase, TrainingSessionLength)] = [
            (preferred.phase, preferred.length),
            (.any, preferred.length),
            (.any, .rounds(.three)),
            (.any, .fullGame),
        ]
        var candidates = [TrainingSessionConfiguration]()
        for perspective in perspectives {
            for (phase, length) in phaseAndLength {
                let candidate = TrainingSessionConfiguration(
                    mode: preferred.mode,
                    perspective: perspective,
                    answerMethod: preferred.answerMethod,
                    phase: phase,
                    length: length
                )
                if !candidates.contains(candidate) {
                    candidates.append(candidate)
                }
            }
        }

        let scoped = TrainingCatalog(schemaVersion: 1, games: [game])
        let selector = TrainingCatalogSelector()
        return candidates.first {
            !selector.eligibleSelections(in: scoped, configuration: $0).isEmpty
        } ?? preferred
    }

    /// A Library selection fixes the game. Otherwise an eligible preferred
    /// checkpoint wins over the normal seeded, repeat-aware catalog draw.
    public static func select(
        from catalog: TrainingCatalog,
        configuration: TrainingSessionConfiguration,
        requiredGameID: String?,
        preferredCheckpoint: PreferredCheckpoint?,
        excludingImmediateRepeat gameID: String?,
        seed: UInt64
    ) throws -> TrainingCatalogSelection {
        let selector = TrainingCatalogSelector()
        if let requiredGameID {
            guard let requiredGame = GameReference.id(requiredGameID).resolve(in: catalog) else {
                throw TrainingCatalogError.noEligibleCheckpoint
            }
            let scopedCatalog = TrainingCatalog(
                schemaVersion: catalog.schemaVersion,
                sourceArchiveURL: catalog.sourceArchiveURL,
                minimumRating: catalog.minimumRating,
                games: [requiredGame]
            )
            return try selector.select(
                from: scopedCatalog,
                configuration: configuration,
                seed: seed
            )
        }

        if let preferredCheckpoint,
           let game = preferredCheckpoint.game.resolve(in: catalog),
           let checkpoint = game.checkpoints.first(where: {
               $0.id == preferredCheckpoint.checkpointID
                    && $0.perspective == configuration.perspective
                    && (configuration.length.isFullGame
                        || $0.supportedMoveCounts.contains(configuration.moveCount))
                    && (configuration.phase == .any || $0.phase == configuration.phase)
           }) {
            return TrainingCatalogSelection(game: game, checkpoint: checkpoint)
        }

        return try selector.select(
            from: catalog,
            configuration: configuration,
            excludingImmediateRepeat: gameID,
            seed: seed
        )
    }
}
