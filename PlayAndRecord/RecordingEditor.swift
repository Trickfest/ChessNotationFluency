import ChessCore
#if CNF_PRODUCT
import ChessNotationFluencyCore
#endif
import Foundation
import Observation

/// Transient UI state is owned by the controller so scene changes and
/// iPad resizing cannot turn a draft into a save or clear its input.
@MainActor @Observable
final class RecordingEditor {
    enum Action {
        case correct, insert, replaceFrom, delete

        var title: String {
            switch self {
            case .correct: "Correct Move"
            case .insert: "Insert Move"
            case .replaceFrom: "Replace From Here"
            case .delete: "Delete Move"
            }
        }
    }

    @MainActor @Observable
    final class Entry {
        let ply: Int
        let action: Action
        let context: EditPosition
        var input = SANInputState() {
            didSet {
                guard input.answer != oldValue.answer else { return }
                preview = try? context.preview(san: input.answer)
                error = nil
            }
        }
        private(set) var preview: EditPosition.Preview?
        var error: String?

        init(ply: Int, action: Action, context: EditPosition) {
            self.ply = ply
            self.action = action
            self.context = context
        }

        func choose(_ move: Move) {
            do {
                let selected = try context.preview(move: move)
                input.replaceAnswer(with: selected.san)
                preview = selected
                error = nil
            } catch { self.error = error.localizedDescription }
        }
    }

    private(set) var draft: RecordingDraft
    private(set) var entry: Entry?
    private(set) var inspecting: Int?
    var result: RecordingDraft.ResultChoice?
    var boardEntry: Bool
    var perspective: PieceColor
    var error: String?

    init(_ sheet: GameSheet, ply: Int, action: Action) throws {
        draft = try RecordingDraft(sheet, selected: ply)
        boardEntry = sheet.settings.boardEntry == true
        perspective = sheet.perspective
        try begin(action, at: ply)
    }

    var title: String {
        entry?.action.title ?? (inspecting == nil ? "Review Changes" : "Review Move")
    }

    func inspect(_ ply: Int?) {
        if let ply, !(0...draft.prefix.ply).contains(ply) { return }
        inspecting = ply
        error = nil
    }

    func start(_ action: Action, at ply: Int) {
        do { try begin(action, at: ply) }
        catch { self.error = error.localizedDescription }
    }

    private func begin(_ action: Action, at ply: Int) throws {
        guard draft.entries.indices.contains(ply - 1) else { throw PlayError("Select a recorded move.") }
        error = nil
        if action == .delete {
            try draft.apply(.delete(ply))
            showChanges()
        } else {
            entry = Entry(ply: ply, action: action, context: try draft.position(before: ply))
        }
    }

    func cancelEntry() {
        entry = nil
        error = nil
    }

    func reviewChanges() {
        guard let entry else { return }
        do {
            let move = try entry.context.preview(san: entry.input.answer).move
            switch entry.action {
            case .correct:
                let piece = entry.context.before.board[move.from]
                guard !draft.entries[entry.ply - 1].matches(move, piece: piece) else {
                    throw PlayError("That’s already the recorded move.")
                }
                try draft.apply(.correct(entry.ply, move))
            case .replaceFrom: try draft.apply(.replaceFrom(entry.ply, move))
            case .insert: try draft.apply(.insert(entry.ply, move))
            case .delete: return
            }
            showChanges()
        } catch { entry.error = error.localizedDescription }
    }

    func removeRemaining(from ply: Int) {
        do {
            try draft.apply(.removeRemaining(ply))
            showChanges()
        } catch { self.error = error.localizedDescription }
    }

    func annotate(_ mark: MoveAnnotation?) {
        guard let inspecting, inspecting > 0 else { return }
        do {
            try draft.apply(.annotate(inspecting, mark))
            error = nil
        } catch { self.error = error.localizedDescription }
    }

    func undo() {
        do {
            try draft.undo()
            showChanges()
        } catch { self.error = error.localizedDescription }
    }

    private func showChanges() {
        error = nil
        entry = nil
        inspecting = nil
        result = nil
    }
}

/// Bounded, device-local discovery. A dismissed game still counts, even on
/// relaunch. Functional tests use a different key for each disposable profile.
@MainActor
struct RecordingHints {
    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = .standard, key: String = "recording.reviewHint") {
        self.defaults = defaults
        self.key = key
    }

    func show(for id: UUID) -> Bool {
        var seen = defaults.dictionary(forKey: key) as? [String: Bool] ?? [:]
        if let visible = seen[id.uuidString] { return visible }
        guard seen.count < 3 else { return false }
        seen[id.uuidString] = true
        defaults.set(seen, forKey: key)
        return true
    }

    func dismiss(for id: UUID) {
        guard var seen = defaults.dictionary(forKey: key) as? [String: Bool], seen[id.uuidString] == true else { return }
        seen[id.uuidString] = false
        defaults.set(seen, forKey: key)
    }
}
