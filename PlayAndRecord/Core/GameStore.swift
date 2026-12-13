import CryptoKit
import Foundation

nonisolated protocol GameWriting: Sendable {
    func write(_ candidate: GameSheet?, replacing revision: GameRevision?) async throws
}

/// A single writer shared by the scene. Never locates or opens a CNF profile.
/// The live file is authoritative. A backup is valid only within that same
/// game: retire it *before* committing a replacement or abandonment.
actor GameStore: GameWriting {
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
    private var preferences: URL { directory.appending(path: "otter-settings.json") }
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
    func otterDefaults() -> OtterSettings {
        guard let data = try? Data(contentsOf: preferences),
              let saved = try? JSONDecoder().decode(OtterSettings.self, from: data),
              saved.isValid else { return OtterSettings() }
        return saved
    }

    func read() throws -> Read {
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
        guard case .damaged(let prior) = try read(), !useBackup || prior != nil else {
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

    func write(_ candidate: GameSheet?, replacing revision: GameRevision?) throws {
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        let old = try contents(of: live)
        var priorOtter: OtterSettings?
        if let old {
            guard let saved = try? unpack(old), saved.revision == revision else { throw Conflict() }
            priorOtter = saved.settings.otter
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
            if candidate.mode != .record, !sameGame || priorOtter != candidate.settings.otter {
                // A failed preference write must never turn a committed move into a retry.
                try? JSONEncoder().encode(candidate.settings.otter).write(to: preferences, options: .atomic)
            }
        } else {
            try retireBackup()
            if old != nil { try files.removeItem(at: live) }
        }
    }

    private func retireBackup() throws {
        do { try files.removeItem(at: backup) }
        catch let error as CocoaError where error.code == .fileNoSuchFile { return }
    }
}
