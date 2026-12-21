import ChessCore
import XCTest
@testable import PlayAndRecord

final class StoreTests: XCTestCase {
    func testTwoWindowsCannotBothReplaceTheSameRevision() async throws {
        let parent = URL.temporaryDirectory.appending(path: "Recorded  Games ♞ \(UUID())")
        let directory = parent.appending(path: "Test  slot – ♟")
        defer { try? FileManager.default.removeItem(at: parent) }
        let first = GameStore(directory: directory)
        let second = GameStore(directory: directory)
        let original = try GameSheet(mode: .record)
        try await first.write(original, replacing: nil)
        let a = try original.applying(.san("e4"))
        let b = try original.applying(.san("d4"))
        let winners = try await withThrowingTaskGroup(of: String?.self) { group in
            for (writer, candidate) in [(first, a), (second, b)] {
                group.addTask {
                    do {
                        try await writer.write(candidate, replacing: original.revision)
                        return candidate.line.moveRecords.first?.san
                    } catch is GameStore.Conflict { return nil }
                }
            }
            var winners: [String] = []
            for try await winner in group {
                if let winner { winners.append(winner) }
            }
            return winners
        }
        XCTAssertEqual(winners.count, 1)
        guard case .saved(let saved) = try await second.read() else { return XCTFail() }
        XCTAssertEqual(saved.line.moveRecords.first?.san, winners.first)
        XCTAssertEqual(saved.revision.number, 2)
        XCTAssertTrue(FileManager.default.fileExists(atPath: directory.appending(path: "game.json").path))
        let wrongType = GameStore(directory: directory.appending(path: "game.json"))
        do {
            try await wrongType.write(original, replacing: nil)
            XCTFail("A file is not a game directory.")
        } catch { XCTAssertFalse(error.localizedDescription.isEmpty) }
        guard case .saved(let intact) = try await first.read() else { return XCTFail() }
        XCTAssertEqual(intact.line.moves, saved.line.moves)
    }

    func testIncompleteOpponentSettingsAreNotGuessed() throws {
        let incomplete = Data(#"{"style":"Strict","speech":true,"score":"On Demand"}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(GameSettings.self, from: incomplete))
    }

    func testTwoPointZeroDefaultsAndMissingEntryMode() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let old = Data(#"{"rating":1900,"matchRating":false,"customRating":1300,"variety":"Varied"}"#.utf8)
        try old.write(to: dir.appending(path: "otter-settings.json"))
        let store = GameStore(directory: dir)
        let loaded = await store.defaults()
        XCTAssertEqual(loaded.play.otter, .init(rating: 1900, matchRating: false, customRating: 1300, variety: .varied))
        XCTAssertEqual(loaded.side, .random)
        XCTAssertFalse(loaded.play.speech)
        let legacyGame = Data(#"{"style":"Relaxed","speech":false,"score":"Off","otter":{"rating":1600,"matchRating":true,"variety":"Normal"}}"#.utf8)
        let settings = try JSONDecoder().decode(GameSettings.self, from: legacyGame)
        XCTAssertEqual(try settings.checked(for: .record), GameSettings())
        let recording = try GameSheet(mode: .record, settings: settings)
        try await store.write(recording, replacing: nil)
        let migrated = await store.defaults()
        XCTAssertEqual(migrated.play, loaded.play)
        XCTAssertTrue(migrated.recording)
    }

    func testRecordingAndPlayDefaultsDoNotLeakAcrossModesOrOverrideSavedGame() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = GameStore(directory: dir)
        let play = GameSettings(style: .strict, otter: .init(rating: 1200), speech: true, score: .onRequest)
        let recording = GameSettings(boardEntry: true)
        let first = try GameSheet(mode: .black, settings: play)
        try await store.write(first, replacing: nil, side: .black)
        let second = try GameSheet(mode: .record, settings: recording)
        try await store.write(second, replacing: first.revision)
        let restored = await GameStore(directory: dir).defaults()
        XCTAssertEqual(restored, GameDefaults(recording: true, side: .black, play: play, record: recording))
        XCTAssertThrowsError(try GameSheet(mode: .record, settings: play))
        XCTAssertThrowsError(try GameSheet(mode: .white, settings: recording))

        let rematch = try GameSheet(mode: .white, settings: play)
        try await store.write(rematch, replacing: second.revision)
        let afterSwap = await store.defaults()
        XCTAssertEqual(afterSwap.side, .black)
        XCTAssertEqual(afterSwap.record, recording)
        XCTAssertFalse(afterSwap.recording)
        let random = try GameSheet(mode: .white, settings: play)
        try await store.write(random, replacing: rematch.revision, side: .random)
        let afterRandom = await store.defaults()
        XCTAssertEqual(afterRandom.side, .random)

        var invalid = afterRandom
        invalid.record.speech = true
        try JSONEncoder().encode(invalid).write(to: dir.appending(path: "game-defaults.json"))
        let fallback = await store.defaults()
        XCTAssertEqual(fallback, GameDefaults())
        guard case .saved(let resumed) = try await store.read() else { return XCTFail() }
        XCTAssertEqual(resumed.settings, play)
        XCTAssertEqual(resumed.mode, .white)
    }

    func testNewGameDefaultsFollowCommittedOtterSettingsNotRecordingOrStaleWrites() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = GameStore(directory: dir)
        let initial = await store.defaults()
        XCTAssertEqual(initial, GameDefaults())
        let game = try GameSheet(mode: .white, settings: .init(otter: .init(rating: 1700)))
        try await store.write(game, replacing: nil)
        let started = await store.defaults()
        XCTAssertEqual(started.play, game.settings)
        let custom = OtterSettings(rating: 1800, matchRating: false, customRating: 1000, variety: .varied)
        let updated = try game.applying(.settings(.init(otter: custom)))
        try await store.write(updated, replacing: game.revision)
        do {
            try await store.write(GameSheet(mode: .black), replacing: game.revision)
            XCTFail("Accepted a stale replacement")
        } catch is GameStore.Conflict {}
        guard case .saved(let restored) = try await GameStore(directory: dir).read() else { return XCTFail() }
        XCTAssertEqual(restored.settings.otter, custom)
        let recording = try GameSheet(mode: .record)
        try await store.write(recording, replacing: updated.revision)
        try await store.write(nil, replacing: recording.revision)
        let remembered = await GameStore(directory: dir).defaults()
        XCTAssertEqual(remembered.play.otter, custom)
        XCTAssertTrue(remembered.recording)
        try Data("bad preferences".utf8).write(to: dir.appending(path: "game-defaults.json"))
        let fallback = await store.defaults()
        XCTAssertEqual(fallback, GameDefaults())
    }

    func testRelaunchBeforeAndAfterReplyAndStaleWrite() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = GameStore(directory: dir)
        let game = try GameSheet(mode: .white)
        try await store.write(game, replacing: nil)
        let pending = try game.applying(.san("e4"))
        try await store.write(pending, replacing: game.revision)
        guard case .saved(let reopened) = try await GameStore(directory: dir).read() else { return XCTFail() }
        XCTAssertTrue(reopened.needsReply)
        let reply = try reopened.applying(.opponent(Move(string: "c7c5")))
        try await store.write(reply, replacing: reopened.revision)
        do {
            try await store.write(pending, replacing: game.revision)
            XCTFail("Stale writer won")
        } catch { }
        guard case .saved(let played) = try await GameStore(directory: dir).read() else { return XCTFail() }
        XCTAssertFalse(played.needsReply)
        XCTAssertEqual(played.latestReply?.san, "c5")
        let paused = try played.applying(.pause)
        try await store.write(paused, replacing: played.revision)
        try await store.write(nil, replacing: paused.revision)
        guard case .empty = try await store.read() else { return XCTFail() }
        XCTAssertFalse(FileManager.default.fileExists(atPath: dir.appending(path: "previous.json").path))
    }

    func testExplicitRecoveryNeverCrossesGamesOrVersions() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = GameStore(directory: dir)
        let first = try GameSheet(mode: .record)
        let second = try first.applying(.san("e4"))
        try await store.write(first, replacing: nil)
        try await store.write(second, replacing: first.revision)
        let live = dir.appending(path: "game.json")
        try Data("damaged".utf8).write(to: live)
        guard case .damaged(let old) = try await store.read() else { return XCTFail() }
        XCTAssertEqual(old?.revision, first.revision)
        let recovered = try await store.recover(useBackup: true)
        XCTAssertEqual(recovered?.revision, first.revision)
        try await store.write(second, replacing: first.revision)
        try await store.write(GameSheet(mode: .black), replacing: second.revision)
        try Data(#"{"version":9}"#.utf8).write(to: live)
        guard case .newer = try await store.read() else { return XCTFail() }
        do {
            try await store.write(first, replacing: nil)
            XCTFail("Overwrote unknown version")
        } catch {}
        try Data("damaged".utf8).write(to: live)
        guard case .damaged(nil) = try await store.read() else { return XCTFail() }
        _ = try await store.recover(useBackup: false)
        guard case .empty = try await store.read() else { return XCTFail() }
    }

    func testMissingLiveFileCannotSilentlyRetirePreviousGeneration() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = GameStore(directory: dir)
        let initial = try GameSheet(mode: .record)
        let played = try initial.applying(.san("e4"))
        let latest = try played.applying(.san("e5"))
        try await store.write(initial, replacing: nil)
        try await store.write(played, replacing: initial.revision)
        try await store.write(latest, replacing: played.revision)
        try FileManager.default.removeItem(at: dir.appending(path: "game.json"))

        guard case .damaged(let backup) = try await store.read() else { return XCTFail() }
        XCTAssertEqual(backup?.revision, played.revision)
        do {
            try await store.write(GameSheet(mode: .black), replacing: nil)
            XCTFail("A new game replaced a recoverable one")
        } catch is GameStore.Conflict {}
        let recovered = try await store.recover(useBackup: true)
        XCTAssertEqual(recovered?.line.moves, played.line.moves)
        guard case .saved(let saved) = try await store.read() else { return XCTFail() }
        XCTAssertEqual(saved.revision, played.revision)

        // Explicitly setting aside the last surviving file must preserve
        // its original bytes just as it would for a damaged live file.
        try FileManager.default.removeItem(at: dir.appending(path: "game.json"))
        let original = try Data(contentsOf: dir.appending(path: "previous.json"))
        _ = try await store.recover(useBackup: false)
        guard case .empty = try await store.read() else { return XCTFail() }
        let files = try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
        let retained = try XCTUnwrap(files.first { $0.lastPathComponent.hasPrefix("damaged-") })
        XCTAssertEqual(try Data(contentsOf: retained), original)
    }
}
