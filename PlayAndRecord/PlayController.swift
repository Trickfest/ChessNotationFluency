import ChessCore
import ChessUCI
import Foundation
import Observation

@MainActor @Observable
final class PlayController {
    enum LoadState: Equatable {
        case loading, ready, damaged(canRecover: Bool), newer, failed(String)
    }

    private struct Change {
        let sheet: GameSheet?
        let show: Bool
        var command: GameSheet.Command?
        var settingsOnly: Bool {
            if case .settings = command { return true }
            return false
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
    private var replyTask: Task<Void, Never>?
    private var scoreTask: Task<Void, Never>?
    private var cleanup: Task<Void, Never>?
    private var saveTask: Task<Void, Never>?
    private var request: Request?
    private var scoreRequest: Request?
    private var failed: Change?
    private var replacement: Change?
    private var active = true

    private(set) var sheet: GameSheet?
    private(set) var loadState = LoadState.loading
    private(set) var playing = false
    private(set) var reviewPly: Int?
    private(set) var score: String?
    private(set) var scoreError: String?
    private(set) var opponentError: String?
    private(set) var error: String?
    private(set) var metrics = LabMetrics()
    var input = SANInputState()

    var saving: Bool { saveTask != nil }
    var failedSave: Bool { failed != nil }
    var replacing: Bool { replacement != nil }
    var busy: Bool { saving || failedSave || replacing || loadState != .ready }
    var thinking: Bool { request != nil }
    var evaluating: Bool { scoreRequest != nil }
    var live: Bool { active && playing && reviewPly == nil && !busy }
    var acceptsInput: Bool { live && sheet?.playerTurn == true && sheet?.finished == false }

    init(store: GameStore = GameStore(), writer: (any GameWriting)? = nil,
         makeOpponent: @escaping () -> any Opponent = { MaiaOpponent() },
         makeEvaluator: @escaping () -> any PositionEvaluator = { StockfishEvaluator.shared },
         makeSpeaker: @escaping () -> any ReplySpeaking = { ReplySpeaker() }) {
        self.store = store
        self.writer = writer ?? store
        self.makeOpponent = makeOpponent
        self.makeEvaluator = makeEvaluator
        self.makeSpeaker = makeSpeaker
    }

    func load() async {
        guard !playing, !saving else { return }
        loadState = .loading
        do {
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
        guard case .damaged = loadState else { return }
        loadState = .loading
        Task {
            do {
                sheet = try await store.recover(useBackup: useBackup)
                loadState = .ready
            } catch { loadState = .failed(error.localizedDescription) }
        }
    }

    func start(_ mode: GameMode, settings: GameSettings) {
        guard !busy else { return }
        do {
            let new = try GameSheet(mode: mode, settings: settings)
            propose(Change(sheet: new, show: true), confirm: sheet != nil)
        } catch { self.error = error.localizedDescription }
    }

    func abandon() {
        guard !busy, sheet != nil else { return }
        propose(Change(sheet: nil, show: false), confirm: true)
    }

    func resume() {
        guard !playing, !busy, let sheet else { return }
        if sheet.paused {
            submit(.resume)
        } else {
            playing = true
            resumeWork()
        }
    }

    func leave() {
        guard !busy, let sheet else { return }
        if sheet.finished {
            invalidate(release: true)
            reviewPly = nil
            playing = false
            input.clear()
            error = nil
        } else {
            submit(.pause)
        }
    }

    func submit(_ command: GameSheet.Command) {
        guard !busy, let sheet else { return }
        switch command {
        case .resume: guard !playing else { return }
        case .pause: guard playing else { return }
        case .replace(let ply, _): guard reviewPly == ply, active else { return }
        default: guard live else { return }
        }
        do {
            let next = try sheet.applying(command)
            var confirm = false
            switch command {
            case .replace, .result, .reopen: confirm = true
            case .san, .board: confirm = !sheet.forward.isEmpty && next.line.moves.last != sheet.forward.first
            default: break
            }
            propose(Change(sheet: next, show: !next.paused, command: command), confirm: confirm)
        } catch { self.error = error.localizedDescription }
    }

    var confirmation: String? {
        guard let replacement else { return nil }
        guard let candidate = replacement.sheet else { return "Abandon this game and its saved moves?" }
        switch replacement.command {
        case nil: return "Replace the saved game? Its moves will no longer be available."
        case .replace(let target, _):
            let count = (sheet?.ply ?? target) - target
            let move = candidate.line.moveRecords.last?.san ?? ""
            return "Replace the next \(count) half-move(s) and the result with \(move)?"
        case .result: return "Finish this game? \(candidate.resultLabel)"
        case .reopen: return "Remove the recorded result and continue?"
        default: return "This move replaces the remaining redo line. Continue?"
        }
    }

    func confirmChange(_ accept: Bool) {
        guard let replacement else { return }
        self.replacement = nil
        if accept { save(replacement) } else { resumeWork() }
    }

    private func propose(_ change: Change, confirm: Bool) {
        error = nil
        if confirm {
            invalidate(release: false)
            replacement = change
        } else {
            save(change)
        }
    }

    func retrySave() {
        guard let failed, !saving else { return }
        self.failed = nil
        save(failed)
    }

    func discard() {
        guard failed != nil else { return }
        failed = nil
        error = nil
        resumeWork()
    }

    private func save(_ change: Change) {
        guard !saving else { return }
        if !change.settingsOnly {
            invalidate(release: change.sheet?.revision.id != sheet?.revision.id
                       || !change.show || change.sheet?.finished == true)
        }
        let expected = sheet?.revision
        saveTask = Task {
            let start = ContinuousClock.now
            do {
                try await writer.write(change.sheet, replacing: expected)
                metrics.saved(since: start)
                saveTask = nil
                publish(change)
            } catch {
                saveTask = nil
                invalidate(release: false)
                failed = change
                self.error = "Not saved. \(error.localizedDescription)"
            }
        }
    }

    private func publish(_ change: Change) {
        let previous = sheet
        sheet = change.sheet
        playing = change.show
        error = nil
        if change.settingsOnly, let next = sheet {
            // Same position. Retain any in-flight Maia request; do not sample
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
        if case .opponent = change.command, sheet?.settings.speech == true, active {
            repeatReply()
        }
        resumeWork()
    }

    func review(_ ply: Int?) {
        guard !busy, playing, let sheet else { return }
        if let ply, !(0...sheet.ply).contains(ply) { return }
        invalidate(release: false)
        reviewPly = ply
        error = nil
        if ply == nil { resumeWork() }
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
        speaker?.stop()
        opponentError = nil
        clearScore(release: release)
        if release {
            metrics.exited()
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
        guard live, !thinking, let sheet, sheet.needsReply else { return }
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
                let start = ContinuousClock.now
                let move = try await player.reply(to: sheet.line.moves, rating: sheet.settings.rating)
                while let saveTask { await saveTask.value }
                guard current(request, for: token.id), let now = self.sheet, now.needsReply else { return }
                metrics.reply(since: start)
                let candidate = try now.applying(.opponent(move))
                request = nil
                replyTask = nil
                save(Change(sheet: candidate, show: true, command: .opponent(move)))
            } catch {
                while let saveTask { await saveTask.value }
                guard current(request, for: token.id) else { return }
                request = nil
                replyTask = nil
                opponentError = "Maia: \(error.localizedDescription)"
            }
        }
    }

    func evaluate() {
        guard live, !evaluating, let sheet, !sheet.finished,
              sheet.mode != .record, sheet.settings.score != .off else { return }
        let token = Request(revision: sheet.revision, ply: sheet.ply)
        scoreRequest = token
        score = nil
        scoreError = nil
        scoreTask = Task {
            await cleanup?.value
            if sheet.needsReply && sheet.settings.score == .live {
                // Coalesce positions Maia answers before the user can read a score.
                try? await Task.sleep(for: .milliseconds(120))
            }
            while let saveTask { await saveTask.value }
            guard current(scoreRequest, for: token.id) else { return }
            let service = evaluator ?? makeEvaluator()
            evaluator = service
            do {
                let start = ContinuousClock.now
                let result = try await service.evaluate(sheet.line.moves, turn: sheet.turn)
                while let saveTask { await saveTask.value }
                guard current(scoreRequest, for: token.id) else { return }
                metrics.score(since: start)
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
        guard live, let sheet, let reply = sheet.latestReply,
              let before = try? sheet.line.position(atPly: reply.ply - 1) else { return }
        let output = speaker ?? makeSpeaker()
        speaker = output
        output.speak(reply.spoken(in: before))
    }
}
