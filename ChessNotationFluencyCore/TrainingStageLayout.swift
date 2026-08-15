import CoreGraphics

/// The response surface a training session reserves for its entire lifetime.
///
/// Callers derive this value from the session configuration, not from a
/// transient presentation phase. That keeps the board and response deck stable
/// while a move animates, an answer is graded, or correction feedback appears.
public enum TrainingResponseDeckKind: String, CaseIterable, Sendable {
    case typedSAN
    case multipleChoice
    case boardMove
}

/// The spatial arrangement selected from the stage's actual available size.
///
/// These cases intentionally describe capability rather than Apple device
/// families. The same resizable pane can move between them as its geometry or
/// text requirements change.
public enum TrainingStagePresentation: String, Sendable {
    /// The board appears above the fixed response deck.
    case stacked

    /// The board and fixed response deck appear next to one another.
    case sideBySide

    /// A compact response surface is presented over the fixed board stage.
    case compactOverlay

    /// Board and response content need dedicated pages to remain usable.
    case paged
}

/// Stable geometry for the main, non-scrolling training stage.
public struct TrainingStageLayout: Equatable, Sendable {
    public let presentation: TrainingStagePresentation
    public let responseKind: TrainingResponseDeckKind
    public let viewportSize: CGSize

    public let boardSide: CGFloat
    public let responseDeckWidth: CGFloat
    public let responseDeckHeight: CGFloat

    public let moveStripHeight: CGFloat
    public let boardStripSpacing: CGFloat
    public let statusStripHeight: CGFloat
    public let responseBodyHeight: CGFloat
    public let deckSpacing: CGFloat

    public let outerPadding: CGFloat
    public let stageSpacing: CGFloat

    /// Resolves a stable layout from the space the training stage actually has.
    ///
    /// - Parameters:
    ///   - viewportSize: Space available after platform chrome and safe areas.
    ///   - responseKind: The session-wide response kind.
    ///   - usesAccessibilityText: Whether the stage must reserve room for an
    ///     accessibility text category.
    public static func resolve(
        in viewportSize: CGSize,
        responseKind: TrainingResponseDeckKind,
        usesAccessibilityText: Bool
    ) -> TrainingStageLayout {
        let viewport = sanitized(viewportSize)
        let isShortOrNarrow = min(viewport.width, viewport.height) < Constants.roomyEdgeThreshold
        let outerPadding = isShortOrNarrow
            ? Constants.compactOuterPadding
            : Constants.roomyOuterPadding
        let usableWidth = max(0, viewport.width - outerPadding * 2)
        let usableHeight = max(0, viewport.height - outerPadding * 2)

        let moveStripHeight = usesAccessibilityText
            ? Constants.accessibilityMoveStripHeight
            : Constants.moveStripHeight
        let statusStripHeight = usesAccessibilityText
            ? Constants.accessibilityStatusStripHeight
            : Constants.statusStripHeight
        let responseBodyHeight = responseKind.responseBodyHeight(
            usesAccessibilityText: usesAccessibilityText
        )
        let deckSpacing = Constants.deckSpacing
        let boardStripSpacing = Constants.boardStripSpacing
        let responseDeckHeight = statusStripHeight
            + responseBodyHeight
            + deckSpacing
        let minimumBoardSide = usesAccessibilityText
            ? Constants.accessibilityMinimumBoardSide
            : Constants.minimumBoardSide
        let minimumDeckWidth = responseKind.minimumDeckWidth(
            usesAccessibilityText: usesAccessibilityText
        )

        if responseDeckHeight <= usableHeight,
           usableWidth >= minimumBoardSide + Constants.sideBySideSpacing + minimumDeckWidth {
            let boardSide = min(
                Constants.maximumBoardSide,
                max(0, usableHeight - moveStripHeight - boardStripSpacing),
                usableWidth - Constants.sideBySideSpacing - minimumDeckWidth
            )

            if boardSide >= minimumBoardSide {
                let remainingWidth = usableWidth - boardSide - Constants.sideBySideSpacing
                return TrainingStageLayout(
                    presentation: .sideBySide,
                    responseKind: responseKind,
                    viewportSize: viewport,
                    boardSide: boardSide,
                    responseDeckWidth: min(Constants.maximumDeckWidth, remainingWidth),
                    responseDeckHeight: responseDeckHeight,
                    moveStripHeight: moveStripHeight,
                    boardStripSpacing: boardStripSpacing,
                    statusStripHeight: statusStripHeight,
                    responseBodyHeight: responseBodyHeight,
                    deckSpacing: deckSpacing,
                    outerPadding: outerPadding,
                    stageSpacing: Constants.sideBySideSpacing
                )
            }
        }

        let stackedBoardSide = min(
            Constants.maximumBoardSide,
            usableWidth,
            usableHeight
                - moveStripHeight
                - boardStripSpacing
                - responseDeckHeight
                - Constants.stackedSpacing
        )
        // At standard text sizes, preserve the ordinary one-screen phone
        // experience when height makes the square board a little narrower
        // than the fixed keypad. The response deck may use its minimum usable
        // width in that case; accessibility layouts keep the stricter
        // equal-width requirement and fall back to the dedicated answer page.
        let canUseStandardCompactStack = !usesAccessibilityText
            && usableWidth >= minimumDeckWidth
            && stackedBoardSide >= minimumBoardSide
        let canUseEqualWidthStack = stackedBoardSide >= max(
            minimumBoardSide,
            minimumDeckWidth
        )
        if canUseEqualWidthStack || canUseStandardCompactStack {
            let responseDeckWidth = stackedBoardSide >= minimumDeckWidth
                ? stackedBoardSide
                : minimumDeckWidth
            return TrainingStageLayout(
                presentation: .stacked,
                responseKind: responseKind,
                viewportSize: viewport,
                boardSide: stackedBoardSide,
                responseDeckWidth: responseDeckWidth,
                responseDeckHeight: responseDeckHeight,
                moveStripHeight: moveStripHeight,
                boardStripSpacing: boardStripSpacing,
                statusStripHeight: statusStripHeight,
                responseBodyHeight: responseBodyHeight,
                deckSpacing: deckSpacing,
                outerPadding: outerPadding,
                stageSpacing: Constants.stackedSpacing
            )
        }

        let compactDeckHeight = responseDeckHeight
        if !usesAccessibilityText,
           compactDeckHeight <= usableHeight,
           usableWidth >= Constants.compactMinimumBoardSide
                + Constants.compactStageSpacing
                + minimumDeckWidth {
            let boardSide = min(
                Constants.maximumBoardSide,
                max(0, usableHeight - moveStripHeight - boardStripSpacing),
                usableWidth - Constants.compactStageSpacing - minimumDeckWidth
            )
            let remainingWidth = usableWidth - boardSide - Constants.compactStageSpacing
            if boardSide >= Constants.compactMinimumBoardSide {
                return TrainingStageLayout(
                    presentation: .compactOverlay,
                    responseKind: responseKind,
                    viewportSize: viewport,
                    boardSide: boardSide,
                    responseDeckWidth: min(Constants.maximumDeckWidth, remainingWidth),
                    responseDeckHeight: compactDeckHeight,
                    moveStripHeight: moveStripHeight,
                    boardStripSpacing: boardStripSpacing,
                    statusStripHeight: statusStripHeight,
                    responseBodyHeight: responseBodyHeight,
                    deckSpacing: deckSpacing,
                    outerPadding: outerPadding,
                    stageSpacing: Constants.compactStageSpacing
                )
            }
        }

        return TrainingStageLayout(
            presentation: .paged,
            responseKind: responseKind,
            viewportSize: viewport,
            boardSide: min(
                Constants.maximumBoardSide,
                usableWidth,
                max(0, usableHeight - moveStripHeight - boardStripSpacing)
            ),
            responseDeckWidth: min(Constants.maximumDeckWidth, usableWidth),
            responseDeckHeight: responseDeckHeight,
            moveStripHeight: moveStripHeight,
            boardStripSpacing: boardStripSpacing,
            statusStripHeight: statusStripHeight,
            responseBodyHeight: responseBodyHeight,
            deckSpacing: deckSpacing,
            outerPadding: outerPadding,
            stageSpacing: 0
        )
    }

    /// Height occupied by the standard stacked composition, including edges.
    public var stackedOccupiedHeight: CGFloat {
        outerPadding * 2 + boardRegionHeight + stageSpacing + responseDeckHeight
    }

    /// Width occupied by the standard side-by-side composition, including edges.
    public var sideBySideOccupiedWidth: CGFloat {
        outerPadding * 2 + boardSide + stageSpacing + responseDeckWidth
    }

    /// Height of the board and its permanently attached move strip.
    public var boardRegionHeight: CGFloat {
        boardSide + boardStripSpacing + moveStripHeight
    }

    /// Height occupied by a side-by-side composition, including stage edges.
    public var sideBySideOccupiedHeight: CGFloat {
        outerPadding * 2 + max(boardRegionHeight, responseDeckHeight)
    }

    private static func sanitized(_ size: CGSize) -> CGSize {
        CGSize(
            width: size.width.isFinite ? max(0, size.width) : 0,
            height: size.height.isFinite ? max(0, size.height) : 0
        )
    }
}

private extension TrainingResponseDeckKind {
    func responseBodyHeight(usesAccessibilityText: Bool) -> CGFloat {
        switch (self, usesAccessibilityText) {
        case (.typedSAN, _):
            // Matches FixedSANResponseKeypad.standardHeight in the app target.
            236
        case (.multipleChoice, false):
            // Two 44-point rows with one compact inter-row gap.
            94
        case (.multipleChoice, true):
            // Four 44-point rows with three six-point inter-row gaps.
            194
        case (.boardMove, false):
            44
        case (.boardMove, true):
            60
        }
    }

    func minimumDeckWidth(usesAccessibilityText: Bool) -> CGFloat {
        switch (self, usesAccessibilityText) {
        case (.typedSAN, _):
            // Eight 44-point SAN keys plus seven compact inter-key gaps fit in
            // 363 points. A 375-point phone leaves exactly that width after
            // compact stage edges.
            363
        case (.multipleChoice, false):
            300
        case (.multipleChoice, true):
            340
        case (.boardMove, false):
            280
        case (.boardMove, true):
            320
        }
    }
}

private enum Constants {
    static let compactOuterPadding: CGFloat = 6
    static let roomyOuterPadding: CGFloat = 12
    static let roomyEdgeThreshold: CGFloat = 600

    static let moveStripHeight: CGFloat = 34
    static let accessibilityMoveStripHeight: CGFloat = 44
    static let boardStripSpacing: CGFloat = 4
    static let statusStripHeight: CGFloat = 44
    static let accessibilityStatusStripHeight: CGFloat = 60
    static let deckSpacing: CGFloat = 4

    static let stackedSpacing: CGFloat = 4
    static let sideBySideSpacing: CGFloat = 12
    static let compactStageSpacing: CGFloat = 4
    static let minimumBoardSide: CGFloat = 300
    static let compactMinimumBoardSide: CGFloat = 260
    static let accessibilityMinimumBoardSide: CGFloat = 320
    static let maximumBoardSide: CGFloat = 680
    static let maximumDeckWidth: CGFloat = 520
}
