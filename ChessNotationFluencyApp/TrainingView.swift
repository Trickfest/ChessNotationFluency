import Accessibility
import ChessCore
import ChessNotationFluencyCore
import ChessUI
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct TrainingView: View {
    @Bindable var model: FluencyPrototypeModel
    @AppStorage(AppDisplayPreferenceKeys.boardCoordinates) private var coordinateDisplay: BoardCoordinateDisplay = .outside
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverEnabled
    @Environment(\.designPreviewReduceMotion) private var previewReduceMotion
    @FocusState private var isSANFieldFocused: Bool
    @State private var isPagedAnswerPresented = false

    @State private var boardModel: ChessBoardModel

    init(model: FluencyPrototypeModel) {
        self.model = model

        let savedCoordinates = UserDefaults.standard.string(
            forKey: AppDisplayPreferenceKeys.boardCoordinates
        )
        let coordinates = savedCoordinates.flatMap(BoardCoordinateDisplay.init(rawValue:))
            ?? .outside
        let initialPresentation = model.liveTrainingPresentation ?? TrainingDesignFixtures.presentation(
            for: model.trainingState,
            feedbackContext: model.trainingFeedbackContext,
            boardAttemptContext: model.trainingBoardAttemptContext
        )
        _boardModel = State(initialValue: ChessBoardModel(
            fen: initialPresentation.fen,
            perspective: initialPresentation.perspective == .white ? .white : .black,
            boardTheme: .blueStudy,
            pieceSet: .sashiteMerida,
            coordinateLabelPlacement: coordinates.placement,
            showsCoordinateLabels: coordinates.showsLabels,
            interactionMode: .readOnly,
            showsLegalMoveHighlights: false,
            moveAnimationDuration: 0,
            showsLastMoveHighlight: false
        ))
    }

    private var presentation: TrainingPresentation {
        model.liveTrainingPresentation ?? TrainingDesignFixtures.presentation(
            for: model.trainingState,
            feedbackContext: model.trainingFeedbackContext,
            boardAttemptContext: model.trainingBoardAttemptContext
        )
    }

    private var isBoardInput: Bool {
        if model.isLiveTrainingSession {
            return model.isLiveBoardInputEnabled
        }
        return model.trainingState == .sanBoardWhiteOpening
            || model.trainingState == .sanBoardBlackEndgame
    }

    private var responseDeckKind: TrainingResponseDeckKind {
        if let configuration = model.liveEngine?.configuration {
            switch configuration.mode {
            case .mixed:
                return configuration.answerMethod == .multipleChoice
                    ? .multipleChoice
                    : .typedSAN
            case .boardToSAN:
                return configuration.answerMethod == .multipleChoice
                    ? .multipleChoice
                    : .typedSAN
            case .sanToBoard:
                return .boardMove
            }
        }
        if model.direction == .sanToBoard { return .boardMove }
        return model.answerMethod == .multipleChoice ? .multipleChoice : .typedSAN
    }

    private var responseContentKind: TrainingResponseDeckKind {
        if model.isLiveTrainingSession {
            if model.liveEngine?.currentDirection == .sanToBoard {
                return .boardMove
            }
            return model.liveEngine?.currentExercise?.answerMethod == .multipleChoice
                ? .multipleChoice
                : .typedSAN
        }
        return responseDeckKind
    }

    var body: some View {
        observedTrainingScene
    }

    private var trainingScene: some View {
        NavigationStack {
            GeometryReader { proxy in
                let layout = TrainingStageLayout.resolve(
                    in: proxy.size,
                    responseKind: responseDeckKind,
                    usesAccessibilityText: dynamicTypeSize.isAccessibilitySize,
                    divisionFrames: activeDivisionFrames(in: proxy)
                )
                Group {
                    switch layout.presentation {
                    case .stacked:
                        stackedLayout(layout: layout)
                    case .sideBySide:
                        sideBySideLayout(layout: layout)
                    case .compactOverlay:
                        compactOverlayLayout(layout: layout)
                    case .divided:
                        dividedLayout(layout: layout)
                    case .paged:
                        if let region = layout.regions?.board {
                            pagedLayout(layout: layout)
                                .frame(width: region.width, height: region.height)
                                .position(x: region.midX, y: region.midY)
                        } else {
                            pagedLayout(layout: layout)
                        }
                    }
                }
                .onChange(of: layout.presentation) { _, presentation in
                    // A page is only needed while the current pane cannot hold
                    // both surfaces. Folding, unfolding, and resizing must not
                    // leave an obsolete Answer cover over a usable main stage.
                    if presentation != .paged { isPagedAnswerPresented = false }
                }
            }
            .background {
                Color.clear
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Fixed training stage")
                    .accessibilityIdentifier("training-fixed-stage")
                    .allowsHitTesting(false)
            }
            .navigationTitle(presentation.navigationTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { trainingToolbar }
        }
        .sheet(isPresented: $model.isPausePresented) {
            PausePracticeView(model: model)
                .interactiveDismissDisabled()
        }
        .sheet(isPresented: $model.isGameInfoPresented) {
            GameInfoView(catalogGame: model.activeCatalogGame)
        }
        #if os(iOS)
        .fullScreenCover(isPresented: $isPagedAnswerPresented) {
            pagedAnswerSurface
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        #else
        .sheet(isPresented: $isPagedAnswerPresented) {
            pagedAnswerSurface
        }
        #endif
    }

    private func activeDivisionFrames(in proxy: GeometryProxy) -> [CGRect] {
        #if os(iOS)
        if #available(iOS 27.1, *) {
            return proxy.reservedRegions(kind: .division, layoutDirectionBehavior: .fixed).map { region in
                let frame = region.frame
                let margin = region.margins
                return CGRect(
                    x: frame.minX - margin.leading, y: frame.minY - margin.top,
                    width: frame.width + margin.leading + margin.trailing,
                    height: frame.height + margin.top + margin.bottom
                )
            }
        }
        #endif
        return []
    }

    @ViewBuilder
    private func dividedLayout(layout: TrainingStageLayout) -> some View {
        if let regions = layout.regions {
            ZStack(alignment: .topLeading) {
                trainingBoardRegion(layout: layout, boardSide: layout.boardSide)
                    .frame(width: regions.board.width, height: regions.board.height)
                    .position(x: regions.board.midX, y: regions.board.midY)

                FixedTrainingResponsePanel(
                    model: model, presentation: presentation, kind: responseContentKind,
                    reservedKind: responseDeckKind, usesVoiceOver: effectivelyUsesVoiceOver,
                    isSANFieldFocused: $isSANFieldFocused,
                    keypadLayout: layout.keypadLayout
                )
                .frame(width: layout.responseDeckWidth)
                .frame(width: regions.response.width, height: regions.response.height)
                .position(x: regions.response.midX, y: regions.response.midY)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                Color.clear
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Divided training stage")
                    .accessibilityIdentifier("training-divided-stage")
                    .allowsHitTesting(false)
            }
        }
    }

    private var observedTrainingScene: some View {
        trainingScene
        .onAppear(perform: configureBoard)
        .onChange(of: model.trainingState) { _, _ in configureBoard() }
        .onChange(of: model.trainingFeedbackContext) { _, _ in configureBoard() }
        .onChange(of: model.trainingBoardAttemptContext) { _, _ in configureBoard() }
        .onChange(of: model.perspective) { _, _ in configureBoard() }
        .onChange(of: model.liveBoardRevision) { _, _ in configureBoard() }
        .onChange(of: coordinateDisplay) { _, _ in configureBoard() }
        .onChange(of: model.liveSessionPhase) { previousPhase, newPhase in
            announceCorrectAnswerIfNeeded(from: previousPhase, to: newPhase)
            if newPhase == "orienting"
                || newPhase == "presentingLearnerMove"
                || newPhase == "replayingOpponent"
                || newPhase == "completed" {
                isPagedAnswerPresented = false
            }
        }
        .onChange(of: model.isReplayingLiveMove) { _, isReplaying in
            // Replay must reveal the restored pre-move position and captured
            // piece. A dedicated answer page therefore yields to the board as
            // soon as replay begins.
            if isReplaying {
                isPagedAnswerPresented = false
            }
        }
        .task(id: model.liveMoveAccessibilityAnnouncement?.id) {
            await announceLiveMoveIfNeeded()
        }
        .onChange(of: model.physicalKeyboardMonitor.isPhysicalKeyboardAvailable) { _, available in
            model.physicalKeyboardAvailabilityChanged(available)
        }
        .onChange(of: isVoiceOverEnabled) { _, _ in
            model.automaticCorrectAdvanceAccessibilityChanged(
                isVoiceOverEnabled: effectivelyUsesVoiceOver
            )
        }
        .onAppear {
            model.automaticCorrectAdvanceAccessibilityChanged(
                isVoiceOverEnabled: effectivelyUsesVoiceOver
            )
        }
    }

    // Native toolbar symbols sit on a pale surface in Light Mode, where
    // the standard teal accent does not provide enough contrast.
    private var trainingToolbarTint: Color {
        colorScheme == .dark ? FluencyDesign.accent : FluencyDesign.prominentActionTint
    }

    @ToolbarContentBuilder
    private var trainingToolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Pause", systemImage: "pause.fill") { model.pause() }
                .tint(trainingToolbarTint)
                .accessibilityIdentifier("pause-practice")
        }

        ToolbarItem(placement: .principal) {
            let title = model.liveProgressTitle
                ?? "Move \(presentation.exerciseNumber) of \(presentation.exerciseCount)"
            let subtitle = model.liveProgressSubtitle
                ?? "\(presentation.phase.rawValue) · \(presentation.perspective.rawValue)"

            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    Text(title)
                        .font(.headline)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    VStack(spacing: 1) {
                        Text(title)
                            .font(.headline)
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(title)
            .accessibilityValue(subtitle)
        }

        ToolbarItem(placement: .primaryAction) {
            Button("Game Info", systemImage: "info.circle") {
                model.isGameInfoPresented = true
            }
            .tint(trainingToolbarTint)
        }

        ToolbarItem(placement: .automatic) {
            FixtureBadge(action: model.showDesignBrowser)
        }
    }

    private func stackedLayout(layout: TrainingStageLayout) -> some View {
        VStack(spacing: layout.stageSpacing) {
            trainingBoardRegion(layout: layout, boardSide: layout.boardSide)
            FixedTrainingResponsePanel(
                model: model,
                presentation: presentation,
                kind: responseContentKind,
                reservedKind: responseDeckKind,
                usesVoiceOver: effectivelyUsesVoiceOver,
                isSANFieldFocused: $isSANFieldFocused,
                keypadLayout: layout.keypadLayout
            )
            .frame(width: layout.responseDeckWidth)
        }
        .padding(layout.outerPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func sideBySideLayout(layout: TrainingStageLayout) -> some View {
        HStack(spacing: layout.stageSpacing) {
            trainingBoardRegion(layout: layout, boardSide: layout.boardSide)
            FixedTrainingResponsePanel(
                model: model,
                presentation: presentation,
                kind: responseContentKind,
                reservedKind: responseDeckKind,
                usesVoiceOver: effectivelyUsesVoiceOver,
                isSANFieldFocused: $isSANFieldFocused,
                keypadLayout: layout.keypadLayout
            )
            .frame(width: layout.responseDeckWidth)
        }
        .padding(layout.outerPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Short, wide panes keep full-size keys while allowing a slightly smaller
    /// board so its permanently attached move strip remains visible.
    private func compactOverlayLayout(layout: TrainingStageLayout) -> some View {
        HStack(spacing: layout.stageSpacing) {
            trainingBoardRegion(layout: layout, boardSide: layout.boardSide)
            FixedTrainingResponsePanel(
                model: model,
                presentation: presentation,
                kind: responseContentKind,
                reservedKind: responseDeckKind,
                usesVoiceOver: effectivelyUsesVoiceOver,
                isSANFieldFocused: $isSANFieldFocused,
                keypadLayout: layout.keypadLayout
            )
            .frame(width: layout.responseDeckWidth)
        }
        .padding(layout.outerPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            Color.clear
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Compact fixed training stage")
                .accessibilityIdentifier("training-compact-stage")
                .allowsHitTesting(false)
        }
    }

    /// Extremely short or large-text panes keep the board static and move the
    /// answer controls to a deliberate page instead of making the game stage
    /// scroll or shrinking touch targets.
    private func pagedLayout(layout: TrainingStageLayout) -> some View {
        Group {
            if responseDeckKind == .boardMove {
                let responseHeight = FixedTrainingResponsePanel.requiredHeight(
                    for: .boardMove,
                    isAccessibilitySize: dynamicTypeSize.isAccessibilitySize
                )
                let boardSide = max(
                    0,
                    min(
                        layout.boardSide,
                        layout.viewportSize.height
                            - responseHeight
                            - layout.moveStripHeight
                            - layout.boardStripSpacing
                            - 12
                    )
                )
                VStack(spacing: 4) {
                    trainingBoardRegion(layout: layout, boardSide: boardSide)
                    FixedTrainingResponsePanel(
                        model: model,
                        presentation: presentation,
                        kind: responseContentKind,
                        reservedKind: .boardMove,
                        usesVoiceOver: effectivelyUsesVoiceOver,
                        isSANFieldFocused: $isSANFieldFocused
                    )
                    .frame(width: layout.responseDeckWidth)
                }
            } else {
                let answerActionHeight: CGFloat = 44
                let boardSide = max(
                    0,
                    min(
                        layout.boardSide,
                        layout.viewportSize.height
                            - answerActionHeight
                            - layout.moveStripHeight
                            - layout.boardStripSpacing
                            - 12
                    )
                )
                VStack(spacing: 4) {
                    trainingBoardRegion(layout: layout, boardSide: boardSide)
                    Button {
                        isPagedAnswerPresented = true
                    } label: {
                        Label("Open Answer", systemImage: "rectangle.portrait.and.arrow.forward")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: answerActionHeight)
                            .background(.tint, in: RoundedRectangle(cornerRadius: 10))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: min(420, layout.responseDeckWidth))
                    .frame(height: answerActionHeight)
                    .accessibilityIdentifier("open-training-answer")
                }
            }
        }
        .padding(4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            Color.clear
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Paged fixed training stage")
                .accessibilityIdentifier("training-paged-stage")
                .allowsHitTesting(false)
        }
    }

    private var pagedAnswerSurface: some View {
        NavigationStack {
            GeometryReader { proxy in
                let regions = TrainingStageRegions.resolve(
                    in: proxy.size, divisions: activeDivisionFrames(in: proxy)
                )
                let region = regions.map {
                    $0.response.width >= 280 || $0.response.width >= $0.board.width
                        ? $0.response : $0.board
                } ?? CGRect(origin: .zero, size: proxy.size)
                let panelWidth = min(520, max(0, region.width - 8))
                // Only this deliberate answer page may scroll. With
                // content-sized bounce behavior it remains stationary when
                // everything fits, while short landscape panes and large text
                // can reach every 44-point keypad row. The board page remains
                // fixed throughout.
                ScrollView {
                    pagedResponsePanel(width: panelWidth)
                        .padding(.vertical, 4)
                }
                .accessibilityIdentifier("training-answer-scroll")
                .scrollBounceBehavior(.basedOnSize)
                .frame(width: region.width, height: region.height)
                .position(x: region.midX, y: region.midY)
            }
            .padding(4)
            .navigationTitle("Answer")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Board", systemImage: "chevron.backward") {
                        isPagedAnswerPresented = false
                    }
                    .accessibilityIdentifier("close-training-answer")
                }
            }
        }
        .background {
            Color.clear
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Training answer stage")
                .accessibilityIdentifier("training-answer-stage")
                .allowsHitTesting(false)
        }
    }

    private func pagedResponsePanel(width: CGFloat) -> some View {
        FixedTrainingResponsePanel(
            model: model,
            presentation: presentation,
            kind: responseContentKind,
            reservedKind: responseDeckKind,
            usesVoiceOver: effectivelyUsesVoiceOver,
            isSANFieldFocused: $isSANFieldFocused,
            keypadLayout: width < TrainingSANKeypadLayout.standard.minimumWidth ? .narrow : .standard
        )
        .frame(width: width)
        // Reserve the panel's full content height inside the dedicated Answer
        // scroll view, rather than compressing keys in a short landscape pane.
        .fixedSize(horizontal: false, vertical: true)
    }

    /// The scoresheet is a board accessory, not part of the response controls.
    /// Keeping both surfaces in this single module guarantees identical edges
    /// on every platform and at every resizable pane width.
    private func trainingBoardRegion(
        layout: TrainingStageLayout,
        boardSide: CGFloat
    ) -> some View {
        VStack(spacing: layout.boardStripSpacing) {
            trainingBoard(side: boardSide)
            TrainingMoveStrip(rows: presentation.scoresheetRows)
                .frame(width: boardSide, height: layout.moveStripHeight)
        }
        .frame(width: boardSide)
    }

    private func trainingBoard(side: CGFloat) -> some View {
        ChessBoardView(model: boardModel)
            .onMove { attempt in
                model.submitBoardAttempt(attempt)
            }
            .frame(width: side, height: side)
            .modifier(
                TrainingBoardAccessibilityModifier(
                    isBoardInput: isBoardInput,
                    summary: presentation.boardAccessibilityLabel
                )
            )
    }

    private func configureBoard() {
        let currentPresentation = presentation
        let animatedMove = model.isLiveTrainingSession
            ? model.consumeLiveAnimatedMove()
            : nil
        _ = boardModel.setFEN(
            currentPresentation.fen,
            animatedMove: animatedMove
        )
        boardModel.perspective = currentPresentation.perspective == .white ? .white : .black
        boardModel.interactionMode = isBoardInput ? .reportsIllegalAttempts : .readOnly
        boardModel.isWaiting = model.isLiveTrainingSession
            ? model.isLiveAutomaticPresentation
            : model.trainingState == .opponentMoving
        boardModel.showsLegalMoveHighlights = isBoardInput
        boardModel.showsLastMoveHighlight = model.isLiveTrainingSession
        boardModel.showsCoordinateLabels = coordinateDisplay.showsLabels
        boardModel.coordinateLabelPlacement = coordinateDisplay.placement
        boardModel.moveAnimationDuration = reduceMotion || previewReduceMotion ? 0 : 0.25
    }

    private func announceCorrectAnswerIfNeeded(
        from previousPhase: String,
        to newPhase: String
    ) {
        guard effectivelyUsesVoiceOver,
              previousPhase != "completedExercise",
              newPhase == "completedExercise",
              !model.liveExerciseAnswerWasRevealed
        else { return }

        // A high-priority announcement is not lost behind the activated keypad
        // or multiple-choice control's own speech. The visible confirmation
        // remains on screen for the model's longer VoiceOver dwell as well.
        var announcement = AttributedString("Correct")
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }

    private func announceLiveMoveIfNeeded() async {
        guard effectivelyUsesVoiceOver,
              let event = model.liveMoveAccessibilityAnnouncement
        else { return }

        // Let the visual board mutation and its accessibility tree settle
        // before describing the same change nonvisually. Reduced Motion does
        // not need to wait for ChessUI's quarter-second move animation.
        do {
            try await Task.sleep(
                for: reduceMotion || previewReduceMotion
                    ? .milliseconds(80)
                    : .milliseconds(340)
            )
        } catch {
            return
        }

        guard !Task.isCancelled,
              model.liveMoveAccessibilityAnnouncement?.id == event.id
        else { return }

        var announcement = AttributedString(event.text)
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }

    private var effectivelyUsesVoiceOver: Bool {
        if isVoiceOverEnabled {
            return true
        }

        #if canImport(UIKit)
        // SwiftUI's environment can be stale on a physical-device launch when
        // VoiceOver was already running before this view entered the hierarchy.
        if UIAccessibility.isVoiceOverRunning {
            return true
        }
        #endif

        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains(
            "-functionalVoiceOverEnabled"
        )
        #else
        return false
        #endif
    }
}

private struct TrainingBoardAccessibilityModifier: ViewModifier {
    let isBoardInput: Bool
    let summary: String

    @ViewBuilder
    func body(content: Content) -> some View {
        if isBoardInput {
            // ChessBoardView owns the interactive square controls. Never add
            // a full-frame accessibility element around an interactive board:
            // direct-touch exploration must resolve to the spatial square at
            // the user's finger, regardless of when VoiceOver was enabled.
            content
        } else {
            // Playback is announced automatically, while the resulting board
            // remains available for deliberate square-by-square exploration.
            // ChessUI owns the labels (including empty squares) and exposes
            // these nodes as read-only rather than actionable controls.
            content
                .accessibilityElement(children: .contain)
                .accessibilityLabel(summary)
                .accessibilityIdentifier("training-board")
        }
    }
}

private struct PausePracticeView: View {
    @Bindable var model: FluencyPrototypeModel

    var body: some View {
        ScrollView {
            pauseHeader
                .frame(maxWidth: 500)
                .padding(28)
                .frame(maxWidth: .infinity)
        }
        .accessibilityIdentifier("pause-root")
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                Divider()
                pauseActions
                    .padding(.horizontal, 28)
                    .padding(.vertical, 18)
            }
            .frame(maxWidth: .infinity)
            .background(.bar)
        }
        #if os(macOS)
        .frame(minWidth: 380, minHeight: 420)
        #else
        .presentationDetents([.medium, .large])
        #endif
    }

    private var pauseHeader: some View {
        VStack(spacing: 22) {
            FixtureBadge(action: model.showDesignBrowser)

            Image(systemName: "pause.circle.fill")
                .font(.system(size: 46))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)

            VStack(spacing: 7) {
                Text("Practice paused")
                    .font(.title2.bold())
                    .accessibilityIdentifier("pause-title")
                Text("Completed moves are kept. The current unanswered move is not recorded if you end now.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var pauseActions: some View {
        VStack(spacing: 10) {
            Button { model.resume() } label: {
                Text("Resume Practice")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .fluencyProminentButtonStyle()
            .controlSize(.large)
            .accessibilityIdentifier("resume-practice")

            Button { model.endPractice() } label: {
                Text("End Practice")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .accessibilityIdentifier("end-practice")
        }
        .frame(maxWidth: 340)
    }
}
