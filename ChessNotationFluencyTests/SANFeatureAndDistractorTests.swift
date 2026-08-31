import ChessCore
import XCTest
@testable import ChessNotationFluencyCore

final class SANFeatureAndDistractorTests: XCTestCase {
    private let analyzer = SANFeatureAnalyzer()
    private let generator = SANDistractorGenerator()

    func testFeatureAnalyzerCoversEveryRequiredFeature() throws {
        let cases: [(fen: String, move: String, expected: Set<SANFeature>)] = [
            (Position.standardStartingFEN, "e2e4", [.quiet]),
            ("r1bqkbnr/pppp1ppp/2n5/4N3/4P3/8/PPPP1PPP/RNBQKB1R b KQkq - 0 3", "c6e5", [.capture]),
            ("4k3/8/8/3pP3/8/8/4R3/4K3 w - d6 0 1", "e5d6", [.capture, .enPassant, .check]),
            ("r2q1rk1/ppp1bppp/2np1n2/4p3/2BPP1b1/2N1BN2/PPP1QPPP/R3K2R w KQ - 8 8", "e1g1", [.castling]),
            ("1n2k1n1/8/8/8/8/1N3N2/8/4K3 w - - 0 1", "b3d4", [.quiet, .disambiguation]),
            ("r6k/4P3/1R4Q1/8/7p/7P/6PK/8 w - - 1 42", "e7e8r", [.promotion, .check]),
            ("r3k3/pb3p2/1pp4p/3p4/N2P2r1/1P1BP1q1/P5Q1/1RR3K1 b q - 1 26", "g3g2", [.capture, .check, .mate]),
        ]

        for testCase in cases {
            let analysis = try analyzer.analyze(
                move: CoreTestSupport.move(testCase.move),
                in: CoreTestSupport.position(testCase.fen)
            )
            XCTAssertTrue(
                analysis.features.isSuperset(of: testCase.expected),
                "Expected \(testCase.expected) in \(analysis.features) for \(analysis.canonicalSAN)"
            )
        }
    }

    func testSimplePawnMoveFallsBackToThreeNotationFocusedChoices() throws {
        let move = try CoreTestSupport.move("e2e4")
        let first = try generator.choices(for: move, in: .standard, seed: 42)
        let second = try generator.choices(for: move, in: .standard, seed: 42)

        XCTAssertEqual(first, second)
        XCTAssertEqual(first.choices.count, 3)
        XCTAssertEqual(Set(first.choices), Set(["e4", "e4+", "e4#"]))
        XCTAssertEqual(Set(first.choices).count, first.choices.count)
        XCTAssertEqual(first.choices.filter { $0 == first.canonicalSAN }.count, 1)
        XCTAssertEqual(first.choices[first.correctIndex], first.canonicalSAN)
    }

    func testBFileCapturePromotionWithCheckProducesPlausibleChoices() throws {
        let position = try CoreTestSupport.position("2r4k/1P6/8/8/8/8/8/K7 w - - 0 1")
        let choices = try generator.choices(
            for: CoreTestSupport.move("b7c8q"),
            in: position,
            seed: 17
        )

        XCTAssertEqual(choices.canonicalSAN, "bxc8=Q+")
        XCTAssertEqual(choices.choices.count, 4)
        XCTAssertEqual(Set(choices.choices).count, choices.choices.count)
        XCTAssertEqual(choices.choices[choices.correctIndex], choices.canonicalSAN)
    }

    func testEveryBundledMoveProducesThreeOrFourUniqueChoices() throws {
#if os(iOS)
        throw XCTSkip(
            "The platform-independent exhaustive catalog audit runs once in the macOS validation stage."
        )
#else
        let catalog = try TrainingCatalog.bundled()

        for game in catalog.games {
            let trainingGame = try game.loadTrainingGame()
            for ply in trainingGame.plies {
                let set = try generator.choices(
                    for: ply.record.move,
                    in: ply.preMovePosition,
                    seed: UInt64(ply.record.ply)
                )

                XCTAssertTrue(
                    set.choices.count == 3 || set.choices.count == 4,
                    "Unexpected choice count for \(game.id) ply \(ply.record.ply)."
                )
                XCTAssertEqual(Set(set.choices).count, set.choices.count)
                XCTAssertEqual(set.choices.filter { $0 == set.canonicalSAN }.count, 1)
                XCTAssertEqual(set.choices[set.correctIndex], set.canonicalSAN)
            }
        }
#endif
    }

    func testSeedControlsStableAnswerPlacement() throws {
        let move = try CoreTestSupport.move("e2e4")
        let placements = try Set((0..<16).map { seed in
            try generator.choices(for: move, in: .standard, seed: UInt64(seed)).correctIndex
        })
        XCTAssertGreaterThan(placements.count, 1)
    }

    func testThreeChoicePresentationIsSupported() throws {
        let choices = try generator.choices(
            for: CoreTestSupport.move("g1f3"),
            in: .standard,
            seed: 7,
            preferredCount: 3
        )
        XCTAssertEqual(choices.choices.count, 3)
        XCTAssertEqual(choices.choices.filter { $0 == "Nf3" }.count, 1)
    }

    func testDistractorsCoverCaptureCheckDisambiguationCastlingAndPromotionDetails() throws {
        let cases: [(fen: String, move: String, expectedCategory: SANErrorCategory)] = [
            ("4k3/8/8/3pP3/8/8/4R3/4K3 w - d6 0 1", "e5d6", .capture),
            ("rnb1kbnr/ppp1pppp/8/5q2/3P4/5N2/PPP2PPP/RNBQKB1R b KQkq - 2 4", "f5e6", .check),
            ("1n2k1n1/8/8/8/8/1N3N2/8/4K3 w - - 0 1", "b3d4", .disambiguation),
            ("r2q1rk1/ppp1bppp/2np1n2/4p3/2BPP1b1/2N1BN2/PPP1QPPP/R3K2R w KQ - 8 8", "e1g1", .castling),
            ("r6k/4P3/1R4Q1/8/7p/7P/6PK/8 w - - 1 42", "e7e8r", .promotion),
        ]
        let grader = CanonicalSANGrader()

        for (index, testCase) in cases.enumerated() {
            let set = try generator.choices(
                for: CoreTestSupport.move(testCase.move),
                in: CoreTestSupport.position(testCase.fen),
                seed: UInt64(index)
            )
            let categories = set.choices
                .filter { $0 != set.canonicalSAN }
                .flatMap { grader.assess(submission: $0, against: set.canonicalSAN).diagnostics }
                .map(\.category)
            XCTAssertTrue(
                categories.contains(testCase.expectedCategory),
                "Expected \(testCase.expectedCategory) in \(set.choices) for \(set.canonicalSAN); got \(categories)"
            )
        }
    }

    func testInvalidChoiceCountAndIllegalTargetFailClearly() throws {
        let move = try CoreTestSupport.move("e2e4")
        XCTAssertThrowsError(try generator.choices(for: move, in: .standard, seed: 0, preferredCount: 2)) {
            XCTAssertEqual(
                $0 as? SANDistractorGeneratorError,
                .invalidPreferredChoiceCount(2)
            )
        }

        let illegal = try CoreTestSupport.move("e2e5")
        XCTAssertThrowsError(try generator.choices(for: illegal, in: .standard, seed: 0)) {
            XCTAssertEqual($0 as? SANDistractorGeneratorError, .illegalTargetMove(illegal))
        }
    }
}
