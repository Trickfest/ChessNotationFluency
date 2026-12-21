import Accessibility
import ChessCore
import ChessNotationFluencyCore
import ChessUI
import SwiftUI

struct ScoresheetScreen: View {
    let model: PlayController
    let game: GameSheet
    let onSaveToLibrary: (String) async throws -> String

    @Environment(\.dynamicTypeSize) private var typeSize
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @AccessibilityFocusState private var turnFocused: Bool
    @State private var showOptions = false
    @State private var options = GameSettings()
    @State private var copying = false
    @State private var chosenRow: Int?
    @State private var savedMoveJump = 0

    private var recording: Bool { game.mode == .record }
    private var compactResult: Bool {
        #if os(iOS)
        recording && game.finished && horizontalSizeClass == .compact
        #else
        false
        #endif
    }
    private var boardEntry: Binding<Bool> {
        Binding(get: { game.settings.boardEntry == true }, set: { enabled in
            guard enabled != (game.settings.boardEntry == true) else { return }
            var settings = game.settings
            settings.boardEntry = enabled
            model.submit(.settings(settings))
        })
    }
    private var locked: Bool { model.busy || copying }

    var body: some View {
        Group {
            if let editor = model.editor {
                RecordingEditorView(model: model, editor: editor)
            } else if let ply = model.reviewPly {
                PositionReview(model: model, game: game, ply: ply)
            } else {
                GeometryReader { pane in
                    let layout = ScoresheetLayout(pane.size, typeSize: typeSize)
                    ScrollView {
                        scoresheet(layout)
                            .frame(minHeight: layout.height)
                            .padding(.vertical, layout.inset)
                            .frame(maxWidth: .infinity)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
            }
        }
        .disabled(locked)
        .toolbar {
            if model.reviewPly == nil {
                ToolbarItem(placement: .cancellationAction) {
                    if game.finished {
                        Button("Done", action: model.leave)
                            .disabled(locked)
                            .accessibilityIdentifier("game-done")
                    } else {
                        Button("Pause", systemImage: "pause.fill", action: model.leave)
                            .disabled(locked)
                            .help("Pause and show game actions")
                            .accessibilityHint("Saves the game and shows options to resume, exit, start over or abandon it.")
                            .accessibilityIdentifier("game-pause")
                    }
                }
                if compactResult {
                    ToolbarItemGroup(placement: .primaryAction) {
                        Button("Verify Position", systemImage: "square.grid.3x3") { model.review(game.ply) }
                            .accessibilityIdentifier("game-verify")
                            .disabled(locked)
                        Menu("More", systemImage: "ellipsis.circle") {
                            if game.declared != nil {
                                Button("Correct Result…") { model.submit(.reopen) }
                                    .accessibilityIdentifier("game-reopen")
                            }
                            Button("Undo Last Move…", systemImage: "arrow.uturn.backward") { model.submit(.undo) }
                                .disabled(game.ply == 0)
                                .accessibilityIdentifier("game-undo")
                        }
                        .disabled(locked)
                        .accessibilityIdentifier("game-result-more")
                    }
                } else if !game.finished {
                    ToolbarItemGroup(placement: .primaryAction) {
                        Button("Game Options", systemImage: "slider.horizontal.3") {
                            options = game.settings
                            showOptions = true
                        }
                        .accessibilityIdentifier("game-options")
                        .disabled(locked)
                        finishMenu.disabled(locked)
                    }
                }
            }
        }
        .sheet(isPresented: $showOptions) { optionsSheet }
        .onChange(of: game.finished) { _, finished in
            if finished { showOptions = false }
        }
        .onChange(of: model.input.answer) { _, _ in model.clearEntryError() }
        .onChange(of: model.savedCorrection) { _, value in
            if value != nil { chosenRow = nil }
        }
        .onChange(of: model.editor == nil) { _, closed in
            if closed && model.reviewPly == nil { chosenRow = nil }
        }
        .onChange(of: model.annotationUndo?.revision) { _, revision in
            if voiceOver, revision != nil { AccessibilityNotification.Announcement("Annotation saved").post() }
        }
        .onChange(of: model.error) { _, message in
            if voiceOver, let message, !model.failedSave { AccessibilityNotification.Announcement(message).post() }
        }
        .onChange(of: game.ply) { oldPly, newPly in
            chosenRow = nil
            // Spoken replies already go through VoiceOver when it is enabled.
            guard voiceOver, model.reviewPly == nil, newPly > oldPly,
                  let move = game.line.moveRecords.last else { return }
            if recording {
                AccessibilityNotification.Announcement(game.resultLabel).post()
            } else if move.side != game.mode.human, !game.settings.speech {
                let phrase = SANAccessibility.attributedPhrase(
                    prefix: "Otter played ", san: move.san, suffix: ". \(game.resultLabel)"
                )
                AccessibilityNotification.Announcement(phrase).post()
            }
        }
    }

    @ViewBuilder private func scoresheet(_ layout: ScoresheetLayout) -> some View {
        if layout.columns {
            HStack(spacing: layout.gap) {
                VStack(spacing: 10) {
                    moves(height: columnListHeight(layout))
                    if !compactResult { actions }
                    if layout.short { context() }
                }
                .frame(width: layout.movesWidth)

                VStack(spacing: 12) {
                    if !layout.short { context() }
                    response(layout)
                }
                .frame(width: layout.entryWidth)
            }
        } else {
            // In short panes, tighten the gaps around the compact keypad and
            // Live score rather than shrinking the controls or the move row.
            let spacing: CGFloat = layout.keypad == .compact ? 4 : 12
            let compact = recording && !game.finished && layout.height < 660 && typeSize <= .large
            ScoresheetStack(viewportHeight: layout.height, spacing: spacing,
                            measuresRecording: recording && game.ply > 0) {
                moves()
                VStack(spacing: spacing) {
                    if compact {
                        HStack(spacing: 4) {
                            turnLabel
                            Spacer(minLength: 0)
                            compactActions
                        }
                        entryPicker
                    } else {
                        if !compactResult { actions }
                        context(spacing: spacing)
                    }
                    response(layout)
                }
            }
            .frame(width: layout.entryWidth)
        }
    }

    private var compactActions: some View {
        HStack(spacing: 0) {
            Button("Verify Position", systemImage: "square.grid.3x3") { model.review(game.ply) }
                .accessibilityIdentifier("game-verify")
            Button("Undo", systemImage: "arrow.uturn.backward") { model.submit(.undo) }
                .disabled(game.ply == 0).accessibilityIdentifier("game-undo")
            Button("Redo", systemImage: "arrow.uturn.forward") { model.submit(.redo) }
                .disabled(game.forward.isEmpty).accessibilityIdentifier("game-redo")
            if game.settings.boardEntry == true { FlipBoardButton(model: model, game: game) }
        }
        .labelStyle(.iconOnly)
        .buttonStyle(RecorderIconStyle())
    }

    /// In short two-column panes the move list shares its column with
    /// the reply or score. Reserve that space before it arrives.
    private func columnListHeight(_ layout: ScoresheetLayout) -> CGFloat {
        let contextHeight: CGFloat
        if recording {
            contextHeight = game.finished ? 0 : 60
        } else {
            contextHeight = game.finished || game.settings.score == .off ? 86 : 146
        }
        let extra = layout.short ? contextHeight + 42 : 0
        return min(660, max(100, layout.height - 56 - extra))
    }

    @ViewBuilder private func context(spacing: CGFloat = 12) -> some View {
        if !recording {
            OtterMovePanel(model: model, game: game, spacing: spacing)
        }
        if !game.finished {
            let showFlip = recording && game.settings.boardEntry == true
            HStack(spacing: 8) {
                turnLabel
                Spacer(minLength: 0)
                if showFlip && !typeSize.isAccessibilitySize { flipButton }
            }
            if showFlip && typeSize.isAccessibilitySize { flipButton }
            if recording { entryPicker }
        }
    }

    private var turnLabel: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(game.turn == .white ? Color.white : Color.black)
                .overlay { Circle().stroke(Color.secondary, lineWidth: 1) }
                .frame(width: 14, height: 14)
                .accessibilityHidden(true)
            Text(game.resultLabel)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .accessibilityLabel(game.resultLabel)
                .accessibilityHint(game.mode.human.map { "You play \($0.displayName)" } ?? "")
                .accessibilityIdentifier("game-turn")
                .accessibilityFocused($turnFocused)
                .task {
                    // Only on entry/return from review. Don't steal focus
                    // from the keypad or talk over a new spoken reply.
                    guard voiceOver else { return }
                    await Task.yield()
                    if !Task.isCancelled && model.live { turnFocused = true }
                }
        }
    }

    private var entryPicker: some View {
        Picker("Move entry", selection: boardEntry) {
            Text("Notation").tag(false).accessibilityIdentifier("game-notation")
            Text("Board").tag(true).accessibilityIdentifier("game-board")
        }
        .pickerStyle(.segmented)
    }

    private var flipButton: some View {
        FlipBoardButton(model: model, game: game)
            .buttonStyle(.bordered)
    }

    @ViewBuilder private func response(_ layout: ScoresheetLayout) -> some View {
        if let error = model.error, !model.failedSave {
            FeedbackBanner(kind: .correction, title: "Check the move", message: error)
                .accessibilityIdentifier("game-input-error")
        }
        if game.finished {
            GameResultActions(model: model, game: game, copying: $copying, onSaveToLibrary: onSaveToLibrary,
                              resultActionsInToolbar: compactResult)
        } else if recording && game.settings.boardEntry == true {
            ScoresheetBoard(game: game, ply: game.ply) { move in
                guard model.acceptsInput else { return }
                model.submit(.board(move))
            }
            .frame(width: !layout.columns && game.ply >= 39
                   ? min(layout.boardSide, max(232, layout.height - 350)) : layout.boardSide)
        } else {
            ScoresheetEntry(
                input: Binding(get: { model.input }, set: { model.input = $0 }),
                title: recording ? "Record Move" : "Play Move",
                enabled: model.acceptsInput && !showOptions,
                layout: layout.keypad
            ) {
                model.submit(.san(model.input.answer))
            }
        }
    }

    private func moves(height: CGFloat? = nil) -> some View {
        VStack(spacing: 4) {
            // Leave the SAN keypad and the move columns in place as the
            // name changes. Verify Position shows the full variation.
            if let opening = game.opening {
                HStack(spacing: 6) {
                    Text(opening.name)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Text(opening.eco)
                        .font(.caption.monospaced().weight(.semibold))
                        .foregroundStyle(Color.primary.opacity(0.72))
                        .fixedSize()
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(opening.label)
                .accessibilityIdentifier("game-opening")
                .help(opening.label)
            }
            if recording && game.ply > 0 {
                if let correction = model.savedCorrection {
                    HStack {
                        Text("Saved · \(correction.moveLabel)").font(.subheadline.weight(.medium))
                        Spacer()
                        Button {
                            chosenRow = correction.fullMoveNumber
                            savedMoveJump += 1
                        } label: {
                            Text("View").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        }
                        .accessibilityHint("Show the saved move in the scoresheet")
                        .accessibilityIdentifier("game-view-saved")
                    }
                } else if model.annotationUndo != nil {
                    AnnotationFeedback(model: model)
                } else if model.showReviewHint {
                    Text("Tap a move to review or edit")
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color.primary.opacity(0.72))
                        .accessibilityIdentifier("game-review-hint")
                }
                RecordingMoveList(scores: RecordingRows(game), focusPly: game.ply,
                                  chosenRow: $chosenRow, externalJump: savedMoveJump) { cell in
                    model.review(cell.ply, tappedMove: true)
                }
            } else {
                standardMoves
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, recording ? 4 : 8)
        .frame(maxWidth: .infinity, minHeight: height, maxHeight: height ?? .infinity)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: FluencyDesign.compactRadius))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("game-moves")
    }

    private var standardMoves: some View {
        VStack(spacing: 4) {
            HStack(spacing: 8) {
                Color.clear.frame(width: 32, height: 1)
                Text("White").padding(.leading, 7).frame(maxWidth: .infinity, alignment: .leading)
                Text("Black").padding(.leading, 7).frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color.primary.opacity(0.72))
            .accessibilityHidden(true)
            Divider()

            if game.ply == 0 {
                Text("Starting position")
                    .font(.callout)
                    .foregroundStyle(Color.primary.opacity(0.72))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ChessMoveListView(
                    records: game.line.moveRecords, selectedPly: game.ply, title: nil,
                    layout: .vertical, scrollBehavior: .selectedMove
                ) { move in
                    model.review(move.ply)
                }
            }
        }
        // The shared SAN cells are single-line. Bound their glyphs just like
        // the keypad; the selected move in Review uses the full type size.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private var actions: some View {
        let stacked = typeSize >= .xxLarge
        let layout = stacked ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            Button {
                model.review(game.ply)
            } label: {
                Label("Verify Position", systemImage: "square.grid.3x3")
                    .frame(maxWidth: stacked ? .infinity : nil, minHeight: 32)
            }
            .accessibilityIdentifier("game-verify")

            if !stacked { Spacer(minLength: 0) }

            if recording {
                HStack(spacing: 8) {
                    Button {
                        model.submit(.undo)
                    } label: {
                        Label("Undo", systemImage: "arrow.uturn.backward").frame(minWidth: 24, minHeight: 32)
                    }
                    .disabled(game.ply == 0)
                    .accessibilityIdentifier("game-undo")
                    Button {
                        model.submit(.redo)
                    } label: {
                        Label("Redo", systemImage: "arrow.uturn.forward").frame(minWidth: 24, minHeight: 32)
                    }
                    .disabled(game.forward.isEmpty || game.finished)
                    .accessibilityIdentifier("game-redo")
                }
                .labelStyle(.iconOnly)
            } else if !game.finished {
                Button {
                    model.submit(.takeBack)
                } label: {
                    Label("Take Back", systemImage: "arrow.uturn.backward")
                        .frame(maxWidth: stacked ? .infinity : nil, minHeight: 32)
                }
                .disabled(game.takeBackPly == nil)
                .accessibilityHint("Removes your last move and Otter’s reply")
                .accessibilityIdentifier("game-take-back")
            }
        }
        .font(.subheadline.weight(.medium))
        .buttonStyle(.bordered)
    }

    private var finishMenu: some View {
        Menu("Finish Game", systemImage: "flag") {
            if recording {
                Button("White wins") { model.submit(.result(.whiteWins)) }
                Button("Black wins") { model.submit(.result(.blackWins)) }
                Button("Draw by agreement") { model.submit(.result(.agreement)) }
            } else {
                Button("Resign…", role: .destructive) { model.submit(.result(.resignation)) }
            }
            if game.playerTurn {
                if game.claims.contains(.threefoldRepetition) {
                    Button("Claim threefold repetition") { model.submit(.result(.repetition)) }
                }
                if game.claims.contains(.fiftyMoveRule) {
                    Button("Claim 50-move draw") { model.submit(.result(.fifty)) }
                }
            }
        }
        .accessibilityIdentifier("game-finish")
    }

    private var optionsSheet: some View {
        NavigationStack {
            ScrollView {
                ScoresheetOptions(settings: $options, recording: recording, allowOtterChanges: game.playerTurn) {}
                    .padding(FluencyDesign.pagePadding)
                    .frame(maxWidth: FluencyDesign.contentWidth)
            }
            .navigationTitle("Game Options")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { showOptions = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        showOptions = false
                        if options != game.settings { model.submit(.settings(options)) }
                    }
                    .disabled(locked || game.finished)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: recording ? 215 : 400)
        #endif
    }
}

private struct RecorderIconStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
            .foregroundStyle(.tint)
            .opacity(!enabled ? 0.4 : configuration.isPressed ? 0.6 : 1)
    }
}

/// Give the controls their natural height first. The list fills the remaining
/// space, but keeps room for its headings and a move. Report any overflow to
/// the outer scroll view so even the largest text sizes remain reachable.
private struct ScoresheetStack: Layout {
    let viewportHeight: CGFloat
    let spacing: CGFloat
    let measuresRecording: Bool

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        // The hint, opening, range and column labels all scale with Dynamic
        // Type. Include their full height and at least one usable move row
        // before handing the rest of the viewport to the controls.
        let natural = ProposedViewSize(width: proposal.width, height: nil)
        let controls = subviews[1].sizeThatFits(natural)
        let minimumListHeight = measuresRecording ? subviews[0].sizeThatFits(natural).height : 115
        return CGSize(width: proposal.width ?? controls.width,
                      height: max(viewportHeight, minimumListHeight + spacing + controls.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let controls = subviews[1]
        let controlsProposal = ProposedViewSize(width: bounds.width, height: nil)
        let listHeight = bounds.height - spacing - controls.sizeThatFits(controlsProposal).height
        subviews[0].place(at: bounds.origin,
                          proposal: .init(width: bounds.width, height: max(0, listHeight)))
        controls.place(at: CGPoint(x: bounds.midX, y: bounds.maxY), anchor: .bottom, proposal: controlsProposal)
    }
}

/// Fit the physical pane rather than guessing the device or orientation.
/// A short wide pane puts turn information beside, not above, the keypad.
struct ScoresheetLayout {
    let columns: Bool
    let short: Bool
    let inset: CGFloat
    let gap: CGFloat
    let height: CGFloat
    let movesWidth: CGFloat
    let entryWidth: CGFloat
    let keypad: TrainingSANKeypadLayout

    init(_ size: CGSize, typeSize: DynamicTypeSize) {
        // Portrait tablets have room for a full board below the moves. Keep
        // square, landscape, and most desktop panes in two columns.
        columns = size.width >= 640 && size.width >= size.height * 0.9 && !typeSize.isAccessibilitySize
        short = columns && size.height < 480
        inset = short ? 6 : 12
        gap = size.width > 850 ? 28 : 12
        height = max(0, size.height - 2 * inset)
        let margin = min(22, max(6, (size.width - TrainingSANKeypadLayout.standard.minimumWidth) / 2))
        let contentWidth = min(1060, max(0, size.width - 2 * margin))
        if columns {
            entryWidth = min(520, max(300, (contentWidth - gap) * 0.55))
            movesWidth = contentWidth - entryWidth - gap
        } else {
            entryWidth = min(600, contentWidth)
            movesWidth = entryWidth
        }
        if entryWidth < TrainingSANKeypadLayout.standard.minimumWidth {
            keypad = .narrow
        } else {
            keypad = short || height < 615 ? .compact : .standard
        }
    }

    var boardSide: CGFloat {
        // Reserve the turn, entry picker, and a visible strip of moves above
        // a stacked board. In a short wide pane those all live to the side.
        let reserved: CGFloat = columns ? (short ? 0 : 86) : 295
        return min(entryWidth, max(240, height - reserved))
    }
}
