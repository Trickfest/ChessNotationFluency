import Accessibility
import ChessCore
import ChessNotationFluencyCore
import ChessUI
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct TrainingPrototypeView: View {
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
        let initialFixture = model.liveTrainingFixture ?? TrainingDesignFixture.fixture(
            for: model.trainingState,
            feedbackContext: model.trainingFeedbackContext,
            boardAttemptContext: model.trainingBoardAttemptContext
        )
        _boardModel = State(initialValue: ChessBoardModel(
            fen: initialFixture.fen,
            perspective: initialFixture.perspective == .white ? .white : .black,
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

    private var fixture: TrainingDesignFixture {
        model.liveTrainingFixture ?? TrainingDesignFixture.fixture(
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
            .navigationTitle(fixture.navigationTitle)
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
            GameInfoPreviewView(catalogGame: model.activeCatalogGame)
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
                    model: model, fixture: fixture, kind: responseContentKind,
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
                ?? "Move \(fixture.exerciseNumber) of \(fixture.exerciseCount)"
            let subtitle = model.liveProgressSubtitle
                ?? "\(fixture.phase.rawValue) · \(fixture.perspective.rawValue)"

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
                fixture: fixture,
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
                fixture: fixture,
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
                fixture: fixture,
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
                        fixture: fixture,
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
            fixture: fixture,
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
            TrainingMoveStrip(rows: fixture.scoresheetRows)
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
                    summary: fixture.boardAccessibilityLabel
                )
            )
    }

    private func configureBoard() {
        let currentFixture = fixture
        let animatedMove = model.isLiveTrainingSession
            ? model.consumeLiveAnimatedMove()
            : nil
        _ = boardModel.setFEN(
            currentFixture.fen,
            animatedMove: animatedMove
        )
        boardModel.perspective = currentFixture.perspective == .white ? .white : .black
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

private struct ExercisePanel: View {
    @Bindable var model: FluencyPrototypeModel
    let fixture: TrainingDesignFixture
    let isCompact: Bool
    let isSANFieldFocused: FocusState<Bool>.Binding
    let isSANHardwareCaptureFocused: FocusState<Bool>.Binding
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollViewReader { scrollProxy in
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: isCompact ? 9 : 14) {
                        prompt
                        ScoresheetView(rows: fixture.scoresheetRows, compact: isCompact)
                        responsePresentation

                        if !isResolvedExercise,
                           let kind = fixture.feedbackKind,
                           let title = fixture.feedbackTitle,
                           let message = fixture.feedbackMessage {
                            FeedbackBanner(kind: bannerKind(for: kind), title: title, message: message)
                                .accessibilityIdentifier("training-feedback")
                        }

                        if model.isUsingDesignFixtures {
                            Text("Predetermined design fixture — no move sequencing, SAN grading, scoring, or progress recording occurs.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(isCompact ? 12 : 18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollBounceBehavior(.basedOnSize)

                if shouldShowActionFooter {
                    Divider()
                    actionFooter
                        .padding(.horizontal, isCompact ? 10 : 14)
                        .padding(.vertical, isCompact ? 6 : 14)
                        .background(.background.secondary)
                }
            }
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: FluencyDesign.largeRadius))
            .overlay {
                RoundedRectangle(cornerRadius: FluencyDesign.largeRadius)
                    .stroke(.separator.opacity(0.4), lineWidth: 0.5)
            }
            .clipShape(RoundedRectangle(cornerRadius: FluencyDesign.largeRadius))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("training-panel")
            .task(id: multipleChoiceScrollKey) {
                guard multipleChoiceScrollKey != nil else { return }
                await Task.yield()
                scrollProxy.scrollTo(
                    ExercisePanelScrollTarget.multipleChoiceAnswers,
                    anchor: .bottom
                )
            }
        }
    }

    private var multipleChoiceScrollKey: String? {
        let isMultipleChoice = model.isLiveTrainingSession
            ? model.isLiveMultipleChoiceInput
            : model.trainingState == .choiceWhiteEndgame || model.trainingState == .incorrect
        guard isMultipleChoice else { return nil }
        return "\(fixture.exerciseNumber):\(fixture.choices.joined(separator: "|"))"
    }

    private var shouldShowActionFooter: Bool {
        if model.isLiveTrainingSession {
            return model.canReplayLiveMove
                || model.canRevealLiveAnswer
                || !model.isLiveMultipleChoiceInput
        }
        return model.trainingState != .choiceWhiteEndgame
    }

    private var isResolvedExercise: Bool {
        model.isLiveCompletedExercise
            || (!model.isLiveTrainingSession && model.trainingState == .correct)
    }

    @ViewBuilder
    private var prompt: some View {
        if isResolvedExercise {
            if let revealedSAN = model.liveRevealedSAN {
                Label("\(model.liveRevealActionTitle == "Show Move" ? "Move" : "Answer"): \(revealedSAN)", systemImage: "eye.circle.fill")
                    .font(isCompact ? .headline : .title3.weight(.semibold))
                    .foregroundStyle(.tint)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .accessibilityLabel(
                        model.liveRevealActionTitle == "Show Move"
                            ? SANAccessibility.phrase(
                                prefix: "Move shown, ",
                                san: revealedSAN
                            )
                            : SANAccessibility.phrase(
                                prefix: "Answer shown, ",
                                san: revealedSAN
                            )
                    )
                    .accessibilityIdentifier("training-feedback")
            } else {
                Label("Correct", systemImage: "checkmark.circle.fill")
                    .font(isCompact ? .headline : .title3.weight(.semibold))
                    .foregroundStyle(.green)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .accessibilityLabel("Correct")
                    .accessibilityIdentifier("training-feedback")
            }
        } else {
            VStack(alignment: .leading, spacing: 5) {
                promptHeader

                if model.isLiveBoardInputEnabled
                    || model.trainingState == .sanBoardWhiteOpening
                    || model.trainingState == .sanBoardBlackEndgame {
                    Text(fixture.prompt)
                        .font(.system(isCompact ? .title2 : .largeTitle, design: .monospaced, weight: .bold))
                } else {
                    Text(fixture.prompt)
                        .font(isCompact ? .headline : .title3.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(promptAccessibilityLabel)
            .accessibilityIdentifier("training-prompt")
        }
    }

    private var promptAccessibilityLabel: Text {
        guard let san = fixture.activeSAN,
              model.isLiveBoardInputEnabled
                || model.trainingState == .sanBoardWhiteOpening
                || model.trainingState == .sanBoardBlackEndgame
        else {
            return SANAccessibility.text(
                markingSANIn: fixture.promptAccessibilityLabel
            )
        }
        return SANAccessibility.phrase(prefix: "Play the notation ", san: san)
    }

    @ViewBuilder
    private var promptHeader: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 2) {
                directionLabel
                untimedLabel
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: .firstTextBaseline) {
                directionLabel
                Spacer()
                untimedLabel
            }
        }
    }

    private var directionLabel: some View {
        Text(fixture.directionLabel.uppercased())
            .font(.caption.weight(.semibold))
            .tracking(0.5)
            .foregroundStyle(.tint)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var untimedLabel: some View {
        Text("Untimed")
            .font(.caption)
            .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private var responsePresentation: some View {
        if isResolvedExercise {
            EmptyView()
        } else if model.isLiveTrainingSession {
            liveResponsePresentation
        } else {
            fixtureResponsePresentation
        }
    }

    @ViewBuilder
    private var fixtureResponsePresentation: some View {
        switch model.trainingState {
        case .typedWhiteOpening, .keypadWhiteMiddlegame, .keypadBlackMiddlegame, .correction:
            sanEntryPresentation
        case .choiceWhiteEndgame, .incorrect:
            MultipleChoiceView(model: model, choices: fixture.choices)
                .id(ExercisePanelScrollTarget.multipleChoiceAnswers)
        case .correct:
            EmptyView()
        case .sanBoardWhiteOpening, .sanBoardBlackEndgame:
            Label("Tap a source square and destination, or drag the piece.", systemImage: "hand.tap")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("board-move-instruction")
        case .wrongMove, .illegalMove:
            Label("The exercise has not advanced. Try again to return to the board.", systemImage: "arrow.counterclockwise")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("board-move-instruction")
        case .orientation:
            StatusPresentation(
                symbol: "eye.fill",
                title: "Watch the preceding move",
                detail: "The board is shown from your selected Black perspective before your first prompt."
            )
        case .opponentMoving:
            StatusPresentation(
                symbol: "ellipsis",
                title: "Black is replying",
                detail: "Input stays out of the way while the opponent move is presented."
            )
        case .exerciseComplete:
            StatusPresentation(
                symbol: "checkmark.seal.fill",
                title: "Short session complete",
                detail: "The summary is one action away."
            )
        }
    }

    @ViewBuilder
    private var liveResponsePresentation: some View {
        if model.isLiveTypedSANInput {
            sanEntryPresentation
                .disabled(model.isReplayingLiveMove)
        } else if model.isLiveMultipleChoiceInput {
            MultipleChoiceView(model: model, choices: fixture.choices)
                .id(ExercisePanelScrollTarget.multipleChoiceAnswers)
                .disabled(model.isReplayingLiveMove)
        } else if model.isLiveBoardInputEnabled {
            Label("Tap a source square and destination, or drag the piece.", systemImage: "hand.tap")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("board-move-instruction")
        } else {
            let status = model.liveAutomaticStatus
            StatusPresentation(
                symbol: status.symbol,
                title: status.title,
                detail: status.detail
            )
        }
    }

    private var sanEntryPresentation: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                if model.isLiveTrainingSession && model.isKeypadVisible {
                    Text(model.sanEntry.isEmpty ? "Your SAN answer" : model.sanEntry)
                        .font(.system(.title3, design: .monospaced, weight: .semibold))
                        .foregroundStyle(model.sanEntry.isEmpty ? .secondary : .primary)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .padding(.horizontal, 10)
                        .background(.background, in: RoundedRectangle(cornerRadius: 8))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(.separator, lineWidth: 0.5)
                        }
                        .accessibilityLabel("SAN answer")
                        .accessibilityValue(SANAccessibility.notation(model.sanEntry))
                        .accessibilityIdentifier("san-answer")
                        .focusable(model.liveInputState.isPhysicalKeyboardConnected)
                        .focused(isSANHardwareCaptureFocused)
                        .onKeyPress(phases: [.down, .repeat], action: handleSANHardwareKeyPress)
                } else {
                    TextField(
                        "Your SAN answer",
                        text: Binding(
                            get: { model.sanEntry },
                            set: { value in model.replaceSANEntry(value) }
                        )
                    )
                    .font(.system(.title3, design: .monospaced, weight: .semibold))
                    .textFieldStyle(.roundedBorder)
                    .focused(isSANFieldFocused)
                    .submitLabel(.done)
                    .onSubmit(model.previewSubmit)
                    .autocorrectionDisabled()
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                    .accessibilityLabel("SAN answer")
                    .accessibilityValue(SANAccessibility.notation(model.sanEntry))
                    .accessibilityIdentifier("san-answer")
                }

                if !model.isKeypadVisible {
                    Button("Show Keypad", systemImage: "keyboard") {
                        showAppKeypad()
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.bordered)
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityIdentifier("show-san-keypad")
                }
            }

            if !model.isKeypadVisible {
                Label("Keyboard entry · Press Return to check", systemImage: "keyboard")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                SANKeypadView(model: model, onHide: hideAppKeypad)
            }
        }
    }

    private func showAppKeypad() {
        // Resign the text editor before swapping it out so the software
        // keyboard cannot survive the input-mode transition.
        isSANFieldFocused.wrappedValue = false
        isSANHardwareCaptureFocused.wrappedValue = false
        model.showKeypad()
    }

    private func hideAppKeypad() {
        isSANHardwareCaptureFocused.wrappedValue = false
        model.hideKeypad()
    }

    private func handleSANHardwareKeyPress(_ press: KeyPress) -> KeyPress.Result {
        guard model.isLiveTypedSANInput,
              model.isKeypadVisible,
              model.liveInputState.isPhysicalKeyboardConnected
        else { return .ignored }

        if press.modifiers.contains(.command)
            || press.modifiers.contains(.control)
            || press.modifiers.contains(.option) {
            return .ignored
        }

        switch press.key {
        case .return:
            model.previewSubmit()
            return .handled
        case .delete:
            model.deleteSANCharacter()
            return .handled
        case .escape, .tab:
            return .ignored
        default:
            break
        }

        guard !press.characters.isEmpty,
              press.characters.unicodeScalars.allSatisfy({ scalar in
                  scalar.value >= 0x20 && scalar.value != 0x7F
              })
        else { return .ignored }

        model.appendPhysicalSANText(press.characters)
        return .handled
    }

    @ViewBuilder
    private var actionFooter: some View {
        if model.isLiveTrainingSession {
            VStack(spacing: dynamicTypeSize.isAccessibilitySize ? 12 : 6) {
                if model.canReplayLiveMove || model.canRevealLiveAnswer {
                    liveRecoveryActions
                }
                liveActionFooter
            }
        } else {
            fixtureActionFooter
        }
    }

    @ViewBuilder
    private var liveRecoveryActions: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: 20) {
                liveRecoveryButtons
            }
        } else {
            HStack(spacing: 8) {
                liveRecoveryButtons
            }
        }
    }

    @ViewBuilder
    private var liveRecoveryButtons: some View {
        if model.canReplayLiveMove {
            Button {
                model.replayLiveMove()
            } label: {
                recoveryButtonLabel("Replay Move", symbol: "arrow.counterclockwise")
            }
            .buttonStyle(.bordered)
            .controlSize(dynamicTypeSize.isAccessibilitySize ? .regular : .small)
            .frame(maxWidth: .infinity, minHeight: 44)
            .disabled(model.isReplayingLiveMove)
            .accessibilityHint("Shows the same source-game move again without changing your answer.")
            .accessibilityIdentifier("replay-move")
        }

        if model.canRevealLiveAnswer {
            Button {
                model.revealLiveAnswer()
            } label: {
                recoveryButtonLabel(model.liveRevealActionTitle, symbol: "eye")
            }
            .buttonStyle(.bordered)
            .controlSize(dynamicTypeSize.isAccessibilitySize ? .regular : .small)
            .frame(maxWidth: .infinity, minHeight: 44)
            .disabled(model.isReplayingLiveMove)
            .accessibilityHint(
                model.liveRevealActionTitle == "Show Move"
                    ? "Shows the source-game move and records this exercise as shown, not correct."
                    : "Reveals the canonical answer and records this exercise as shown, not correct."
            )
            .accessibilityIdentifier("show-answer")
        }
    }

    @ViewBuilder
    private func recoveryButtonLabel(_ title: String, symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .font(.subheadline.weight(.medium))
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
            .minimumScaleFactor(0.78)
            .frame(
                maxWidth: .infinity,
                minHeight: dynamicTypeSize.isAccessibilitySize ? 44 : 34
            )
    }

    @ViewBuilder
    private var fixtureActionFooter: some View {
        switch model.trainingState {
        case .typedWhiteOpening, .keypadWhiteMiddlegame, .keypadBlackMiddlegame, .correction:
            Button {
                model.previewSubmit()
            } label: {
                Label("Check Answer", systemImage: "checkmark")
                    .frame(maxWidth: .infinity)
            }
            .fluencyProminentButtonStyle()
            .controlSize(.large)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Check Answer")
            .accessibilityIdentifier("check-answer")
        case .choiceWhiteEndgame:
            EmptyView()
        case .correct:
            primaryFooterButton(
                "Continue",
                symbol: "arrow.right",
                tint: .green,
                action: model.continueFixture
            )
        case .incorrect:
            primaryFooterButton("Try Again", symbol: "arrow.clockwise", action: model.retryFixture)
        case .sanBoardWhiteOpening, .sanBoardBlackEndgame:
            Label("Waiting for your board move", systemImage: "hand.tap")
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity)
        case .wrongMove, .illegalMove:
            primaryFooterButton("Try Again", symbol: "arrow.clockwise", action: model.retryFixture)
        case .orientation:
            primaryFooterButton("Show My Move", symbol: "arrow.right", action: model.continueFixture)
        case .opponentMoving:
            ProgressView("Playing opponent move…")
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("opponent-move-progress")
        case .exerciseComplete:
            primaryFooterButton("View Summary", symbol: "chart.bar", action: model.continueFixture)
        }
    }

    @ViewBuilder
    private var liveActionFooter: some View {
        if model.isLiveTypedSANInput {
            Button {
                model.previewSubmit()
            } label: {
                Label("Check Answer", systemImage: "checkmark")
                    .frame(maxWidth: .infinity)
            }
            .fluencyProminentButtonStyle()
            .controlSize(.large)
            .disabled(model.isReplayingLiveMove)
            .accessibilityIdentifier("check-answer")
        } else if model.isLiveMultipleChoiceInput {
            EmptyView()
        } else if model.isLiveBoardInputEnabled {
            Label("Waiting for your board move", systemImage: "hand.tap")
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity)
        } else if model.isLiveCompletedExercise && model.liveExerciseAnswerWasRevealed {
            primaryFooterButton(
                model.liveRevealedContinuationTitle,
                symbol: "arrow.right",
                action: model.continueFixture
            )
            .disabled(model.isReplayingLiveMove)
        } else if model.isLiveCompletedExercise {
            // The concise Correct confirmation above remains visible during
            // the short, automatic handoff to the next exercise.
            EmptyView()
        } else {
            ProgressView("Playing source move…")
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("opponent-move-progress")
        }
    }

    private func primaryFooterButton(
        _ title: String,
        symbol: String,
        tint: Color = .accentColor,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .frame(maxWidth: .infinity)
        }
        .fluencyProminentButtonStyle()
        .tint(tint)
        .controlSize(.large)
        .keyboardShortcut(.defaultAction)
        .accessibilityIdentifier("training-primary-action")
    }

    private func bannerKind(for kind: TrainingFeedbackKind) -> FeedbackBanner.Kind {
        switch kind {
        case .success, .complete: .success
        case .incorrect, .wrongMove: .warning
        case .correction: .correction
        case .illegalMove: .error
        }
    }
}

private struct ScoresheetView: View {
    let rows: [TrainingScoresheetRow]
    let compact: Bool

    private var activeRowID: Int? {
        rows.first(where: { $0.activeSide != nil })?.id
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView([.horizontal, .vertical]) {
                Grid(alignment: .leading, horizontalSpacing: 0, verticalSpacing: 4) {
                    ForEach(rows) { row in
                        GridRow {
                            Text("\(row.moveNumber).")
                                .foregroundStyle(.secondary)
                                .frame(width: 34, alignment: .trailing)
                                .padding(.trailing, 7)
                            scoreCell(row.whiteSAN, isActive: row.activeSide == .white, side: "White")
                            scoreCell(row.blackSAN, isActive: row.activeSide == .black, side: "Black")
                        }
                        .id(row.id)
                    }
                }
                .font(.system(compact ? .caption : .subheadline, design: .monospaced))
                .padding(7)
            }
            .onAppear {
                scrollToActiveRow(using: proxy)
            }
            .onChange(of: activeRowID) { _, _ in
                scrollToActiveRow(using: proxy)
            }
        }
        .frame(maxHeight: compact ? 112 : 168)
        .scrollIndicators(.hidden)
        .background(.background, in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Cumulative scoresheet")
        .accessibilityValue(accessibilityValue)
        .accessibilityIdentifier("training-scoresheet")
    }

    private func scrollToActiveRow(using proxy: ScrollViewProxy) {
        guard let activeRowID else { return }
        proxy.scrollTo(activeRowID, anchor: .center)
    }

    private var accessibilityValue: Text {
        var value = AttributedString()
        var isFirstRow = true
        for row in rows {
            if !isFirstRow {
                value.append(AttributedString(" "))
            }
            value.append(AttributedString("Move \(row.moveNumber). White, "))
            value.append(spokenMove(row.whiteSAN, isActive: row.activeSide == .white))
            value.append(AttributedString(". Black, "))
            value.append(spokenMove(row.blackSAN, isActive: row.activeSide == .black))
            value.append(AttributedString("."))
            isFirstRow = false
        }
        return Text(value)
    }

    private func spokenMove(_ san: String?, isActive: Bool) -> AttributedString {
        if let san { return SANAccessibility.attributedNotation(san) }
        return AttributedString(isActive ? "answer active" : "not yet played")
    }

    private func scoreCell(_ san: String?, isActive: Bool, side: String) -> some View {
        Text(san ?? (isActive ? "?" : "…"))
            .fontWeight(isActive ? .semibold : .regular)
            .foregroundStyle(isActive ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
            .frame(width: compact ? 82 : 105, alignment: .leading)
            .frame(minHeight: 28)
            .padding(.horizontal, 7)
            .background(isActive ? Color.accentColor.opacity(0.14) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .accessibilityLabel(scoreCellAccessibilityLabel(san, isActive: isActive, side: side))
    }

    private func scoreCellAccessibilityLabel(
        _ san: String?,
        isActive: Bool,
        side: String
    ) -> Text {
        guard let san else {
            return Text("\(side), \(isActive ? "answer active" : "not yet played")")
        }
        return SANAccessibility.phrase(prefix: "\(side), ", san: san)
    }
}

private struct MultipleChoiceView: View {
    @Bindable var model: FluencyPrototypeModel
    let choices: [String]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var columns: [GridItem] {
        let column = GridItem(.flexible(), spacing: 6)
        return dynamicTypeSize.isAccessibilitySize ? [column] : [column, column]
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: dynamicTypeSize.isAccessibilitySize ? 8 : 6) {
            ForEach(choices, id: \.self) { choice in
                Button {
                    model.selectFixtureChoice(choice)
                } label: {
                    ZStack {
                        Text(choice)
                            .font(.system(.body, design: .monospaced, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                            .frame(maxWidth: .infinity)
                        if model.selectedChoice == choice {
                            HStack {
                                Spacer(minLength: 0)
                                Image(systemName: isCorrect(choice) ? "checkmark.circle.fill" : "xmark.circle.fill")
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: dynamicTypeSize.isAccessibilitySize ? 44 : 34)
                    .padding(.horizontal, 8)
                }
                .buttonStyle(.bordered)
                .controlSize(dynamicTypeSize.isAccessibilitySize ? .regular : .small)
                .frame(maxWidth: .infinity, minHeight: 44)
                .tint(model.selectedChoice == choice ? (isCorrect(choice) ? .green : .orange) : .accentColor)
                .accessibilityLabel(SANAccessibility.notation(choice))
                .accessibilityIdentifier("choice-\(choice)")
                .accessibilityAddTraits(model.selectedChoice == choice ? .isSelected : [])
            }
        }
        .accessibilityIdentifier("multiple-choice-answers")
    }

    private func isCorrect(_ choice: String) -> Bool {
        if model.isLiveTrainingSession {
            return choice == model.liveChoiceSet?.canonicalSAN
        }
        return choice == "g8=Q+"
    }
}

private enum ExercisePanelScrollTarget: Hashable {
    case multipleChoiceAnswers
}

private struct SANKeypadView: View {
    @Bindable var model: FluencyPrototypeModel
    let onHide: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text("SAN keypad")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("san-keypad-title")
                Spacer()
                Button("Hide Keypad", systemImage: "keyboard.chevron.compact.down") {
                    onHide()
                }
                .font(.caption)
                .buttonStyle(.plain)
                .frame(minHeight: 44)
                .accessibilityIdentifier("hide-san-keypad")
            }

            ViewThatFits(in: .horizontal) {
                keypadGrid(rows: wideRows, spacing: 5)
                    .frame(minWidth: 400)

                keypadGrid(rows: compactRows, spacing: 4)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("san-keypad")
    }

    private var wideRows: [SANKeypadRow] {
        [
            row("notation", ["K", "Q", "R", "B", "N", "x", "+", "#"]),
            row("files", ["a", "b", "c", "d", "e", "f", "g", "h"]),
            row("ranks", ["1", "2", "3", "4", "5", "6", "7", "8"]),
            SANKeypadRow(id: "special-moves", cells: [
                token("O-O", id: "castle-kingside", span: 2),
                token("O-O-O", id: "castle-queenside", span: 2),
                token("=Q"),
                token("=R"),
                token("=B"),
                token("=N"),
            ]),
            SANKeypadRow(id: "editing", cells: [
                .delete(span: 4),
                .clear(span: 4),
            ]),
        ]
    }

    private var compactRows: [SANKeypadRow] {
        [
            row("notation-1", ["K", "Q", "R", "B", "N", "x"]),
            row("notation-2", ["+", "#", "a", "b", "c", "d"]),
            row("coordinates-1", ["e", "f", "g", "h", "1", "2"]),
            row("coordinates-2", ["3", "4", "5", "6", "7", "8"]),
            SANKeypadRow(id: "castling", cells: [
                token("O-O", id: "castle-kingside", span: 3),
                token("O-O-O", id: "castle-queenside", span: 3),
            ]),
            SANKeypadRow(id: "promotion", cells: [
                token("=Q"),
                token("=R"),
                token("=B"),
                token("=N"),
            ]),
            SANKeypadRow(id: "editing", cells: [
                .delete(),
                .clear(),
            ]),
        ]
    }

    private func row(_ id: String, _ tokens: [String]) -> SANKeypadRow {
        SANKeypadRow(id: id, cells: tokens.map { token($0) })
    }

    private func token(_ title: String, id: String? = nil, span: Int = 1) -> SANKeypadCell {
        SANKeypadCell(
            id: id ?? "token-\(title)",
            title: title,
            systemImage: nil,
            action: .append(title),
            columnSpan: span
        )
    }

    private func keypadGrid(rows: [SANKeypadRow], spacing: CGFloat) -> some View {
        VStack(spacing: spacing) {
            ForEach(rows) { row in
                GeometryReader { proxy in
                    let columnCount = max(1, row.cells.reduce(0) { $0 + $1.columnSpan })
                    let columnSpacing = spacing * CGFloat(columnCount - 1)
                    let unitWidth = max(0, proxy.size.width - columnSpacing) / CGFloat(columnCount)

                    HStack(spacing: spacing) {
                        ForEach(row.cells) { cell in
                            Button {
                                perform(cell.action)
                            } label: {
                                Group {
                                    if let systemImage = cell.systemImage {
                                        Image(systemName: systemImage)
                                    } else {
                                        Text(cell.title)
                                    }
                                }
                                .font(.system(.body, design: .monospaced, weight: .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.bordered)
                            .frame(
                                width: unitWidth * CGFloat(cell.columnSpan)
                                    + spacing * CGFloat(cell.columnSpan - 1),
                                height: 44
                            )
                            .accessibilityLabel(accessibilityLabel(for: cell))
                            .accessibilityHint(accessibilityHint(for: cell))
                            .accessibilityIdentifier("san-key-\(cell.id)")
                        }
                    }
                }
                .frame(height: 44)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func perform(_ action: SANKeypadCell.Action) {
        switch action {
        case let .append(token):
            model.appendSAN(token)
        case .delete:
            model.deleteSANCharacter()
        case .clear:
            model.clearSAN()
        }
    }

    private func accessibilityLabel(for cell: SANKeypadCell) -> String {
        switch cell.action {
        case .delete:
            "Delete last character"
        case .clear:
            "Clear notation answer"
        case let .append(token):
            accessibilityLabel(for: token)
        }
    }

    private func accessibilityHint(for cell: SANKeypadCell) -> String {
        switch cell.action {
        case .delete:
            "Deletes the last character in the notation answer"
        case .clear:
            "Clears the notation answer"
        case let .append(token):
            "Inserts \(token) into the notation answer"
        }
    }

    private func accessibilityLabel(for key: String) -> String {
        switch key {
        case "K": "King"
        case "Q": "Queen"
        case "R": "Rook"
        case "B": "Bishop"
        case "N": "Knight"
        case "x": "Capture"
        case "+": "Check"
        case "#": "Checkmate"
        case "O-O": "Castle kingside"
        case "O-O-O": "Castle queenside"
        case "=Q": "Promote to queen"
        case "=R": "Promote to rook"
        case "=B": "Promote to bishop"
        case "=N": "Promote to knight"
        case "a", "b", "c", "d", "e", "f", "g", "h": "File \(key)"
        case "1", "2", "3", "4", "5", "6", "7", "8": "Rank \(key)"
        default: key
        }
    }
}

private struct SANKeypadRow: Identifiable {
    let id: String
    let cells: [SANKeypadCell]
}

private struct SANKeypadCell: Identifiable {
    enum Action {
        case append(String)
        case delete
        case clear
    }

    let id: String
    let title: String
    let systemImage: String?
    let action: Action
    let columnSpan: Int

    static func delete(span: Int = 1) -> SANKeypadCell {
        SANKeypadCell(
            id: "delete",
            title: "Delete",
            systemImage: "delete.left",
            action: .delete,
            columnSpan: span
        )
    }

    static func clear(span: Int = 1) -> SANKeypadCell {
        SANKeypadCell(
            id: "clear",
            title: "Clear",
            systemImage: nil,
            action: .clear,
            columnSpan: span
        )
    }
}

private struct StatusPresentation: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.accentColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("training-status")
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
