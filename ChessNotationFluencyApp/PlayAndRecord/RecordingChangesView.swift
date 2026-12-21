import Accessibility
import ChessCore
import SwiftUI

struct RecordingChangesView: View {
    let model: PlayController
    @Bindable var editor: RecordingEditor
    @State private var chosenRow: Int?
    @State private var confirmDiscard = false
    @State private var confirmCut = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @AccessibilityFocusState private var summaryFocused: Bool

    private var draft: RecordingDraft { editor.draft }
    private var problem: RecordingDraft.Issue? { draft.issue }

    var body: some View {
        GeometryReader { pane in
            let layout = ScoresheetLayout(pane.size, typeSize: typeSize)
            if layout.columns {
                HStack(spacing: layout.gap) {
                    scores.frame(width: layout.movesWidth)
                    VStack(spacing: 10) {
                        ScrollView { summary }.scrollBounceBehavior(.basedOnSize)
                        actions
                    }
                    .frame(width: layout.entryWidth)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, layout.inset)
            } else if typeSize.isAccessibilitySize {
                // Leave room for the entire explanation on small phones.
                // Keep Fix or Save reachable while reading or scrolling.
                VStack(spacing: 8) {
                    ScrollView {
                        VStack(spacing: 8) {
                            summary
                            if problem?.kind != .ended { secondaryActions }
                            scores.frame(height: max(320, min(500, layout.height * 0.7)))
                        }
                    }
                    .accessibilityIdentifier("game-edit-scroll")
                    if problem?.kind == .ended { secondaryActions }
                    else { primaryAction }
                }
                .frame(width: layout.entryWidth)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            } else {
                VStack(spacing: 8) {
                    ViewThatFits(in: .vertical) {
                        VStack(spacing: 8) {
                            summary
                            scores.frame(minHeight: draft.entries.count >= 39 ? 174 : 118)
                        }
                        ScrollView {
                            summary
                            scores.frame(height: max(275, layout.height * 0.58))
                        }
                    }
                    actions
                }
                .frame(width: layout.entryWidth)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", role: .cancel) {
                    if draft.changed { confirmDiscard = true }
                    else { model.cancelEdits() }
                }
                .accessibilityIdentifier("game-edit-cancel")
            }
            ToolbarItem(placement: .primaryAction) {
                if let problem {
                    more(problem)
                } else {
                    Button("Undo Edit", systemImage: "arrow.uturn.backward", action: undo)
                        .disabled(!draft.canUndo)
                        .accessibilityIdentifier("game-edit-undo")
                }
            }
        }
        .alert("Discard these edits?", isPresented: $confirmDiscard) {
            Button("Keep Editing", role: .cancel) {}
            Button("Discard Edits", role: .destructive, action: model.cancelEdits)
                .accessibilityIdentifier("game-edit-discard")
        } message: {
            Text("Your saved game, result and redo moves will stay as they are.")
        }
        .alert("Remove remaining moves?", isPresented: $confirmCut) {
            Button("Cancel", role: .cancel) {}
            Button("Remove Remaining Moves", role: .destructive) {
                if let problem {
                    chosenRow = nil
                    editor.removeRemaining(from: problem.ply)
                }
            }
            .accessibilityIdentifier("game-edit-cut-confirm")
        } message: {
            Text(draft.remainingWarning)
        }
        .onChange(of: problem, initial: true) { _, issue in
            chosenRow = nil
            if voiceOver && issue != nil { summaryFocused = true }
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 5) {
            if problem != nil {
                Text(draft.primaryChange).font(.subheadline.monospaced().weight(.medium))
            }
            Label(draft.issueTitle ?? draft.primaryChange,
                  systemImage: problem != nil || draft.entries.isEmpty ? "exclamationmark.triangle.fill" :
                    draft.changed ? "pencil" : "checkmark.circle")
                .font(.headline)
                .foregroundStyle(.primary, problem == nil ? Color.accentColor : .orange)
                .accessibilityIdentifier("game-change-title")
            Text(draft.explanation).font(.subheadline)
            if !draft.lossWarning.isEmpty {
                Text(draft.lossWarning).font(.subheadline.weight(.semibold))
            }
            if let error = editor.error {
                Text(error).font(.subheadline.weight(.semibold))
            }
            if let result = draft.resultNotice {
                Text(result).font(.subheadline.weight(.medium))
                    .accessibilityIdentifier("game-edit-result")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(problem != nil || draft.entries.isEmpty ? Color.orange.opacity(0.14) : Color.accentColor.opacity(0.08),
                    in: RoundedRectangle(cornerRadius: FluencyDesign.compactRadius))
        .accessibilityElement(children: .combine)
        .accessibilityFocused($summaryFocused)
        .accessibilityIdentifier("game-edit-summary")
    }

    @ViewBuilder private var scores: some View {
        if !draft.entries.isEmpty {
            RecordingMoveList(scores: RecordingRows(draft), focusPly: draft.focusPly, chosenRow: $chosenRow) { cell in
                switch cell.state {
                case .played, .edited: editor.inspect(cell.ply)
                case .gap: editor.start(.insert, at: cell.ply)
                case .blocked:
                    if problem?.kind == .illegal { editor.start(.correct, at: cell.ply) }
                    else if problem?.kind == .ended { confirmCut = true }
                case .waiting: break
                }
            }
            .padding(8)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: FluencyDesign.compactRadius))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("game-draft-moves")
        } else {
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder private var actions: some View {
        if problem != nil {
            primaryAction
            secondaryActions
        } else {
            secondaryActions
            primaryAction
        }
    }

    @ViewBuilder private var secondaryActions: some View {
        if problem != nil {
            ViewThatFits(in: .horizontal) {
                HStack { repairActions }
                VStack { repairActions }
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        } else if draft.requiresResultChoice {
            ViewThatFits(in: .horizontal) {
                HStack { resultChoices }
                VStack { resultChoices }
            }
        }
    }

    @ViewBuilder private var primaryAction: some View {
        if let problem {
            if problem.kind != .ended {
                let gap = problem.kind == .gap
                Button {
                    editor.start(gap ? .insert : .correct, at: problem.ply)
                } label: {
                    Text(gap ? "Insert \(draft.prefix.turn.displayName) Move" : "Fix \(draft.blockedLabel)")
                        .frame(maxWidth: .infinity)
                }
                .fluencyProminentButtonStyle()
                .accessibilityIdentifier("game-edit-fix")
            }
        } else if draft.entries.isEmpty {
            Button("Undo Edit", action: undo).fluencyProminentButtonStyle()
                .accessibilityIdentifier("game-restore-moves")
        } else if draft.changed {
            Button(action: model.saveEdits) {
                Text("Save Changes").frame(maxWidth: .infinity)
            }
            .fluencyProminentButtonStyle()
            .disabled(draft.requiresResultChoice && editor.result == nil)
            .accessibilityIdentifier("game-edit-save")
        } else {
            Button(action: model.cancelEdits) {
                Text("Done").frame(maxWidth: .infinity)
            }
            .fluencyProminentButtonStyle()
            .accessibilityIdentifier("game-edit-done")
        }
    }

    @ViewBuilder private var repairActions: some View {
        if let ply = draft.revisitPly {
            Button {
                editor.start(.correct, at: ply)
            } label: {
                Text("Revisit \(draft.prefix.line.moveRecords[ply - 1].moveLabel)").frame(maxWidth: .infinity)
            }
            .accessibilityIdentifier("game-edit-revisit")
        }
        Button(action: undo) {
            Text("Undo Edit").frame(maxWidth: .infinity)
        }
        .disabled(!draft.canUndo)
        .accessibilityIdentifier("game-edit-undo")
    }

    @ViewBuilder private var resultChoices: some View {
        choice(draft.original.result == .draw ? "Keep Draw" : "Keep Result", .keep)
        choice("Reopen Game", .reopen)
    }

    private func choice(_ title: String, _ value: RecordingDraft.ResultChoice) -> some View {
        let selected = value == editor.result
        return Button {
            editor.result = value
        } label: {
            HStack(spacing: 4) {
                if selected { Image(systemName: "checkmark") }
                Text(title)
            }
            .frame(maxWidth: .infinity, minHeight: 32)
        }
        .buttonStyle(.bordered)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(value == .keep ? "game-keep-result" : "game-reopen-result")
    }

    private func undo() {
        chosenRow = nil
        editor.undo()
    }

    private func more(_ issue: RecordingDraft.Issue) -> some View {
        Menu("More", systemImage: "ellipsis.circle") {
            if issue.kind != .ended {
                Button("Delete \(draft.blockedLabel)", role: .destructive) {
                    chosenRow = nil
                    editor.start(.delete, at: issue.ply)
                }
                .accessibilityIdentifier("game-edit-delete")
            }
            Button("Remove Remaining Moves…", role: .destructive) { confirmCut = true }
                .accessibilityIdentifier("game-edit-cut")
        }
        .accessibilityIdentifier("game-edit-more")
    }
}
