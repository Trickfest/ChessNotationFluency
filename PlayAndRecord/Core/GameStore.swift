import CryptoKit
import Foundation

/// A setup draft is not a save. Each mode remembers only the options the
/// user committed in that mode. The side choice is distinct from the draw.
nonisolated struct GameDefaults: Codable, Equatable, Sendable {
    var recording = false
    var side: PlaySide = .random
    var play = GameSettings()
    var record = GameSettings()

    var settings: GameSettings {
        get { recording ? record : play }
        set {
            if recording { record = newValue }
            else { play = newValue }
        }
    }
}

nonisolated protocol GameWriting: Sendable {
    func write(_ candidate: GameSheet?, replacing revision: GameRevision?, side: PlaySide?) async throws -> GameDefaults?
}

/// A single writer shared by the scene. Never locates or opens a CNF profile.
/// The live file is authoritative. A backup is valid only within that same
/// game: retire it *before* committing a replacement or abandonment.
actor GameStore: GameWriting {
    // Two scene controllers can have different actor instances for the same
    // directory. Serialize the revision check and replacement across them.
    private static let slotLock = NSLock()
    private struct Header: Decodable { let version: Int }
    private struct Envelope: Codable {
        let version: Int
        let payload: Data
        let digest: Data

        init(_ sheet: GameSheet) throws {
            version = 1
            payload = try JSONEncoder().encode(sheet.snapshot)
            digest = Data(SHA256.hash(data: payload))
        }
    }

    enum Read: Sendable {
        case empty
        case saved(GameSheet)
        case damaged(previous: GameSheet?)
        case newer
    }

    struct Conflict: LocalizedError {
        var errorDescription: String? {
            "The local game changed. Discard this change to reopen the saved game."
        }
    }

    private enum VersionError: Error { case newer }
    private let directory: URL
    private var live: URL { directory.appending(path: "game.json") }
    private var backup: URL { directory.appending(path: "previous.json") }
    private var preferences: URL { directory.appending(path: "game-defaults.json") }
    private let files = FileManager.default

    init(directory: URL = URL.applicationSupportDirectory.appending(path: "PlayAndRecord/Games")) {
        self.directory = directory
    }

    private func unpack(_ data: Data) throws -> GameSheet.Snapshot {
        let decoder = JSONDecoder()
        let header = try decoder.decode(Header.self, from: data)
        guard header.version == 1 else { throw VersionError.newer }
        let envelope = try decoder.decode(Envelope.self, from: data)
        guard Data(SHA256.hash(data: envelope.payload)) == envelope.digest else {
            throw PlayError("The local file failed verification.")
        }
        return try decoder.decode(GameSheet.Snapshot.self, from: envelope.payload)
    }

    private func contents(of file: URL) throws -> Data? {
        do { return try Data(contentsOf: file) }
        catch let error as CocoaError where error.code == .fileReadNoSuchFile { return nil }
    }

    /// New-game defaults are independent of the scoresheet and its recovery file.
    func defaults() -> GameDefaults {
        let decoder = JSONDecoder()
        if let data = try? contents(of: preferences) {
            guard let saved = try? decoder.decode(GameDefaults.self, from: data),
                  (try? saved.play.checked(for: .white)) != nil,
                  (try? saved.record.checked(for: .record)) != nil else { return GameDefaults() }
            return saved
        }
        // 2.0 stored just the Otter controls. Never infer a side selection
        // from a saved game: it may have been drawn at random or a rematch.
        let legacy = directory.appending(path: "otter-settings.json")
        guard let data = try? contents(of: legacy),
              let otter = try? decoder.decode(OtterSettings.self, from: data),
              otter.isValid else { return GameDefaults() }
        return GameDefaults(play: GameSettings(otter: otter))
    }

    func read() throws -> Read {
        try Self.slotLock.withLock { try readLocked() }
    }

    private func readLocked() throws -> Read {
        let data = try contents(of: live)
        if let data {
            do { return .saved(try GameSheet(restoring: unpack(data))) }
            catch VersionError.newer { return .newer }
            catch { /* Try the last complete generation below. */ }
        }
        // Abandon and replacement always retire the backup first. A lone
        // backup means the live file was lost, not that the slot is free.
        guard let bytes = try contents(of: backup) else {
            return data == nil ? .empty : .damaged(previous: nil)
        }
        do { return .damaged(previous: try GameSheet(restoring: unpack(bytes))) }
        catch VersionError.newer { return .newer }
        catch { return .damaged(previous: nil) }
    }

    /// Recovery is explicit, never an automatic fallback. Preserve damaged
    /// bytes for inspection and refuse to replace an unknown schema.
    func recover(useBackup: Bool) throws -> GameSheet? {
        Self.slotLock.lock()
        defer { Self.slotLock.unlock() }
        guard case .damaged(let prior) = try readLocked(), !useBackup || prior != nil else {
            throw PlayError("No compatible recovery file is available.")
        }
        let hasLiveFile = try contents(of: live) != nil
        if hasLiveFile || !useBackup {
            let original = hasLiveFile ? live : backup
            try files.copyItem(at: original, to: directory.appending(path: "damaged-\(UUID()).json"))
        }
        if useBackup, let prior {
            // Commit exactly the generation that passed legal replay.
            try JSONEncoder().encode(Envelope(prior)).write(to: live, options: .atomic)
            return prior
        }
        try retireBackup()
        if hasLiveFile { try files.removeItem(at: live) }
        return nil
    }

    @discardableResult
    func write(_ candidate: GameSheet?, replacing revision: GameRevision?, side: PlaySide? = nil) throws -> GameDefaults? {
        Self.slotLock.lock()
        defer { Self.slotLock.unlock() }
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        let old = try contents(of: live)
        var priorSettings: GameSettings?
        if let old {
            guard let saved = try? unpack(old), saved.revision == revision else { throw Conflict() }
            priorSettings = saved.settings
        } else {
            guard revision == nil, try contents(of: backup) == nil else { throw Conflict() }
        }
        if let candidate {
            let sameGame = revision?.id == candidate.revision.id
            let expected = sameGame ? (revision?.number ?? 0) + 1 : 1
            guard candidate.revision.number == expected else { throw PlayError("Stale game revision.") }
            let bytes = try JSONEncoder().encode(Envelope(candidate))
            if sameGame, let old {
                try old.write(to: backup, options: .atomic)
            } else {
                try retireBackup()
            }
            try bytes.write(to: live, options: .atomic)
            guard !sameGame || priorSettings != candidate.settings else { return nil }
            var updated = defaults()
            updated.recording = candidate.mode == .record
            updated.settings = candidate.settings
            if !sameGame, !updated.recording, let side { updated.side = side }
            // A failed preference write must never turn a committed move into a retry.
            try? JSONEncoder().encode(updated).write(to: preferences, options: .atomic)
            return updated
        } else {
            try retireBackup()
            if old != nil { try files.removeItem(at: live) }
            return nil
        }
    }

    private func retireBackup() throws {
        do { try files.removeItem(at: backup) }
        catch let error as CocoaError where error.code == .fileNoSuchFile { return }
    }
}
