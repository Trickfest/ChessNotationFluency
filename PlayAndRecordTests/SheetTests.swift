import ChessCore
import XCTest
@testable import PlayAndRecord

final class SheetTests: XCTestCase {
    func record(_ sequence: String) throws -> GameSheet {
        try sequence.split(separator: " ").reduce(GameSheet(mode: .record)) {
            try $0.applying(.san(String($1)))
        }
    }

    func testStrictRelaxedAndSpeech() throws {
        let beforeMate = try record("f3 e5 g4")
        let strict = try beforeMate.applying(.settings(.init(style: .strict)))
        XCTAssertThrowsError(try strict.applying(.san("Qh4")))
        XCTAssertThrowsError(try beforeMate.applying(.san("Qh4+")))
        let mate = try beforeMate.applying(.san("Qh4"))
        XCTAssertEqual(mate.result, .blackWins)
        XCTAssertEqual(try strict.applying(.san("Qh4#")).result, .blackWins)
        XCTAssertEqual(mate.line.moveRecords.last?.san, "Qh4#")
        XCTAssertEqual(mate.line.moveRecords.last?.spoken(in: beforeMate.position), "Queen to H4, checkmate")
        XCTAssertThrowsError(try mate.applying(.result(.agreement)))
        XCTAssertThrowsError(try mate.applying(.san("a4")))
        let check = try record("e4 d5 Bb5")
        XCTAssertEqual(check.line.moveRecords.last?.san, "Bb5+")
        XCTAssertEqual(try GameSheet(restoring: mate.snapshot).result, .blackWins)
        XCTAssertThrowsError(try record("e4+"))
        XCTAssertThrowsError(try record("e4 d5 ed5"))
        XCTAssertThrowsError(try record("E4"))
    }

    func testSpecialMovesAndDisambiguation() throws {
        let castle = try record("e4 e5 Nf3 Nc6 Bc4 Nf6")
        XCTAssertThrowsError(try castle.applying(.san("0-0")))
        let castled = try castle.applying(.board(Move(string: "e1g1")))
        XCTAssertEqual(castled.line.moveRecords.last?.san, "O-O")
        XCTAssertEqual(castled.line.moveRecords.last?.spoken(in: castle.position), "Castle kingside")
        let ep = try record("e4 a6 e5 d5")
        let capture = try ep.applying(.san("exd6"))
        XCTAssertEqual(capture.line.moveRecords.last?.spoken(in: ep.position), "Pawn from E takes D6, en passant")
        let ambiguous = try record("Nf3 d5 d4 e6")
        XCTAssertThrowsError(try ambiguous.applying(.san("Nd2")))
        let knight = try ambiguous.applying(.san("Nbd2"))
        XCTAssertEqual(knight.line.moveRecords.last?.spoken(in: ambiguous.position), "Knight from B to D2")
        let promo = try record("a4 h5 a5 h4 a6 h3 axb7 hxg2")
        XCTAssertThrowsError(try promo.applying(.san("bxa8")))
        let promoted = try promo.applying(.board(Move(string: "b7a8n")))
        XCTAssertEqual(promoted.line.moveRecords.last?.san, "bxa8=N")
        XCTAssertEqual(try GameSheet(restoring: promoted.snapshot).line.moves, promoted.line.moves)
    }

    func testStrictMateExplainsMissingSuffixAndRelaxedOnlyOmitsIt() throws {
        let line = try record("e4 e5 Bc4 Nc6 Qh5 Nf6")
        let strict = try line.applying(.settings(.init(style: .strict)))
        XCTAssertThrowsError(try strict.applying(.san("Qxf7"))) { error in
            XCTAssertTrue(error.localizedDescription.contains("#"))
        }
        for token in ["Qf7", "Qxf7+", "Qxf7##"] {
            XCTAssertThrowsError(try line.applying(.san(token)))
        }
        for token in ["Qxf7#", "Qxf7"] {
            let finished = try line.applying(.san(token))
            XCTAssertEqual(finished.result, .whiteWins)
            XCTAssertEqual(finished.line.moveRecords.last?.san, "Qxf7#")
        }
        XCTAssertEqual(try strict.applying(.san("Qxf7#")).result, .whiteWins)
    }

    func testAllElevenRatingBandsAreDistinctAndIncludeTheOpenEnds() {
        let labels = stride(from: 1000, through: 2000, by: 100).map { OtterSettings(rating: $0).ratingLabel }
        XCTAssertEqual(labels, ["<1100", "1100–1199", "1200–1299", "1300–1399", "1400–1499",
                                "1500–1599", "1600–1699", "1700–1799", "1800–1899", "1900–1999", "2000+"])
        XCTAssertEqual(OtterSettings().opponentRatingLabel, "1600–1699")
    }

    func testSavedMoveVarietyKeepsItsMeaningWithNewLabels() throws {
        for (stored, label, temperature) in [
            ("Predictable", "Consistent", 0.8),
            ("Normal", "Balanced", 1.0),
            ("Varied", "Adventurous", 1.2)
        ] {
            let data = try JSONEncoder().encode(stored)
            let variety = try JSONDecoder().decode(OtterSettings.Variety.self, from: data)
            XCTAssertEqual(variety.label, label)
            XCTAssertEqual(variety.temperature, temperature)
            XCTAssertEqual(try JSONEncoder().encode(variety), data)
        }
    }

    func testMatchingTracksOtterWithoutLosingAnIndependentRating() throws {
        var otter = OtterSettings()
        XCTAssertTrue(otter.matchRating)
        XCTAssertEqual(otter.rating, 1600)
        XCTAssertEqual(otter.variety, .normal)
        otter.rating = 1400
        XCTAssertEqual(otter.opponentRating, 1400)
        otter.matchRating = false
        otter.rating = 1500
        XCTAssertEqual(otter.opponentRating, 1400)
        otter.opponentRating = 1000
        otter.matchRating = true
        otter.rating = 1800
        XCTAssertEqual(otter.opponentRating, 1800)
        otter = try JSONDecoder().decode(OtterSettings.self, from: JSONEncoder().encode(otter))
        otter.matchRating = false
        XCTAssertEqual(otter.opponentRating, 1000)
        XCTAssertEqual(otter.rating, 1800)
    }

    func testOtterSettingsAreValidatedAndLockedDuringReplies() throws {
        let settings = OtterSettings(rating: 2000, matchRating: false, customRating: 1000, variety: .varied)
        let white = try GameSheet(mode: .white)
        let configured = try white.applying(.settings(.init(otter: settings)))
        XCTAssertEqual(configured.settings.otter, settings)
        XCTAssertThrowsError(try GameSheet(mode: .record, settings: configured.settings))
        for bad in [OtterSettings(rating: 999), OtterSettings(rating: 2001),
                    OtterSettings(matchRating: false, customRating: 999),
                    OtterSettings(customRating: 2001), OtterSettings(rating: 1650),
                    OtterSettings(customRating: 1234), OtterSettings(matchRating: false)] {
            XCTAssertThrowsError(try white.applying(.settings(.init(otter: bad))))
        }
        let pending = try configured.applying(.san("e4"))
        var changed = pending.settings
        changed.otter.variety = .normal
        XCTAssertThrowsError(try pending.applying(.settings(changed)))
        changed = pending.settings
        changed.otter.opponentRating = 1200
        XCTAssertThrowsError(try pending.applying(.settings(changed)))
        changed = pending.settings
        changed.otter.matchRating = true
        XCTAssertThrowsError(try pending.applying(.settings(changed)))
        changed = pending.settings
        changed.speech = true
        XCTAssertTrue(try pending.applying(.settings(changed)).needsReply)
    }

    func testBothColorsAndCorrection() throws {
        let black = try GameSheet(mode: .black)
        XCTAssertTrue(black.needsReply)
        XCTAssertThrowsError(try black.applying(.san("e4")))
        let opened = try black.applying(.opponent(Move(string: "e2e4")))
        XCTAssertThrowsError(try opened.applying(.takeBack))
        let pending = try opened.applying(.san("e5"))
        let replied = try pending.applying(.opponent(Move(string: "g1f3")))
        XCTAssertEqual(try pending.applying(.takeBack).line.moves, opened.line.moves)
        XCTAssertEqual(try replied.applying(.takeBack).line.moves, opened.line.moves)
        XCTAssertThrowsError(try replied.applying(.replace(after: 0, san: "d4")))
        let changed = try replied.applying(.replace(after: 1, san: "c5"))
        XCTAssertEqual(changed.line.moveRecords.map(\.san), ["e4", "c5"])
        XCTAssertTrue(changed.needsReply)
        XCTAssertEqual(try changed.applying(.result(.resignation)).result, .whiteWins)
        let white = try GameSheet(mode: .white)
        XCTAssertThrowsError(try white.applying(.board(Move(string: "e2e4"))))
        XCTAssertThrowsError(try white.applying(.opponent(Move(string: "e2e4"))))
        XCTAssertEqual(try white.applying(.result(.resignation)).result, .blackWins)
    }

    func testClaimsAndAutomaticDraws() throws {
        let cycle = "Nf3 Nf6 Ng1 Ng8 "
        let three = try record(String(repeating: cycle, count: 2))
        XCTAssertFalse(three.finished)
        XCTAssertEqual(try three.applying(.result(.repetition)).result, .draw)
        XCTAssertThrowsError(try three.applying(.result(.fifty)))
        let five = try record(String(repeating: cycle, count: 4))
        XCTAssertEqual(five.status, .draw(.fivefoldRepetition))
        XCTAssertThrowsError(try five.applying(.san("Nf3")))
        var invalid = five.snapshot
        invalid.moves.append("g1f3")
        XCTAssertThrowsError(try GameSheet(restoring: invalid))
        var black = try GameSheet(mode: .black)
        for move in three.line.moveRecords {
            black = try black.applying(black.playerTurn ? .san(move.san) : .opponent(move.move))
        }
        XCTAssertEqual(black.declared, .repetition)
        XCTAssertFalse(black.needsReply)
        XCTAssertEqual(try GameSheet(restoring: black.snapshot).result, .draw)
    }

    func testFlipIsPerGameAndNeverChangesNotationOrContinuation() throws {
        let game = try record("e4 e5 Nf3").applying(.undo)
        let flipped = try game.applying(.flipBoard)
        XCTAssertEqual(game.perspective, .white)
        XCTAssertEqual(flipped.perspective, .black)
        XCTAssertEqual(flipped.turn, game.turn)
        XCTAssertEqual(flipped.forward, game.forward)
        XCTAssertEqual(try flipped.pgn(), try game.pgn())
        let saved = try flipped.applying(.pause)
        XCTAssertThrowsError(try saved.applying(.flipBoard))
        let restored = try GameSheet(restoring: saved.snapshot).applying(.resume)
        let corrected = try restored.applying(.redo).applying(.replace(after: 2, san: "Bc4"))
        XCTAssertEqual(corrected.perspective, .black)
        let finished = try corrected.applying(.result(.agreement))
        let otherSide = try finished.applying(.flipBoard)
        XCTAssertEqual(otherSide.perspective, .white)
        XCTAssertEqual(try otherSide.pgn(), try finished.pgn())
        XCTAssertEqual(try GameSheet(mode: .record).perspective, .white)
        let black = try GameSheet(mode: .black)
        XCTAssertEqual(black.perspective, .black)
        let review = try black.applying(.flipBoard)
        XCTAssertEqual(review.perspective, .white)
        XCTAssertTrue(review.needsReply)
        XCTAssertEqual(review.mode, .black)
        XCTAssertEqual(review.settings, black.settings)
    }

    func testRecorderUndoRedoAndPGNRoundTrip() throws {
        let line = try record("e4 e5 Nf3 Nc6")
        let shortened = try line.applying(.undo).applying(.undo)
        let restored = try GameSheet(restoring: shortened.snapshot)
        XCTAssertEqual(try restored.applying(.redo).applying(.redo).line.moves, line.line.moves)
        XCTAssertEqual(try restored.applying(.san("Nf3")).forward.count, 1)
        XCTAssertTrue(try restored.applying(.san("Bc4")).forward.isEmpty)
        var corrupt = shortened.snapshot
        corrupt.redo = ["e2e4"]
        XCTAssertThrowsError(try GameSheet(restoring: corrupt))
        let finished = try restored.applying(.result(.agreement))
        XCTAssertFalse(try finished.applying(.reopen).finished)
        let pgn = try finished.pgn()
        XCTAssertFalse(pgn.contains("Nf3"))
        XCTAssertEqual(try GameSheet(restoring: finished.snapshot).pgn(), pgn)
        let records = try ImportedGameImporter().prepare(pgnText: pgn).games
        XCTAssertEqual(records.first?.result, "1/2-1/2")
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let library = try ImportedGameDocumentStore.open(localDirectory: dir, cloudAvailability: .disabled)
        XCTAssertEqual(try library.save(records).added.count, 1)
        XCTAssertEqual(try library.save(records).duplicateCount, 1)
        XCTAssertEqual(try library.reload().first?.normalizedPGN, records.first?.normalizedPGN)
    }
}
