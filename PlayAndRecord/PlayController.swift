import ChessCore
import ChessUCI
#if CNF_PRODUCT
import ChessNotationFluencyCore
#endif
import Foundation
import Observation

@MainActor @Observable
final class PlayController {
    enum LoadState: Equatable {
        case loading, ready, damaged(canRecover: Bool), newer, failed(String)
    }

    struct AnnotationUndo {
        let revision: GameRevision
        let ply: Int
        let previous: MoveAnnotation?
    }

    private enum RecordingChange {
        case annotation(AnnotationUndo?)
        case draft(correction: ChessMoveRecord?, sameLine: Bool)
    }

    private struct Change {
        let sheet: GameSheet?
        let show: Bool
        var command: GameSheet.Command?
        var side: PlaySide?
        var recording: RecordingChange?
        var keepsPosition: Bool {
            if case .annotation = recording { return true }
            if case .draft(_, let sameLine) = recording { return sameLine }
            return switch command {
            case .settings, .flipBoard: true
            default: false
            }
        }
    }

    private struct Request: Equatable {
        let id = UUID()
        var revision: GameRevision
        let ply: Int
    }

    private let store: GameStore
    private let writer: any GameWriting
    private let makeOpponent: () -> any Opponent
    private let makeEvaluator: () -> any PositionEvaluator
    private let makeSpeaker: () -> any ReplySpeaking
    private var opponent: (any Opponent)?
    private var evaluator: (any PositionEvaluator)?
    private var speaker: (any ReplySpeaking)?
    private var announceAfterSave = false
    private var replyTask: Task<Void, Never>?
    private var scoreTask: Task<Void, Never>?
    private var cleanup: Task<Void, Never>?
    private var saveTask: Task<Void, Never>?
    private var request: Request?
    private var scoreRequest: Request?
    private var failed: (change: Change, conflict: Bool)?
    private var replacement: Change?
    private var active = true
    private var opening = false
    private var isPreview = false

    private(set) var sheet: GameSheet?
    private(set) var defaults = GameDefaults()
    private(set) var loadState = LoadState.loading
    private(set) var playing = false
    private(set) var reviewPly: Int?
    private(set) var editor: RecordingEditor?
    private(set) var annotationUndo: AnnotationUndo?
    private(set) var savedCorrection: ChessMoveRecord?
    private(set) var showReviewHint = false
    private let hints: RecordingHints?
    private(set) var score: String?
    private(set) var scoreError: String?
    private(set) var opponentError: String?
    private(set) var error: String?
    #if !CNF_PRODUCT
    private(set) var metrics = LabMetrics()
    #endif
    var input = SANInputState()

    var saving: Bool { saveTask != nil }
    var failedSave: Bool { failed != nil }
    var staleSave: Bool { failed?.conflict == true }
    var replacing: Bool { replacement != nil }
    var busy: Bool { saving || failedSave || replacing || loadState != .ready }
    var thinking: Bool { request != nil }
    var evaluating: Bool { scoreRequest != nil }
    var live: Bool { active && playing && reviewPly == nil && !busy }
    var acceptsInput: Bool { live && sheet?.playerTurn == true && sheet?.finished == false }

    init(store: GameStore = GameStore(), writer: (any GameWriting)? = nil, hints: RecordingHints? = nil,
         makeOpponent: @escaping () -> any Opponent = { OtterOpponent() },
         makeEvaluator: @escaping () -> any PositionEvaluator = { ArasanEvaluator.shared },
         makeSpeaker: @escaping () -> any ReplySpeaking = { ReplySpeaker() }) {
        self.store = store
        self.hints = hints
        self.writer = writer ?? store
        self.makeOpponent = makeOpponent
        self.makeEvaluator = makeEvaluator
        self.makeSpeaker = makeSpeaker
    }

    #if DEBUG && CNF_PRODUCT
    /// Functional UI tests can populate their own empty, disposable slot.
    /// Relaunch always exercises normal recovery of the last written revision.
    var prepareTestRecording: (() async throws -> Void)?

    /// Visual fixtures use the same presentation state as real games, but
    /// cannot open a slot, change it or start engine and audio services.
    convenience init(preview: GameSheet?, store: GameStore) {
        self.init(store: store)
        isPreview = true
        sheet = preview
        playing = preview != nil
        loadState = .ready
    }
    #endif

    func load() async {
        // A reappearing route must not supersede a recovery or replace the
        // base revision of a change awaiting confirmation or a save retry.
        guard !isPreview, !opening, !playing, !saving, !failedSave, !replacing else { return }
        opening = true
        defer { opening = false }
        loadState = .loading
        sheet = nil
        annotationUndo = nil
        savedCorrection = nil
        error = nil
        defaults = await store.defaults()
        do {
            #if DEBUG && CNF_PRODUCT
            if let prepareTestRecording {
                self.prepareTestRecording = nil
                try await prepareTestRecording()
            }
            #endif
            switch try await store.read() {
            case .empty: sheet = nil
            case .saved(let saved): sheet = saved
            case .damaged(let prior):
                loadState = .damaged(canRecover: prior != nil)
                return
            case .newer:
                loadState = .newer
                return
            }
            loadState = .ready
        } catch { loadState = .failed(error.localizedDescription) }
    }

    func recover(useBackup: Bool) {
        guard !opening, case .damaged = loadState else { return }
        opening = true
        loadState = .loading
        Task {
            defer { opening = false }
            do {
                sheet = try await store.recover(useBackup: useBackup)
                loadState = .ready
            } catch { loadState = .failed(error.localizedDescription) }
        }
    }

    func start(_ draft: GameDefaults) {
        start(draft.recording ? .record : draft.side.resolved, settings: draft.settings,
              side: draft.recording ? nil : draft.side)
    }

    func start(_ mode: GameMode, settings: GameSettings, side: PlaySide? = nil) {
        guard !busy, editor == nil else { return }
        do {
            let new = try GameSheet(mode: mode, settings: settings)
            propose(Change(sheet: new, show: true, side: side), confirm: sheet != nil)
        } catch { self.error = error.localizedDescription }
    }

    func abandon() {
        guard !busy, editor == nil, sheet != nil else { return }
        propose(Change(sheet: nil, show: false), confirm: true)
    }

    func resume() {
        guard !playing, !busy, let sheet else { return }
        if sheet.paused {
            submit(.resume)
        } else {
            playing = true
            refreshHint()
            resumeWork()
        }
    }

    func leave() {
        guard !isPreview, !busy, editor == nil, let sheet else { return }
        if sheet.finished {
            invalidate(release: true)
            reviewPly = nil
            annotationUndo = nil
            savedCorrection = nil
            playing = false
            input.clear()
            error = nil
        } else {
            submit(.pause)
        }
    }

    func clearEntryError() {
        if !failedSave { error = nil }
    }

    func submit(_ command: GameSheet.Command) {
        guard !isPreview, !busy, editor == nil, let sheet else { return }
        switch command {
        case .opponent: return // Only the checked engine request can supply this move.
        case .resume: guard !playing else { return }
        case .pause: guard playing else { return }
        case .flipBoard:
            guard active, playing, reviewPly != nil || sheet.mode == .record else { return }
        case .replace(let ply, _): guard reviewPly == ply, active else { return }
        default: guard live else { return }
        }
        do {
            let next = try sheet.applying(command)
            var confirm = false
            switch command {
            case .replace, .result, .reopen: confirm = true
            case .undo, .takeBack: confirm = sheet.finished
            case .san, .board: confirm = !sheet.forward.isEmpty && next.line.moves.last != sheet.forward.first
            default: break
            }
            propose(Change(sheet: next, show: !next.paused, command: command), confirm: confirm)
        } catch { self.error = error.localizedDescription }
    }

    var confirmationTitle: String {
        guard let replacement else { return "Confirm Change" }
        if replacement.sheet == nil {
            return sheet?.finished == true ? "Remove Saved Game?" : "Abandon Game?"
        }
        if replacement.command == nil { return "Replace Saved Game?" }
        return "Confirm Change"
    }

    var confirmationAction: String {
        guard let replacement else { return "Confirm" }
        if replacement.sheet == nil {
            return sheet?.finished == true ? "Remove Game" : "Abandon Game"
        }
        return replacement.command == nil ? "Replace Game" : "Confirm"
    }

    var confirmation: String? {
        guard let replacement else { return nil }
        guard let candidate = replacement.sheet else {
            return "This removes the game and its moves from this device. Library copies are kept."
        }
        switch replacement.command {
        case nil: return "Starting a new game discards the saved game and its moves. Library copies are kept."
        case .replace(let target, _):
            guard let sheet, let move = candidate.line.moveRecords.last?.san else { return nil }
            let count = sheet.ply - target
            let span = count == 1 ? "move" : "\(count) moves"
            let result = sheet.finished ? " and the result" : ""
            return "Replace the next \(span)\(result) with \(move)?"
        case .result:
            let message = "Finish this game? \(candidate.resultLabel)"
            guard let sheet, !sheet.forward.isEmpty else { return message }
            return message + "\n" + sheet.recordingLoss()
        case .undo, .takeBack: return "Take back the move and remove the result?"
        case .reopen: return "Remove the recorded result and continue?"
        case .san, .board:
            guard let sheet, !sheet.forward.isEmpty else { return nil }
            return sheet.recordingLoss() + " Continue?"
        default: return nil
        }
    }

    func confirmChange(_ accept: Bool) {
        guard let replacement else { return }
        self.replacement = nil
        if accept { save(replacement) } else { resumeWork() }
    }

    private func propose(_ change: Change, confirm: Bool) {
        guard !isPreview else { return }
        error = nil
        if confirm {
            invalidate(release: false)
            replacement = change
        } else {
            save(change)
        }
    }

    func retrySave() {
        guard let failed, !failed.conflict, !saving else { return }
        self.failed = nil
        save(failed.change)
    }

    func discard() {
        guard let failed else { return }
        self.failed = nil
        error = nil
        if failed.conflict {
            // The in-memory line is no longer a valid base for subsequent
            // moves. Return to setup and reopen it without running engines.
            invalidate(release: true)
            reviewPly = nil
            editor = nil
            input.clear()
            playing = false
            loadState = .loading
            Task { await load() }
            return
        }
        resumeWork()
    }

    private func save(_ change: Change) {
        guard !saving else { return }
        if !change.keepsPosition {
            invalidate(release: change.sheet?.revision.id != sheet?.revision.id
                       || !change.show || change.sheet?.finished == true)
        }
        if case .opponent = change.command {
            announceAfterSave = active && change.sheet?.settings.speech == true
        }
        let expected = sheet?.revision
        saveTask = Task {
            #if !CNF_PRODUCT
            let start = ContinuousClock.now
            #endif
            do {
                if let updated = try await writer.write(change.sheet, replacing: expected, side: change.side) {
                    defaults = updated
                }
                #if !CNF_PRODUCT
                metrics.saved(since: start)
                #endif
                saveTask = nil
                publish(change)
            } catch {
                saveTask = nil
                invalidate(release: false)
                failed = (change, error is GameStore.Conflict)
                self.error = "Not saved. \(error.localizedDescription)"
            }
        }
    }

    private func publish(_ change: Change) {
        let previous = sheet
        sheet = change.sheet
        playing = change.show
        error = nil
        annotationUndo = nil
        savedCorrection = nil
        switch change.recording {
        case .annotation(let undo): annotationUndo = undo
        case .draft(let correction, _):
            editor = nil
            reviewPly = nil
            savedCorrection = correction
        case nil: break
        }
        refreshHint()
        if change.keepsPosition, let next = sheet {
            // Same position. Retain any in-flight Otter request; do not sample
            // again just because speech or evaluation was toggled.
            request?.revision = next.revision
            scoreRequest?.revision = next.revision
            if previous?.settings.score != next.settings.score {
                clearScore(release: next.settings.score == .off)
            }
            if !next.settings.speech { speaker?.stop() }
        } else {
            input.clear()
            reviewPly = nil
        }
        if announceAfterSave {
            announceAfterSave = false
            repeatReply()
        }
        resumeWork()
    }

    private func refreshHint() {
        guard playing, let sheet, sheet.mode == .record, sheet.ply > 0 else {
            showReviewHint = false
            return
        }
        showReviewHint = hints?.show(for: sheet.revision.id) == true
    }

    func review(_ ply: Int?, tappedMove: Bool = false) {
        guard !isPreview, !busy, playing, editor == nil, let sheet else { return }
        if let ply, !(0...sheet.ply).contains(ply) { return }
        if let ply {
            if ply != annotationUndo?.ply { annotationUndo = nil }
            savedCorrection = nil
            if tappedMove, ply > 0, showReviewHint {
                hints?.dismiss(for: sheet.revision.id)
                showReviewHint = false
            }
        }
        invalidate(release: false)
        reviewPly = ply
        error = nil
        if ply == nil { resumeWork() }
    }

    func beginEdit(_ action: RecordingEditor.Action) {
        guard !isPreview, active, !busy, playing, editor == nil,
              let sheet, sheet.mode == .record, let ply = reviewPly, ply > 0 else { return }
        do {
            editor = try RecordingEditor(sheet, ply: ply, action: action)
            annotationUndo = nil
            error = nil
        } catch { self.error = error.localizedDescription }
    }

    func cancelEdits() {
        guard !busy else { return }
        editor = nil
        error = nil
    }

    func saveEdits() {
        guard !isPreview, active, !busy, playing, let sheet, let editor,
              editor.entry == nil, editor.inspecting == nil else { return }
        do {
            let next = try editor.draft.candidate(replacing: sheet, result: editor.result)
            let detail = RecordingChange.draft(correction: editor.draft.singleCorrection,
                                                sameLine: !editor.draft.changedLine)
            propose(Change(sheet: next, show: true, recording: detail), confirm: false)
        } catch { editor.error = error.localizedDescription }
    }

    func annotate(_ mark: MoveAnnotation?) {
        guard !isPreview, active, !busy, playing, let sheet, sheet.mode == .record,
              let ply = reviewPly, ply > 0 else { return }
        if let editor {
            editor.annotate(mark)
        } else {
            saveAnnotation(mark, at: ply, in: sheet, undoing: false)
        }
    }

    func undoAnnotation() {
        guard !isPreview, active, !busy, playing, editor == nil,
              let sheet, let undo = annotationUndo, undo.revision == sheet.revision,
              reviewPly == nil || reviewPly == undo.ply else { return }
        saveAnnotation(undo.previous, at: undo.ply, in: sheet, undoing: true)
    }

    private func saveAnnotation(_ mark: MoveAnnotation?, at ply: Int, in sheet: GameSheet, undoing: Bool) {
        guard sheet.marks[ply] != mark else { return }
        do {
            let next = try sheet.annotating(ply, with: mark)
            let undo = AnnotationUndo(revision: next.revision, ply: ply, previous: sheet.marks[ply])
            let detail = RecordingChange.annotation(undoing ? nil : undo)
            propose(Change(sheet: next, show: true, recording: detail), confirm: false)
        } catch { self.error = error.localizedDescription }
    }

    func sceneActive(_ value: Bool) {
        guard active != value else { return }
        active = value
        if value { resumeWork() } else { invalidate(release: true) }
    }

    func memoryWarning() {
        guard playing, let sheet, sheet.mode != .record, !sheet.finished else { return }
        invalidate(release: true)
        if sheet.needsReply { opponentError = "Memory pressure. Retry when ready." }
        if sheet.settings.score != .off { scoreError = "Evaluation paused to save memory." }
    }

    private func invalidate(release: Bool) {
        request = nil
        replyTask?.cancel()
        replyTask = nil
        // A background/foreground transition can finish before an in-flight
        // write returns. Keep the saved reply without resuming its speech.
        announceAfterSave = false
        speaker?.stop()
        opponentError = nil
        clearScore(release: release)
        if release {
            #if !CNF_PRODUCT
            metrics.exited()
            #endif
            speaker = nil
            if let opponent {
                self.opponent = nil
                let prior = cleanup
                cleanup = Task {
                    await prior?.value
                    await opponent.unload()
                }
            }
        }
    }

    private func clearScore(release: Bool) {
        scoreRequest = nil
        scoreTask?.cancel()
        scoreTask = nil
        score = nil
        scoreError = nil
        if release, let evaluator {
            self.evaluator = nil
            let prior = cleanup
            cleanup = Task {
                await prior?.value
                await evaluator.unload()
            }
        }
    }

    private func resumeWork() {
        guard live, let sheet, !sheet.finished, sheet.mode != .record else { return }
        if sheet.needsReply, !thinking, opponentError == nil { requestReply() }
        if sheet.settings.score == .live, !evaluating, score == nil, scoreError == nil { evaluate() }
    }

    private func current(_ activeRequest: Request?, for id: UUID) -> Bool {
        guard let activeRequest, live, !Task.isCancelled else { return false }
        return activeRequest.id == id && activeRequest.revision == sheet?.revision
            && activeRequest.ply == sheet?.ply
    }

    func requestReply() {
        guard !isPreview, live, !thinking, let sheet, sheet.needsReply else { return }
        opponentError = nil
        let token = Request(revision: sheet.revision, ply: sheet.ply)
        request = token
        replyTask = Task {
            await cleanup?.value
            while let saveTask { await saveTask.value }
            guard current(request, for: token.id) else { return }
            let player = opponent ?? makeOpponent()
            opponent = player
            do {
                #if !CNF_PRODUCT
                let start = ContinuousClock.now
                #endif
                let move = try await player.reply(to: sheet.line.moves, settings: sheet.settings.otter)
                while let saveTask { await saveTask.value }
                guard current(request, for: token.id), let now = self.sheet, now.needsReply else { return }
                #if !CNF_PRODUCT
                metrics.reply(since: start)
                #endif
                let candidate = try now.applying(.opponent(move))
                request = nil
                replyTask = nil
                save(Change(sheet: candidate, show: true, command: .opponent(move)))
            } catch {
                while let saveTask { await saveTask.value }
                guard current(request, for: token.id) else { return }
                request = nil
                replyTask = nil
                opponentError = "Otter: \(error.localizedDescription)"
            }
        }
    }

    func evaluate() {
        guard !isPreview, live, !evaluating, let sheet, !sheet.finished,
              sheet.mode != .record, sheet.settings.score != .off else { return }
        let token = Request(revision: sheet.revision, ply: sheet.ply)
        scoreRequest = token
        score = nil
        scoreError = nil
        scoreTask = Task {
            await cleanup?.value
            if sheet.needsReply && sheet.settings.score == .live {
                // Coalesce positions Otter answers before the user can read a score.
                try? await Task.sleep(for: .milliseconds(120))
            }
            while let saveTask { await saveTask.value }
            guard current(scoreRequest, for: token.id) else { return }
            let service = evaluator ?? makeEvaluator()
            evaluator = service
            do {
                #if !CNF_PRODUCT
                let start = ContinuousClock.now
                #endif
                let result = try await service.evaluate(EvaluationRequest(sheet))
                while let saveTask { await saveTask.value }
                guard current(scoreRequest, for: token.id) else { return }
                #if !CNF_PRODUCT
                metrics.score(since: start)
                #endif
                score = result.label
            } catch {
                while let saveTask { await saveTask.value }
                guard current(scoreRequest, for: token.id) else { return }
                scoreError = error.localizedDescription
            }
            scoreRequest = nil
            scoreTask = nil
        }
    }

    func repeatReply() {
        guard !isPreview, live, let sheet, let reply = sheet.latestReply,
              let before = try? sheet.line.position(atPly: reply.ply - 1) else { return }
        let output = speaker ?? makeSpeaker()
        speaker = output
        output.speak(reply.spoken(in: before))
    }
}
