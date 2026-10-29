import CoreGraphics
import XCTest
@testable import ChessNotationFluencyCore

final class TrainingStageLayoutTests: XCTestCase {
    func testBookDivisionKeepsBoardAndResponsesInSeparateRegions() throws {
        let fold = CGRect(x: 480, y: 0, width: 40, height: 700)
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 1_000, height: 700), responseKind: .typedSAN,
            usesAccessibilityText: false, divisionFrames: [fold]
        )
        XCTAssertEqual(layout.presentation, .divided)
        let regions = try XCTUnwrap(layout.regions)
        XCTAssertEqual(regions.board.maxX, fold.minX)
        XCTAssertEqual(regions.response.minX, fold.maxX)
        XCTAssertLessThanOrEqual(layout.boardSide + 12, regions.board.width)
        XCTAssertLessThanOrEqual(layout.boardRegionHeight + 12, regions.board.height)
        XCTAssertLessThanOrEqual(layout.responseDeckWidth + 12, regions.response.width)
        XCTAssertFalse(regions.board.intersects(fold))
        XCTAssertFalse(regions.response.intersects(fold))
    }

    func testTabletopDivisionKeepsBoardAboveAndAnswersBelowFold() throws {
        let fold = CGRect(x: 0, y: 330, width: 1_000, height: 40)
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 1_000, height: 700), responseKind: .typedSAN,
            usesAccessibilityText: false, divisionFrames: [fold]
        )
        XCTAssertEqual(layout.presentation, .divided)
        let regions = try XCTUnwrap(layout.regions)
        XCTAssertEqual(regions.board.maxY, fold.minY)
        XCTAssertEqual(regions.response.minY, fold.maxY)
        XCTAssertLessThanOrEqual(layout.boardRegionHeight + 12, regions.board.height)
        XCTAssertLessThanOrEqual(layout.responseDeckHeight + 12, regions.response.height)
    }

    func testBookResponseRegionUsesSixColumnsWhenSystemBarsReduceItsWidth() {
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 870, height: 570), responseKind: .typedSAN,
            usesAccessibilityText: false,
            divisionFrames: [CGRect(x: 430, y: 0, width: 80, height: 570)]
        )
        XCTAssertEqual(layout.presentation, .divided)
        XCTAssertEqual(layout.keypadLayout, .narrow)
        XCTAssertGreaterThanOrEqual(layout.responseDeckWidth, 272)
        XCTAssertEqual(layout.responseBodyHeight, 236)
    }

    func testConstrainedFoldUsesSafePagedFallbackRatherThanCrossingCrease() throws {
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 700, height: 600), responseKind: .typedSAN,
            usesAccessibilityText: true,
            divisionFrames: [CGRect(x: 330, y: 0, width: 40, height: 600)]
        )
        XCTAssertEqual(layout.presentation, .paged)
        let regions = try XCTUnwrap(layout.regions)
        XCTAssertEqual(layout.viewportSize, regions.board.size)
        XCTAssertLessThanOrEqual(layout.boardSide, regions.board.width)
        XCTAssertEqual(layout.keypadLayout, .standard)
    }

    func testInactiveOutsideAndInvalidDivisionsLeaveOrdinaryLayoutUnchanged() {
        for size in [CGSize(width: 390, height: 709), CGSize(width: 1_194, height: 800), CGSize(width: 1_280, height: 760)] {
            for kind in TrainingResponseDeckKind.allCases {
                let ordinary = TrainingStageLayout.resolve(in: size, responseKind: kind, usesAccessibilityText: false)
                for frame in [
                    CGRect(x: 100, y: 0, width: 0, height: size.height),
                    CGRect(x: -100, y: 0, width: 20, height: size.height),
                    CGRect(x: 0, y: 0, width: 2, height: size.height),
                    CGRect(x: CGFloat.nan, y: 0, width: 20, height: size.height),
                ] {
                    XCTAssertEqual(TrainingStageLayout.resolve(
                        in: size, responseKind: kind, usesAccessibilityText: false, divisionFrames: [frame]
                    ), ordinary)
                }
            }
        }
    }

    func testShortPortraitPaneKeepsFullSizeKeypadBesideAUsefulCompactBoard() {
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 406, height: 620),
            responseKind: .typedSAN,
            usesAccessibilityText: false
        )
        XCTAssertEqual(layout.presentation, .stacked)
        XCTAssertEqual(layout.boardSide, 282)
        XCTAssertGreaterThanOrEqual(layout.responseDeckWidth, 363)
        XCTAssertEqual(layout.responseBodyHeight, 236)
        XCTAssertLessThanOrEqual(layout.stackedOccupiedHeight, 620)
    }

    func testCompactStackStillUsesDedicatedPagesWhenTheBoardWouldBeTooSmall() {
        for height in [300.0, 500] {
            let layout = TrainingStageLayout.resolve(
                in: CGSize(width: 406, height: height),
                responseKind: .typedSAN,
                usesAccessibilityText: false
            )
            XCTAssertEqual(layout.presentation, .paged)
        }
    }

    func testShortPortraitUsesCompactSpecialMovesWithoutShrinkingKeysOrBoard() {
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 382, height: 562),
            responseKind: .typedSAN, usesAccessibilityText: false
        )
        XCTAssertEqual(layout.presentation, .stacked)
        XCTAssertEqual(layout.keypadLayout, .compact)
        XCTAssertEqual(layout.responseBodyHeight, 188)
        XCTAssertEqual(layout.boardSide, 272)
        XCTAssertGreaterThanOrEqual(layout.responseDeckWidth, 363)
        XCTAssertLessThanOrEqual(layout.stackedOccupiedHeight, 562)
    }

    func testTypedSANFitsFixedPortraitStageWithoutScrollingOrBoardShrinkage() {
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 390, height: 709),
            responseKind: .typedSAN,
            usesAccessibilityText: false
        )

        XCTAssertEqual(layout.presentation, .stacked)
        XCTAssertEqual(layout.moveStripHeight, 34)
        XCTAssertEqual(layout.statusStripHeight, 44)
        XCTAssertEqual(layout.responseBodyHeight, 236)
        XCTAssertEqual(layout.responseDeckHeight, 284)
        XCTAssertEqual(layout.boardSide, 371)
        XCTAssertEqual(layout.boardRegionHeight, 409)
        XCTAssertEqual(layout.responseDeckWidth, 371)
        XCTAssertEqual(layout.responseDeckWidth, layout.boardSide)
        XCTAssertEqual(layout.stackedOccupiedHeight, 709)
    }

    func testShorterPhoneKeepsTypedSANOnOneScreenWithAMinimumWidthDeck() {
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 390, height: 690),
            responseKind: .typedSAN,
            usesAccessibilityText: false
        )

        XCTAssertEqual(layout.presentation, .stacked)
        XCTAssertEqual(layout.boardSide, 352)
        XCTAssertEqual(layout.responseDeckWidth, 363)
        XCTAssertGreaterThan(layout.responseDeckWidth, layout.boardSide)
        XCTAssertGreaterThanOrEqual(layout.responseDeckWidth, 363)
        XCTAssertLessThanOrEqual(layout.stackedOccupiedHeight, 690)
    }

    func testTypedSANUsesOverlayOnlyWhenShortLandscapeCannotFitFixedDeck() {
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 844, height: 320),
            responseKind: .typedSAN,
            usesAccessibilityText: false
        )

        XCTAssertEqual(layout.presentation, .compactOverlay)
        XCTAssertEqual(layout.boardSide, 270)
        XCTAssertEqual(layout.responseDeckHeight, 284)
        XCTAssertEqual(layout.responseDeckWidth, 520)
    }

    func testMultipleChoiceUsesCompactSideBySideStageWithBoardStripInShortLandscape() {
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 844, height: 320),
            responseKind: .multipleChoice,
            usesAccessibilityText: false
        )

        XCTAssertEqual(layout.presentation, .compactOverlay)
        XCTAssertEqual(layout.boardSide, 270)
        XCTAssertEqual(layout.responseDeckHeight, 142)
        XCTAssertEqual(layout.responseDeckWidth, 520)
        XCTAssertLessThanOrEqual(layout.sideBySideOccupiedWidth, 844)
    }

    func testFullIPadAndMacUseSideBySideFromActualGeometry() {
        let iPad = TrainingStageLayout.resolve(
            in: CGSize(width: 1_194, height: 800),
            responseKind: .typedSAN,
            usesAccessibilityText: false
        )
        let mac = TrainingStageLayout.resolve(
            in: CGSize(width: 1_280, height: 760),
            responseKind: .typedSAN,
            usesAccessibilityText: false
        )

        XCTAssertEqual(iPad.presentation, .sideBySide)
        XCTAssertEqual(iPad.boardSide, 680)
        XCTAssertEqual(iPad.responseDeckWidth, 478)
        XCTAssertLessThanOrEqual(iPad.sideBySideOccupiedWidth, 1_194)

        XCTAssertEqual(mac.presentation, .sideBySide)
        XCTAssertEqual(mac.boardSide, 680)
        XCTAssertEqual(mac.responseDeckWidth, 520)
        XCTAssertLessThanOrEqual(mac.sideBySideOccupiedWidth, 1_280)
    }

    func testNarrowIPadPaneStacksInsteadOfConsultingDeviceIdentity() {
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 600, height: 900),
            responseKind: .typedSAN,
            usesAccessibilityText: false
        )

        XCTAssertEqual(layout.presentation, .stacked)
        XCTAssertEqual(layout.boardSide, 550)
        XCTAssertEqual(layout.responseDeckWidth, 550)
        XCTAssertEqual(layout.responseDeckWidth, layout.boardSide)
        XCTAssertLessThanOrEqual(layout.stackedOccupiedHeight, 900)
    }

    func testFoldableLikePaneUsesSideBySideAsSoonAsBothSurfacesFit() {
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 760, height: 720),
            responseKind: .typedSAN,
            usesAccessibilityText: false
        )

        XCTAssertEqual(layout.presentation, .sideBySide)
        XCTAssertEqual(layout.boardSide, 361)
        XCTAssertEqual(layout.responseDeckWidth, 363)
        XCTAssertLessThanOrEqual(layout.sideBySideOccupiedWidth, 760)
    }

    func testAccessibilityPortraitUsesDedicatedAnswerPageInsteadOfNarrowingKeypad() {
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 390, height: 709),
            responseKind: .typedSAN,
            usesAccessibilityText: true
        )

        XCTAssertEqual(layout.presentation, .paged)
        XCTAssertEqual(layout.moveStripHeight, 44)
        XCTAssertEqual(layout.statusStripHeight, 60)
        XCTAssertEqual(layout.responseDeckHeight, 300)
        XCTAssertEqual(layout.boardSide, 378)
        XCTAssertEqual(layout.responseDeckWidth, 378)
    }

    func testAccessibilityMultipleChoiceReservesFourSingleColumnRows() {
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 600, height: 900),
            responseKind: .multipleChoice,
            usesAccessibilityText: true
        )

        XCTAssertEqual(layout.responseBodyHeight, 194)
        XCTAssertEqual(layout.responseDeckHeight, 258)
    }

    func testAccessibilityLandscapeAndVeryShortStagesUseDedicatedPages() {
        let accessibilityLandscape = TrainingStageLayout.resolve(
            in: CGSize(width: 844, height: 320),
            responseKind: .typedSAN,
            usesAccessibilityText: true
        )
        let veryShort = TrainingStageLayout.resolve(
            in: CGSize(width: 700, height: 280),
            responseKind: .typedSAN,
            usesAccessibilityText: false
        )

        XCTAssertEqual(accessibilityLandscape.presentation, .paged)
        XCTAssertEqual(veryShort.presentation, .paged)
        XCTAssertEqual(veryShort.boardSide, 230)
    }

    func testShortNarrowPaneReflowsKeysRatherThanCompressingTheirTargets() {
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 600, height: 320),
            responseKind: .typedSAN,
            usesAccessibilityText: false
        )

        XCTAssertEqual(layout.presentation, .compactOverlay)
        XCTAssertEqual(layout.keypadLayout, .narrow)
        XCTAssertGreaterThanOrEqual(layout.responseDeckWidth, 272)
        XCTAssertEqual(layout.responseBodyHeight, 236)
    }

    func testVeryShortWidePaneUsesPagesInsteadOfCompressingTheBoard() {
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: 844, height: 296),
            responseKind: .typedSAN,
            usesAccessibilityText: false
        )

        XCTAssertEqual(layout.presentation, .paged)
    }

    func testResponseKindChangesDeckHeightAndResolverChoosesAUsableComposition() {
        let size = CGSize(width: 600, height: 700)
        let typed = TrainingStageLayout.resolve(
            in: size,
            responseKind: .typedSAN,
            usesAccessibilityText: false
        )
        let choice = TrainingStageLayout.resolve(
            in: size,
            responseKind: .multipleChoice,
            usesAccessibilityText: false
        )
        let board = TrainingStageLayout.resolve(
            in: size,
            responseKind: .boardMove,
            usesAccessibilityText: false
        )

        XCTAssertEqual(typed.responseDeckHeight, 284)
        XCTAssertEqual(choice.responseDeckHeight, 142)
        XCTAssertEqual(board.responseDeckHeight, 92)
        XCTAssertEqual(typed.presentation, .stacked)
        XCTAssertEqual(typed.responseDeckWidth, 363)
        XCTAssertEqual(choice.presentation, .stacked)
        XCTAssertEqual(board.presentation, .stacked)
        XCTAssertEqual(choice.responseDeckWidth, choice.boardSide)
        XCTAssertEqual(board.responseDeckWidth, board.boardSide)
        XCTAssertGreaterThan(board.boardSide, choice.boardSide)
    }

    func testInvalidGeometryIsSanitizedToSafePagedMetrics() {
        let layout = TrainingStageLayout.resolve(
            in: CGSize(width: CGFloat.infinity, height: -10),
            responseKind: .boardMove,
            usesAccessibilityText: false
        )

        XCTAssertEqual(layout.presentation, .paged)
        XCTAssertEqual(layout.viewportSize, CGSize.zero)
        XCTAssertEqual(layout.boardSide, 0)
        XCTAssertEqual(layout.responseDeckWidth, 0)
    }
}
