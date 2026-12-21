import ChessCore
import ChessNotationFluencyCore
import SwiftUI

struct RecordingEditorView: View {
    let model: PlayController
    let editor: RecordingEditor

    var body: some View {
        if let entry = editor.entry {
            RecordingEntryView(model: model, editor: editor, entry: entry)
        } else if let ply = editor.inspecting {
            PositionReview(model: model, game: editor.draft.prefix, ply: ply)
        } else {
            RecordingChangesView(model: model, editor: editor)
        }
    }
}

private struct RecordingEntryView: View {
    let model: PlayController
    @Bindable var editor: RecordingEditor
    @Bindable var entry: RecordingEditor.Entry
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var phase

    private var previous: String {
        entry.context.previous.map { "After \($0.moveLabel)" } ?? "Starting position"
    }

    private var moveNumber: String {
        "\((entry.ply + 1) / 2)\(entry.context.before.state.turn == .white ? "." : "…")"
    }

    private var caption: String {
        if let preview = entry.preview { return "Preview · \(moveNumber)\(preview.san)" }
        return "\(previous) · \(entry.context.before.state.turn.displayName) to move"
    }

    var body: some View {
        GeometryReader { pane in
            let layout = ScoresheetLayout(pane.size, typeSize: typeSize)
            if layout.columns {
                HStack(spacing: layout.gap) {
                    board.frame(width: min(layout.movesWidth, max(210, layout.height)))
                    VStack(spacing: 10) {
                        ScrollView { header }.scrollBounceBehavior(.basedOnSize)
                        controls(layout)
                    }
                    .frame(width: layout.entryWidth)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.vertical, layout.inset)
            } else {
                VStack(spacing: 8) {
                    ScrollView {
                        VStack(spacing: 8) {
                            header
                            let side = boardSide(layout)
                            if side >= 124 || editor.boardEntry {
                                board.frame(width: side)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    controls(layout)
                }
                .padding(.vertical, 8)
                .frame(width: layout.entryWidth)
                .frame(maxWidth: .infinity)
            }
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", role: .cancel) {
                    if editor.draft.canUndo || editor.inspecting != nil { editor.cancelEntry() }
                    else { model.cancelEdits() }
                }
                .accessibilityIdentifier("game-entry-cancel")
            }
            ToolbarItem(placement: .primaryAction) {
                PreviewFlipButton(editor: editor)
            }
        }
    }

    private func boardSide(_ layout: ScoresheetLayout) -> CGFloat {
        let reserve: CGFloat = entry.action == .replaceFrom ? 68 : 0
        if editor.boardEntry { return min(layout.entryWidth, max(240, layout.height - 222 - reserve)) }
        if typeSize.isAccessibilitySize { return 0 }
        return min(layout.entryWidth, max(0, layout.height - layout.keypad.height - 165 - reserve))
    }

    private var board: some View {
        let choose: ((Move) -> Void)?
        if editor.boardEntry && entry.preview == nil {
            choose = { move in entry.choose(move) }
        } else {
            choose = nil
        }
        let position = entry.preview?.position ?? entry.context.before
        let highlight: Move? = entry.preview?.move ?? entry.context.previous?.move
        return ScoresheetBoard(position: position, move: highlight, perspective: editor.perspective, submit: choose)
    }

    private var header: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                if entry.action == .insert {
                    Text(moveNumber)
                } else {
                    Text(moveNumber + editor.draft.entries[entry.ply - 1].san)
                        .strikethrough().foregroundStyle(Color.primary.opacity(0.72))
                    Image(systemName: "arrow.right").font(.body)
                }
                Text(entry.preview?.san ?? (entry.input.answer.isEmpty ? "…" : entry.input.answer))
                    .foregroundStyle(.tint)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            .font(.title2.monospaced().bold())
            .accessibilityElement(children: .combine)
            Text(caption)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("game-preview-caption")
            if entry.action == .replaceFrom {
                Label(editor.draft.replacementWarning(at: entry.ply, preview: entry.preview?.move),
                      systemImage: "exclamationmark.triangle")
                    .font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("game-replace-warning")
            }
            Picker("Move entry", selection: $editor.boardEntry) {
                Text("Notation").tag(false)
                Text("Board").tag(true)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("game-edit-mode")
        }
    }

    @ViewBuilder private func controls(_ layout: ScoresheetLayout) -> some View {
        if let error = entry.error {
            Text(error)
                .font(.subheadline.weight(.medium))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("game-edit-error")
        }
        if editor.boardEntry {
            if entry.preview != nil {
                Button("Choose another move", systemImage: "arrow.uturn.backward") {
                    entry.input.clear()
                }
                .frame(minHeight: 44)
                .accessibilityIdentifier("game-reenter")
            }
            Button {
                editor.reviewChanges()
            } label: {
                Text("Review Changes").frame(maxWidth: .infinity)
            }
            .fluencyProminentButtonStyle()
            .disabled(entry.preview == nil || phase != .active)
            .accessibilityIdentifier("game-edit-review")
        } else {
            ScoresheetEntry(input: $entry.input, title: "Review Changes",
                            enabled: phase == .active && !model.busy, layout: layout.keypad,
                            submit: editor.reviewChanges)
        }
    }
}
