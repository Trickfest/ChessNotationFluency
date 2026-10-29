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

/// Full-size SAN keys adapted to the space the response region actually has.
public enum TrainingSANKeypadLayout: Sendable {
    case standard
    case compact
    case narrow

    public var height: CGFloat { self == .compact ? 188 : 236 }
    public var minimumWidth: CGFloat { self == .narrow ? 272 : 363 }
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

    /// A short, wide stage keeps a compact board beside full-size controls.
    case compactOverlay

    /// Board and response content need dedicated pages to remain usable.
    case paged

    /// The board and responses occupy separate usable regions around a fold.
    case divided
}

/// Local rectangles on either side of an active division, independent of
/// device identity and physical orientation. Zero-area/inactive divisions and
/// divisions outside this app's pane do not alter its ordinary layout.
public struct TrainingStageRegions: Equatable, Sendable {
    public let board: CGRect
    public let response: CGRect

    public static func resolve(in size: CGSize, divisions: [CGRect]) -> Self? {
        guard size.width.isFinite, size.height.isFinite,
              size.width > 0, size.height > 0 else { return nil }
        let bounds = CGRect(origin: .zero, size: size)
        for frame in divisions {
            guard frame.origin.x.isFinite, frame.origin.y.isFinite,
                  frame.width.isFinite, frame.height.isFinite,
                  frame.width > 0, frame.height > 0 else { continue }
            let cut = bounds.intersection(frame)
            guard !cut.isNull, !cut.isEmpty else { continue }
            let vertical = cut.height / size.height >= cut.width / size.width
            let leading: CGRect
            let trailing: CGRect
            if vertical {
                leading = CGRect(x: 0, y: 0, width: cut.minX, height: size.height)
                trailing = CGRect(x: cut.maxX, y: 0, width: size.width - cut.maxX, height: size.height)
            } else {
                leading = CGRect(x: 0, y: 0, width: size.width, height: cut.minY)
                trailing = CGRect(x: 0, y: cut.maxY, width: size.width, height: size.height - cut.maxY)
            }
            // A crease on the pane's edge does not divide usable app content.
            guard min(leading.width, leading.height, trailing.width, trailing.height) >= 44 else { continue }
            return Self(board: leading, response: trailing)
        }
        return nil
    }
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
    public private(set) var keypadLayout: TrainingSANKeypadLayout = .standard
    public private(set) var regions: TrainingStageRegions?

    /// Resolves a stable layout from the space the training stage actually has.
    ///
    /// - Parameters:
    ///   - viewportSize: Space available after platform chrome and safe areas.
    ///   - responseKind: The session-wide response kind.
    ///   - usesAccessibilityText: Whether the stage must reserve room for an
    ///     accessibility text category.
    ///   - divisionFrames: Active fold rectangles, including system-provided
    ///     clearance margins, in this viewport's local coordinates.
    public static func resolve(
        in viewportSize: CGSize,
        responseKind: TrainingResponseDeckKind,
        usesAccessibilityText: Bool,
        divisionFrames: [CGRect] = []
    ) -> TrainingStageLayout {
        if let regions = TrainingStageRegions.resolve(in: viewportSize, divisions: divisionFrames) {
            return resolveDivided(
                in: viewportSize, regions: regions, responseKind: responseKind,
                usesAccessibilityText: usesAccessibilityText
            )
        }
        let standard = resolveRectangular(
            in: viewportSize, responseKind: responseKind,
            usesAccessibilityText: usesAccessibilityText, keypadLayout: .standard
        )
        guard standard.presentation == .paged,
              responseKind == .typedSAN, !usesAccessibilityText else { return standard }
        let compact = resolveRectangular(
            in: viewportSize, responseKind: responseKind,
            usesAccessibilityText: false, keypadLayout: .compact
        )
        if compact.presentation != .paged { return compact }
        let narrow = resolveRectangular(
            in: viewportSize, responseKind: responseKind,
            usesAccessibilityText: false, keypadLayout: .narrow
        )
        return narrow.presentation == .paged ? standard : narrow
    }

    private static func resolveDivided(
        in viewportSize: CGSize,
        regions: TrainingStageRegions,
        responseKind: TrainingResponseDeckKind,
        usesAccessibilityText: Bool
    ) -> TrainingStageLayout {
        let padding = Constants.compactOuterPadding
        let standard = resolveRectangular(
            in: regions.board.size, responseKind: responseKind,
            usesAccessibilityText: usesAccessibilityText, keypadLayout: .standard
        )
        let boardSide = min(
            Constants.maximumBoardSide,
            regions.board.width - padding * 2,
            regions.board.height - padding * 2 - standard.moveStripHeight - standard.boardStripSpacing
        )
        let responseWidth = min(Constants.maximumDeckWidth, regions.response.width - padding * 2)
        var keypadLayout: TrainingSANKeypadLayout = .standard
        var bodyHeight = standard.responseBodyHeight
        if responseKind == .typedSAN, !usesAccessibilityText {
            if responseWidth < TrainingSANKeypadLayout.standard.minimumWidth {
                keypadLayout = .narrow
            } else if standard.responseDeckHeight > regions.response.height - padding * 2 {
                keypadLayout = .compact
            }
            bodyHeight = keypadLayout.height
        }
        let deckHeight = standard.statusStripHeight + standard.deckSpacing + bodyHeight
        let minimumBoard = usesAccessibilityText
            ? Constants.accessibilityMinimumBoardSide : Constants.compactMinimumBoardSide
        guard boardSide >= minimumBoard,
              responseWidth >= (responseKind == .typedSAN ? keypadLayout.minimumWidth
                : responseKind.minimumDeckWidth(usesAccessibilityText: usesAccessibilityText)),
              deckHeight <= regions.response.height - padding * 2 else {
            // Preserve the deliberate page fallback within one usable region;
            // a constrained or accessibility layout must never span the fold.
            var paged = TrainingStageLayout(
                presentation: .paged, responseKind: responseKind,
                viewportSize: regions.board.size,
                boardSide: max(0, boardSide),
                responseDeckWidth: min(Constants.maximumDeckWidth, regions.board.width - padding * 2),
                responseDeckHeight: standard.responseDeckHeight,
                moveStripHeight: standard.moveStripHeight, boardStripSpacing: standard.boardStripSpacing,
                statusStripHeight: standard.statusStripHeight, responseBodyHeight: standard.responseBodyHeight,
                deckSpacing: standard.deckSpacing, outerPadding: padding, stageSpacing: 0
            )
            paged.regions = regions
            return paged
        }
        var layout = TrainingStageLayout(
            presentation: .divided, responseKind: responseKind, viewportSize: viewportSize,
            boardSide: boardSide, responseDeckWidth: responseWidth, responseDeckHeight: deckHeight,
            moveStripHeight: standard.moveStripHeight, boardStripSpacing: standard.boardStripSpacing,
            statusStripHeight: standard.statusStripHeight, responseBodyHeight: bodyHeight,
            deckSpacing: standard.deckSpacing, outerPadding: padding, stageSpacing: 0
        )
        layout.keypadLayout = keypadLayout
        layout.regions = regions
        return layout
    }

    private static func resolveRectangular(
        in viewportSize: CGSize,
        responseKind: TrainingResponseDeckKind,
        usesAccessibilityText: Bool,
        keypadLayout: TrainingSANKeypadLayout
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
        let responseBodyHeight = responseKind == .typedSAN ? keypadLayout.height
            : responseKind.responseBodyHeight(usesAccessibilityText: usesAccessibilityText)
        let deckSpacing = Constants.deckSpacing
        let boardStripSpacing = Constants.boardStripSpacing
        let responseDeckHeight = statusStripHeight
            + responseBodyHeight
            + deckSpacing
        let minimumBoardSide = usesAccessibilityText
            ? Constants.accessibilityMinimumBoardSide
            : Constants.minimumBoardSide
        let minimumDeckWidth = responseKind == .typedSAN ? keypadLayout.minimumWidth
            : responseKind.minimumDeckWidth(usesAccessibilityText: usesAccessibilityText)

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
                    stageSpacing: Constants.sideBySideSpacing,
                    keypadLayout: keypadLayout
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
            && stackedBoardSide >= Constants.compactMinimumBoardSide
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
                stageSpacing: Constants.stackedSpacing,
                keypadLayout: keypadLayout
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
                    stageSpacing: Constants.compactStageSpacing,
                    keypadLayout: keypadLayout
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
            stageSpacing: 0,
            keypadLayout: keypadLayout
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
            TrainingSANKeypadLayout.standard.height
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
