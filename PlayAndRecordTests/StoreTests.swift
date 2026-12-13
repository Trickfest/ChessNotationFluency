import ChessCore
import XCTest
@testable import PlayAndRecord

final class StoreTests: XCTestCase {
    func testEarlierScoresheetUsesMatchedRatingsAndNormalVariety() throws {
        let sheet = try GameSheet(mode: .white).applying(.san("e4"))
        let bytes = try JSONEncoder().encode(sheet.snapshot)
        var saved = try XCTUnwrap(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        saved["settings"] = ["style": "Strict", "rating": 1800, "speech": true, "score": "On Demand"]
        let legacy = try JSONSerialization.data(withJSONObject: saved)
        let decoded = try JSONDecoder().decode(GameSheet.Snapshot.self, from: legacy)
        let restored = try GameSheet(restoring: decoded)
        XCTAssertEqual(restored.settings, GameSettings(style: .strict, maia: .init(rating: 1800),
                                                      speech: true, score: .onRequest))
        XCTAssertTrue(restored.needsReply)
        XCTAssertEqual(restored.line.moves, sheet.line.moves)
    }

    func testNewGameDefaultsFollowCommittedMaiaSettingsNotRecordingOrStaleWrites() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = GameStore(directory: dir)
        let initial = await store.maiaDefaults()
        XCTAssertEqual(initial, MaiaSettings())
        let game = try GameSheet(mode: .white, settings: .init(maia: .init(rating: 1700)))
        try await store.write(game, replacing: nil)
        let started = await store.maiaDefaults()
        XCTAssertEqual(started, game.settings.maia)
        let custom = MaiaSettings(rating: 1800, matchRating: false, customRating: 900, variety: .varied)
        let updated = try game.applying(.settings(.init(maia: custom)))
        try await store.write(updated, replacing: game.revision)
        do {
            try await store.write(GameSheet(mode: .black), replacing: game.revision)
            XCTFail("Accepted a stale replacement")
        } catch is GameStore.Conflict {}
        guard case .saved(let restored) = try await GameStore(directory: dir).read() else { return XCTFail() }
        XCTAssertEqual(restored.settings.maia, custom)
        let recording = try GameSheet(mode: .record)
        try await store.write(recording, replacing: updated.revision)
        try await store.write(nil, replacing: recording.revision)
        let remembered = await GameStore(directory: dir).maiaDefaults()
        XCTAssertEqual(remembered, custom)
        try Data("bad preferences".utf8).write(to: dir.appending(path: "maia-settings.json"))
        let fallback = await store.maiaDefaults()
        XCTAssertEqual(fallback, MaiaSettings())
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
