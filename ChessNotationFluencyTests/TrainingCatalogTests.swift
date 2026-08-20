import ChessCore
import XCTest
@testable import ChessNotationFluencyCore

final class TrainingCatalogTests: XCTestCase {
    func testBundledCatalogLoadsFortyEightAuditedGameEntries() throws {
        let catalog = try TrainingCatalog.bundled()

        XCTAssertEqual(catalog.schemaVersion, 1)
        XCTAssertEqual(catalog.games.count, 48)
        XCTAssertEqual(
            Array(catalog.games.prefix(4).map(\.id)),
            [
                "giuoco-en-passant",
                "sicilian-long-endgame",
                "queens-gambit-promotion",
                "sicilian-en-passant-mate",
            ]
        )
        XCTAssertEqual(
            try catalog.games.prefix(4).map { try $0.loadTrainingGame().plies.count },
            [49, 117, 69, 61]
        )
        XCTAssertTrue(catalog.games.allSatisfy { $0.sourceLicense == "CC0-1.0" })
        XCTAssertTrue(catalog.games.allSatisfy { $0.sourceURL.host == "lichess.org" })
        XCTAssertEqual(catalog.games.first?.whiteRating, "1656")
        XCTAssertEqual(catalog.games.first?.blackRating, "1812")
    }

    func testBundledCatalogProvesCompleteNotationCoverage() throws {
        let catalog = try TrainingCatalog.bundled()
        let actual = catalog.games.reduce(into: Set<SANFeature>()) {
            $0.formUnion($1.featureTags)
        }

        XCTAssertEqual(actual, Set(SANFeature.allCases))
        XCTAssertEqual(
            try feature(atPly: 27, in: game("giuoco-en-passant", catalog: catalog)),
            [.capture, .enPassant]
        )
        XCTAssertTrue(
            try feature(atPly: 98, in: game("sicilian-long-endgame", catalog: catalog))
                .contains(.promotion)
        )
        XCTAssertTrue(
            try feature(atPly: 61, in: game("sicilian-en-passant-mate", catalog: catalog))
                .isSuperset(of: [.check, .mate])
        )
    }

    func testEveryPhasePerspectiveAndLengthHasAValidSelection() throws {
        let catalog = try TrainingCatalog.bundled()
        let selector = TrainingCatalogSelector()

        for phase in [TrainingPhase.opening, .middlegame, .endgame] {
            for perspective in TrainingPerspective.allCases {
                for moveCount in TrainingMoveCount.allCases {
                    let configuration = TrainingSessionConfiguration(
                        direction: .boardToSAN,
                        perspective: perspective,
                        answerMethod: .typed,
                        phase: phase,
                        moveCount: moveCount
                    )
                    let selection = try selector.select(
                        from: catalog,
                        configuration: configuration,
                        seed: 42
                    )
                    let input = try selection.sessionInput(configuration: configuration)

                    XCTAssertEqual(selection.checkpoint.phase, phase)
                    XCTAssertEqual(selection.checkpoint.perspective, perspective)
                    XCTAssertEqual(input.exercises.count, moveCount.rawValue)
                    XCTAssertEqual(input.firstLearnerPly, selection.checkpoint.firstLearnerPly)
                }
            }
        }
    }

    func testEveryShortSessionCombinationHasAtLeastTwoDistinctGames() throws {
        let catalog = try TrainingCatalog.bundled()
        let selector = TrainingCatalogSelector()

        for phase in [TrainingPhase.opening, .middlegame, .endgame] {
            for perspective in TrainingPerspective.allCases {
                for moveCount in TrainingMoveCount.allCases {
                    let configuration = TrainingSessionConfiguration(
                        direction: .boardToSAN,
                        perspective: perspective,
                        answerMethod: .typed,
                        phase: phase,
                        moveCount: moveCount
                    )
                    let eligibleGames = Set(selector.eligibleSelections(
                        in: catalog,
                        configuration: configuration
                    ).map(\.game.id))
                    XCTAssertGreaterThanOrEqual(eligibleGames.count, 2)
                }
            }
        }
    }

    func testMetadataValidatorRejectsCoverageFromOnlyOneDistinctGame() throws {
        let catalog = try TrainingCatalog.bundled()
        let endgameGameID = try XCTUnwrap(
            catalog.games.first(where: { game in
                game.checkpoints.contains(where: { $0.phase == .endgame })
            })?.id
        )
        let games = catalog.games.map { game in
            guard game.id != endgameGameID else { return game }
            return replacingCheckpoints(
                in: game,
                with: game.checkpoints.filter { $0.phase != .endgame }
            )
        }

        XCTAssertThrowsError(
            try TrainingCatalogValidator().validateMetadata(
                TrainingCatalog(schemaVersion: catalog.schemaVersion, games: games)
            )
        ) { error in
            guard case let TrainingCatalogError.insufficientDistinctGameCoverage(
                phase,
                perspective,
                moveCount,
                required,
                actual
            ) = error else {
                return XCTFail("Expected distinct-game coverage failure, got \(error).")
            }
            XCTAssertEqual(phase, .endgame)
            XCTAssertEqual(perspective, .white)
            XCTAssertEqual(moveCount, .three)
            XCTAssertEqual(required, 2)
            XCTAssertEqual(actual, 1)
        }
    }

    func testCompleteCatalogPassesFullPGNReplayAudit() throws {
        let catalog = try TrainingCatalog.bundled()
        try TrainingCatalogValidator().validate(catalog)
    }

    func testAnyPhaseSelectsAConcreteCheckpoint() throws {
        let catalog = try TrainingCatalog.bundled()
        let configuration = TrainingSessionConfiguration(
            direction: .sanToBoard,
            perspective: .black,
            answerMethod: .typed,
            phase: .any,
            moveCount: .five
        )

        let selection = try TrainingCatalogSelector().select(
            from: catalog,
            configuration: configuration,
            seed: 9
        )

        XCTAssertNotEqual(selection.checkpoint.phase, .any)
        XCTAssertEqual(selection.checkpoint.perspective, .black)
        XCTAssertTrue(selection.checkpoint.supportedMoveCounts.contains(.five))
    }

    func testSelectorAvoidsImmediateRepeatWhenAnotherGameIsEligible() throws {
        let catalog = try TrainingCatalog.bundled()
        let selector = TrainingCatalogSelector()
        let configuration = TrainingSessionConfiguration(
            direction: .boardToSAN,
            perspective: .white,
            answerMethod: .multipleChoice,
            phase: .opening,
            moveCount: .three
        )
        let first = try selector.select(
            from: catalog,
            configuration: configuration,
            seed: 1
        )
        let second = try selector.select(
            from: catalog,
            configuration: configuration,
            excludingImmediateRepeat: first.game.id,
            seed: 1
        )

        XCTAssertNotEqual(first.game.id, second.game.id)
    }

    func testValidatorRejectsDuplicateSourceGameUnderAnotherIdentifier() throws {
        let catalog = try TrainingCatalog.bundled()
        let source = try XCTUnwrap(catalog.games.first)
        let duplicate = replacingIdentity(in: source, with: "duplicate-game-id")

        XCTAssertThrowsError(
            try TrainingCatalogValidator().validate(
                TrainingCatalog(schemaVersion: catalog.schemaVersion, games: catalog.games + [duplicate])
            )
        ) { error in
            XCTAssertEqual(error as? TrainingCatalogError, .duplicateSourceGame)
        }
    }

    func testLaterPhaseCheckpointIncludesPrecedingOpponentOrientation() throws {
        let catalog = try TrainingCatalog.bundled()
        let configuration = TrainingSessionConfiguration(
            direction: .sanToBoard,
            perspective: .black,
            answerMethod: .typed,
            phase: .endgame,
            moveCount: .ten
        )
        let selection = try TrainingCatalogSelector().select(
            from: catalog,
            configuration: configuration,
            seed: 5
        )
        let input = try selection.sessionInput(configuration: configuration)

        XCTAssertEqual(input.firstLearnerPly, selection.checkpoint.firstLearnerPly)
        XCTAssertEqual(
            input.orientationMove?.record.ply,
            selection.checkpoint.firstLearnerPly - 1
        )
        XCTAssertEqual(input.orientationMove?.record.side, .white)
    }

    func testSelectionRejectsConfigurationOutsideCheckpointEligibility() throws {
        let catalog = try TrainingCatalog.bundled()
        let game = try XCTUnwrap(catalog.games.first)
        let checkpoint = TrainingCheckpoint(
            id: "three-only",
            phase: .opening,
            perspective: .white,
            firstLearnerPly: 1,
            supportedMoveCounts: [.three]
        )
        let selection = TrainingCatalogSelection(game: game, checkpoint: checkpoint)
        let unsupportedConfiguration = TrainingSessionConfiguration(
            direction: .boardToSAN,
            perspective: .white,
            answerMethod: .typed,
            phase: .opening,
            moveCount: .five
        )

        XCTAssertThrowsError(
            try selection.sessionInput(configuration: unsupportedConfiguration)
        ) { error in
            XCTAssertEqual(
                error as? TrainingCatalogError,
                .selectionConfigurationMismatch(checkpointID: "three-only")
            )
        }
    }

    func testValidatorRejectsLaterPhaseCheckpointWithoutOrientationMove() throws {
        let catalog = try TrainingCatalog.bundled()
        let source = try XCTUnwrap(catalog.games.first)
        let invalidCheckpoint = TrainingCheckpoint(
            id: "middlegame-white",
            phase: .middlegame,
            perspective: .white,
            firstLearnerPly: 1,
            supportedMoveCounts: [.three]
        )
        let replacement = replacingCheckpoints(
            in: source,
            with: source.checkpoints.filter { $0.id != invalidCheckpoint.id } + [invalidCheckpoint]
        )
        var games = catalog.games
        games[0] = replacement

        XCTAssertThrowsError(
            try TrainingCatalogValidator().validate(
                TrainingCatalog(schemaVersion: catalog.schemaVersion, games: games)
            )
        ) { error in
            guard case let TrainingCatalogError.invalidCheckpoint(gameID, checkpointID, reason) = error else {
                return XCTFail("Expected invalid later-phase checkpoint, got \(error).")
            }
            XCTAssertEqual(gameID, source.id)
            XCTAssertEqual(checkpointID, invalidCheckpoint.id)
            XCTAssertTrue(reason.contains("preceding opponent move"))
        }
    }

    func testFullGameSelectionAlwaysBuildsFromTheInitialPosition() throws {
        let catalog = try TrainingCatalog.bundled()
        let configuration = TrainingSessionConfiguration(
            mode: .mixed,
            perspective: .black,
            answerMethod: .typed,
            phase: .endgame,
            length: .fullGame
        )
        let selection = try TrainingCatalogSelector().select(
            from: catalog,
            configuration: configuration,
            seed: 17
        )
        let input = try selection.sessionInput(configuration: configuration)

        XCTAssertEqual(configuration.phase, .any)
        XCTAssertEqual(input.exercises.first?.record.ply, 1)
        XCTAssertNil(input.orientationMove)
        XCTAssertEqual(input.exercises.first?.direction, .boardToSAN)
        XCTAssertEqual(input.exercises.dropFirst().first?.direction, .sanToBoard)
    }

    func testValidatorRejectsOpeningCheckpointThatDoesNotStartTheGame() throws {
        let catalog = try TrainingCatalog.bundled()
        let source = try XCTUnwrap(catalog.games.first)
        let invalid = TrainingCheckpoint(
            id: "opening-white-late",
            phase: .opening,
            perspective: .white,
            firstLearnerPly: 3,
            supportedMoveCounts: [.three]
        )
        let replacement = replacingCheckpoints(
            in: source,
            with: source.checkpoints + [invalid]
        )
        var games = catalog.games
        games[0] = replacement

        XCTAssertThrowsError(
            try TrainingCatalogValidator().validate(
                TrainingCatalog(schemaVersion: catalog.schemaVersion, games: games)
            )
        ) { error in
            guard case let TrainingCatalogError.invalidCheckpoint(gameID, checkpointID, reason) = error else {
                return XCTFail("Expected invalid opening checkpoint, got \(error).")
            }
            XCTAssertEqual(gameID, source.id)
            XCTAssertEqual(checkpointID, invalid.id)
            XCTAssertTrue(reason.contains("initial position"))
        }
    }

    private func game(_ identifier: String, catalog: TrainingCatalog) -> TrainingCatalogGame {
        guard let game = catalog.games.first(where: { $0.id == identifier }) else {
            XCTFail("Missing game \(identifier)")
            fatalError("Missing game \(identifier)")
        }
        return game
    }

    private func feature(atPly ply: Int, in game: TrainingCatalogGame) throws -> Set<SANFeature> {
        let trainingGame = try game.loadTrainingGame()
        guard let target = trainingGame.plies.first(where: { $0.record.ply == ply }) else {
            XCTFail("Missing ply \(ply) in \(game.id)")
            return []
        }
        return target.features
    }

    private func replacingCheckpoints(
        in game: TrainingCatalogGame,
        with checkpoints: [TrainingCheckpoint]
    ) -> TrainingCatalogGame {
        TrainingCatalogGame(
            id: game.id,
            pgnResource: game.pgnResource,
            sourceURL: game.sourceURL,
            sourceLicense: game.sourceLicense,
            summary: game.summary,
            event: game.event,
            date: game.date,
            white: game.white,
            black: game.black,
            whiteRating: game.whiteRating,
            blackRating: game.blackRating,
            result: game.result,
            opening: game.opening,
            timeControl: game.timeControl,
            featureTags: game.featureTags,
            featureOccurrences: game.featureOccurrences,
            checkpoints: checkpoints,
            sourcePGN: game.sourcePGN
        )
    }

    private func replacingIdentity(
        in game: TrainingCatalogGame,
        with identifier: String
    ) -> TrainingCatalogGame {
        TrainingCatalogGame(
            id: identifier,
            pgnResource: game.pgnResource,
            sourceURL: game.sourceURL,
            sourceLicense: game.sourceLicense,
            summary: game.summary,
            event: game.event,
            date: game.date,
            white: game.white,
            black: game.black,
            whiteRating: game.whiteRating,
            blackRating: game.blackRating,
            result: game.result,
            opening: game.opening,
            timeControl: game.timeControl,
            featureTags: game.featureTags,
            featureOccurrences: game.featureOccurrences,
            checkpoints: game.checkpoints,
            sourcePGN: game.sourcePGN
        )
    }
}
