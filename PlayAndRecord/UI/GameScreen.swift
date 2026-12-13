import ChessCore
import ChessUI
import SwiftUI

struct GameScreen: View {
    let model: PlayController
    let game: GameSheet
    @State private var showBoard = false
    @State private var showSettings = false
    @State private var pgn = ""
    @State private var exportError: String?
    @State private var editing = false
    @State private var correction = SANInputState()

    var body: some View {
        GeometryReader { area in
            let wide = area.size.width >= 760
            ScrollView {
                VStack(spacing: 14) {
                    if let ply = model.reviewPly {
                        review(ply, height: area.size.height)
                    } else {
                        actions
                        let layout = wide ? AnyLayout(HStackLayout(spacing: 24))
                            : AnyLayout(VStackLayout(spacing: 12))
                        layout {
                            scoresheet(height: wide ? max(320, area.size.height - 150)
                                        : min(220, max(84, area.size.height - 550)))
                                .frame(maxWidth: .infinity)
                            livePanel
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: 1120)
                .frame(maxWidth: .infinity)
            }
        }
        .disabled(model.failedSave || model.saving)
        .toolbar {
            if !game.finished && model.reviewPly == nil {
                ToolbarItem {
                    Button("Options", systemImage: "slider.horizontal.3") { showSettings = true }
                        .disabled(model.busy)
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            NavigationStack {
                Form {
                    GameOptions(
                        settings: Binding(get: { model.sheet?.settings ?? game.settings },
                                          set: { model.submit(.settings($0)) }),
                        recording: game.mode == .record,
                        allowRating: game.playerTurn
                    )
                    .disabled(model.busy)
                }
                .formStyle(.grouped)
                .navigationTitle("Game Options")
                .toolbar { Button("Done") { showSettings = false } }
            }
            .frame(minWidth: 320, minHeight: 320)
            .presentationDetents([.medium, .large])
        }
        .onChange(of: model.failedSave) { _, failed in if failed { showSettings = false } }
        .onChange(of: model.reviewPly) { _, _ in editing = false; correction.clear() }
        .onChange(of: game.revision.number) { _, _ in pgn = ""; exportError = nil }
    }

    private var actions: some View {
        HStack {
            Button("Verify Position", systemImage: "square.grid.3x3") { model.review(game.ply) }
                .labelStyle(.titleAndIcon)
            Spacer()
            if game.mode == .record {
                Button("Undo", systemImage: "arrow.uturn.backward") { model.submit(.undo) }
                    .disabled(game.ply == 0)
                Button("Redo", systemImage: "arrow.uturn.forward") { model.submit(.redo) }
                    .disabled(game.forward.isEmpty || game.finished)
            } else if !game.finished {
                Button("Take Back") { model.submit(.takeBack) }.disabled(game.takeBackPly == nil)
            }
            if !game.finished {
                Menu("Finish", systemImage: "flag") {
                    if game.mode == .record {
                        Button("White wins") { model.submit(.result(.whiteWins)) }
                        Button("Black wins") { model.submit(.result(.blackWins)) }
                        Button("Draw by agreement") { model.submit(.result(.agreement)) }
                    } else {
                        Button("Resign…", role: .destructive) { model.submit(.result(.resignation)) }
                    }
                    if game.claims.contains(.threefoldRepetition) {
                        Button("Claim repetition") { model.submit(.result(.repetition)) }
                    }
                    if game.claims.contains(.fiftyMoveRule) {
                        Button("Claim 50-move draw") { model.submit(.result(.fifty)) }
                    }
                }
            }
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.bordered)
    }

    private func scoresheet(height: CGFloat) -> some View {
        VStack(spacing: 6) {
            if let opening = game.opening {
                Text(opening.label).font(.subheadline).multilineTextAlignment(.center)
            }
            HStack {
                Text("White")
                Spacer()
                Text("Black")
            }
            .font(.caption.bold()).foregroundStyle(.secondary).padding(.horizontal, 16)
            if game.ply == 0 {
                Text("Starting position")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 58)
            } else {
                ChessMoveListView(records: game.line.moveRecords, selectedPly: game.ply, title: nil,
                                  layout: .vertical, scrollBehavior: .selectedMove) { record in
                    model.review(record.ply)
                }
                .frame(height: height)
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder private var livePanel: some View {
        VStack(spacing: 12) {
            if game.mode != .record {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Otter · \(game.settings.otter.ratingLabel)")
                            .foregroundStyle(.secondary)
                        Text(game.latestReply?.san ?? "—")
                            .font(.system(.largeTitle, design: .monospaced, weight: .bold))
                            .speechSpellsOutCharacters()
                    }
                    Spacer()
                    if model.thinking { ProgressView("Thinking…") }
                    if game.latestReply != nil {
                        Button("Repeat", systemImage: "speaker.wave.2", action: model.repeatReply)
                            .labelStyle(.iconOnly).buttonStyle(.bordered)
                            .accessibilityLabel("Repeat Otter’s move")
                    }
                }
                .padding(12)
                .background(.teal.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
            }
            Text(game.resultLabel).font(.headline)
            if let message = model.error, !model.failedSave {
                Text(message).font(.callout).foregroundStyle(.red)
            }
            if let issue = model.opponentError {
                Text(issue).foregroundStyle(.red)
                Button("Retry Otter", action: model.requestReply)
            }
            if game.finished {
                finishedPanel
            } else {
                if game.mode == .record {
                    Picker("Move entry", selection: $showBoard) {
                        Text("Notation").tag(false)
                        Text("Board").tag(true)
                    }.pickerStyle(.segmented)
                } else if game.settings.score != .off {
                    evaluation
                }
                if showBoard && game.mode == .record {
                    PositionBoard(game: game, ply: game.ply, writable: true) { move in
                        model.submit(.board(move))
                    }
                } else {
                    MoveEntry(
                        input: Binding(get: { model.input }, set: { model.input = $0 }),
                        title: game.mode == .record ? "Record Move" : "Play Move",
                        enabled: model.acceptsInput && !showSettings
                    ) { model.submit(.san(model.input.answer)) }
                }
            }
        }
    }

    private var evaluation: some View {
        VStack {
            HStack {
                Text("Arasan").foregroundStyle(.secondary)
                Spacer()
                if model.evaluating {
                    ProgressView()
                } else {
                    if let score = model.score { Text(score).monospacedDigit().bold() }
                    if game.settings.score == .onRequest || model.scoreError != nil {
                        Button(model.scoreError != nil ? "Retry" : "Evaluate", action: model.evaluate)
                            .buttonStyle(.bordered)
                    }
                }
            }
            if let error = model.scoreError { Text(error).font(.callout) }
        }
    }

    private var finishedPanel: some View {
        VStack(spacing: 14) {
            if !pgn.isEmpty {
                ShareLink(item: pgn) { Label("Share PGN Text", systemImage: "square.and.arrow.up") }
                Text(pgn).font(.caption.monospaced()).textSelection(.enabled)
            }
            if let exportError { Text(exportError).foregroundStyle(.red) }
            if game.mode != .record {
                Button("Rematch…") {
                    model.start(game.mode == .white ? .black : .white, settings: game.settings)
                }.buttonStyle(.borderedProminent)
            } else if game.declared != nil {
                Button("Correct Result…") { model.submit(.reopen) }
            }
        }
        .task(id: game.revision.number) {
            do {
                let text = try await Task.detached { try game.pgn() }.value
                if !Task.isCancelled { pgn = text }
            } catch { if !Task.isCancelled { exportError = error.localizedDescription } }
        }
    }

    @ViewBuilder private func review(_ ply: Int, height: CGFloat) -> some View {
        let last = ply == 0 ? "Initial position" : game.line.moveRecords[ply - 1].san
        let turn: PieceColor = ply.isMultiple(of: 2) ? .white : .black
        VStack(spacing: 12) {
            HStack {
                Button("Previous", systemImage: "chevron.left") { model.review(ply - 1) }
                    .disabled(ply == 0)
                Spacer()
                Text("\(ply) / \(game.ply) · \(last)").font(.headline)
                Spacer()
                Button("Next", systemImage: "chevron.right") { model.review(ply + 1) }
                    .disabled(ply == game.ply)
            }
            .labelStyle(.iconOnly).buttonStyle(.bordered)
            if let opening = game.opening(at: ply) {
                Text(opening.label).font(.subheadline).multilineTextAlignment(.center)
            }
            HStack {
                Text(ply == game.ply ? game.resultLabel : "\(turn.displayName) to move")
                Spacer()
                Button(game.finished ? "Back to Result" : "Return to Live") { model.review(nil) }
                    .buttonStyle(.borderedProminent)
            }
            PositionBoard(game: game, ply: ply, writable: false) { _ in }
                .frame(maxWidth: max(200, min(570, height - (editing ? 470 : 205))))
            if ply < game.ply && (game.mode == .record || turn == game.mode.human) {
                if editing {
                    if let message = model.error, !model.failedSave {
                        Text(message).font(.callout).foregroundStyle(.red)
                    }
                    MoveEntry(input: $correction, title: "Replace…", enabled: !model.busy) {
                        model.submit(.replace(after: ply, san: correction.answer))
                    }
                } else {
                    Button("Correct From Here…") { editing = true }
                }
            }
        }
        .frame(maxWidth: 560)
    }
}

private struct PositionBoard: View {
    let game: GameSheet
    let ply: Int
    let writable: Bool
    let submit: (Move) -> Void
    @State private var board = ChessBoardModel(
        boardTheme: .blueStudy, coordinateLabelPlacement: .outside,
        interactionMode: .readOnly, showsLegalMoveHighlights: false, moveAnimationDuration: 0
    )

    var body: some View {
        ChessBoardView(model: board)
            .onMove { attempt in if writable { submit(attempt.move) } }
            .aspectRatio(1, contentMode: .fit)
            .onChange(of: ply, initial: true) { _, _ in display() }
            .onChange(of: game.revision.number) { _, _ in display() }
    }

    private func display() {
        guard let position = try? game.line.position(atPly: ply) else { return }
        board.interactionMode = writable ? .legalMovesOnly : .readOnly
        board.perspective = game.mode.human ?? .white
        let move = ply == 0 ? nil : game.line.moves[ply - 1]
        _ = board.setFEN(FENSerializer().fen(from: position), animatedMove: move)
    }
}
