import ChessCore
import SwiftUI

struct RecordingReviewActions: View {
    let model: PlayController
    let game: GameSheet
    let ply: Int
    @State private var showingMarks = false
    @AccessibilityFocusState private var markFocused: Bool

    var body: some View {
        if ply > 0 && ply <= game.ply {
            let move = game.line.moveRecords[ply - 1]
            if let editor = model.editor {
                HStack {
                    Label("In draft", systemImage: "pencil")
                    Spacer()
                    Button(action: editor.undo) {
                        Text("Undo Edit").frame(minHeight: 44).contentShape(Rectangle())
                    }
                    .disabled(!editor.draft.canUndo)
                    .accessibilityIdentifier("game-edit-undo")
                }
                .font(.subheadline)
            } else if model.annotationUndo != nil {
                AnnotationFeedback(model: model)
            }
            Button {
                edit(.correct)
            } label: {
                Label("Correct \(move.moveLabel)", systemImage: "pencil")
                    .frame(maxWidth: .infinity)
            }
            .fluencyProminentButtonStyle()
            .accessibilityHint("Show the position before this move and enter a replacement")
            .accessibilityIdentifier("game-correct")

            ViewThatFits(in: .horizontal) {
                HStack { options(move) }
                VStack { options(move) }
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .sheet(isPresented: $showingMarks, onDismiss: { markFocused = true }) {
                AnnotationPicker(move: move, current: game.marks[ply], draft: model.editor != nil) { mark in
                    showingMarks = false
                    model.annotate(mark)
                }
                #if os(iOS)
                .presentationDetents([.medium, .large])
                #endif
            }
        }
    }

    @ViewBuilder private func options(_ move: ChessMoveRecord) -> some View {
        Button {
            showingMarks = true
        } label: {
            Label("Annotate", systemImage: "text.bubble").frame(maxWidth: .infinity)
        }
        .accessibilityFocused($markFocused)
        .accessibilityValue(game.marks[ply]?.name ?? "No annotation")
        .accessibilityIdentifier("game-annotate")
        Menu {
            Button("Insert Before \(move.moveLabel)", systemImage: "plus") { edit(.insert) }
                .accessibilityIdentifier("game-edit-insert")
            Divider()
            Button("Delete \(move.moveLabel)", systemImage: "trash", role: .destructive) { edit(.delete) }
                .accessibilityIdentifier("game-edit-delete")
            Button("Replace From Here…", systemImage: "arrow.triangle.branch", role: .destructive) {
                edit(.replaceFrom)
            }
            .accessibilityIdentifier("game-edit-replace")
        } label: {
            Label("More", systemImage: "ellipsis.circle").frame(maxWidth: .infinity)
        }
        .accessibilityIdentifier("game-edit-more")
    }

    private func edit(_ action: RecordingEditor.Action) {
        if let editor = model.editor { editor.start(action, at: ply) }
        else { model.beginEdit(action) }
    }
}

struct PreviewFlipButton: View {
    let editor: RecordingEditor
    var body: some View {
        Button("Flip Board", systemImage: "arrow.triangle.2.circlepath") {
            editor.perspective = editor.perspective.opposite
        }
        .accessibilityValue("\(editor.perspective.displayName) at bottom")
        .accessibilityIdentifier("game-flip-board")
    }
}

struct AnnotationFeedback: View {
    let model: PlayController

    var body: some View {
        HStack {
            Text("Annotation saved").font(.subheadline.weight(.medium))
                .accessibilityIdentifier("game-annotation-saved")
            Spacer()
            Button(action: model.undoAnnotation) {
                Text("Undo").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            }
            .accessibilityLabel("Undo annotation")
            .accessibilityHint("Restore the previous mark and keep every move")
            .accessibilityIdentifier("game-annotation-undo")
        }
    }
}

private struct AnnotationPicker: View {
    let move: ChessMoveRecord
    let current: MoveAnnotation?
    let draft: Bool
    let select: (MoveAnnotation?) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    if draft { Text("In draft").foregroundStyle(Color.primary.opacity(0.72)) }
                    let columns = typeSize.isAccessibilitySize ? 1 : 3
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: columns), spacing: 10) {
                        ForEach(MoveAnnotation.allCases, id: \.rawValue) { mark in
                            Button {
                                select(mark)
                            } label: {
                                VStack(spacing: 3) {
                                    Text(mark.symbol).font(.title2.monospaced().bold())
                                    Text(mark.name).font(.caption)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .foregroundStyle(Color.primary)
                                .frame(maxWidth: .infinity, minHeight: 54)
                                .overlay(alignment: .topTrailing) {
                                    if current == mark { Image(systemName: "checkmark.circle.fill") }
                                }
                            }
                            .buttonStyle(.bordered)
                            .accessibilityLabel(mark.name)
                            .accessibilityAddTraits(current == mark ? .isSelected : [])
                            .accessibilityIdentifier("game-mark-\(mark.rawValue)")
                        }
                    }
                    if current != nil {
                        Button("Remove Annotation", role: .destructive) { select(nil) }
                            .frame(minHeight: 44)
                            .accessibilityIdentifier("game-mark-remove")
                    }
                }
                .padding()
            }
            .navigationTitle("Annotate \(move.moveLabel)")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #else
            .frame(minWidth: 380, minHeight: 285)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
            }
        }
    }
}
