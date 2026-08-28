import ChessCore
import XCTest
@testable import ChessNotationFluencyCore

final class TrainingMoveAccessibilityNarratorTests: XCTestCase {
    func testOrdinaryMoveDescribesPieceSourceAndDestinationWithoutSAN() throws {
        let narration = TrainingMoveAccessibilityNarrator.narration(
            for: try record("e2e4", side: .white, san: "e4"),
            in: .standard
        )

        XCTAssertEqual(narration, "White pawn moved from e2 to e4.")
    }

    func testCaptureNamesTheCapturedPiece() throws {
        let position = try CoreTestSupport.position(
            "4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1"
        )

        let narration = TrainingMoveAccessibilityNarrator.narration(
            for: try record("e4d5", side: .white, san: "exd5"),
            in: position
        )

        XCTAssertEqual(
            narration,
            "White pawn moved from e4 to d5, capturing the black pawn."
        )
    }

    func testEnPassantNamesTheCapturedSquare() throws {
        let position = try CoreTestSupport.position(
            "4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1"
        )

        let narration = TrainingMoveAccessibilityNarrator.narration(
            for: try record("e5d6", side: .white, san: "exd6"),
            in: position
        )

        XCTAssertEqual(
            narration,
            "White pawn moved from e5 to d6, capturing the black pawn on d5 en passant."
        )
    }

    func testCastlingDescribesBothPhysicalPieceMoves() throws {
        let position = try CoreTestSupport.position(
            "4k3/8/8/8/8/8/8/4K2R w K - 0 1"
        )

        let narration = TrainingMoveAccessibilityNarrator.narration(
            for: try record("e1g1", side: .white, san: "O-O"),
            in: position
        )

        XCTAssertEqual(
            narration,
            "White king moved from e1 to g1, and the white rook moved from h1 to f1."
        )
    }

    func testPromotionCaptureDescribesCaptureAndNewPiece() throws {
        let position = try CoreTestSupport.position(
            "4k2r/6P1/8/8/8/8/8/4K3 w - - 0 1"
        )

        let narration = TrainingMoveAccessibilityNarrator.narration(
            for: try record("g7h8q", side: .white, san: "gxh8=Q+"),
            in: position
        )

        XCTAssertEqual(
            narration,
            "White pawn moved from g7 to h8, capturing the black rook, and became a queen."
        )
    }

    private func record(
        _ coordinate: String,
        side: PieceColor,
        san: String
    ) throws -> TrainingMoveRecord {
        TrainingMoveRecord(
            ply: side == .white ? 1 : 2,
            fullMoveNumber: 1,
            side: side,
            move: try CoreTestSupport.move(coordinate),
            canonicalSAN: san
        )
    }
}
