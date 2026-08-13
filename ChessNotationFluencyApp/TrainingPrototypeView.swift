import ChessCore
import ChessUI
import SwiftUI

struct TrainingPrototypeView: View {
    @Bindable var model: FluencyPrototypeModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.designPreviewReduceMotion) private var previewReduceMotion
    @FocusState private var isSANFieldFocused: Bool

    @State private var boardModel = ChessBoardModel(
        fen: initialFEN,
        perspective: .white,
        boardTheme: .blueStudy,
        pieceSet: .sashiteMerida,
        interactionMode: .readOnly,
        showsLegalMoveHighlights: false,
        moveAnimationDuration: 0,
        showsLastMoveHighlight: false
    )

    private var fixture: TrainingDesignFixture {
        TrainingDesignFixture.fixture(
            for: model.trainingState,
            feedbackContext: model.trainingFeedbackContext,
            boardAttemptContext: model.trainingBoardAttemptContext
        )
    }

    private var isBoardInput: Bool {
        model.trainingState == .sanBoardWhiteOpening
            || model.trainingState == .sanBoardBlackEndgame
    }

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                if usesSideBySideLayout(in: proxy.size) {
                    sideBySideLayout(size: proxy.size)
                } else {
                    stackedLayout(size: proxy.size)
                }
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
            GameInfoPreviewView()
        }
        .onAppear(perform: configureBoard)
        .onChange(of: model.trainingState) { _, _ in configureBoard() }
        .onChange(of: model.trainingFeedbackContext) { _, _ in configureBoard() }
        .onChange(of: model.trainingBoardAttemptContext) { _, _ in configureBoard() }
        .onChange(of: model.perspective) { _, _ in configureBoard() }
    }

    @ToolbarContentBuilder
    private var trainingToolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Pause", systemImage: "pause.fill") { model.pause() }
                .accessibilityIdentifier("pause-practice")
        }

        ToolbarItem(placement: .principal) {
            VStack(spacing: 1) {
                Text("Move \(fixture.exerciseNumber) of \(fixture.exerciseCount)")
                    .font(.headline)
                Text("\(fixture.phase.rawValue) · \(fixture.perspective.rawValue)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }

        ToolbarItem(placement: .primaryAction) {
            Button("Game Info", systemImage: "info.circle") {
                model.isGameInfoPresented = true
            }
        }

        ToolbarItem(placement: .automatic) {
            FixtureBadge(action: model.showDesignBrowser)
        }
    }

    private func usesSideBySideLayout(in size: CGSize) -> Bool {
        #if os(macOS)
        true
        #else
        horizontalSizeClass == .regular || (size.width >= 560 && size.width > size.height)
        #endif
    }

    private func stackedLayout(size: CGSize) -> some View {
        let horizontalPadding: CGFloat = 12
        let availableWidth = max(0, size.width - horizontalPadding * 2)
        let desiredPanelHeight: CGFloat = dynamicTypeSize.isAccessibilitySize ? 430 : 390
        let availableBoardHeight = max(150, size.height - desiredPanelHeight - 10)
        let boardSide = min(availableWidth, availableBoardHeight, 430)
        let panelHeight = max(0, size.height - boardSide - 10)

        return VStack(spacing: 10) {
            trainingBoard(side: boardSide)
            ExercisePanel(model: model, fixture: fixture, isCompact: true, isSANFieldFocused: $isSANFieldFocused)
                .frame(maxWidth: 600, maxHeight: panelHeight)
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func sideBySideLayout(size: CGSize) -> some View {
        let padding: CGFloat = size.width < 900 ? 12 : 22
        let spacing: CGFloat = size.width < 900 ? 12 : 24
        let panelWidth = min(500, max(320, size.width * 0.43))
        let boardWidth = max(180, size.width - panelWidth - spacing - padding * 2)
        let boardHeight = max(180, size.height - padding * 2)
        let boardSide = min(boardWidth, boardHeight, 680)

        return HStack(spacing: spacing) {
            trainingBoard(side: boardSide)
            ExercisePanel(model: model, fixture: fixture, isCompact: size.height < 640, isSANFieldFocused: $isSANFieldFocused)
                .frame(width: panelWidth)
                .frame(maxHeight: .infinity)
        }
        .padding(padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func trainingBoard(side: CGFloat) -> some View {
        ChessBoardView(model: boardModel)
            .onMove { attempt in
                model.previewBoardAttempt(isLegal: attempt.isLegal)
            }
            .frame(width: side, height: side)
            .accessibilityElement(children: isBoardInput ? .contain : .ignore)
            .accessibilityLabel(fixture.boardAccessibilityLabel)
            .accessibilityIdentifier("training-board")
    }

    private func configureBoard() {
        _ = boardModel.setFEN(fixture.fen)
        boardModel.perspective = fixture.perspective == .white ? .white : .black
        boardModel.interactionMode = isBoardInput ? .reportsIllegalAttempts : .readOnly
        boardModel.isWaiting = model.trainingState == .opponentMoving
        boardModel.showsLegalMoveHighlights = isBoardInput
        boardModel.showsLastMoveHighlight = false
        boardModel.moveAnimationDuration = reduceMotion || previewReduceMotion ? 0 : 0.25
    }
}

private struct ExercisePanel: View {
    @Bindable var model: FluencyPrototypeModel
    let fixture: TrainingDesignFixture
    let isCompact: Bool
    let isSANFieldFocused: FocusState<Bool>.Binding

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: isCompact ? 9 : 14) {
                    prompt
                    ScoresheetView(rows: fixture.scoresheetRows, compact: isCompact)
                    responsePresentation

                    if let kind = fixture.feedbackKind,
                       let title = fixture.feedbackTitle,
                       let message = fixture.feedbackMessage {
                        FeedbackBanner(kind: bannerKind(for: kind), title: title, message: message)
                            .accessibilityIdentifier("training-feedback")
                    }

                    Text("Predetermined design fixture — no move sequencing, SAN grading, scoring, or progress recording occurs.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(isCompact ? 12 : 18)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)

            Divider()
            actionFooter
                .padding(isCompact ? 10 : 14)
                .background(.background.secondary)
        }
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: FluencyDesign.largeRadius))
        .overlay {
            RoundedRectangle(cornerRadius: FluencyDesign.largeRadius)
                .stroke(.separator.opacity(0.4), lineWidth: 0.5)
        }
        .clipShape(RoundedRectangle(cornerRadius: FluencyDesign.largeRadius))
        .accessibilityIdentifier("training-panel")
    }

    private var prompt: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(fixture.directionLabel.uppercased())
                    .font(.caption.weight(.semibold))
                    .tracking(0.5)
                    .foregroundStyle(.tint)
                Spacer()
                Text("Untimed")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if model.trainingState == .sanBoardWhiteOpening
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
        .accessibilityLabel(fixture.promptAccessibilityLabel)
        .accessibilityIdentifier("training-prompt")
    }

    @ViewBuilder
    private var responsePresentation: some View {
        switch model.trainingState {
        case .typedWhiteOpening, .keypadWhiteMiddlegame, .keypadBlackMiddlegame, .correction:
            sanEntryPresentation
        case .choiceWhiteEndgame, .incorrect:
            MultipleChoiceView(model: model, choices: fixture.choices)
        case .correct:
            if model.trainingFeedbackContext == .endgameChoice {
                MultipleChoiceView(model: model, choices: fixture.choices)
            } else if model.trainingFeedbackContext == .whiteOpeningBoard
                        || model.trainingFeedbackContext == .blackEndgameBoard {
                StatusPresentation(
                    symbol: "checkmark.circle.fill",
                    title: "Accepted move",
                    detail: "Fixture-only success preview. Matching the move to the SAN prompt begins in Phase 4."
                )
            } else {
                Label {
                    Text(model.sanEntry)
                        .font(.system(.title3, design: .monospaced, weight: .semibold))
                } icon: {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .padding(.horizontal, 12)
                .background(.green.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))
                .accessibilityLabel("Correct SAN, \(model.sanEntry)")
                .accessibilityIdentifier("san-answer")
            }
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

    private var sanEntryPresentation: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                TextField("Your SAN answer", text: $model.sanEntry)
                    .font(.system(.title3, design: .monospaced, weight: .semibold))
                    .textFieldStyle(.roundedBorder)
                    .focused(isSANFieldFocused)
                    .submitLabel(.done)
                    .onSubmit(model.previewSubmit)
                    .accessibilityIdentifier("san-answer")

                if !model.isKeypadVisible {
                    Button("Show Keypad", systemImage: "keyboard") {
                        model.isKeypadVisible = true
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
                SANKeypadView(model: model)
            }
        }
    }

    @ViewBuilder
    private var actionFooter: some View {
        switch model.trainingState {
        case .typedWhiteOpening, .keypadWhiteMiddlegame, .keypadBlackMiddlegame, .correction:
            Button {
                model.previewSubmit()
            } label: {
                Label(model.trainingState == .correction ? "Check Correction" : "Check Answer", systemImage: "checkmark")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityIdentifier("check-answer")
        case .choiceWhiteEndgame:
            Text("Choose one answer above")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
        case .correct:
            primaryFooterButton("Continue", symbol: "arrow.right", action: model.continueFixture)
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

    private func primaryFooterButton(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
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

    var body: some View {
        ScrollView(.horizontal) {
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
                }
            }
            .font(.system(compact ? .caption : .subheadline, design: .monospaced))
            .padding(7)
        }
        .scrollIndicators(.hidden)
        .background(.background, in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Cumulative scoresheet")
        .accessibilityValue(accessibilityValue)
        .accessibilityIdentifier("training-scoresheet")
    }

    private var accessibilityValue: String {
        rows.map { row in
            let white = spokenMove(row.whiteSAN, isActive: row.activeSide == .white)
            let black = spokenMove(row.blackSAN, isActive: row.activeSide == .black)
            return "Move \(row.moveNumber). White, \(white). Black, \(black)."
        }
        .joined(separator: " ")
    }

    private func spokenMove(_ san: String?, isActive: Bool) -> String {
        if let san { return san }
        return isActive ? "answer active" : "not yet played"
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
            .accessibilityLabel("\(side), \(san ?? (isActive ? "answer active" : "not yet played"))")
    }
}

private struct MultipleChoiceView: View {
    @Bindable var model: FluencyPrototypeModel
    let choices: [String]

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(choices, id: \.self) { choice in
                Button {
                    model.selectFixtureChoice(choice)
                } label: {
                    HStack {
                        Text(choice)
                            .font(.system(.body, design: .monospaced, weight: .semibold))
                        Spacer(minLength: 4)
                        if model.selectedChoice == choice {
                            Image(systemName: choice == "g8=Q+" ? "checkmark.circle.fill" : "xmark.circle.fill")
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .padding(.horizontal, 10)
                }
                .buttonStyle(.bordered)
                .tint(model.selectedChoice == choice ? (choice == "g8=Q+" ? .green : .orange) : .accentColor)
                .accessibilityIdentifier("choice-\(choice)")
                .accessibilityAddTraits(model.selectedChoice == choice ? .isSelected : [])
            }
        }
        .accessibilityIdentifier("multiple-choice-answers")
    }
}

private struct SANKeypadView: View {
    @Bindable var model: FluencyPrototypeModel

    private let keys = [
        "K", "Q", "R", "B", "N", "x", "+", "#",
        "a", "b", "c", "d", "e", "f", "g", "h",
        "1", "2", "3", "4", "5", "6", "7", "8",
        "O-O", "O-O-O", "=Q", "=R", "=B", "=N",
    ]

    private let columns = [GridItem(.adaptive(minimum: 44, maximum: 74), spacing: 5)]

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text("SAN keypad")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("san-keypad-title")
                Spacer()
                Button("Hide Keypad", systemImage: "keyboard.chevron.compact.down") {
                    model.isKeypadVisible = false
                }
                .font(.caption)
                .buttonStyle(.plain)
                .frame(minHeight: 44)
                .accessibilityIdentifier("hide-san-keypad")
            }

            LazyVGrid(columns: columns, spacing: 5) {
                ForEach(keys, id: \.self) { key in
                    Button(key) { model.appendSAN(key) }
                        .buttonStyle(.bordered)
                        .font(.system(.body, design: .monospaced, weight: .medium))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .accessibilityLabel(accessibilityLabel(for: key))
                        .accessibilityHint("Inserts \(key) into the notation answer")
                }

                Button("Delete", systemImage: "delete.left") { model.deleteSANCharacter() }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.bordered)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .accessibilityLabel("Delete last character")
                Button("Clear") { model.clearSAN() }
                    .buttonStyle(.bordered)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .accessibilityLabel("Clear notation answer")
            }
        }
        .accessibilityIdentifier("san-keypad")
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
        NavigationStack {
            GeometryReader { proxy in
                ScrollView {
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

                        VStack(spacing: 10) {
                            Button("Resume Practice") { model.resume() }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.large)
                                .frame(maxWidth: 340)
                                .accessibilityIdentifier("resume-practice")

                            Button("End Practice") { model.endPractice() }
                                .buttonStyle(.bordered)
                                .controlSize(.large)
                                .frame(maxWidth: 340)
                                .accessibilityIdentifier("end-practice")
                        }
                    }
                    .frame(maxWidth: 500)
                    .padding(28)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        #if os(macOS)
        .frame(minWidth: 380, minHeight: 420)
        #else
        .presentationDetents([.medium, .large])
        #endif
        .accessibilityIdentifier("pause-root")
    }
}
