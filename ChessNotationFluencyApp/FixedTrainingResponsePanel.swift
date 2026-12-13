import ChessNotationFluencyCore
import SwiftUI

/// The non-scrolling response surface used by the fixed training stage.
///
/// Every session keeps one response-deck kind for its full lifetime. Feedback,
/// replay, opponent presentation, and completion replace content inside the
/// reserved slots instead of inserting rows that would resize the board.
struct FixedTrainingResponsePanel: View {
    @Bindable var model: FluencyAppModel
    let presentation: TrainingPresentation
    /// Content currently shown. Mixed practice changes this per exercise.
    let kind: TrainingResponseDeckKind
    /// Largest deck reserved for the full session so the stage never jumps.
    let reservedKind: TrainingResponseDeckKind
    let usesVoiceOver: Bool
    let isSANFieldFocused: FocusState<Bool>.Binding
    var keypadLayout: TrainingSANKeypadLayout = .standard

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @AccessibilityFocusState private var isBoardMoveInstructionFocused: Bool
    @State private var isCompactFeedbackPresented = false
    @State private var editableSAN = ""

    static let interSectionSpacing: CGFloat = 4

    static func responseBarHeight(isAccessibilitySize: Bool) -> CGFloat {
        isAccessibilitySize ? 60 : 44
    }

    static func bodyHeight(
        for kind: TrainingResponseDeckKind,
        isAccessibilitySize: Bool,
        keypadLayout: TrainingSANKeypadLayout = .standard
    ) -> CGFloat {
        switch kind {
        case .typedSAN:
            keypadLayout.height
        case .multipleChoice:
            isAccessibilitySize ? 194 : 94
        case .boardMove:
            isAccessibilitySize ? 60 : 44
        }
    }

    static func requiredHeight(
        for kind: TrainingResponseDeckKind,
        isAccessibilitySize: Bool,
        keypadLayout: TrainingSANKeypadLayout = .standard
    ) -> CGFloat {
        responseBarHeight(isAccessibilitySize: isAccessibilitySize)
            + bodyHeight(for: kind, isAccessibilitySize: isAccessibilitySize, keypadLayout: keypadLayout)
            + interSectionSpacing
    }

    var body: some View {
        Group {
            if isAutomaticPresentation {
                ProgressView()
                    .controlSize(.large)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(automaticStatusTitle)
                    .accessibilityIdentifier("training-status")
            } else {
                VStack(spacing: Self.interSectionSpacing) {
                    responseBar
                        .frame(height: Self.responseBarHeight(
                            isAccessibilitySize: dynamicTypeSize.isAccessibilitySize
                        ))

                    responseDeck
                        .frame(height: Self.bodyHeight(
                            for: reservedKind,
                            isAccessibilitySize: dynamicTypeSize.isAccessibilitySize,
                            keypadLayout: keypadLayout
                        ))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.requiredHeight(
            for: reservedKind,
            isAccessibilitySize: dynamicTypeSize.isAccessibilitySize,
            keypadLayout: keypadLayout
        ))
        .background(.background.secondary)
        .overlay {
            Rectangle()
                .stroke(.separator.opacity(0.4), lineWidth: 0.5)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("training-response-deck")
        .onAppear {
            synchronizeEditableSAN()
            synchronizeSANFocus()
        }
        .onChange(of: editableSAN) { _, value in
            guard value != model.sanEntry else { return }
            model.replaceSANEntry(value)
        }
        .onChange(of: model.sanEntry) { _, value in
            guard value != editableSAN else { return }
            editableSAN = value
        }
        .onChange(of: model.liveSessionPhase) { _, _ in synchronizeSANFocus() }
        .onChange(of: model.isReplayingLiveMove) { _, _ in synchronizeSANFocus() }
        .onChange(of: model.isGameInfoPresented) { _, _ in synchronizeSANFocus() }
        .onChange(of: model.liveInputState.isPhysicalKeyboardConnected) { _, _ in
            synchronizeSANFocus()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                synchronizeSANFocus()
            }
        }
        .task(id: boardMoveAccessibilityFocusIdentity) {
            guard let expectedIdentity = boardMoveAccessibilityFocusIdentity else {
                isBoardMoveInstructionFocused = false
                return
            }

            // The recovery buttons enter the hierarchy at the same time as a
            // Read & Play prompt. Yield once so the instruction exists, then
            // make that task—not Reveal Move—the first VoiceOver destination.
            isBoardMoveInstructionFocused = false
            await Task.yield()
            guard boardMoveAccessibilityFocusIdentity == expectedIdentity else { return }
            isBoardMoveInstructionFocused = true
        }
    }

    @ViewBuilder
    private var responseBar: some View {
        switch kind {
        case .typedSAN:
            typedSANBar
        case .multipleChoice:
            HStack(spacing: 4) {
                Label("Choose canonical SAN", systemImage: "checklist")
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if !isRevealedResult {
                    compactResultIcon
                }
                recoveryButtons
                if isRevealedResult {
                    compactResultIcon
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(boardPromptAccessibilityLabel)
            .accessibilityIdentifier("training-prompt")
        case .boardMove:
            HStack(spacing: 4) {
                Spacer(minLength: 0)
                if !isRevealedResult {
                    compactResultIcon
                }
                recoveryButtons
                if isRevealedResult {
                    compactResultIcon
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(boardPromptAccessibilityLabel)
            .accessibilityIdentifier("training-prompt")
        }
    }

    @ViewBuilder
    private var typedSANBar: some View {
        HStack(spacing: 8) {
            sanAnswerEntry
                .layoutPriority(1)

            if !isRevealedResult {
                compactResultIcon
            }

            if model.isLiveTrainingSession,
               model.liveInputState.isPhysicalKeyboardConnected {
                Button {
                    model.isKeypadVisible ? hideAppKeypad() : showAppKeypad()
                } label: {
                    Image(
                        systemName: model.isKeypadVisible
                            ? "keyboard.chevron.compact.down"
                            : "keyboard"
                    )
                    .font(.body.weight(.semibold))
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(accessibleSecondaryTint)
                    .frame(width: 44, height: 44)
                    .background(accessibleSecondaryTint.opacity(0.12), in: RoundedRectangle(cornerRadius: 9))
                    .overlay {
                        RoundedRectangle(cornerRadius: 9)
                            .stroke(accessibleSecondaryTint.opacity(0.5), lineWidth: 1)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    model.isKeypadVisible ? "Hide Keypad" : "Show Keypad"
                )
                .accessibilityIdentifier(
                    model.isKeypadVisible ? "hide-san-keypad" : "show-san-keypad"
                )
            }

            recoveryButtons

            if isRevealedResult {
                compactResultIcon
            }
        }
        .background {
            Color.clear
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    SANAccessibility.text(
                        markingSANIn: presentation.promptAccessibilityLabel
                    )
                )
                .accessibilityIdentifier("training-prompt")
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var sanAnswerEntry: some View {
        #if os(iOS)
        if shouldUseExternalKeyboardField {
            ExternalKeyboardSANField(
                text: $editableSAN,
                isEnabled: model.isLiveTypedSANInput && !model.isReplayingLiveMove
                    && scenePhase == .active && !model.isGameInfoPresented && !model.isPausePresented,
                restrictsInputToKeypad: model.isKeypadVisible,
                onSubmit: submitEditableSAN
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 10)
            .background(.background, in: RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(answerBorderColor, lineWidth: 1)
            }
        } else {
            staticSANAnswer
        }
        #else
        if shouldUseEditableTextField {
            // Keep this field focused across keypad toggles. Refocusing it
            // selects the entire answer in AppKit and discards the caret.
            TextField("SAN answer", text: nativeSANBinding)
                .font(.system(.body, design: .monospaced, weight: .semibold))
                .textFieldStyle(.roundedBorder)
                .frame(minHeight: 44)
                .focused(isSANFieldFocused)
                .submitLabel(.done)
                .onSubmit(submitEditableSAN)
                .autocorrectionDisabled()
                .onKeyPress(phases: [.down, .repeat], action: filterKeypadKeyboardPress)
                .accessibilityLabel("SAN answer")
                .accessibilityValue(SANAccessibility.notation(editableSAN))
                .accessibilityIdentifier("san-answer")
        } else {
            staticSANAnswer
        }
        #endif
    }

    private var staticSANAnswer: some View {
        Text(displayedSANAnswer.isEmpty ? "SAN answer" : displayedSANAnswer)
            .font(.system(.body, design: .monospaced, weight: .semibold))
            .foregroundStyle(staticSANAnswerStyle)
            .lineLimit(1)
            // This single-line readout also shares the fixed-height recovery
            // row with two controls. Keep complete SAN visible at large sizes.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .minimumScaleFactor(0.75)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .background(.background, in: RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(answerBorderColor, lineWidth: 1)
            }
            .accessibilityLabel("SAN answer")
            .accessibilityValue(SANAccessibility.notation(displayedSANAnswer))
            .accessibilityIdentifier("san-answer")
    }

    private var staticSANAnswerStyle: AnyShapeStyle {
        guard displayedSANAnswer.isEmpty else { return AnyShapeStyle(.primary) }
        return colorScheme == .dark
            ? AnyShapeStyle(.secondary)
            : AnyShapeStyle(FluencyDesign.secondaryActionTint)
    }

    @ViewBuilder
    private var compactResultIcon: some View {
        if let result = compactResultPresentation {
            Button {
                isCompactFeedbackPresented = true
            } label: {
                Image(systemName: result.symbol)
                    .font(.headline)
                    .foregroundStyle(result.tint)
                    .frame(width: 44, height: 44)
                    .background(result.tint.opacity(0.18), in: RoundedRectangle(cornerRadius: 9))
                    .overlay {
                        RoundedRectangle(cornerRadius: 9)
                            .stroke(result.tint.opacity(0.45), lineWidth: 1)
                    }
                    .contentShape(Rectangle())
            }
                .buttonStyle(.plain)
                .accessibilityLabel(result.accessibilityLabel)
                .accessibilityHint("Shows feedback details")
                .accessibilityIdentifier(compactResultAccessibilityIdentifier)
                .help(result.title)
                .popover(isPresented: $isCompactFeedbackPresented) {
                    Label(result.title, systemImage: result.symbol)
                        .font(.headline)
                        .foregroundStyle(result.tint)
                        .padding(16)
                        .accessibilityIdentifier("compact-feedback-detail")
                        #if os(iOS)
                        .presentationCompactAdaptation(.popover)
                        #endif
                }
        }
    }

    @ViewBuilder
    private var recoveryButtons: some View {
        if model.canReplayLiveMove {
            compactButton(
                symbol: "arrow.counterclockwise",
                identifier: "replay-move",
                accessibilityTitle: "Replay Move",
                action: model.replayLiveMove
            )
            .disabled(model.isReplayingLiveMove)
        }

        if model.canRevealLiveAnswer {
            compactButton(
                symbol: "eye",
                identifier: "show-answer",
                accessibilityTitle: model.liveRevealActionTitle,
                action: model.revealLiveAnswer
            )
            .disabled(model.isReplayingLiveMove)
        }
    }

    private func compactButton(
        symbol: String,
        identifier: String,
        accessibilityTitle: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.caption.weight(.semibold))
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(accessibleSecondaryTint)
                .frame(width: 44, height: 44)
                .background(accessibleSecondaryTint.opacity(0.12), in: RoundedRectangle(cornerRadius: 9))
                .overlay {
                    RoundedRectangle(cornerRadius: 9)
                        .stroke(accessibleSecondaryTint.opacity(0.5), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityTitle)
        .accessibilityIdentifier(identifier)
        .help(accessibilityTitle)
    }

    @ViewBuilder
    private var responseDeck: some View {
        switch kind {
        case .typedSAN:
            typedSANDeck
        case .multipleChoice:
            multipleChoiceDeck
        case .boardMove:
            boardMoveDeck
        }
    }

    @ViewBuilder
    private var typedSANDeck: some View {
        if shouldShowAppKeypad {
            FixedSANResponseKeypad(
                onAppend: model.appendSAN,
                onDelete: model.deleteSANCharacter,
                onClear: model.clearSAN,
                primaryTitle: keypadPrimary.title,
                primarySystemImage: keypadPrimary.symbol,
                areEditingKeysDisabled: keypadPrimary.disablesEditing,
                isPrimaryDisabled: keypadPrimary.isDisabled,
                primaryTint: keypadPrimary.tint,
                onPrimaryAction: keypadPrimary.action ?? model.previewSubmit,
                layout: keypadLayout
            )
        } else {
            Group {
                if keypadPrimary.isContinuation {
                    hardwarePrimaryButton(identifier: "training-primary-action")
                } else {
                    VStack(spacing: 12) {
                        Spacer(minLength: 0)
                        if let result = compactResultPresentation {
                            Label(result.title, systemImage: result.symbol)
                                .font(.headline)
                                .foregroundStyle(result.tint)
                                .accessibilityLabel(result.accessibilityLabel)
                                .accessibilityIdentifier("keyboard-entry-hint")
                        } else if compactResultPresentation == nil {
                            VStack(spacing: 8) {
                                Image(systemName: "keyboard")
                                    .font(.title)
                                    .foregroundStyle(.tint)
                                Text("Type SAN")
                                    .font(.headline)
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("keyboard-entry-hint")
                        }
                        Spacer(minLength: 0)
                        if keypadPrimary.action != nil {
                            hardwarePrimaryButton(identifier: "check-answer")
                        }
                    }
                    .padding(12)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.background.opacity(0.55), in: RoundedRectangle(cornerRadius: 10))
        }
    }

    private func hardwarePrimaryButton(identifier: String) -> some View {
        Button(action: keypadPrimary.action ?? {}) {
            if dynamicTypeSize.isAccessibilitySize {
                Image(systemName: keypadPrimary.symbol)
                    .font(.headline.weight(.semibold))
            } else {
                Label(keypadPrimary.title, systemImage: keypadPrimary.symbol)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
        }
        .fluencyProminentButtonStyle()
        .tint(keypadPrimary.tint)
        .controlSize(.large)
        .frame(maxWidth: .infinity, minHeight: 44)
        .disabled(keypadPrimary.isDisabled)
        .accessibilityLabel(keypadPrimary.title)
        .accessibilityIdentifier(identifier)
    }

    @ViewBuilder
    private var multipleChoiceDeck: some View {
        if isManualContinuation {
            manualContinuationButton
        } else {
            FixedMultipleChoiceDeck(
                model: model,
                choices: presentation.choices,
                isDisabled: !isChoiceInputEnabled
            )
        }
    }

    @ViewBuilder
    private var boardMoveDeck: some View {
        if isManualContinuation {
            manualContinuationButton
        } else if !model.isLiveTrainingSession, model.trainingState == .orientation {
            Button("Show My Move", systemImage: "arrow.right", action: model.continueFixture)
                .fluencyProminentButtonStyle()
                .controlSize(.large)
                .accessibilityIdentifier("training-primary-action")
        } else if !model.isLiveTrainingSession,
                  model.trainingState == .wrongMove || model.trainingState == .illegalMove {
            Button("Try Again", systemImage: "arrow.clockwise", action: model.retryFixture)
                .fluencyProminentButtonStyle()
                .controlSize(.large)
                .accessibilityIdentifier("training-primary-action")
        } else if model.isLiveBoardInputEnabled || isFixtureBoardInput {
            HStack(spacing: 8) {
                Image(systemName: "hand.tap")
                HStack(spacing: 0) {
                    Text("Move the piece to ")
                    Text(boardPromptText)
                        .fontDesign(.monospaced)
                        .fontWeight(.bold)
                        .foregroundStyle(.tint)
                }
            }
            .font(boardMoveInstructionFont)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                SANAccessibility.phrase(
                    prefix: "Move the piece to ",
                    san: boardPromptText
                )
            )
            .accessibilityFocused($isBoardMoveInstructionFocused)
            .accessibilityIdentifier("board-move-instruction")
        } else if isResolvedExercise {
            Color.clear
        } else {
            Color.clear
        }
    }

    private var manualContinuationButton: some View {
        Button(action: model.continueFixture) {
            Label(
                manualContinuationTitle,
                systemImage: "arrow.right"
            )
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.tint, in: RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(model.isReplayingLiveMove)
        .opacity(model.isReplayingLiveMove ? 0.55 : 1)
        .accessibilityIdentifier("training-primary-action")
    }

    private var shouldShowAppKeypad: Bool {
        if model.isLiveTrainingSession {
            return model.isKeypadVisible
        }
        return model.isKeypadVisible
            || model.trainingState == .keypadWhiteMiddlegame
            || model.trainingState == .keypadBlackMiddlegame
    }

    private var accessibleSecondaryTint: Color {
        colorScheme == .dark ? FluencyDesign.accent : FluencyDesign.prominentActionTint
    }

    private var shouldUseEditableTextField: Bool {
        #if os(macOS)
        guard !model.isReplayingLiveMove else { return false }
        if model.isLiveTrainingSession {
            return model.isLiveTypedSANInput
        }
        return model.trainingState == .typedWhiteOpening
            || model.trainingState == .correction
        #else
        return false
        #endif
    }

    #if os(iOS)
    private var shouldUseExternalKeyboardField: Bool {
        model.isLiveTypedSANInput
            && model.liveInputState.isPhysicalKeyboardConnected
            && !model.isReplayingLiveMove
    }
    #endif

    private var isChoiceInputEnabled: Bool {
        model.isLiveTrainingSession
            ? model.isLiveMultipleChoiceInput && !model.isReplayingLiveMove
            : model.trainingState == .choiceWhiteEndgame || model.trainingState == .incorrect
    }

    private var isFixtureBoardInput: Bool {
        model.trainingState == .sanBoardWhiteOpening
            || model.trainingState == .sanBoardBlackEndgame
    }

    private var boardMoveAccessibilityFocusIdentity: String? {
        guard usesVoiceOver,
              model.isLiveBoardInputEnabled || isFixtureBoardInput
        else { return nil }

        if model.isLiveTrainingSession {
            return model.liveEngine?.currentExercise?.id
        }
        return "fixture:\(model.trainingState):\(presentation.exerciseNumber):\(presentation.activeSAN ?? presentation.prompt)"
    }

    private var isResolvedExercise: Bool {
        model.isLiveCompletedExercise
            || (!model.isLiveTrainingSession && model.trainingState == .correct)
    }

    private var manualContinuationTitle: String {
        if model.isLiveTrainingSession {
            return model.liveRevealedContinuationTitle
        }
        return model.trainingState == .exerciseComplete ? "View Summary" : "Continue"
    }

    private var isManualContinuation: Bool {
        if model.isLiveTrainingSession {
            return model.isLiveCompletedExercise && model.liveExerciseAnswerWasRevealed
        }
        return model.trainingState == .correct || model.trainingState == .exerciseComplete
    }

    private var boardPromptText: String {
        if model.isLiveTrainingSession,
           model.isLiveAutomaticPresentation {
            return automaticStatusTitle
        }
        return presentation.activeSAN ?? presentation.prompt
    }

    private var boardPromptAccessibilityLabel: Text {
        guard let san = presentation.activeSAN,
              model.isLiveBoardInputEnabled || isFixtureBoardInput
        else {
            return SANAccessibility.text(
                markingSANIn: presentation.promptAccessibilityLabel
            )
        }
        return SANAccessibility.phrase(prefix: "Play the notation ", san: san)
    }

    private var boardMoveInstructionFont: Font {
        #if os(macOS)
        .title3.weight(.semibold)
        #else
        .headline.weight(.semibold)
        #endif
    }

    private var automaticStatusTitle: String {
        model.isLiveTrainingSession ? model.liveAutomaticStatus.title : presentation.directionLabel
    }

    private var isAutomaticPresentation: Bool {
        model.isLiveTrainingSession
            ? model.isLiveAutomaticPresentation
            : model.trainingState == .opponentMoving
    }

    private var answerBorderColor: Color {
        if presentation.feedbackKind == .correction || presentation.feedbackKind == .incorrect {
            return .orange
        }
        return Color.secondary.opacity(0.45)
    }

    private var displayedSANAnswer: String {
        model.liveRevealedSAN ?? model.sanEntry
    }

    private var compactResultPresentation: CompactTrainingResult? {
        if !model.isLiveTrainingSession, presentation.feedbackKind == .complete {
            let title = presentation.feedbackTitle ?? "Practice complete"
            return CompactTrainingResult(
                title: title,
                symbol: "checkmark.seal.fill",
                tint: .green,
                accessibilityLabel: Text(title)
            )
        }

        if isResolvedExercise {
            if let revealedSAN = model.liveRevealedSAN {
                let revealedSubject = model.liveRevealActionTitle == "Show Move"
                    ? "Move"
                    : "Answer"
                return CompactTrainingResult(
                    title: "\(revealedSubject): \(revealedSAN)",
                    symbol: "eye.circle.fill",
                    tint: .accentColor,
                    accessibilityLabel: SANAccessibility.phrase(
                        prefix: "\(revealedSubject) shown, ",
                        san: revealedSAN
                    )
                )
            }
            return CompactTrainingResult(
                title: "Correct",
                symbol: "checkmark.circle.fill",
                tint: .green,
                accessibilityLabel: Text("Correct")
            )
        }

        guard let title = presentation.feedbackTitle else { return nil }
        let detail = presentation.feedbackMessage.map { " — \($0)" } ?? ""
        let isError = presentation.feedbackKind == .illegalMove
        let isSuccess = presentation.feedbackKind == .success || presentation.feedbackKind == .complete
        return CompactTrainingResult(
            title: title + detail,
            symbol: isError
                ? "exclamationmark.octagon.fill"
                : (isSuccess ? "checkmark.circle.fill" : "xmark.circle.fill"),
            tint: isError ? .red : (isSuccess ? .green : .orange),
            accessibilityLabel: SANAccessibility.text(
                markingSANIn: title + detail
            )
        )
    }

    private var compactResultAccessibilityIdentifier: String {
        !model.isLiveTrainingSession && presentation.feedbackKind == .complete
            ? "training-status"
            : "training-feedback"
    }

    private var isRevealedResult: Bool {
        model.isLiveTrainingSession && model.liveExerciseAnswerWasRevealed
    }

    private var keypadPrimary: FixedKeypadPrimaryPresentation {
        if isManualContinuation {
            return FixedKeypadPrimaryPresentation(
                title: manualContinuationTitle,
                symbol: "arrow.right",
                tint: .accentColor,
                disablesEditing: true,
                isDisabled: model.isReplayingLiveMove,
                isContinuation: true,
                action: model.continueFixture
            )
        }
        if isResolvedExercise {
            return FixedKeypadPrimaryPresentation(
                title: "Check Answer",
                symbol: "checkmark",
                tint: .accentColor,
                disablesEditing: true,
                isDisabled: true,
                isContinuation: false,
                action: nil
            )
        }

        let enabled = model.isLiveTrainingSession
            ? model.isLiveTypedSANInput && !model.isReplayingLiveMove
            : model.trainingState == .typedWhiteOpening
                || model.trainingState == .keypadWhiteMiddlegame
                || model.trainingState == .keypadBlackMiddlegame
                || model.trainingState == .correction
        return FixedKeypadPrimaryPresentation(
            title: "Check Answer",
            symbol: "checkmark",
            tint: .accentColor,
            disablesEditing: !enabled,
            isDisabled: !enabled,
            isContinuation: false,
            action: model.previewSubmit
        )
    }

    private func showAppKeypad() {
        model.showKeypad()
    }

    private func hideAppKeypad() {
        model.hideKeypad()
    }

    private func synchronizeSANFocus() {
        #if os(macOS)
        isSANFieldFocused.wrappedValue = false
        guard canFocusNativeSANField else { return }
        Task { @MainActor in
            await Task.yield()
            guard canFocusNativeSANField else { return }
            isSANFieldFocused.wrappedValue = true
        }
        #endif
    }

    private var canFocusNativeSANField: Bool {
        model.isLiveTypedSANInput && shouldUseEditableTextField
            && scenePhase == .active && !model.isGameInfoPresented && !model.isPausePresented
    }

    private func synchronizeEditableSAN() {
        guard editableSAN != model.sanEntry else { return }
        editableSAN = model.sanEntry
    }

    private var nativeSANBinding: Binding<String> {
        Binding(
            get: { editableSAN },
            set: { value in
                guard !model.isKeypadVisible
                        || SANKeypadToken.acceptsPhysicalKeyboardEdit(from: editableSAN, to: value)
                else { return }
                editableSAN = value
            }
        )
    }

    private func submitEditableSAN() {
        model.replaceSANEntry(editableSAN)
        model.previewSubmit()
    }

    /// Native editing still owns selection, deletion, and Return. Consume only
    /// unsupported ordinary typing while the app keypad is shown.
    private func filterKeypadKeyboardPress(_ press: KeyPress) -> KeyPress.Result {
        guard model.isKeypadVisible else { return .ignored }
        if press.modifiers.contains(.command)
            || press.modifiers.contains(.control)
            || press.modifiers.contains(.option) {
            return .ignored
        }

        switch press.key {
        case .return, .delete, .escape, .tab:
            return .ignored
        default:
            break
        }

        guard !press.characters.isEmpty,
              press.characters.unicodeScalars.allSatisfy({
                  $0.value >= 0x20 && $0.value != 0x7F
              })
        else { return .ignored }
        return SANKeypadToken.acceptsPhysicalKeyboardText(press.characters) ? .ignored : .handled
    }
}

private struct FixedMultipleChoiceDeck: View {
    @Bindable var model: FluencyAppModel
    let choices: [String]
    let isDisabled: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var columns: [GridItem] {
        let column = GridItem(.flexible(), spacing: 4)
        return dynamicTypeSize.isAccessibilitySize ? [column] : [column, column]
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 6) {
            ForEach(Array(displayedChoices.enumerated()), id: \.offset) { index, choice in
                if let choice {
                    Button {
                        model.selectFixtureChoice(choice)
                    } label: {
                        ZStack {
                            Text(choice)
                                .font(.system(.body, design: .monospaced, weight: .semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                                .frame(maxWidth: .infinity)
                            if model.selectedChoice == choice {
                                HStack {
                                    Spacer(minLength: 0)
                                    Image(systemName: isCorrect(choice)
                                        ? "checkmark.circle.fill"
                                        : "xmark.circle.fill")
                                }
                            }
                        }
                        .foregroundStyle(choiceColor(choice))
                        .frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44)
                        .background(
                            choiceColor(choice).opacity(
                                model.selectedChoice == choice ? 0.20 : 0.10
                            ),
                            in: RoundedRectangle(cornerRadius: 9)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: 9)
                                .stroke(choiceColor(choice).opacity(0.45), lineWidth: 1)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44)
                    .disabled(isDisabled)
                    .opacity(isDisabled ? 0.55 : 1)
                    .accessibilityLabel(SANAccessibility.notation(choice))
                    .accessibilityIdentifier("choice-\(choice)")
                    .accessibilityAddTraits(model.selectedChoice == choice ? .isSelected : [])
                } else {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(.quaternary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .accessibilityHidden(true)
                        .accessibilityIdentifier("choice-placeholder-\(index)")
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .accessibilityIdentifier("multiple-choice-answers")
    }

    private var displayedChoices: [String?] {
        if choices.isEmpty { return Array(repeating: nil, count: 4) }
        return choices.map(Optional.some)
    }

    private func isCorrect(_ choice: String) -> Bool {
        if model.isLiveTrainingSession {
            return choice == model.liveChoiceSet?.canonicalSAN
        }
        return choice == "g8=Q+"
    }

    private func choiceColor(_ choice: String) -> Color {
        guard model.selectedChoice == choice else { return .accentColor }
        return isCorrect(choice) ? .green : .orange
    }
}

private struct CompactTrainingResult {
    let title: String
    let symbol: String
    let tint: Color
    let accessibilityLabel: Text
}

private struct FixedKeypadPrimaryPresentation {
    let title: String
    let symbol: String
    let tint: Color
    let disablesEditing: Bool
    let isDisabled: Bool
    let isContinuation: Bool
    let action: (() -> Void)?
}
