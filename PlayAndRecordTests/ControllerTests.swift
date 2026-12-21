import ChessCore
import ChessUCI
import XCTest
@testable import PlayAndRecord

/// Deliberately ignores cancellation. Deliveries can outlive their position.
private actor DelayedEngine: Opponent, PositionEvaluator {
    private var moves: [CheckedContinuation<Move, Error>] = []
    private var scores: [CheckedContinuation<PositionEvaluation, Error>] = []
    private(set) var requests: [OtterSettings] = []
    var waiting: Int { moves.count }
    var scoring: Int { scores.count }

    func reply(to moves: [Move], settings: OtterSettings) async throws -> Move {
        requests.append(settings)
        return try await withCheckedThrowingContinuation { self.moves.append($0) }
    }

    func evaluate(_ request: EvaluationRequest) async throws -> PositionEvaluation {
        try await withCheckedThrowingContinuation { scores.append($0) }
    }

    func deliver(_ uci: String) throws { moves.removeFirst().resume(returning: try Move(string: uci)) }
    func deliverScore(_ cp: Int) { scores.removeFirst().resume(returning: .engine(.centipawns(cp))) }
    private(set) var unloads = 0
    func unload() { unloads += 1 }
}

@MainActor
private final class Speaker: ReplySpeaking {
    var phrases: [String] = []
    func speak(_ phrase: String) { phrases.append(phrase) }
    func stop() {}
}

private actor TestWriter: GameWriting {
    var failPly: Int?
    func fail(at ply: Int) { failPly = ply }
    private var holdPly: Int?
    private var held: CheckedContinuation<Void, Never>?
    var isHeld: Bool { held != nil }
    func hold(at ply: Int) { holdPly = ply }
    func release() {
        held?.resume()
        held = nil
    }

    func write(_ candidate: GameSheet?, replacing revision: GameRevision?, side: PlaySide?) async throws -> GameDefaults? {
        if let holdPly, candidate?.ply == holdPly {
            self.holdPly = nil
            await withCheckedContinuation { held = $0 }
        }
        if let failPly, candidate?.ply == failPly {
            self.failPly = nil
            throw PlayError("Injected write failure")
        }
        return nil
    }
}

@MainActor
final class ControllerTests: XCTestCase {
    func testEachMarkCanBeAddedRemovedAndUndoneWithoutLosingRedoOrResult() async throws {
        let app = await controller(DelayedEngine(), writer: TestWriter())
        try await setupRecording(app)
        let original = try XCTUnwrap(app.sheet)
        for mark in MoveAnnotation.allCases {
            app.annotate(mark)
            try await until { !app.busy }
            XCTAssertEqual(app.sheet?.marks, [3: mark])
            app.annotate(nil)
            try await until { !app.busy }
            XCTAssertEqual(app.sheet?.marks, [:])
            app.undoAnnotation()
            try await until { !app.busy }
            XCTAssertEqual(app.sheet?.marks, [3: mark])
            XCTAssertEqual(app.sheet?.forward, original.forward)
            XCTAssertEqual(app.sheet?.line.moves, original.line.moves)
        }
        app.review(nil)
        app.submit(.undo)
        try await until { app.acceptsInput }
        app.submit(.san("Nf3"))
        XCTAssertTrue(app.confirmation?.contains("2 redo moves and 1 annotation") == true)
        app.confirmChange(false)
        app.submit(.result(.agreement))
        XCTAssertTrue(app.confirmation?.contains("2 redo moves and 1 annotation") == true)
        app.confirmChange(true)
        try await until { !app.busy }
        XCTAssertEqual(app.sheet?.marks, [:])
        app.review(2)
        app.annotate(.brilliant)
        try await until { !app.busy }
        XCTAssertEqual(app.sheet?.declared, .agreement)
        app.undoAnnotation()
        try await until { !app.busy }
        XCTAssertEqual(app.sheet?.declared, .agreement)
        XCTAssertEqual(app.sheet?.marks, [:])
        XCTAssertEqual(app.sheet?.ply, 2)
    }

    private func setupRecording(_ app: PlayController) async throws {
        app.start(.record, settings: .init())
        try await until { app.acceptsInput }
        for san in ["e4", "e5", "Nc3", "Nc6"] {
            app.submit(.san(san))
            try await until { app.acceptsInput }
        }
        app.submit(.undo)
        try await until { app.acceptsInput }
        app.input.replaceAnswer(with: "O-O")
        app.review(3, tappedMove: true)
    }

    func testEditorKeepsInputAndRedoUntilOneSuccessfulWrite() async throws {
        let writer = TestWriter()
        let app = await controller(DelayedEngine(), writer: writer)
        try await setupRecording(app)
        let original = try XCTUnwrap(app.sheet)
        app.beginEdit(.correct)
        let first = try XCTUnwrap(app.editor?.entry)
        first.input.replaceAnswer(with: "Nf3")
        let preview = try XCTUnwrap(first.preview)
        app.editor?.boardEntry = true
        app.sceneActive(false)
        app.sceneActive(true)
        XCTAssertEqual(app.editor?.entry?.preview, preview)
        first.input.backspace()
        XCTAssertNil(first.preview)
        app.editor?.reviewChanges()
        XCTAssertNotNil(first.error)
        first.choose(try Move(string: "g1f3"))
        XCTAssertEqual(first.preview, preview)
        app.editor?.reviewChanges()
        app.submit(.flipBoard)
        app.review(nil)
        app.leave()
        XCTAssertEqual(app.reviewPly, 3)
        XCTAssertFalse(app.saving)
        app.cancelEdits()
        XCTAssertEqual(app.sheet?.revision, original.revision)
        XCTAssertEqual(app.sheet?.forward, original.forward)
        XCTAssertEqual(app.input.answer, "O-O")
        app.beginEdit(.correct)
        let editor = try XCTUnwrap(app.editor)
        editor.entry?.input.replaceAnswer(with: "Nf3")
        editor.reviewChanges()
        editor.inspect(1)
        app.annotate(.interesting)
        XCTAssertFalse(app.saving)
        XCTAssertEqual(editor.draft.prefix.marks[1], .interesting)
        XCTAssertTrue(try XCTUnwrap(app.sheet).marks.isEmpty)
        XCTAssertFalse(try XCTUnwrap(app.sheet).pgn().contains("$5"))
        editor.undo()
        XCTAssertTrue(editor.draft.prefix.marks.isEmpty)
        await writer.fail(at: 3)
        app.saveEdits()
        try await until { app.failedSave }
        XCTAssertEqual(app.sheet?.revision, original.revision)
        XCTAssertEqual(app.input.answer, "O-O")
        XCTAssertEqual(app.sheet?.forward, original.forward)
        XCTAssertNotNil(app.editor)
        await writer.hold(at: 3)
        app.retrySave()
        try await until { await writer.isHeld }
        app.saveEdits()
        app.cancelEdits()
        XCTAssertTrue(app.saving)
        XCTAssertEqual(app.sheet?.revision, original.revision)
        await writer.release()
        try await until { app.acceptsInput }
        XCTAssertNil(app.editor)
        XCTAssertNil(app.reviewPly)
        XCTAssertEqual(app.sheet?.revision.number, original.revision.number + 1)
        XCTAssertEqual(app.savedCorrection?.moveLabel, "2.Nf3")
        XCTAssertTrue(app.input.answer.isEmpty)
        XCTAssertTrue(try XCTUnwrap(app.sheet).forward.isEmpty)
    }

    func testImmediateAnnotationFailureAndUndoOnlyTouchOneMark() async throws {
        let writer = TestWriter()
        let app = await controller(DelayedEngine(), writer: writer)
        try await setupRecording(app)
        let original = try XCTUnwrap(app.sheet)
        await writer.fail(at: 3)
        app.annotate(.interesting)
        try await until { app.failedSave }
        XCTAssertNil(app.annotationUndo)
        XCTAssertEqual(app.sheet?.marks, [:])
        app.retrySave()
        try await until { !app.busy }
        XCTAssertEqual(app.reviewPly, 3)
        XCTAssertEqual(app.sheet?.marks, [3: .interesting])
        app.annotate(.interesting)
        XCTAssertFalse(app.saving)
        app.annotate(.brilliant)
        try await until { !app.busy }
        XCTAssertEqual(app.annotationUndo?.previous, .interesting)
        await writer.fail(at: 3)
        app.undoAnnotation()
        try await until { app.failedSave }
        XCTAssertEqual(app.sheet?.marks, [3: .brilliant])
        app.retrySave()
        try await until { !app.busy }
        XCTAssertEqual(app.sheet?.marks, [3: .interesting])
        XCTAssertNil(app.annotationUndo)
        app.undoAnnotation()
        XCTAssertFalse(app.saving)
        XCTAssertEqual(app.sheet?.revision.number, original.revision.number + 3)
        XCTAssertEqual(app.sheet?.forward, original.forward)
        XCTAssertEqual(app.sheet?.line.moves, original.line.moves)
        XCTAssertEqual(app.input.answer, "O-O")
        app.annotate(nil)
        try await until { !app.busy }
        app.review(2)
        XCTAssertNil(app.annotationUndo)
        app.undoAnnotation()
        XCTAssertEqual(app.sheet?.marks, [:])
    }

    func testOtherWindowAndRelaunchSeeOnlyCommittedGame() async throws {
        let dir = URL.temporaryDirectory.appending(path: "Recorder  test ♟ \(UUID())")
        defer { try? FileManager.default.removeItem(at: dir) }
        let app = PlayController(store: GameStore(directory: dir))
        await app.load()
        try await setupRecording(app)
        app.beginEdit(.correct)
        app.editor?.entry?.input.replaceAnswer(with: "Nf3")
        app.editor?.reviewChanges()
        let other = PlayController(store: GameStore(directory: dir))
        await other.load()
        other.resume()
        XCTAssertEqual(other.sheet?.line.moveRecords.last?.san, "Nc3")
        XCTAssertEqual(other.sheet?.forward.count, 1)
        other.review(2)
        other.annotate(.good)
        try await until { !other.busy }
        app.saveEdits()
        try await until { app.staleSave }
        app.retrySave()
        XCTAssertTrue(app.failedSave)
        XCTAssertNotNil(app.editor)
        XCTAssertEqual(app.input.answer, "O-O")
        app.discard()
        try await until { !app.busy }
        XCTAssertNil(app.editor)
        XCTAssertFalse(app.playing)
        XCTAssertEqual(app.sheet?.marks, [2: .good])
        XCTAssertEqual(app.sheet?.revision, other.sheet?.revision)
        XCTAssertEqual(app.sheet?.forward.count, 1)
        other.review(nil)
        other.undoAnnotation()
        try await until { !other.busy }
        let reopened = PlayController(store: GameStore(directory: dir))
        await reopened.load()
        XCTAssertEqual(reopened.sheet?.marks, [:])
        XCTAssertEqual(reopened.sheet?.ply, 3)
    }

    func testDiscoveryIsOncePerGameAndStopsAfterThreeGames() {
        let key = "recording.test.\(UUID())"
        defer { UserDefaults.standard.removeObject(forKey: key) }
        let hints = RecordingHints(key: key)
        for _ in 1...3 {
            let game = UUID()
            XCTAssertTrue(hints.show(for: game))
            XCTAssertTrue(RecordingHints(key: key).show(for: game))
            hints.dismiss(for: game)
            XCTAssertFalse(RecordingHints(key: key).show(for: game))
        }
        XCTAssertFalse(hints.show(for: UUID()))
    }

    private func until(_ condition: () async -> Bool) async throws {
        let limit = ContinuousClock.now + .seconds(5)
        while !(await condition()) {
            guard ContinuousClock.now < limit else { throw PlayError("Condition timed out.") }
            try await Task.sleep(for: .milliseconds(5))
        }
    }

    private func controller(
        _ engine: DelayedEngine, writer: TestWriter = TestWriter(), speaker: Speaker = Speaker()
    ) async -> PlayController {
        let store = GameStore(directory: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
        let model = PlayController(store: store, writer: writer, makeOpponent: { engine },
                                   makeEvaluator: { engine }, makeSpeaker: { speaker })
        await model.load()
        return model
    }

    func testOnlyCommittedSetupAndOptionsBecomeDefaults() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = GameStore(directory: dir)
        let app = PlayController(store: store)
        await app.load()
        var draft = app.defaults
        draft.side = .white
        draft.play.style = .strict
        draft.record.boardEntry = true // An uncommitted edit in the other mode.
        app.start(draft)
        try await until { app.acceptsInput }
        XCTAssertEqual(app.defaults.record, GameSettings())
        var edited = draft.play
        edited.speech = true
        edited.score = .onRequest
        app.submit(.settings(edited))
        try await until { app.acceptsInput }
        app.leave()
        try await until { !app.playing }
        draft.recording = true
        app.start(draft)
        XCTAssertTrue(app.replacing)
        app.confirmChange(false)
        let expected = GameDefaults(side: .white, play: edited)
        XCTAssertEqual(app.defaults, expected)
        let restored = PlayController(store: store)
        await restored.load()
        XCTAssertEqual(restored.defaults, expected)
        XCTAssertEqual(restored.sheet?.settings, edited)
        restored.abandon()
        restored.confirmChange(true)
        try await until { restored.sheet == nil }
        let afterAbandon = await store.defaults()
        XCTAssertEqual(afterAbandon, expected)
    }

    func testDoubleSubmitLateReplyAndFailedSaveRetainSameSample() async throws {
        let engine = DelayedEngine()
        let writer = TestWriter()
        let speaker = Speaker()
        let app = await controller(engine, writer: writer, speaker: speaker)
        app.start(.white, settings: .init(speech: true))
        try await until { app.acceptsInput }
        app.submit(.san("e4"))
        app.submit(.san("d4"))
        try await until { await engine.waiting == 1 }
        XCTAssertEqual(app.sheet?.line.moveRecords.first?.san, "e4")
        app.submit(.takeBack)
        try await until { app.acceptsInput }
        let adjusted = OtterSettings(rating: 1900, matchRating: false, customRating: 1100, variety: .predictable)
        app.submit(.settings(.init(otter: adjusted, speech: true)))
        try await until { app.acceptsInput }
        app.submit(.san("d4"))
        try await until { await engine.waiting == 2 }
        try await engine.deliver("c7c5")
        await writer.fail(at: 2)
        try await engine.deliver("d7d5")
        try await until { app.failedSave }
        XCTAssertEqual(app.sheet?.ply, 1)
        XCTAssertTrue(speaker.phrases.isEmpty)
        app.retrySave()
        try await until { app.acceptsInput }
        XCTAssertEqual(app.sheet?.line.moveRecords.map(\.san), ["d4", "d5"])
        let requests = await engine.requests
        XCTAssertEqual(requests, [OtterSettings(), adjusted])
        XCTAssertEqual(speaker.phrases, ["Pawn to D5"])
        app.repeatReply()
        XCTAssertEqual(speaker.phrases.count, 2)
        app.leave()
        try await until { !app.playing }
        app.resume()
        try await until { app.acceptsInput }
        XCTAssertEqual(speaker.phrases.count, 2)
        XCTAssertFalse(app.thinking)
    }

    func testReviewFlipPreservesCursorAndDraftWithoutCallingOtter() async throws {
        let engine = DelayedEngine()
        let app = await controller(engine)
        app.start(.white, settings: .init())
        try await until { app.acceptsInput }
        app.submit(.flipBoard)
        XCTAssertFalse(app.saving, "Otter play only allows flipping in review")
        app.submit(.san("e4"))
        try await until { await engine.waiting == 1 }
        try await engine.deliver("e7e5")
        try await until { app.acceptsInput }
        app.input.appendPhysicalKeyboardText("Nf")
        app.review(1)
        app.submit(.flipBoard)
        try await until { !app.saving }
        XCTAssertEqual(app.reviewPly, 1)
        XCTAssertEqual(app.sheet?.perspective, .black)
        XCTAssertEqual(app.sheet?.ply, 2)
        XCTAssertEqual(app.input.answer, "Nf")
        XCTAssertFalse(app.live)
        app.review(nil)
        XCTAssertTrue(app.acceptsInput)
        let requests = await engine.requests
        XCTAssertEqual(requests.count, 1)
    }

    func testBackgroundReviewAndLateEvaluation() async throws {
        let engine = DelayedEngine()
        let app = await controller(engine)
        app.start(.black, settings: .init(score: .onRequest))
        try await until { await engine.waiting == 1 }
        app.evaluate()
        try await until { await engine.scoring == 1 }
        app.submit(.settings(.init(score: .off)))
        try await until { !app.busy }
        await engine.deliverScore(42)
        XCTAssertTrue(app.thinking)
        app.review(0)
        try await engine.deliver("e2e4")
        app.review(nil)
        try await until { await engine.waiting == 1 }
        app.sceneActive(false)
        try await engine.deliver("c2c4")
        app.sceneActive(true)
        try await until { await engine.waiting == 1 }
        try await engine.deliver("d2d4")
        try await until { app.acceptsInput }
        XCTAssertEqual(app.sheet?.latestReply?.san, "d4")
        XCTAssertNil(app.score)
        app.submit(.settings(.init(score: .live)))
        try await until { await engine.scoring == 1 }
        await engine.deliverScore(-53)
        try await until { app.score != nil }
        XCTAssertEqual(app.score, "-0.53 · Black")
        app.submit(.san("d5"))
        XCTAssertNil(app.score)
        try await until { await engine.waiting == 1 }
        app.submit(.settings(.init(score: .off)))
        try await until { !app.busy }
        if await engine.scoring > 0 { await engine.deliverScore(15) }
        app.leave()
        try await engine.deliver("c2c4")
        try await until { !app.playing }
        XCTAssertEqual(app.sheet?.ply, 2)
    }

    func testMemoryWarningUnloadsBothServicesAndRejectsLateResultsBeforeRetry() async throws {
        let engine = DelayedEngine()
        let speaker = Speaker()
        let app = await controller(engine, speaker: speaker)
        app.start(.black, settings: .init(speech: true, score: .onRequest))
        try await until { await engine.waiting == 1 }
        app.evaluate()
        try await until { await engine.scoring == 1 }
        let revision = app.sheet?.revision

        app.memoryWarning()
        try await until { await engine.unloads == 2 }
        XCTAssertFalse(app.thinking)
        XCTAssertFalse(app.evaluating)
        XCTAssertNotNil(app.opponentError)
        XCTAssertNotNil(app.scoreError)
        XCTAssertEqual(app.sheet?.revision, revision)

        app.requestReply()
        app.evaluate()
        try await until { await engine.waiting == 2 }
        try await until { await engine.scoring == 2 }
        // The old position is still current; only the new request IDs may publish.
        try await engine.deliver("c2c4")
        await engine.deliverScore(-221)
        await engine.deliverScore(42)
        try await until { app.score != nil }
        XCTAssertEqual(app.score, "+0.42 · White")
        XCTAssertEqual(app.sheet?.ply, 0)
        XCTAssertTrue(speaker.phrases.isEmpty)
        try await engine.deliver("e2e4")
        try await until { app.acceptsInput }
        XCTAssertEqual(app.sheet?.latestReply?.san, "e4")
        XCTAssertEqual(speaker.phrases, ["Pawn to E4"])
        XCTAssertNil(app.score)
    }

    func testRecorderWithoutServicesAndConfirmationBeforeLoss() async throws {
        let writer = TestWriter()
        let engine = DelayedEngine()
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let app = PlayController(store: GameStore(directory: dir), writer: writer,
                                 makeOpponent: { XCTFail(); return engine },
                                 makeEvaluator: { XCTFail(); return engine },
                                 makeSpeaker: { XCTFail(); return Speaker() })
        await app.load()
        app.start(.record, settings: .init())
        try await until { app.acceptsInput }
        app.memoryWarning()
        XCTAssertTrue(app.acceptsInput)
        XCTAssertNil(app.opponentError)
        XCTAssertNil(app.scoreError)
        await writer.fail(at: 1)
        app.input.replaceAnswer(with: "e4")
        app.submit(.san(app.input.answer))
        try await until { app.failedSave }
        XCTAssertEqual(app.sheet?.ply, 0)
        XCTAssertEqual(app.input.answer, "e4")
        app.discard()
        app.submit(.san("e4"))
        try await until { app.acceptsInput }
        app.submit(.board(try Move(string: "e7e5")))
        try await until { app.acceptsInput }
        app.submit(.undo)
        try await until { app.acceptsInput }
        app.submit(.san("c5"))
        XCTAssertTrue(app.replacing)
        app.confirmChange(false)
        XCTAssertEqual(app.sheet?.forward.count, 1)
        app.submit(.redo)
        try await until { app.acceptsInput }
        app.review(1)
        app.submit(.replace(after: 1, san: "c5"))
        XCTAssertTrue(app.replacing)
        app.confirmChange(true)
        try await until { app.acceptsInput }
        XCTAssertEqual(app.sheet?.line.moveRecords.last?.san, "c5")
        app.evaluate()
        app.repeatReply()
        app.abandon()
        app.confirmChange(true)
        try await until { !app.playing }
        XCTAssertNil(app.sheet)
    }

    func testDiscardAfterConflictReopensDiskWithoutStartingOtter() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = GameStore(directory: dir)
        let app = PlayController(store: store, makeOpponent: { XCTFail(); return DelayedEngine() })
        await app.load()
        app.start(.record, settings: .init())
        try await until { app.acceptsInput }

        let updated = try GameSheet(mode: .black)
        try await store.write(updated, replacing: app.sheet?.revision)
        app.input.appendPhysicalKeyboardText("e4")
        app.submit(.san("e4"))
        try await until { app.failedSave }
        await app.load()
        app.clearEntryError()
        XCTAssertNotNil(app.error)
        XCTAssertEqual(app.sheet?.mode, .record)
        XCTAssertEqual(app.input.answer, "e4")
        app.discard()
        try await until { !app.busy }
        XCTAssertFalse(app.playing)
        XCTAssertEqual(app.sheet?.revision, updated.revision)
        XCTAssertFalse(app.thinking)
        XCTAssertEqual(app.input.answer, "")
    }

    func testRelaunchDoesNotPlayUntilResumeOrResampleASavedMove() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = GameStore(directory: dir)
        let initial = try GameSheet(mode: .white, settings: .init(speech: true))
        try await store.write(initial, replacing: nil)
        try await store.write(initial.applying(.san("e4")), replacing: initial.revision)
        let engine = DelayedEngine()
        let speaker = Speaker()
        let app = PlayController(store: store, makeOpponent: { engine }, makeSpeaker: { speaker })
        await app.load()
        XCTAssertFalse(app.thinking)
        app.resume()
        try await until { await engine.waiting == 1 }
        app.submit(.opponent(try Move(string: "c7c5")))
        XCTAssertFalse(app.saving)
        try await engine.deliver("e7e5")
        try await until { app.acceptsInput }
        XCTAssertEqual(speaker.phrases, ["Pawn to E5"])
        let restored = PlayController(store: store,
                                      makeOpponent: { XCTFail(); return engine },
                                      makeSpeaker: { XCTFail(); return speaker })
        await restored.load()
        restored.resume()
        XCTAssertTrue(restored.acceptsInput)
        XCTAssertFalse(restored.thinking)
        XCTAssertEqual(restored.sheet?.line.moveRecords.map(\.san), ["e4", "e5"])
    }

    func testBackgroundDuringReplySaveDoesNotReplayOldSpeech() async throws {
        let engine = DelayedEngine()
        let speaker = Speaker()
        let writer = TestWriter()
        let app = await controller(engine, writer: writer, speaker: speaker)
        await writer.hold(at: 1)
        app.start(.black, settings: .init(speech: true))
        try await until { await engine.waiting == 1 }
        try await engine.deliver("d2d4")
        try await until { await writer.isHeld }
        app.sceneActive(false)
        app.sceneActive(true)
        await writer.release()
        try await until { app.acceptsInput }
        XCTAssertEqual(app.sheet?.latestReply?.san, "d4")
        XCTAssertTrue(speaker.phrases.isEmpty)
        XCTAssertFalse(app.thinking)
        app.repeatReply()
        XCTAssertEqual(speaker.phrases, ["Pawn to D4"])
    }

    func testCorrectingResultRequiresConfirmationAndInvalidSANRemainsEditable() async throws {
        let app = await controller(DelayedEngine())
        app.start(.record, settings: .init())
        try await until { app.acceptsInput }
        app.input.appendPhysicalKeyboardText("e4+")
        app.submit(.san(app.input.answer))
        XCTAssertTrue(app.error?.contains("check") == true)
        XCTAssertEqual(app.sheet?.ply, 0)
        XCTAssertEqual(app.input.answer, "e4+")
        app.input.backspace()
        app.clearEntryError()
        XCTAssertNil(app.error)
        app.submit(.san(app.input.answer))
        try await until { app.acceptsInput }
        app.submit(.result(.agreement))
        app.confirmChange(true)
        try await until { app.sheet?.finished == true }
        app.submit(.undo)
        XCTAssertTrue(app.replacing)
        app.confirmChange(false)
        XCTAssertEqual(app.sheet?.result, .draw)
        app.review(0)
        app.submit(.replace(after: 0, san: "d4"))
        XCTAssertEqual(app.confirmation, "Replace the next move and the result with d4?")
        app.confirmChange(true)
        try await until { app.acceptsInput }
        XCTAssertEqual(app.sheet?.line.moveRecords.last?.san, "d4")
    }
}
