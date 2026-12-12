import ChessCore
import XCTest
@testable import PlayAndRecord

final class StoreTests: XCTestCase {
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
}
