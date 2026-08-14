import ChessCore
import XCTest
@testable import ChessNotationFluencyCore

final class CanonicalSANGraderTests: XCTestCase {
    private let grader = CanonicalSANGrader()

    func testLiteralCanonicalMatchIsTheOnlyCorrectResult() {
        let assessment = grader.assess(submission: "Rxe7+", against: "Rxe7+")
        XCTAssertTrue(assessment.isCorrect)
        XCTAssertTrue(assessment.diagnostics.isEmpty)

        XCTAssertFalse(grader.assess(submission: "Rxe7", against: "Rxe7+").isCorrect)
        XCTAssertFalse(grader.assess(submission: "Rxe7#", against: "Rxe7+").isCorrect)
        XCTAssertFalse(grader.assess(submission: " Rxe7+", against: "Rxe7+").isCorrect)
    }

    func testEachRequiredErrorCategoryIsDiagnosed() {
        let cases: [(submission: String, canonical: String, category: SANErrorCategory)] = [
            ("Bxe7+", "Rxe7+", .piece),
            ("Re7+", "Rxe7+", .capture),
            ("Rxe8+", "Rxe7+", .destination),
            ("Nd4", "Nbd4", .disambiguation),
            ("xd5", "exd5", .pawnFile),
            ("0-0", "O-O", .castling),
            ("a8=R", "a8=Q", .promotion),
            ("Qe6", "Qe6+", .check),
            ("Qxg2+", "Qxg2#", .mate),
            ("nf3", "Nf3", .caseMismatch),
            ("e2e4", "e4", .malformed),
        ]

        for testCase in cases {
            let assessment = grader.assess(
                submission: testCase.submission,
                against: testCase.canonical
            )
            XCTAssertFalse(assessment.isCorrect, "\(testCase.submission) vs \(testCase.canonical)")
            XCTAssertTrue(
                assessment.diagnostics.map(\.category).contains(testCase.category),
                "Expected \(testCase.category) for \(testCase.submission); got \(assessment.diagnostics)"
            )
            XCTAssertFalse(assessment.diagnostics.first?.message.isEmpty ?? true)
        }
    }

    func testPawnCaptureFeedbackExplainsSourceFileAndCaptureMarker() {
        let missingFile = grader.assess(submission: "xd5", against: "exd5")
        XCTAssertEqual(missingFile.primaryError, .pawnFile)

        let missingCapture = grader.assess(submission: "ed5", against: "exd5")
        XCTAssertEqual(missingCapture.primaryError, .capture)

        let bothMissing = grader.assess(submission: "d5", against: "exd5")
        XCTAssertTrue(bothMissing.diagnostics.contains(where: { $0.category == .pawnFile }))
        XCTAssertTrue(bothMissing.diagnostics.contains(where: { $0.category == .capture }))
    }

    func testPromotionFeedbackExplainsMissingEqualsSign() {
        for (submission, canonical) in [("e8Q", "e8=Q"), ("e8Q+", "e8=Q+")] {
            let assessment = grader.assess(submission: submission, against: canonical)

            XCTAssertFalse(assessment.isCorrect)
            XCTAssertEqual(assessment.primaryError, .promotion)
            XCTAssertTrue(assessment.diagnostics[0].message.contains("="))
        }
    }

    func testMultipleErrorsAreActionableAndDeduplicated() {
        let assessment = grader.assess(submission: "re7", against: "Rxe7+")
        let categories = assessment.diagnostics.map(\.category)
        XCTAssertTrue(categories.contains(.capture))
        XCTAssertTrue(categories.contains(.check))
        XCTAssertTrue(categories.contains(.caseMismatch))
        XCTAssertEqual(categories.count, Set(categories).count)
    }

    func testZeroStyleCastlingAndDecorativeSuffixStayIncorrectDespiteChessCoreTolerance() throws {
        let position = try CoreTestSupport.position(
            "r2q1rk1/ppp1bppp/2np1n2/4p3/2BPP1b1/2N1BN2/PPP1QPPP/R3K2R w KQ - 8 8"
        )
        let move = try CoreTestSupport.move("e1g1")
        let game = Game(position: position)
        XCTAssertEqual(try SANSerializer().move(for: "0-0", in: game), move)

        let assessment = try grader.assess(submission: "0-0", for: move, in: position)
        XCTAssertFalse(assessment.isCorrect)
        XCTAssertEqual(assessment.canonicalSAN, "O-O")
        XCTAssertEqual(assessment.primaryError, .castling)
    }

    func testIllegalTargetMoveCannotBeGraded() throws {
        let illegal = try CoreTestSupport.move("e2e5")
        XCTAssertThrowsError(
            try grader.assess(submission: "e5", for: illegal, in: .standard)
        ) { error in
            XCTAssertEqual(error as? CanonicalSANGraderError, .illegalTargetMove(illegal))
        }
    }
}
