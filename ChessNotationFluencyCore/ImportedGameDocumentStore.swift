import Foundation

public enum ImportedGameDocumentStoreError: Error, Equatable, Sendable {
    case invalidRecord(String)
    case duplicateIdentifierConflict(String)
    case fileCoordinationFailed(String)
    case writeVerificationFailed(String)
}

extension ImportedGameDocumentStoreError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidRecord:
            "A saved imported game is invalid."
        case .duplicateIdentifierConflict:
            "A different saved game has the same imported-game identifier."
        case let .fileCoordinationFailed(message):
            "Personal game storage could not be accessed. \(message)"
        case .writeVerificationFailed:
            "The imported game could not be verified after it was saved."
        }
    }
}

public struct ImportedGameSaveOutcome: Equatable, Sendable {
    public let added: [ImportedGameRecord]
    public let duplicateCount: Int

    public init(added: [ImportedGameRecord], duplicateCount: Int) {
        self.added = added
        self.duplicateCount = duplicateCount
    }
}

/// A PGN-free record of which revisions of one game have been deleted.
public struct ImportedGameDeletion: Codable, Equatable, Sendable {
    public let identifier: String
    public let deletedThroughGeneration: UInt64

    fileprivate init(identifier: String, deletedThroughGeneration: UInt64) {
        self.identifier = identifier
        self.deletedThroughGeneration = deletedThroughGeneration
    }

    fileprivate func covers(_ record: ImportedGameRecord) -> Bool {
        (record.reimportGeneration ?? 0) <= deletedThroughGeneration
    }
}

/// A coordinated one-file-per-game personal library.
///
/// A separate marker survives physical removal and prevents an offline copy
/// from restoring the game on the next merge. Only an explicit import based on
/// a known marker can advance past it; wall clocks don't determine deletion.
public final class ImportedGameDocumentStore: @unchecked Sendable {
    public static let directoryName = "ImportedGames"
    public static let deletionDirectoryName = "ImportedGameDeletions"

    public var records: [ImportedGameRecord] { continuitySnapshot().records }
    public var deletionMarkers: [ImportedGameDeletion] { continuitySnapshot().deletions }
    public let placement: FluencyProfileStoragePlacement
    public let directoryURL: URL
    public let isAwaitingICloud: Bool

    // I/O serializes promotion and mutations across stores in this process.
    // Copying a published snapshot never waits on file coordination.
    private static let operationLock = NSLock()
    private let snapshotLock = NSLock()
    private var snapshot: Snapshot
    private let deletionDirectory: URL
    private let localDeletionDirectory: URL
    private let fileManager: FileManager

    private struct Snapshot {
        var records: [ImportedGameRecord]
        var deletions: [ImportedGameDeletion]
    }

    private init(
        snapshot: Snapshot,
        placement: FluencyProfileStoragePlacement,
        directoryURL: URL,
        deletionDirectory: URL,
        localDeletionDirectory: URL,
        isAwaitingICloud: Bool,
        fileManager: FileManager
    ) {
        self.snapshot = snapshot
        self.placement = placement
        self.directoryURL = directoryURL
        self.deletionDirectory = deletionDirectory
        self.localDeletionDirectory = localDeletionDirectory
        self.isAwaitingICloud = isAwaitingICloud
        self.fileManager = fileManager
    }

    public func continuitySnapshot() -> (
        records: [ImportedGameRecord],
        deletions: [ImportedGameDeletion]
    ) {
        snapshotLock.withLock { (snapshot.records, snapshot.deletions) }
    }

    public static func open(
        localDirectory: URL,
        cloudAvailability: FluencyProfileCloudAvailability,
        continuityRecords: [ImportedGameRecord] = [],
        continuityDeletions: [ImportedGameDeletion] = [],
        fileManager: FileManager = .default
    ) throws -> ImportedGameDocumentStore {
        try operationLock.withLock {
            let localRecords = localDirectory.appendingPathComponent(directoryName, isDirectory: true)
            let localDeletions = localDirectory.appendingPathComponent(deletionDirectoryName, isDirectory: true)
            let activeRecords: URL
            let activeDeletions: URL
            let placement: FluencyProfileStoragePlacement
            let isAwaitingICloud: Bool
            let carriedRecords: [ImportedGameRecord]
            switch cloudAvailability {
            case .disabled, .temporarilyUnavailable:
                activeRecords = localRecords
                activeDeletions = localDeletions
                placement = .local
                if case .temporarilyUnavailable = cloudAvailability {
                    isAwaitingICloud = true
                } else {
                    isAwaitingICloud = false
                }
                carriedRecords = continuityRecords
            case let .available(cloudDirectory):
                activeRecords = cloudDirectory.appendingPathComponent(directoryName, isDirectory: true)
                activeDeletions = cloudDirectory.appendingPathComponent(deletionDirectoryName, isDirectory: true)
                placement = .iCloud
                isAwaitingICloud = false
                carriedRecords = try loadRecords(in: localRecords, fileManager: fileManager)
            }
            let snapshot = try reconcile(
                recordsDirectory: activeRecords,
                deletionDirectory: activeDeletions,
                localDeletionDirectory: localDeletions,
                carriedRecords: carriedRecords,
                carriedDeletions: continuityDeletions,
                fileManager: fileManager
            )
            if placement == .iCloud,
               localRecords.standardizedFileURL != activeRecords.standardizedFileURL,
               fileManager.fileExists(atPath: localRecords.path) {
                // Retain the marker mirror even after the local PGNs have
                // been safely promoted or superseded by a deletion.
                try coordinatedWrite(at: localRecords, options: .forDeleting) { url in
                    if fileManager.fileExists(atPath: url.path) {
                        try fileManager.removeItem(at: url)
                    }
                }
            }
            return ImportedGameDocumentStore(
                snapshot: snapshot,
                placement: placement,
                directoryURL: activeRecords,
                deletionDirectory: activeDeletions,
                localDeletionDirectory: localDeletions,
                isAwaitingICloud: isAwaitingICloud,
                fileManager: fileManager
            )
        }
    }

    @discardableResult
    public func save(_ candidates: [ImportedGameRecord]) throws -> ImportedGameSaveOutcome {
        try Self.operationLock.withLock {
            var live = try reconcilePersistedSnapshot()
            var existing = Dictionary(uniqueKeysWithValues: live.records.map { ($0.id, $0) })
            let deletions = Dictionary(uniqueKeysWithValues: live.deletions.map { ($0.identifier, $0) })
            var added = [ImportedGameRecord]()
            var duplicateCount = 0
            for candidate in candidates {
                guard Self.isValidIdentifier(candidate.id) else {
                    throw ImportedGameDocumentStoreError.invalidRecord(candidate.id)
                }
                try candidate.validate()
                if let current = existing[candidate.id] {
                    _ = try Self.preferredRecord(current, candidate)
                    duplicateCount += 1
                    continue
                }
                var generation: UInt64 = 0
                if let deletion = deletions[candidate.id] {
                    let increment = deletion.deletedThroughGeneration.addingReportingOverflow(1)
                    guard !increment.overflow else {
                        throw ImportedGameDocumentStoreError.writeVerificationFailed(candidate.id)
                    }
                    generation = increment.partialValue
                }
                let record = try Self.persistRecord(
                    candidate.withReimportGeneration(generation),
                    to: directoryURL,
                    fileManager: fileManager
                )
                existing[record.id] = record
                added.append(record)
            }
            live.records = Self.sorted(Array(existing.values))
            publish(live)
            return ImportedGameSaveOutcome(added: added, duplicateCount: duplicateCount)
        }
    }

    public func delete(identifier: String) throws {
        try Self.operationLock.withLock {
            let live = try reconcilePersistedSnapshot()
            guard let record = live.records.first(where: { $0.id == identifier }) else { return }
            let deletion = ImportedGameDeletion(
                identifier: identifier,
                deletedThroughGeneration: record.reimportGeneration ?? 0
            )
            _ = try reconcilePersistedSnapshot(adding: [deletion])
        }
    }

    @discardableResult
    public func reload() throws -> [ImportedGameRecord] {
        try Self.operationLock.withLock { try reconcilePersistedSnapshot().records }
    }

    private func reconcilePersistedSnapshot(adding: [ImportedGameDeletion] = []) throws -> Snapshot {
        let resolved = try Self.reconcile(
            recordsDirectory: directoryURL,
            deletionDirectory: deletionDirectory,
            localDeletionDirectory: localDeletionDirectory,
            carriedRecords: [],
            carriedDeletions: deletionMarkers + adding,
            fileManager: fileManager
        )
        publish(resolved)
        return resolved
    }

    private func publish(_ resolved: Snapshot) {
        snapshotLock.withLock { snapshot = resolved }
    }

    private static func reconcile(
        recordsDirectory: URL,
        deletionDirectory: URL,
        localDeletionDirectory: URL,
        carriedRecords: [ImportedGameRecord],
        carriedDeletions: [ImportedGameDeletion],
        fileManager: FileManager
    ) throws -> Snapshot {
        let diskRecords = try loadRecords(in: recordsDirectory, fileManager: fileManager)
        let diskDeletions = try loadDeletions(in: deletionDirectory, fileManager: fileManager)
        let sameDeletionDirectory = deletionDirectory.standardizedFileURL == localDeletionDirectory.standardizedFileURL
        let localDeletions = sameDeletionDirectory
            ? diskDeletions
            : try loadDeletions(in: localDeletionDirectory, fileManager: fileManager)
        let activeByID = Dictionary(uniqueKeysWithValues: diskDeletions.map { ($0.identifier, $0) })
        let localByID = Dictionary(uniqueKeysWithValues: localDeletions.map { ($0.identifier, $0) })
        var deletions = Dictionary(
            (diskDeletions + localDeletions + carriedDeletions).map { ($0.identifier, $0) },
            uniquingKeysWith: preferredDeletion
        )

        // Do not prune files until the relevant marker has been verified in
        // the active store and its local mirror. The mirror survives restart
        // and account changes even after the local PGNs were promoted.
        for identifier in deletions.keys.sorted() {
            guard var deletion = deletions[identifier] else { continue }
            if activeByID[identifier] != deletion {
                deletion = try persistDeletion(deletion, to: deletionDirectory, fileManager: fileManager)
            }
            if !sameDeletionDirectory, localByID[identifier] != deletion {
                let mirrored = try persistDeletion(
                    deletion, to: localDeletionDirectory, fileManager: fileManager
                )
                if mirrored != deletion {
                    // Another writer advanced the local marker before this
                    // mirror operation. Carry that advance to the active store.
                    _ = try persistDeletion(mirrored, to: deletionDirectory, fileManager: fileManager)
                    deletion = mirrored
                }
            }
            deletions[identifier] = deletion
        }

        func isVisible(_ record: ImportedGameRecord) -> Bool {
            deletions[record.id]?.covers(record) != true
        }
        var live = Dictionary(
            uniqueKeysWithValues: diskRecords.filter(isVisible).map { ($0.id, $0) }
        )
        for record in carriedRecords where isVisible(record) {
            guard isValidIdentifier(record.id) else {
                throw ImportedGameDocumentStoreError.invalidRecord(record.id)
            }
            try record.validate()
            if let current = live[record.id], try preferredRecord(current, record) == current {
                continue
            }
            let saved = try persistRecord(record, to: recordsDirectory, fileManager: fileManager)
            live[saved.id] = saved
        }
        for record in diskRecords where !isVisible(record) {
            guard let deletion = deletions[record.id] else { continue }
            if let newer = try removeCoveredRecord(
                deletion, from: recordsDirectory, fileManager: fileManager
            ) {
                live[newer.id] = newer
            }
        }
        return Snapshot(
            records: sorted(Array(live.values)),
            deletions: deletions.values.sorted { $0.identifier < $1.identifier }
        )
    }

    private static func preferredDeletion(
        _ original: ImportedGameDeletion,
        _ candidate: ImportedGameDeletion
    ) -> ImportedGameDeletion {
        candidate.deletedThroughGeneration > original.deletedThroughGeneration ? candidate : original
    }

    private static func preferredRecord(
        _ original: ImportedGameRecord,
        _ candidate: ImportedGameRecord
    ) throws -> ImportedGameRecord {
        guard original.normalizedPGN == candidate.normalizedPGN else {
            throw ImportedGameDocumentStoreError.duplicateIdentifierConflict(candidate.id)
        }
        let originalGeneration = original.reimportGeneration ?? 0
        let candidateGeneration = candidate.reimportGeneration ?? 0
        if candidateGeneration != originalGeneration {
            return candidateGeneration > originalGeneration ? candidate : original
        }
        return candidate.importedAt > original.importedAt ? candidate : original
    }

    private static func persistRecord(
        _ record: ImportedGameRecord,
        to directory: URL,
        fileManager: FileManager
    ) throws -> ImportedGameRecord {
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        return try coordinatedWrite(at: documentURL(identifier: record.id, directory: directory)) { url in
            if fileManager.fileExists(atPath: url.path) {
                let current = try decodeRecord(Data(contentsOf: url), identifier: record.id)
                if try preferredRecord(current, record) == current { return current }
            }
            try encodeAndWrite(record, to: url)
            let verified = try decodeRecord(Data(contentsOf: url), identifier: record.id)
            guard verified == record else {
                throw ImportedGameDocumentStoreError.writeVerificationFailed(record.id)
            }
            return verified
        }
    }

    private static func persistDeletion(
        _ deletion: ImportedGameDeletion,
        to directory: URL,
        fileManager: FileManager
    ) throws -> ImportedGameDeletion {
        guard isValidIdentifier(deletion.identifier) else {
            throw ImportedGameDocumentStoreError.invalidRecord(deletion.identifier)
        }
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        return try coordinatedWrite(at: documentURL(identifier: deletion.identifier, directory: directory)) { url in
            if fileManager.fileExists(atPath: url.path) {
                let current = try decodeDeletion(Data(contentsOf: url), identifier: deletion.identifier)
                if preferredDeletion(current, deletion) == current { return current }
            }
            try encodeAndWrite(deletion, to: url)
            let verified = try decodeDeletion(Data(contentsOf: url), identifier: deletion.identifier)
            guard verified == deletion else {
                throw ImportedGameDocumentStoreError.writeVerificationFailed(deletion.identifier)
            }
            return verified
        }
    }

    private static func removeCoveredRecord(
        _ deletion: ImportedGameDeletion,
        from directory: URL,
        fileManager: FileManager
    ) throws -> ImportedGameRecord? {
        try coordinatedWrite(
            at: documentURL(identifier: deletion.identifier, directory: directory),
            options: .forDeleting
        ) { url in
            guard fileManager.fileExists(atPath: url.path) else { return nil }
            // Recheck inside the same write coordination: a reimport that
            // appeared after discovery must not be removed as a stale copy.
            let current = try decodeRecord(Data(contentsOf: url), identifier: deletion.identifier)
            guard deletion.covers(current) else { return current }
            try fileManager.removeItem(at: url)
            return nil
        }
    }

    private static func encodeAndWrite(_ value: some Encodable, to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(value).write(to: url, options: .atomic)
    }

    private static func loadRecords(in directory: URL, fileManager: FileManager) throws -> [ImportedGameRecord] {
        try loadDocuments(in: directory, fileManager: fileManager, decode: decodeRecord)
    }

    private static func loadDeletions(in directory: URL, fileManager: FileManager) throws -> [ImportedGameDeletion] {
        try loadDocuments(in: directory, fileManager: fileManager, decode: decodeDeletion)
    }

    private static func loadDocuments<Value>(
        in directory: URL,
        fileManager: FileManager,
        decode: (Data, String) throws -> Value
    ) throws -> [Value] {
        guard fileManager.fileExists(atPath: directory.path) else { return [] }
        let urls = try fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.isUbiquitousItemKey],
            options: [.skipsHiddenFiles]
        ).filter { $0.pathExtension == "json" }
        return try urls.map { url in
            if (try? url.resourceValues(forKeys: [.isUbiquitousItemKey]).isUbiquitousItem) == true {
                try? fileManager.startDownloadingUbiquitousItem(at: url)
            }
            return try decode(coordinatedRead(at: url), url.deletingPathExtension().lastPathComponent)
        }
    }

    private static func decodeRecord(_ data: Data, identifier: String) throws -> ImportedGameRecord {
        guard isValidIdentifier(identifier),
              let record = try? JSONDecoder().decode(ImportedGameRecord.self, from: data),
              record.id == identifier,
              (try? record.validate()) != nil
        else { throw ImportedGameDocumentStoreError.invalidRecord(identifier) }
        return record
    }

    private static func decodeDeletion(_ data: Data, identifier: String) throws -> ImportedGameDeletion {
        guard isValidIdentifier(identifier),
              let deletion = try? JSONDecoder().decode(ImportedGameDeletion.self, from: data),
              deletion.identifier == identifier
        else { throw ImportedGameDocumentStoreError.invalidRecord(identifier) }
        return deletion
    }

    private static func coordinatedRead(at url: URL) throws -> Data {
        var coordinationError: NSError?
        var readResult: Result<Data, Error>?
        NSFileCoordinator(filePresenter: nil).coordinate(
            readingItemAt: url,
            options: [],
            error: &coordinationError
        ) { coordinatedURL in
            readResult = Result { try Data(contentsOf: coordinatedURL) }
        }
        if let coordinationError {
            throw ImportedGameDocumentStoreError.fileCoordinationFailed(
                coordinationError.localizedDescription
            )
        }
        return try readResult?.get() ?? Data(contentsOf: url)
    }

    private static func coordinatedWrite<Value>(
        at url: URL,
        options: NSFileCoordinator.WritingOptions = .forReplacing,
        operation: (URL) throws -> Value
    ) throws -> Value {
        var coordinationError: NSError?
        var result: Result<Value, Error>?
        NSFileCoordinator(filePresenter: nil).coordinate(
            writingItemAt: url,
            options: options,
            error: &coordinationError
        ) { coordinatedURL in
            result = Result { try operation(coordinatedURL) }
        }
        if let coordinationError {
            throw ImportedGameDocumentStoreError.fileCoordinationFailed(
                coordinationError.localizedDescription
            )
        }
        guard let result else {
            throw ImportedGameDocumentStoreError.fileCoordinationFailed("No coordinated file was provided.")
        }
        return try result.get()
    }

    private static func documentURL(identifier: String, directory: URL) -> URL {
        directory.appendingPathComponent("\(identifier).json", isDirectory: false)
    }

    private static func isValidIdentifier(_ identifier: String) -> Bool {
        let prefix = "imported-"
        guard identifier.hasPrefix(prefix) else { return false }
        let digest = identifier.utf8.dropFirst(prefix.utf8.count)
        return digest.count == 64 && digest.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
    }

    private static func sorted(_ records: [ImportedGameRecord]) -> [ImportedGameRecord] {
        records.sorted {
            if $0.importedAt != $1.importedAt { return $0.importedAt > $1.importedAt }
            return $0.id < $1.id
        }
    }
}
