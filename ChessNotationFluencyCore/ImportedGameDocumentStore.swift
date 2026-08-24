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

/// A coordinated one-file-per-game personal library.
///
/// Content-derived filenames make duplicate imports idempotent and allow
/// independent additions on different devices to synchronize without rewriting
/// one monolithic index document.
public final class ImportedGameDocumentStore: @unchecked Sendable {
    public static let directoryName = "ImportedGames"

    public private(set) var records: [ImportedGameRecord]
    public private(set) var placement: FluencyProfileStoragePlacement
    public private(set) var directoryURL: URL
    public let isAwaitingICloud: Bool

    private let fileManager: FileManager

    private init(
        records: [ImportedGameRecord],
        placement: FluencyProfileStoragePlacement,
        directoryURL: URL,
        isAwaitingICloud: Bool,
        fileManager: FileManager
    ) {
        self.records = records
        self.placement = placement
        self.directoryURL = directoryURL
        self.isAwaitingICloud = isAwaitingICloud
        self.fileManager = fileManager
    }

    public static func open(
        localDirectory: URL,
        cloudAvailability: FluencyProfileCloudAvailability,
        continuityRecords: [ImportedGameRecord] = [],
        fileManager: FileManager = .default
    ) throws -> ImportedGameDocumentStore {
        let localURL = localDirectory.appendingPathComponent(directoryName, isDirectory: true)

        switch cloudAvailability {
        case .disabled:
            let records = try merge(
                continuityRecords,
                into: localURL,
                fileManager: fileManager
            )
            return ImportedGameDocumentStore(
                records: records,
                placement: .local,
                directoryURL: localURL,
                isAwaitingICloud: false,
                fileManager: fileManager
            )

        case .temporarilyUnavailable:
            let records = try merge(
                continuityRecords,
                into: localURL,
                fileManager: fileManager
            )
            return ImportedGameDocumentStore(
                records: records,
                placement: .local,
                directoryURL: localURL,
                isAwaitingICloud: true,
                fileManager: fileManager
            )

        case let .available(cloudDirectory):
            let cloudURL = cloudDirectory.appendingPathComponent(directoryName, isDirectory: true)
            let localRecords = try loadRecords(in: localURL, fileManager: fileManager)
            let cloudRecords = try loadRecords(in: cloudURL, fileManager: fileManager)
            var merged = Dictionary(uniqueKeysWithValues: cloudRecords.map { ($0.id, $0) })
            for record in localRecords {
                if let existing = merged[record.id],
                   existing.normalizedPGN != record.normalizedPGN {
                    throw ImportedGameDocumentStoreError.duplicateIdentifierConflict(record.id)
                }
                if merged[record.id] == nil {
                    try writeAndVerify(record, to: cloudURL, fileManager: fileManager)
                    merged[record.id] = record
                }
            }
            if fileManager.fileExists(atPath: localURL.path) {
                try coordinatedDelete(at: localURL, fileManager: fileManager)
            }
            return ImportedGameDocumentStore(
                records: sorted(Array(merged.values)),
                placement: .iCloud,
                directoryURL: cloudURL,
                isAwaitingICloud: false,
                fileManager: fileManager
            )
        }
    }

    @discardableResult
    public func save(_ candidates: [ImportedGameRecord]) throws -> ImportedGameSaveOutcome {
        var existing = Dictionary(uniqueKeysWithValues: records.map { ($0.id, $0) })
        var added = [ImportedGameRecord]()
        var duplicateCount = 0
        for candidate in candidates {
            try candidate.validate()
            if let current = existing[candidate.id] {
                guard current.normalizedPGN == candidate.normalizedPGN else {
                    throw ImportedGameDocumentStoreError.duplicateIdentifierConflict(candidate.id)
                }
                duplicateCount += 1
                continue
            }
            try Self.writeAndVerify(candidate, to: directoryURL, fileManager: fileManager)
            existing[candidate.id] = candidate
            added.append(candidate)
        }
        records = Self.sorted(Array(existing.values))
        return ImportedGameSaveOutcome(added: added, duplicateCount: duplicateCount)
    }

    public func delete(identifier: String) throws {
        guard records.contains(where: { $0.id == identifier }) else { return }
        let url = Self.recordURL(identifier: identifier, directory: directoryURL)
        if fileManager.fileExists(atPath: url.path) {
            try Self.coordinatedDelete(at: url, fileManager: fileManager)
        }
        records.removeAll { $0.id == identifier }
    }

    @discardableResult
    public func reload() throws -> [ImportedGameRecord] {
        let reloaded = try Self.loadRecords(in: directoryURL, fileManager: fileManager)
        records = reloaded
        return reloaded
    }

    private static func loadRecords(
        in directory: URL,
        fileManager: FileManager
    ) throws -> [ImportedGameRecord] {
        guard fileManager.fileExists(atPath: directory.path) else { return [] }
        let urls = try fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.isRegularFileKey, .isUbiquitousItemKey],
            options: [.skipsHiddenFiles]
        ).filter { $0.pathExtension == "json" }
        let decoder = JSONDecoder()
        let records = try urls.map { url -> ImportedGameRecord in
            if (try? url.resourceValues(forKeys: [.isUbiquitousItemKey]).isUbiquitousItem) == true {
                try? fileManager.startDownloadingUbiquitousItem(at: url)
            }
            let data = try coordinatedRead(at: url)
            do {
                let record = try decoder.decode(ImportedGameRecord.self, from: data)
                try record.validate()
                guard url.deletingPathExtension().lastPathComponent == record.id else {
                    throw ImportedGameDocumentStoreError.invalidRecord(url.lastPathComponent)
                }
                return record
            } catch let error as ImportedGameDocumentStoreError {
                throw error
            } catch {
                throw ImportedGameDocumentStoreError.invalidRecord(url.lastPathComponent)
            }
        }
        return sorted(records)
    }

    private static func merge(
        _ candidates: [ImportedGameRecord],
        into directory: URL,
        fileManager: FileManager
    ) throws -> [ImportedGameRecord] {
        var merged = Dictionary(
            uniqueKeysWithValues: try loadRecords(in: directory, fileManager: fileManager)
                .map { ($0.id, $0) }
        )
        for candidate in candidates {
            if let existing = merged[candidate.id] {
                guard existing.normalizedPGN == candidate.normalizedPGN else {
                    throw ImportedGameDocumentStoreError.duplicateIdentifierConflict(candidate.id)
                }
                continue
            }
            try writeAndVerify(candidate, to: directory, fileManager: fileManager)
            merged[candidate.id] = candidate
        }
        return sorted(Array(merged.values))
    }

    private static func writeAndVerify(
        _ record: ImportedGameRecord,
        to directory: URL,
        fileManager: FileManager
    ) throws {
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = recordURL(identifier: record.id, directory: directory)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(record)
        var coordinationError: NSError?
        var writeError: Error?
        NSFileCoordinator(filePresenter: nil).coordinate(
            writingItemAt: url,
            options: .forReplacing,
            error: &coordinationError
        ) { coordinatedURL in
            do {
                try data.write(to: coordinatedURL, options: .atomic)
            } catch {
                writeError = error
            }
        }
        if let coordinationError {
            throw ImportedGameDocumentStoreError.fileCoordinationFailed(
                coordinationError.localizedDescription
            )
        }
        if let writeError { throw writeError }
        let verified = try loadRecords(in: directory, fileManager: fileManager)
            .first(where: { $0.id == record.id })
        guard verified == record else {
            throw ImportedGameDocumentStoreError.writeVerificationFailed(record.id)
        }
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

    private static func coordinatedDelete(at url: URL, fileManager: FileManager) throws {
        var coordinationError: NSError?
        var deleteError: Error?
        NSFileCoordinator(filePresenter: nil).coordinate(
            writingItemAt: url,
            options: .forDeleting,
            error: &coordinationError
        ) { coordinatedURL in
            do {
                try fileManager.removeItem(at: coordinatedURL)
            } catch {
                deleteError = error
            }
        }
        if let coordinationError {
            throw ImportedGameDocumentStoreError.fileCoordinationFailed(
                coordinationError.localizedDescription
            )
        }
        if let deleteError { throw deleteError }
    }

    private static func recordURL(identifier: String, directory: URL) -> URL {
        directory.appendingPathComponent("\(identifier).json", isDirectory: false)
    }

    private static func sorted(_ records: [ImportedGameRecord]) -> [ImportedGameRecord] {
        records.sorted {
            if $0.importedAt != $1.importedAt { return $0.importedAt > $1.importedAt }
            return $0.id < $1.id
        }
    }
}
