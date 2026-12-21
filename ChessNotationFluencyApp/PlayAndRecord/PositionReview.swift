import Accessibility
import ChessCore
import ChessNotationFluencyCore
import ChessUI
import SwiftUI

/// A read-only cursor shows the position after a move. Recorder edits step
/// back one ply. Otter still replaces the continuation from this position.
struct PositionReview: View {
    let model: PlayController
    let game: GameSheet
    let ply: Int
    @State private var correction = SANInputState()
    @State private var editing = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @AccessibilityFocusState private var positionFocused: Bool

    private var turn: PieceColor { ply.isMultiple(of: 2) ? .white : .black }
    private var canCorrect: Bool { ply < game.ply && game.mode.human == turn }
    private var recording: Bool { game.mode == .record }

    var body: some View {
        GeometryReader { pane in
            let layout = ScoresheetLayout(pane.size, typeSize: typeSize)
            ScrollView {
                let arrangement = layout.columns
                    ? AnyLayout(HStackLayout(spacing: layout.gap))
                    : AnyLayout(VStackLayout(spacing: 14))
                arrangement {
                    ScoresheetBoard(game: game, ply: ply, perspective: model.editor?.perspective)
                        .frame(width: boardWidth(layout))
                    VStack(spacing: recording ? 8 : 14) {
                        navigation
                        if let opening = game.opening(at: ply) {
                            Text(opening.label)
                                .font(.subheadline.weight(.medium))
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("game-review-opening")
                        }
                        if recording {
                            RecordingReviewActions(model: model, game: game, ply: ply)
                        } else if editing && canCorrect {
                            replacement(layout.keypad)
                        } else {
                            if canCorrect {
                                Button("Correct From Here…", systemImage: "pencil", action: { editing = true })
                                    .buttonStyle(.bordered)
                                    .controlSize(.large)
                                    .accessibilityIdentifier("game-correct")
                            }
                            Button {
                                model.review(nil)
                            } label: {
                                Text(game.finished ? "Back to Result" : "Return to Live")
                                    .frame(maxWidth: .infinity)
                            }
                            .fluencyProminentButtonStyle()
                            .accessibilityIdentifier("game-review-back")
                        }
                    }
                    .frame(width: layout.entryWidth)
                }
                .frame(maxWidth: .infinity, minHeight: layout.height)
                .padding(.vertical, layout.inset)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .onChange(of: ply) { _, _ in
            cancelCorrection()
            // Leave focus on Previous or Next so repeated presses step the line.
            if voiceOver && scenePhase == .active {
                AccessibilityNotification.Announcement(positionDescription).post()
            }
        }
        .onChange(of: correction.answer) { _, _ in model.clearEntryError() }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                if let editor = model.editor {
                    PreviewFlipButton(editor: editor)
                } else {
                    FlipBoardButton(model: model, game: game)
                }
            }
            if recording {
                ToolbarItem(placement: .cancellationAction) {
                    Button(model.editor == nil ? (game.finished ? "Result" : "Back") : "Changes") {
                        review(nil)
                    }
                    .accessibilityLabel(model.editor == nil ? (game.finished ? "Back to Result" : "Return to Live") : "Review Changes")
                    .accessibilityIdentifier("game-review-back")
                }
            }
        }
    }

    private func boardWidth(_ layout: ScoresheetLayout) -> CGFloat {
        let width = layout.columns ? layout.movesWidth : layout.entryWidth
        // Reserve a couple of lines even at ply zero so stepping through
        // an opening doesn't change the size of the board.
        let reserved: CGFloat = layout.columns ? 0 : editing ? 505 : recording && model.annotationUndo != nil ? 290 : 230
        return min(width, max(220, layout.height - reserved))
    }

    private var status: String {
        ply == game.ply ? game.resultLabel : "\(turn.displayName) to move"
    }

    private var positionDescription: AttributedString {
        guard ply > 0 else { return AttributedString("Starting position. \(status)") }
        let move = game.line.moveRecords[ply - 1]
        let annotation = game.marks[ply].map { ". \($0.name)" } ?? ""
        return SANAccessibility.attributedPhrase(
            prefix: "Move \(move.fullMoveNumber), \(move.side.displayName), ",
            san: move.san, suffix: "\(annotation). \(status)"
        )
    }

    private func review(_ target: Int?) {
        if let editor = model.editor { editor.inspect(target) }
        else { model.review(target) }
    }

    private var navigation: some View {
        HStack(spacing: 8) {
            Button {
                review(ply - 1)
            } label: {
                Label("Previous position", systemImage: "chevron.left").frame(minWidth: 24, minHeight: 32)
            }
            .disabled(ply == 0)
            .accessibilityIdentifier("game-review-previous")
            VStack(spacing: 5) {
                if ply == 0 {
                    Text("Starting position").font(.headline)
                } else {
                    let move = game.line.moveRecords[ply - 1]
                    SANAccessibility.phrase(prefix: "\(move.fullMoveNumber)\(move.side == .white ? "." : "…") ",
                                            san: move.san + (game.marks[ply]?.symbol ?? ""))
                        .font(.title2.monospaced().bold())
                }
                Text(status)
                    .font(.subheadline)
                    .foregroundStyle(Color.primary.opacity(0.72))
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(positionDescription))
            .accessibilityIdentifier("game-review-turn")
            .accessibilityFocused($positionFocused)
            .task {
                guard voiceOver else { return }
                await Task.yield()
                if !Task.isCancelled && scenePhase == .active { positionFocused = true }
            }
            Button {
                review(ply + 1)
            } label: {
                Label("Next position", systemImage: "chevron.right").frame(minWidth: 24, minHeight: 32)
            }
            .disabled(ply == game.ply)
            .accessibilityIdentifier("game-review-next")
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.bordered)
        .disabled(editing)
    }

    private func replacement(_ layout: TrainingSANKeypadLayout) -> some View {
        VStack(spacing: 8) {
            HStack {
                SANAccessibility.phrase(prefix: "Replace ", san: game.line.moveRecords[ply].san)
                    .font(.headline)
                Spacer()
                Button("Cancel", role: .cancel, action: cancelCorrection)
            }
            Text("The new move will replace the continuation from this position.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if let message = model.error, !model.failedSave {
                FeedbackBanner(kind: .correction, title: "Check the move", message: message)
            }
            ScoresheetEntry(input: $correction, title: "Replace…",
                            enabled: scenePhase == .active && !model.busy, layout: layout) {
                model.submit(.replace(after: ply, san: correction.answer))
            }
        }
    }

    private func cancelCorrection() {
        correction.clear()
        editing = false
        model.clearEntryError()
    }
}

struct FlipBoardButton: View {
    let model: PlayController
    let game: GameSheet

    var body: some View {
        Button("Flip Board", systemImage: "arrow.triangle.2.circlepath") {
            model.submit(.flipBoard)
        }
        .disabled(model.busy)
        .help("Flip Board")
        .accessibilityValue("\(game.perspective.displayName) at bottom")
        .accessibilityIdentifier("game-flip-board")
    }
}

/// The recorder accepts legal attempts, including ChessUI's promotion picker.
/// Verification never lets board gestures mutate the underlying game.
struct ScoresheetBoard: View {
    let position: Position?
    let move: Move?
    let perspective: PieceColor
    let submit: ((Move) -> Void)?

    init(game: GameSheet, ply: Int, perspective: PieceColor? = nil, submit: ((Move) -> Void)? = nil) {
        self.perspective = perspective ?? game.perspective
        self.submit = submit
        if ply == game.ply { position = game.position }
        else { position = try? game.line.position(atPly: ply) }
        move = ply > 0 && ply <= game.ply ? game.line.moves[ply - 1] : nil
    }

    init(position: Position, move: Move?, perspective: PieceColor, submit: ((Move) -> Void)? = nil) {
        self.position = position
        self.move = move
        self.perspective = perspective
        self.submit = submit
    }
    @State private var board = ChessBoardModel(
        boardTheme: .blueStudy, coordinateLabelPlacement: .outside,
        interactionMode: .readOnly, showsLegalMoveHighlights: false, moveAnimationDuration: 0
    )
    @AppStorage(AppDisplayPreferenceKeys.boardCoordinates) private var coordinates: BoardCoordinateDisplay = .outside

    var body: some View {
        if position != nil {
            ChessBoardView(model: board)
                .onMove { attempt in submit?(attempt.move) }
                .aspectRatio(1, contentMode: .fit)
                .onChange(of: perspective, initial: true) { _, side in board.perspective = side }
                .onChange(of: position, initial: true) { _, _ in display() }
                .onChange(of: move) { _, _ in display() }
                .onChange(of: submit != nil) { _, _ in display() }
                .onChange(of: coordinates) { _, _ in display() }
        } else {
            Text("This position is unavailable.")
        }
    }

    private func display() {
        guard let position else { return }
        board.showsCoordinateLabels = coordinates.showsLabels
        board.coordinateLabelPlacement = coordinates.placement
        board.interactionMode = submit == nil ? .readOnly : .legalMovesOnly
        board.setFEN(FENSerializer().fen(from: position), animatedMove: move)
    }
}
