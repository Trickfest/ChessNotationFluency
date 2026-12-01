import Foundation
import XCTest
@testable import ChessNotationFluencyCore

final class PracticeSelectionPolicyTests: XCTestCase {
    func testSelectedGameRelaxesPhaseBeforeLengthOrPerspective() {
        let selected = game(1, checkpoints: [
            checkpoint("white-opening", counts: [.three, .ten]),
            checkpoint("white-endgame", phase: .endgame, counts: [.three]),
            checkpoint("black-endgame", phase: .endgame, perspective: .black, counts: [.ten]),
        ])
        let preferred = CoreTestSupport.configuration(
            mode: .mixed,
            answerMethod: .multipleChoice,
            phase: .endgame,
            length: .rounds(.ten)
        )

        XCTAssertEqual(
            PracticeSelectionPolicy.normalizedConfiguration(for: selected, preferred: preferred),
            CoreTestSupport.configuration(
                mode: .mixed,
                answerMethod: .multipleChoice,
                phase: .any,
                length: .rounds(.ten)
            )
        )
    }

    func testSelectedGameTriesShortAndFullPracticeBeforeSwitchingSides() {
        let preferred = CoreTestSupport.configuration(
            mode: .boardToSAN,
            phase: .endgame,
            length: .rounds(.ten)
        )
        let blackEndgame = checkpoint(
            "black-endgame",
            phase: .endgame,
            perspective: .black,
            counts: [.ten]
        )
        let scenarios: [(TrainingCheckpoint, TrainingSessionLength)] = [
            (checkpoint("white-opening", counts: [.three]), .rounds(.three)),
            (checkpoint("short-white-opening", counts: []), .fullGame),
        ]

        for (whiteOpening, expectedLength) in scenarios {
            let selected = game(1, checkpoints: [whiteOpening, blackEndgame])
            XCTAssertEqual(
                PracticeSelectionPolicy.normalizedConfiguration(for: selected, preferred: preferred),
                CoreTestSupport.configuration(
                    mode: .boardToSAN,
                    phase: .any,
                    length: expectedLength
                )
            )
        }

        let otherSideOnly = game(2, checkpoints: [blackEndgame])
        XCTAssertEqual(
            PracticeSelectionPolicy.normalizedConfiguration(for: otherSideOnly, preferred: preferred),
            CoreTestSupport.configuration(
                mode: .boardToSAN,
                perspective: .black,
                phase: .endgame,
                length: .rounds(.ten)
            )
        )
    }

    func testSelectedGameWithoutAnEligibleConfigurationKeepsTheOriginalRequest() {
        let preferred = CoreTestSupport.configuration(mode: .mixed, phase: .middlegame)

        XCTAssertEqual(
            PracticeSelectionPolicy.normalizedConfiguration(
                for: game(1, checkpoints: []),
                preferred: preferred
            ),
            preferred
        )
    }

    func testRequiredGameWinsOverPreferredCheckpointAndImmediateRepeat() throws {
        let required = game(1, checkpoints: [checkpoint("required-opening")])
        let preferred = game(2, checkpoints: [checkpoint("preferred-opening")])
        let catalog = TrainingCatalog(schemaVersion: 1, games: [required, preferred])

        let selected = try PracticeSelectionPolicy.select(
            from: catalog,
            configuration: CoreTestSupport.configuration(),
            requiredGameID: required.id,
            preferredCheckpoint: .init(game: .id(preferred.id), checkpointID: "preferred-opening"),
            excludingImmediateRepeat: required.id,
            seed: 17
        )

        XCTAssertEqual(selected.game, required)
        XCTAssertEqual(selected.checkpoint.id, "required-opening")
    }

    func testMissingOrIneligibleRequiredGameDoesNotFallBack() {
        let ineligible = game(1, checkpoints: [
            checkpoint("black-opening", perspective: .black),
        ])
        let eligible = game(2, checkpoints: [checkpoint("white-opening")])
        let catalog = TrainingCatalog(schemaVersion: 1, games: [ineligible, eligible])

        for requiredGameID in ["absent", ineligible.id] {
            XCTAssertThrowsError(try PracticeSelectionPolicy.select(
                from: catalog,
                configuration: CoreTestSupport.configuration(),
                requiredGameID: requiredGameID,
                preferredCheckpoint: .init(game: .id(eligible.id), checkpointID: "white-opening"),
                excludingImmediateRepeat: nil,
                seed: 17
            )) { error in
                XCTAssertEqual(error as? TrainingCatalogError, .noEligibleCheckpoint)
            }
        }
    }

    func testEligiblePreferredCheckpointWinsOverImmediateRepeatByIDOrNumber() throws {
        let other = game(1, checkpoints: [checkpoint("other-opening")])
        let preferred = game(2, checkpoints: [checkpoint("preferred-opening")])
        let catalog = TrainingCatalog(schemaVersion: 1, games: [other, preferred])
        let references: [PracticeSelectionPolicy.GameReference] = [.id(preferred.id), .number(2)]

        for reference in references {
            let selected = try PracticeSelectionPolicy.select(
                from: catalog,
                configuration: CoreTestSupport.configuration(),
                requiredGameID: nil,
                preferredCheckpoint: .init(game: reference, checkpointID: "preferred-opening"),
                excludingImmediateRepeat: preferred.id,
                seed: 17
            )

            XCTAssertEqual(selected.game, preferred)
            XCTAssertEqual(selected.checkpoint.id, "preferred-opening")
        }
    }

    func testIneligiblePreferredCheckpointFallsBackToSeededRepeatAwareSelection() throws {
        let opening = checkpoint("opening", counts: [.five])
        let alternatives = (1...3).map { game($0, checkpoints: [opening]) }
        let preferred = game(4, checkpoints: [
            checkpoint("three-round-only", counts: [.three]),
        ])
        let catalog = TrainingCatalog(schemaVersion: 1, games: alternatives + [preferred])
        let configuration = CoreTestSupport.configuration(moveCount: .five)
        let lastGameID = try XCTUnwrap(alternatives.first?.id)
        let seeds: [UInt64] = [1, 2, 17]

        for seed in seeds {
            let selected = try PracticeSelectionPolicy.select(
                from: catalog,
                configuration: configuration,
                requiredGameID: nil,
                preferredCheckpoint: .init(game: .id(preferred.id), checkpointID: "three-round-only"),
                excludingImmediateRepeat: lastGameID,
                seed: seed
            )

            XCTAssertEqual(selected, try TrainingCatalogSelector().select(
                from: catalog,
                configuration: configuration,
                excludingImmediateRepeat: lastGameID,
                seed: seed
            ))
            XCTAssertNotEqual(selected.game.id, lastGameID)
        }
    }

    func testFullGamePreferredCheckpointDoesNotRequireAShortSessionLength() throws {
        let opening = checkpoint("opening")
        let later = checkpoint("later", phase: .endgame, counts: [])
        let preferred = game(1, checkpoints: [opening, later])
        let catalog = TrainingCatalog(schemaVersion: 1, games: [preferred])

        let selected = try PracticeSelectionPolicy.select(
            from: catalog,
            configuration: CoreTestSupport.configuration(mode: .mixed, length: .fullGame),
            requiredGameID: nil,
            preferredCheckpoint: .init(game: .id(preferred.id), checkpointID: later.id),
            excludingImmediateRepeat: nil,
            seed: 17
        )

        XCTAssertEqual(selected.checkpoint, later)
    }

    private func checkpoint(
        _ id: String,
        phase: TrainingPhase = .opening,
        perspective: TrainingPerspective = .white,
        counts: Set<TrainingMoveCount> = [.three]
    ) -> TrainingCheckpoint {
        TrainingCheckpoint(
            id: id,
            phase: phase,
            perspective: perspective,
            firstLearnerPly: (phase == .opening ? 0 : 14) + (perspective == .white ? 1 : 2),
            supportedMoveCounts: counts
        )
    }

    private func game(_ number: Int, checkpoints: [TrainingCheckpoint]) -> TrainingCatalogGame {
        TrainingCatalogGame(
            id: "test-\(number)",
            gameNumber: number,
            pgnResource: "test-\(number).pgn",
            sourceURL: URL(string: "https://example.org/game/\(number)")!,
            sourceLicense: "CC0",
            summary: "Synthetic fixture",
            event: "Practice Selection Test",
            date: "2026.01.01",
            white: "White",
            black: "Black",
            whiteRating: nil,
            blackRating: nil,
            result: "*",
            opening: "Test opening",
            timeControl: "?",
            featureTags: [],
            featureOccurrences: [],
            checkpoints: checkpoints,
            sourcePGN: CoreTestSupport.openingPGN
        )
    }
}
