import Foundation

/// The app-owned placement of the single hidden Fluency Profile document.
public enum FluencyProfileStoragePlacement: String, Codable, Equatable, Sendable {
    case iCloud
    case local
}

/// The result of resolving the private iCloud container before opening the
/// profile. A temporary failure is deliberately distinct from a signed-out or
/// disabled account so a brief outage cannot create a second profile.
public enum FluencyProfileCloudAvailability: Equatable, Sendable {
    case available(directory: URL)
    case disabled
    case temporarilyUnavailable
}

public enum FluencyProfileDocumentStoreError: Error, Equatable, Sendable {
    case cloudTemporarilyUnavailable
    case invalidProfile(String)
    case profileIdentifierChanged
    case writeVerificationFailed
    case fileCoordinationFailed(String)
    case conflictCleanupFailed(String)
    case currentProfileChangedDuringConflictCleanup
}

/// Removes obsolete file versions only after the app has decoded and validated
/// the representation that iCloud currently exposes at the profile URL.
///
/// The resolver deliberately does not inspect or rank version contents. iCloud
/// remains responsible for selecting the current representation; the app only
/// acknowledges that choice and removes noncurrent conflict residue.
public protocol FluencyProfileConflictVersionResolving: AnyObject, Sendable {
    @discardableResult
    func resolveNoncurrentVersions(
        at profileURL: URL,
        expectedCurrentProfile: FluencyProfile
    ) throws -> Int
}

public final class SystemFluencyProfileConflictVersionResolver:
    FluencyProfileConflictVersionResolving,
    @unchecked Sendable
{
    public init() {}

    @discardableResult
    public func resolveNoncurrentVersions(
        at profileURL: URL,
        expectedCurrentProfile: FluencyProfile
    ) throws -> Int {
        var coordinationError: NSError?
        var cleanupError: Error?
        var resolvedCount = 0
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(
            writingItemAt: profileURL,
            options: .forMerging,
            error: &coordinationError
        ) { coordinatedURL in
            do {
                let data = try Data(contentsOf: coordinatedURL)
                let coordinatedCurrent = try JSONDecoder().decode(FluencyProfile.self, from: data)
                try coordinatedCurrent.validate()
                guard coordinatedCurrent == expectedCurrentProfile else {
                    throw FluencyProfileDocumentStoreError.currentProfileChangedDuringConflictCleanup
                }
                let conflicts = NSFileVersion.unresolvedConflictVersionsOfItem(at: coordinatedURL) ?? []
                let obsoleteVersions = NSFileVersion.otherVersionsOfItem(at: coordinatedURL) ?? []
                guard !obsoleteVersions.isEmpty else { return }
                conflicts.forEach { $0.isResolved = true }
                try NSFileVersion.removeOtherVersionsOfItem(at: coordinatedURL)
                resolvedCount = obsoleteVersions.count
            } catch {
                cleanupError = error
            }
        }
        if let coordinationError {
            throw FluencyProfileDocumentStoreError.fileCoordinationFailed(
                coordinationError.localizedDescription
            )
        }
        if let cleanupError {
            if let storeError = cleanupError as? FluencyProfileDocumentStoreError {
                throw storeError
            }
            throw FluencyProfileDocumentStoreError.conflictCleanupFailed(
                cleanupError.localizedDescription
            )
        }
        return resolvedCount
    }
}

/// A coordinated, atomic store for the app's one hidden profile document.
///
/// The document always has a fixed app-private name. When iCloud is available,
/// a device-local profile is promoted automatically. If both locations contain
/// independently created histories, the most recent history timestamp wins;
/// an exact tie is resolved deterministically by profile UUID. Once the app is
/// using iCloud, it accepts iCloud's current whole-file representation and
/// removes obsolete conflict versions only after that representation validates.
public final class FluencyProfileDocumentStore: @unchecked Sendable {
    // Start the public schema on a clean private document path. The unreleased
    // development profile used `FluencyProfile.json`; it is intentionally not
    // migrated or opened as the public version-1 profile.
    public static let profileFileName = "Profile.json"

    public private(set) var profile: FluencyProfile
    public private(set) var placement: FluencyProfileStoragePlacement
    public private(set) var profileURL: URL
    public let wasCreated: Bool
    public let isAwaitingICloud: Bool

    private let fileManager: FileManager
    private let conflictVersionResolver: any FluencyProfileConflictVersionResolving

    private init(
        profile: FluencyProfile,
        placement: FluencyProfileStoragePlacement,
        profileURL: URL,
        wasCreated: Bool,
        isAwaitingICloud: Bool,
        fileManager: FileManager,
        conflictVersionResolver: any FluencyProfileConflictVersionResolving
    ) {
        self.profile = profile
        self.placement = placement
        self.profileURL = profileURL
        self.wasCreated = wasCreated
        self.isAwaitingICloud = isAwaitingICloud
        self.fileManager = fileManager
        self.conflictVersionResolver = conflictVersionResolver
    }

    public static func open(
        localDirectory: URL,
        cloudAvailability: FluencyProfileCloudAvailability,
        continuityProfile: FluencyProfile? = nil,
        fileManager: FileManager = .default,
        conflictVersionResolver: any FluencyProfileConflictVersionResolving = SystemFluencyProfileConflictVersionResolver(),
        createProfile: () throws -> FluencyProfile
    ) throws -> FluencyProfileDocumentStore {
        let localURL = localDirectory.appendingPathComponent(profileFileName, isDirectory: false)
        let localProfile = try readIfPresent(
            at: localURL,
            fileManager: fileManager,
            conflictVersionResolver: nil
        )

        switch cloudAvailability {
        case .disabled:
            // A profile that was already open from the downloaded iCloud copy
            // must follow the user into local storage if they sign out or
            // disable iCloud. Reconcile it with any earlier local fallback by
            // the same deterministic history rule rather than starting over.
            let profile = try chooseWinner(
                local: localProfile,
                cloud: continuityProfile,
                createProfile: createProfile
            )
            try writeAndVerify(
                profile,
                to: localURL,
                fileManager: fileManager
            )
            return FluencyProfileDocumentStore(
                profile: profile,
                placement: .local,
                profileURL: localURL,
                wasCreated: localProfile == nil && continuityProfile == nil,
                isAwaitingICloud: false,
                fileManager: fileManager,
                conflictVersionResolver: conflictVersionResolver
            )

        case .temporarilyUnavailable:
            guard let localProfile else {
                throw FluencyProfileDocumentStoreError.cloudTemporarilyUnavailable
            }
            return FluencyProfileDocumentStore(
                profile: localProfile,
                placement: .local,
                profileURL: localURL,
                wasCreated: false,
                isAwaitingICloud: true,
                fileManager: fileManager,
                conflictVersionResolver: conflictVersionResolver
            )

        case let .available(cloudDirectory):
            let cloudURL = cloudDirectory.appendingPathComponent(profileFileName, isDirectory: false)
            let cloudProfile = try readIfPresent(
                at: cloudURL,
                fileManager: fileManager,
                conflictVersionResolver: conflictVersionResolver
            )
            let winner = try chooseWinner(
                local: localProfile,
                cloud: cloudProfile,
                createProfile: createProfile
            )

            // Verification happens before the local source is removed. A
            // failed or partial promotion therefore leaves a usable copy.
            try writeAndVerify(
                winner,
                to: cloudURL,
                fileManager: fileManager
            )
            if fileManager.fileExists(atPath: localURL.path) {
                try coordinatedDelete(at: localURL, fileManager: fileManager)
            }
            return FluencyProfileDocumentStore(
                profile: winner,
                placement: .iCloud,
                profileURL: cloudURL,
                wasCreated: localProfile == nil && cloudProfile == nil,
                isAwaitingICloud: false,
                fileManager: fileManager,
                conflictVersionResolver: conflictVersionResolver
            )
        }
    }

    /// Atomically saves and round-trip verifies a candidate before publishing
    /// it as the store's current profile.
    public func save(_ candidate: FluencyProfile) throws {
        guard candidate.identifier == profile.identifier else {
            throw FluencyProfileDocumentStoreError.profileIdentifierChanged
        }
        try candidate.validate()
        if fileManager.fileExists(atPath: profileURL.path) {
            let current = try Self.readAndResolveConflicts(
                at: profileURL,
                fileManager: fileManager,
                conflictVersionResolver: placement == .iCloud ? conflictVersionResolver : nil
            )
            guard current.identifier == profile.identifier else {
                throw FluencyProfileDocumentStoreError.profileIdentifierChanged
            }
        }
        try Self.writeAndVerify(
            candidate,
            to: profileURL,
            fileManager: fileManager
        )
        profile = candidate
    }

    public func reload() throws -> FluencyProfile {
        let reloaded = try Self.readAndResolveConflicts(
            at: profileURL,
            fileManager: fileManager,
            conflictVersionResolver: placement == .iCloud ? conflictVersionResolver : nil
        )
        profile = reloaded
        return reloaded
    }

    /// Re-reads iCloud's current representation before performing a reset. If
    /// the current file is unreadable, invalid, or cannot be cleaned up, no
    /// history is changed and every file version remains available for Retry.
    @discardableResult
    public func resetStatistics(
        expectedProfileIdentifier: UUID,
        isPracticeSessionActive: Bool,
        at date: Date = Date()
    ) throws -> FluencyProfileResetOutcome {
        let current = try Self.readAndResolveConflicts(
            at: profileURL,
            fileManager: fileManager,
            conflictVersionResolver: placement == .iCloud ? conflictVersionResolver : nil
        )
        var candidate = current
        let outcome = try candidate.resetStatistics(
            expectedProfileIdentifier: expectedProfileIdentifier,
            isPracticeSessionActive: isPracticeSessionActive,
            readiness: .verified(maximumHistoryGeneration: current.historyGeneration),
            at: date
        )
        guard outcome != .unchanged else {
            profile = current
            return outcome
        }
        try Self.writeAndVerify(
            candidate,
            to: profileURL,
            fileManager: fileManager
        )
        profile = candidate
        return outcome
    }

    private static func chooseWinner(
        local: FluencyProfile?,
        cloud: FluencyProfile?,
        createProfile: () throws -> FluencyProfile
    ) throws -> FluencyProfile {
        switch (local, cloud) {
        case let (local?, cloud?):
            if local.historyModifiedAt != cloud.historyModifiedAt {
                return local.historyModifiedAt > cloud.historyModifiedAt ? local : cloud
            }
            let localID = local.identifier.uuidString.lowercased()
            let cloudID = cloud.identifier.uuidString.lowercased()
            if localID != cloudID {
                return localID < cloudID ? local : cloud
            }
            return local.modifiedAt > cloud.modifiedAt ? local : cloud
        case let (local?, nil):
            return local
        case let (nil, cloud?):
            return cloud
        case (nil, nil):
            return try createProfile()
        }
    }

    private static func readIfPresent(
        at url: URL,
        fileManager: FileManager,
        conflictVersionResolver: (any FluencyProfileConflictVersionResolving)?
    ) throws -> FluencyProfile? {
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        return try readAndResolveConflicts(
            at: url,
            fileManager: fileManager,
            conflictVersionResolver: conflictVersionResolver
        )
    }

    private static func readAndResolveConflicts(
        at url: URL,
        fileManager: FileManager,
        conflictVersionResolver: (any FluencyProfileConflictVersionResolving)?
    ) throws -> FluencyProfile {
        let current = try read(at: url, fileManager: fileManager)
        try conflictVersionResolver?.resolveNoncurrentVersions(
            at: url,
            expectedCurrentProfile: current
        )
        return current
    }

    private static func read(
        at url: URL,
        fileManager: FileManager
    ) throws -> FluencyProfile {
        do {
            var coordinationError: NSError?
            var readError: Error?
            var data: Data?
            let coordinator = NSFileCoordinator(filePresenter: nil)
            coordinator.coordinate(readingItemAt: url, options: [], error: &coordinationError) { coordinatedURL in
                do {
                    data = try Data(contentsOf: coordinatedURL)
                } catch {
                    readError = error
                }
            }
            if let coordinationError {
                throw FluencyProfileDocumentStoreError.fileCoordinationFailed(
                    coordinationError.localizedDescription
                )
            }
            if let readError { throw readError }
            let profile = try JSONDecoder().decode(FluencyProfile.self, from: data ?? Data())
            try profile.validate()
            return profile
        } catch let error as FluencyProfileDocumentStoreError {
            throw error
        } catch {
            throw FluencyProfileDocumentStoreError.invalidProfile(error.localizedDescription)
        }
    }

    private static func writeAndVerify(
        _ profile: FluencyProfile,
        to url: URL,
        fileManager: FileManager
    ) throws {
        try profile.validate()
        try fileManager.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(profile)

        var coordinationError: NSError?
        var writeError: Error?
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(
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
            throw FluencyProfileDocumentStoreError.fileCoordinationFailed(
                coordinationError.localizedDescription
            )
        }
        if let writeError { throw writeError }

        let verified = try read(at: url, fileManager: fileManager)
        guard verified == profile else {
            throw FluencyProfileDocumentStoreError.writeVerificationFailed
        }
    }

    private static func coordinatedDelete(
        at url: URL,
        fileManager: FileManager
    ) throws {
        var coordinationError: NSError?
        var deleteError: Error?
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(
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
            throw FluencyProfileDocumentStoreError.fileCoordinationFailed(
                coordinationError.localizedDescription
            )
        }
        if let deleteError { throw deleteError }
    }
}
