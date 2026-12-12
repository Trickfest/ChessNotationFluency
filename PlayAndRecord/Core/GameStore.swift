import CryptoKit
import Foundation

protocol GameWriting: Sendable {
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

    private enum VersionError: Error { case newer }
    private let directory: URL
    private var live: URL { directory.appending(path: "game.json") }
    private var backup: URL { directory.appending(path: "previous.json") }
    private let files = FileManager.default

    init(directory: URL = URL.applicationSupportDirectory.appending(path: "PlayAndRecord")) {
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

    private func current() throws -> Data? {
        do { return try Data(contentsOf: live) }
        catch let error as CocoaError where error.code == .fileReadNoSuchFile { return nil }
    }

    func read() throws -> Read {
        guard let data = try current() else { return .empty }
        do { return .saved(try GameSheet(restoring: unpack(data))) }
        catch VersionError.newer { return .newer }
        catch {
            let prior = try? GameSheet(restoring: unpack(Data(contentsOf: backup)))
            return .damaged(previous: prior)
        }
    }

    /// Recovery is explicit, never an automatic fallback. Preserve damaged
    /// bytes for inspection and refuse to replace an unknown schema.
    func recover(useBackup: Bool) throws -> GameSheet? {
        guard case .damaged(let prior) = try read(), !useBackup || prior != nil else {
            throw PlayError("No compatible recovery file is available.")
        }
        try files.copyItem(at: live, to: directory.appending(path: "damaged-\(UUID()).json"))
        if useBackup {
            try Data(contentsOf: backup).write(to: live, options: .atomic)
            return prior
        }
        try retireBackup()
        try files.removeItem(at: live)
        return nil
    }

    func write(_ candidate: GameSheet?, replacing revision: GameRevision?) throws {
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        let old = try current()
        let saved = try old.map(unpack)
        guard saved?.revision == revision else {
            throw PlayError("The saved game changed. Reload it before saving.")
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
