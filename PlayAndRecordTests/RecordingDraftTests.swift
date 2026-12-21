import ChessCore
import XCTest
@testable import PlayAndRecord

final class RecordingDraftTests: XCTestCase {
    func testReplayRechecksFiftyMoveClaimAndStopsAtAutomaticSeventyFiveMoveDraw() throws {
        // Knight tours of different lengths avoid a fifth occurrence before
        // the half-move clock reaches 150. Neither side makes a capture.
        let white = ["g1", "f3", "d4", "e6", "g5", "h3"]
        let black = ["b8", "c6", "a5", "c4", "b6", "a4", "c5", "a6"]
        let moves = (0..<150).map { index -> String in
            let path = index.isMultiple(of: 2) ? white : black
            let step = index / 2
            return path[step % path.count] + path[(step + 1) % path.count]
        }
        var snapshot = try GameSheet(mode: .record).snapshot
        snapshot.moves = Array(moves.prefix(100))
        let claimed = try GameSheet(restoring: snapshot).applying(.result(.fifty))
        var draft = try RecordingDraft(claimed)
        try draft.apply(.correct(100, Move(string: "c6b8")))
        XCTAssertTrue(draft.requiresResultChoice)
        XCTAssertEqual(try draft.candidate(replacing: claimed, result: .keep).declared, .fifty)
        try draft.apply(.correct(100, Move(string: "h7h6")))
        XCTAssertFalse(draft.requiresResultChoice)
        XCTAssertThrowsError(try draft.candidate(replacing: claimed, result: .keep))
        XCTAssertFalse(try draft.candidate(replacing: claimed).finished)

        snapshot.moves = Array(moves.prefix(149)) + ["h7h6", "h2h3"]
        let extended = try GameSheet(restoring: snapshot)
        var automatic = try RecordingDraft(extended)
        try automatic.apply(.correct(150, Move(string: moves[149])))
        XCTAssertEqual(automatic.prefix.status, .draw(.seventyFiveMoveRule))
        XCTAssertEqual(automatic.issue?.kind, .ended)
        XCTAssertEqual(automatic.issue?.ply, 151)
        XCTAssertThrowsError(try automatic.candidate(replacing: extended))
        try automatic.apply(.removeRemaining(151))
        let final = try automatic.candidate(replacing: extended)
        XCTAssertEqual(final.result, .draw)
        XCTAssertEqual(try GameSheet(restoring: final.snapshot).status, .draw(.seventyFiveMoveRule))
    }

    func testCopyExportAndLibraryUseIdenticalVerifiedPGN() throws {
        let game = try record(ruy).annotating(5, with: .interesting).applying(.result(.agreement))
        let document = try ScoresheetPGN(game)
        XCTAssertEqual(document.revision, game.revision)
        var sent: String?
        XCTAssertTrue(document.copy {
            sent = $0
            return true
        })
        XCTAssertFalse(document.copy { _ in false })
        let folder = FileManager.default.temporaryDirectory.appending(path: "PGN  files • ♞ \(UUID())")
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: "Ruy López  – White's #1 (♝).pgn")
        let other = folder.appending(path: "Ruy López – White's #1 (♝).pgn")
        try Data("Different game".utf8).write(to: other)
        try document.exportFile.write(to: file, options: .atomic, originalContentsURL: nil)
        let bytes = try Data(contentsOf: file)
        XCTAssertEqual(bytes, Data(try XCTUnwrap(sent).utf8))
        XCTAssertEqual(bytes, Data(document.text.utf8))
        XCTAssertEqual(try Data(contentsOf: other), Data("Different game".utf8))
        let parsed = try PGNSerializer().game(from: String(decoding: bytes, as: UTF8.self))
        XCTAssertEqual(parsed.mainlineMoves, game.line.moves)
        XCTAssertEqual(parsed.moveRecords[4].san, "Bb5")
        XCTAssertEqual(parsed.moveRecords[4].nags.map(\.rawValue), [5])
        XCTAssertEqual(parsed.result, .draw)
        XCTAssertEqual(parsed.tagValue(for: "ECO"), "C88")
        XCTAssertThrowsError(try document.exportFile.write(
            to: file.appending(path: "invalid parent.pgn"), options: .atomic, originalContentsURL: nil
        ))
        let updated = try ScoresheetPGN(game.annotating(5, with: .good))
        XCTAssertNotEqual(updated.revision, document.revision)
        XCTAssertNotEqual(updated.text, sent)
        XCTAssertEqual(try Data(contentsOf: file), bytes)
    }

    func testReturningToTheSameMovePreservesItsMarkAndIdentity() throws {
        let saved = try record(ruy).annotating(3, with: .good).annotating(6, with: .interesting)
        var draft = try RecordingDraft(saved)
        let id = draft.entries[5].id
        try draft.apply(.delete(6))
        try draft.apply(.insert(6, Move(string: "a7a6")))
        XCTAssertEqual(draft.entries[5].id, id)
        XCTAssertEqual(draft.entries[5].mark, .interesting)
        XCTAssertFalse(draft.changed)
        try draft.apply(.correct(3, Move(string: "b1c3")))
        XCTAssertNil(draft.entries[2].mark)
        try draft.apply(.correct(3, Move(string: "g1f3")))
        XCTAssertFalse(draft.changed)
        try draft.apply(.annotate(3, nil))
        try draft.apply(.correct(3, Move(string: "b1c3")))
        try draft.apply(.correct(3, Move(string: "g1f3")))
        XCTAssertNil(draft.entries[2].mark)
        XCTAssertTrue(draft.changed)
        XCTAssertFalse(draft.changedLine)
        let updated = try draft.candidate(replacing: saved)
        XCTAssertEqual(updated.marks, [6: .interesting])
    }

    @MainActor
    func testChangedPromotionRequiresConfirmationForDifferentPieceUsingSameSquares() throws {
        let saved = try record("a4 h5 a5 h4 a6 h3 axb7 hxg2 bxa8=Q gxh1=Q Qxb8").annotating(11, with: .mistake)
        let editor = try RecordingEditor(saved, ply: 9, action: .correct)
        editor.entry?.input.replaceAnswer(with: "bxa8=R")
        editor.reviewChanges()
        XCTAssertEqual(editor.draft.issue?.ply, 11)
        editor.start(.correct, at: 11)
        editor.entry?.input.replaceAnswer(with: "Rxb8")
        editor.reviewChanges()
        XCTAssertNil(editor.draft.issue)
        XCTAssertNil(editor.entry)
        XCTAssertEqual(editor.draft.prefix.line.moves.last, saved.line.moves.last)
        XCTAssertTrue(editor.draft.isEdited(editor.draft.entries[10]))
        XCTAssertNil(editor.draft.singleCorrection)
        XCTAssertEqual(editor.draft.revisitPly, 11)
        XCTAssertNil(editor.draft.entries[10].mark)
        XCTAssertEqual(try editor.draft.candidate(replacing: saved).line.moveRecords.last?.san, "Rxb8")
    }

    func testReplayRecomputesDisambiguationAndCheckAndPreservesPieceIntent() throws {
        let opening = try record("Nf3 d5 d4 e6 Nbd2").annotating(5, with: .good)
        var draft = try RecordingDraft(opening)
        try draft.apply(.correct(1, Move(string: "h2h3")))
        XCTAssertEqual(draft.entries.last?.san, "Nd2")
        XCTAssertEqual(draft.entries.last?.move, try Move(string: "b1d2"))
        XCTAssertEqual(draft.prefix.marks, [5: .good])
        var check = try RecordingDraft(record("e4 e6 Bb5"))
        try check.apply(.correct(2, Move(string: "d7d5")))
        XCTAssertEqual(check.entries.last?.san, "Bb5+")
        var ep = try RecordingDraft(record("e4 a6 e5 d5 exd6"))
        try ep.apply(.correct(4, Move(string: "b7b5")))
        XCTAssertEqual(ep.issue?.ply, 5)
        let original = try record("a4 h5 a5 h4 a6 h3 axb7 hxg2 bxa8=N")
        var promotion = try RecordingDraft(original)
        let context = try promotion.position(before: 9)
        XCTAssertThrowsError(try context.preview(san: "bxa8"))
        XCTAssertEqual(try context.preview(san: "bxa8=R"), try context.preview(move: Move(string: "b7a8r")))
        try promotion.apply(.correct(9, Move(string: "b7a8r")))
        XCTAssertEqual(try promotion.candidate(replacing: original).line.moveRecords.last?.san, "bxa8=R")
    }

    func testResultClaimsForcedEndsAndStrictPreview() throws {
        let cycle = "Nf3 Nf6 Ng1 Ng8 "
        let three = try record(cycle + cycle).applying(.result(.repetition))
        var changed = try RecordingDraft(three)
        try changed.apply(.correct(8, Move(string: "f6h5")))
        XCTAssertFalse(changed.requiresResultChoice)
        XCTAssertThrowsError(try changed.candidate(replacing: three, result: .keep))
        XCTAssertFalse(try changed.candidate(replacing: three).finished)
        let original = try record(String(repeating: cycle, count: 3) + "Nf3 Nf6 Ng1 Nh5 e4 e5")
        var draft = try RecordingDraft(original)
        try draft.apply(.correct(16, Move(string: "f6g8")))
        XCTAssertEqual(draft.prefix.status, .draw(.fivefoldRepetition))
        XCTAssertEqual(draft.issue?.kind, .ended)
        XCTAssertEqual(draft.issue?.ply, 17)
        XCTAssertThrowsError(try draft.position(before: 17))
        try draft.apply(.removeRemaining(17))
        XCTAssertEqual(try draft.candidate(replacing: original).result, .draw)
        let saved = try record("f3 e5 g4 d5").applying(.settings(.init(style: .strict)))
            .applying(.result(.whiteWins))
        var mate = try RecordingDraft(saved)
        XCTAssertThrowsError(try mate.position(before: 4).preview(san: "Qh4"))
        let move = try mate.position(before: 4).preview(san: "Qh4#")
        try mate.apply(.correct(4, move.move))
        XCTAssertFalse(mate.requiresResultChoice)
        XCTAssertEqual(try mate.candidate(replacing: saved).result, .blackWins)
        XCTAssertThrowsError(try RecordingDraft(GameSheet(mode: .white)))
        XCTAssertThrowsError(try RecordingDraft(original, selected: 0))
    }

    func testTruncationRedoMarkLossAndDraftUndo() throws {
        let saved = try record(ruy).annotating(5, with: .interesting)
            .annotating(13, with: .mistake).annotating(14, with: .good)
            .applying(.undo).applying(.flipBoard)
        var draft = try RecordingDraft(saved, selected: 5)
        try draft.apply(.annotate(5, .brilliant))
        let onlyMark = try draft.candidate(replacing: saved)
        XCTAssertEqual(onlyMark.forward, saved.forward)
        XCTAssertEqual(onlyMark.marks[14], .good)
        XCTAssertEqual(saved.marks[5], .interesting)
        try draft.undo()
        XCTAssertFalse(draft.changed)
        try draft.apply(.replaceFrom(5, Move(string: "f1c4")))
        let game = try draft.candidate(replacing: saved)
        XCTAssertEqual(game.ply, 5)
        XCTAssertTrue(game.forward.isEmpty)
        XCTAssertTrue(game.marks.isEmpty)
        XCTAssertTrue(game.flipped)
        XCTAssertEqual(game.created, saved.created)
        XCTAssertEqual(game.settings, saved.settings)
        XCTAssertThrowsError(try draft.candidate(replacing: saved.applying(.flipBoard)))
        XCTAssertThrowsError(try draft.candidate(replacing: record(ruy)))
        try draft.undo()
        XCTAssertEqual(draft.prefix.marks, saved.marks)
        XCTAssertEqual(draft.prefix.forward, saved.forward)
        XCTAssertFalse(draft.changed)
    }

    func testAllGlyphsRoundTripAndRedoDoesNotLeakIntoExport() throws {
        var sheet = try record(ruy).applying(.result(.agreement))
        for (index, mark) in MoveAnnotation.allCases.enumerated() {
            sheet = try sheet.annotating(index + 1, with: mark)
        }
        let restored = try GameSheet(restoring: sheet.snapshot)
        let parsed = try PGNSerializer().game(from: restored.pgn())
        XCTAssertEqual(parsed.moveRecords.flatMap(\.nags).map(\.rawValue), Array(1...6))
        XCTAssertEqual(parsed.moveRecords.map(\.san), sheet.line.moveRecords.map(\.san))
        XCTAssertEqual(parsed.result, .draw)
        XCTAssertEqual(parsed.tagValue(for: "ECO"), "C88")
        XCTAssertTrue(try restored.pgn().contains("3. Bb5 $5 a6"))
        XCTAssertThrowsError(try record("e4!"))
        let marked = try record("e4 e5 Nf3").annotating(3, with: .brilliant)
        let undone = try GameSheet(restoring: marked.applying(.undo).snapshot)
        XCTAssertFalse(try undone.pgn().contains("$3"))
        XCTAssertEqual(try undone.applying(.redo).marks, marked.marks)
        XCTAssertEqual(try undone.applying(.san("Nf3")).marks, marked.marks)
        XCTAssertTrue(try undone.applying(.san("Nc3")).marks.isEmpty)
        XCTAssertTrue(try undone.applying(.result(.agreement)).marks.isEmpty)
        XCTAssertEqual(try marked.annotating(3, with: .brilliant).revision, marked.revision)
        XCTAssertTrue(try marked.annotating(3, with: nil).marks.isEmpty)
    }

    func testLegacyAndInvalidAnnotationFields() throws {
        let unmarked = try record("e4 e5")
        let bytes = try JSONEncoder().encode(unmarked.snapshot)
        XCTAssertFalse(String(decoding: bytes, as: UTF8.self).contains("annotations"))
        let legacy = try JSONDecoder().decode(GameSheet.Snapshot.self, from: bytes)
        XCTAssertTrue(try GameSheet(restoring: legacy).marks.isEmpty)
        for indices in [[0], [-1], [3], [1, 1]] {
            var bad = legacy
            bad.annotations = indices.map { .init(ply: $0, value: .mistake) }
            XCTAssertThrowsError(try GameSheet(restoring: bad))
        }
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        json["annotations"] = [["ply": 1, "value": 7]]
        let unknown = try JSONSerialization.data(withJSONObject: json)
        XCTAssertThrowsError(try JSONDecoder().decode(GameSheet.Snapshot.self, from: unknown))
        var otter = try GameSheet(mode: .white).applying(.san("e4")).snapshot
        otter.annotations = [.init(ply: 1, value: .good)]
        XCTAssertThrowsError(try GameSheet(restoring: otter))
    }

    private let ruy = "e4 e5 Nf3 Nc6 Bb5 a6 Ba4 Nf6 O-O Be7 Re1 b5 Bb3 d6"

    private func record(_ text: String) throws -> GameSheet {
        try text.split(whereSeparator: \.isWhitespace).reduce(GameSheet(mode: .record)) {
            try $0.applying(.san(String($1)))
        }
    }

    func testKnightCorrectionKeepsFiveMovesAndCanContinueAndExportDraw() throws {
        let original = try record("e4 e5 Nc3 Nc6 Bb5 a6 Ba4 Nf6")
        XCTAssertThrowsError(try original.applying(.san("O-O")))
        var draft = try RecordingDraft(original)
        let preview = try draft.position(before: 3).preview(san: "Nf3")
        XCTAssertEqual(preview.move, try Move(string: "g1f3"))
        XCTAssertEqual(preview.position, try record("e4 e5 Nf3").position)
        try draft.apply(.correct(3, preview.move))
        XCTAssertNil(draft.issue)
        XCTAssertEqual(draft.prefix.ply, 8)
        XCTAssertEqual(draft.prefix.opening?.eco, "C70")
        XCTAssertEqual(draft.prefix.line.moves.suffix(5), original.line.moves.suffix(5))
        var game = try draft.candidate(replacing: original)
        XCTAssertEqual(game.revision.number, original.revision.number + 1)
        for token in ["O-O", "Be7", "Re1", "b5", "Bb3", "d6"] {
            game = try game.applying(.san(token))
        }
        let restored = try GameSheet(restoring: game.applying(.result(.agreement)).snapshot)
        XCTAssertEqual(restored.line.moves, try record(ruy).line.moves)
        XCTAssertEqual(restored.declared, .agreement)
        XCTAssertEqual(restored.opening?.eco, "C88")
        let exported = try PGNSerializer().game(from: restored.pgn())
        XCTAssertEqual(exported.mainlineMoves, restored.line.moves)
        XCTAssertEqual(exported.result, .draw)
        XCTAssertEqual(exported.tagValue(for: "ECO"), "C88")
    }

    func testBlockedCastleNeverSkipsAndRepairsOneProblemAtATime() throws {
        let original = try record(ruy).applying(.result(.agreement))
        var draft = try RecordingDraft(original)
        try draft.apply(.correct(3, Move(string: "b1c3")))
        XCTAssertEqual(draft.prefix.ply, 8)
        XCTAssertEqual(draft.issue?.ply, 9)
        XCTAssertTrue(draft.issue?.reason.contains("g1") == true)
        XCTAssertEqual(draft.waitingCount, 5)
        XCTAssertEqual(draft.entries.last?.san, "d6")
        XCTAssertEqual(draft.revisitPly, 3)
        XCTAssertThrowsError(try draft.candidate(replacing: original, result: .keep))
        XCTAssertThrowsError(try draft.position(before: 10))
        let blocked = draft
        try draft.apply(.correct(9, Move(string: "g1f3")))
        XCTAssertEqual(draft.issue?.ply, 11)
        XCTAssertEqual(draft.revisitPly, 9)
        try draft.apply(.correct(11, Move(string: "e1g1")))
        XCTAssertNil(draft.issue)
        XCTAssertTrue(draft.requiresResultChoice)
        XCTAssertThrowsError(try draft.candidate(replacing: original))
        let game = try draft.candidate(replacing: original, result: .keep)
        XCTAssertEqual(game.ply, 14)
        XCTAssertEqual(game.result, .draw)
        XCTAssertEqual(game.revision.number, original.revision.number + 1)
        XCTAssertFalse(try draft.candidate(replacing: original, result: .reopen).finished)
        try draft.undo()
        XCTAssertEqual(draft.issue?.ply, 11)
        try draft.undo()
        XCTAssertEqual(draft.issue, blocked.issue)
        try draft.apply(.correct(3, Move(string: "g1f3")))
        XCTAssertNil(draft.issue)
        XCTAssertFalse(draft.changed)
        XCTAssertThrowsError(try draft.candidate(replacing: original))
        XCTAssertEqual(original.line.moveRecords[2].san, "Nf3")
        XCTAssertEqual(original.declared, .agreement)
    }

    func testMissingBlackMoveAndTwoInsertionsPreserveSideAndIdentity() throws {
        let original = try record(ruy)
        var draft = try RecordingDraft(original)
        let bishop = draft.entries[6].id
        try draft.apply(.delete(6))
        XCTAssertEqual(draft.issue?.kind, .gap)
        XCTAssertEqual(draft.prefix.turn, .black)
        XCTAssertEqual(draft.entries[5].id, bishop)
        XCTAssertEqual(draft.entries[5].side, .white)
        XCTAssertEqual(draft.waitingCount, 8)
        XCTAssertThrowsError(try draft.apply(.correct(6, Move(string: "a7a6"))))
        try draft.apply(.insert(6, Move(string: "a7a6")))
        XCTAssertEqual(draft.entries[6].id, bishop)
        XCTAssertFalse(draft.changed)
        try draft.apply(.insert(1, Move(string: "h2h3")))
        XCTAssertEqual(draft.issue?.kind, .gap)
        try draft.apply(.insert(2, Move(string: "h7h6")))
        let longer = try draft.candidate(replacing: original)
        XCTAssertEqual(longer.ply, 16)
        XCTAssertEqual(longer.line.moves.suffix(14), original.line.moves[...])
        XCTAssertEqual(draft.entries[8].id, bishop)
        try draft.apply(.delete(1))
        try draft.apply(.delete(1))
        XCTAssertFalse(draft.changed)
    }

    func testFiftyMovesBothRepairsReachSamePositionWithDifferentHistories() throws {
        let original = try record("""
            e4 e5 Nf3 Nc6 Bb5 a6 Ba4 Nf6 O-O Be7 Re1 b5 Bb3 d6 c3 O-O d4 Bg4 Be3 exd4
            cxd4 Na5 Bc2 c5 Nbd2 Nc6 dxc5 dxc5 e5 Nd5 Be4 Nxe3 Rxe3 Rc8 Qc2 g6 Rd1 Qc7
            Bxc6 Qxc6 Ne4 Bf5 Qe2 Rfd8 Rxd8+ Rxd8 Nc3 Be6 h3 c4 Ne4 Bd5 Nc3 Be6 a3 Bc5
            Re4 Bf5 Rf4 Bd3 Qd2 Be7 Rd4 Rxd4 Nxd4 Qc5 Qe3 Bf8 Ne4 Qxe5 f3 Bd6 Nxd6 Qxd6
            Kf2 b4 axb4 Qxb4 Qc1 a5 Qc3 Qxc3 bxc3 a4 Nb5 f5 Ke3 g5 g3 h5 f4 g4 Na3 Kf7
            Kd4 Ke6 Kc5 Be2 Nxc4 Bxc4
            """).applying(.result(.agreement))
        XCTAssertEqual(original.opening?.eco, "C91")
        var draft = try RecordingDraft(original)
        try draft.apply(.correct(49, Move(string: "h2h4")))
        let clean = try draft.candidate(replacing: original, result: .keep)
        XCTAssertEqual(clean.line.moves.suffix(51), original.line.moves.suffix(51))
        XCTAssertEqual(clean.ply, 100)
        try draft.undo()
        try draft.apply(.correct(49, Move(string: "g2g3")))
        XCTAssertEqual(draft.prefix.ply, 88)
        XCTAssertEqual(draft.issue?.ply, 89)
        XCTAssertTrue(draft.issue?.reason.contains("on move 25") == true)
        XCTAssertEqual(draft.waitingCount, 11)
        XCTAssertEqual(draft.revisitPly, 49)
        XCTAssertEqual(draft.entries.last?.san, "Bxc4")
        var fix = draft
        try fix.apply(.correct(89, Move(string: "h2h4")))
        try draft.apply(.correct(49, Move(string: "h2h4")))
        let a = try fix.candidate(replacing: original, result: .keep)
        let b = try draft.candidate(replacing: original, result: .keep)
        XCTAssertEqual(a.position, b.position)
        XCTAssertNotEqual(a.line.moves, b.line.moves)
        XCTAssertEqual(b.line.moves, clean.line.moves)
        let marked = try b.annotating(49, with: .interesting)
        let pgn = try marked.pgn().split(whereSeparator: \.isWhitespace).joined(separator: " ")
        XCTAssertTrue(pgn.contains("25. h4 $5 c4"))
    }
}
