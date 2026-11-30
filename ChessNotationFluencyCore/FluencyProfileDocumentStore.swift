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
    case historyGenerationChanged
    case currentProfileChanged
    case reentrantOperation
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
/// an exact tie is resolved deterministically by profile UUID. For copies of
/// the same profile, a newer reset generation takes priority over timestamps.
/// iCloud still chooses the current whole-file representation. The store
/// protects a newer generation it has already observed and does not merge
/// noncurrent iCloud file versions.
public final class FluencyProfileDocumentStore: @unchecked Sendable {
    // Start the public schema on a clean private document path. The unreleased
    // development profile used `FluencyProfile.json`; it is intentionally not
    // migrated or opened as the public version-1 profile.
    public static let profileFileName = "Profile.json"

    public var profile: FluencyProfile { lock.withLock { cachedProfile } }
    public let placement: FluencyProfileStoragePlacement
    public let profileURL: URL
    public let wasCreated: Bool
    public let isAwaitingICloud: Bool

    private let fileManager: FileManager
    private let conflictVersionResolver: any FluencyProfileConflictVersionResolving
    private let lock = NSRecursiveLock()
    private var cachedProfile: FluencyProfile
    private var isOperating = false

    private init(
        profile: FluencyProfile,
        placement: FluencyProfileStoragePlacement,
        profileURL: URL,
        wasCreated: Bool,
        isAwaitingICloud: Bool,
        fileManager: FileManager,
        conflictVersionResolver: any FluencyProfileConflictVersionResolving
    ) {
        self.cachedProfile = profile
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
            if profile != localProfile {
                try replaceProfile(profile, at: localURL, expected: localProfile, fileManager: fileManager)
            }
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
            // A continuity copy is relevant only to the same cloud profile
            // and only if it proves a more recent reset than the cloud copy.
            let protectedCloudProfile: FluencyProfile?
            if let continuityProfile, let cloudProfile,
               continuityProfile.identifier == cloudProfile.identifier,
               continuityProfile.historyGeneration > cloudProfile.historyGeneration {
                protectedCloudProfile = continuityProfile
            } else {
                protectedCloudProfile = cloudProfile
            }
            let winner = try chooseWinner(
                local: localProfile,
                cloud: protectedCloudProfile,
                createProfile: createProfile
            )

            // Re-check the destination before overwriting it or discarding a
            // local copy. Never discard a local snapshot that changed while
            // the promotion was underway.
            if winner != cloudProfile || localProfile != nil {
                try replaceProfile(winner, at: cloudURL, expected: cloudProfile, fileManager: fileManager)
            }
            if let localProfile, fileManager.fileExists(atPath: localURL.path) {
                try coordinatedDelete(at: localURL, expected: localProfile, fileManager: fileManager)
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

    /// Saves a whole-profile candidate only if the cached baseline is still the
    /// on-disk current profile. Use `update` for individual changes that may
    /// safely be applied to a newer snapshot.
    public func save(_ candidate: FluencyProfile) throws {
        try performOperation {
            let baseline = cachedProfile
            guard candidate.identifier == baseline.identifier else {
                throw FluencyProfileDocumentStoreError.profileIdentifierChanged
            }
            guard candidate.historyGeneration == baseline.historyGeneration else {
                throw FluencyProfileDocumentStoreError.historyGenerationChanged
            }
            try candidate.validate()
            if let cleaned = try currentAfterCloudConflictCleanup() {
                try Self.requireCurrent(cleaned, matches: baseline)
            }
            try Self.replaceProfile(candidate, at: profileURL, expected: baseline, fileManager: fileManager)
            cachedProfile = candidate
        }
    }

    /// Applies a single change to the latest validated profile, not to a stale
    /// copy. Practice history must supply the generation in which the session
    /// began; explicit preferences can omit it and survive a concurrent reset.
    /// The closure must only change the supplied value, not call another store
    /// operation. Resetting the history belongs to `resetStatistics`.
    @discardableResult
    public func update(
        expectedHistoryGeneration: UInt64? = nil,
        _ mutation: (inout FluencyProfile) throws -> Void
    ) throws -> FluencyProfile {
        try performOperation {
            let cleaned = try currentAfterCloudConflictCleanup()
            let updated = try Self.withCoordinatedReplacement(at: profileURL) { coordinatedURL in
                let current = try Self.decodeProfile(at: coordinatedURL)
                guard current.identifier == cachedProfile.identifier else {
                    throw FluencyProfileDocumentStoreError.profileIdentifierChanged
                }
                try requireNoGenerationRollback(from: current)
                if let expectedHistoryGeneration, current.historyGeneration != expectedHistoryGeneration {
                    // The caller can refresh its display without retrying work
                    // from a session that began before reset.
                    cachedProfile = current
                    throw FluencyProfileDocumentStoreError.historyGenerationChanged
                }
                if let cleaned {
                    try Self.requireCurrent(current, matches: cleaned)
                }

                var candidate = current
                try mutation(&candidate)
                guard candidate.identifier == current.identifier else {
                    throw FluencyProfileDocumentStoreError.profileIdentifierChanged
                }
                guard candidate.historyGeneration == current.historyGeneration else {
                    throw FluencyProfileDocumentStoreError.historyGenerationChanged
                }
                if candidate != current {
                    try Self.writeAndVerify(candidate, at: coordinatedURL)
                }
                return candidate
            }
            cachedProfile = updated
            return updated
        }
    }

    public func reload() throws -> FluencyProfile {
        try performOperation {
            let reloaded = try currentAfterCloudConflictCleanup() ?? Self.read(at: profileURL)
            try requireNoGenerationRollback(from: reloaded)
            cachedProfile = reloaded
            return reloaded
        }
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
        try performOperation {
            let cleaned = try currentAfterCloudConflictCleanup()
            let (updated, outcome) = try Self.withCoordinatedReplacement(at: profileURL) { coordinatedURL in
                let current = try Self.decodeProfile(at: coordinatedURL)
                try requireNoGenerationRollback(from: current)
                if let cleaned {
                    try Self.requireCurrent(current, matches: cleaned)
                }
                var candidate = current
                let outcome = try candidate.resetStatistics(
                    expectedProfileIdentifier: expectedProfileIdentifier,
                    isPracticeSessionActive: isPracticeSessionActive,
                    readiness: .verified(maximumHistoryGeneration: current.historyGeneration),
                    at: date
                )
                if outcome != .unchanged {
                    try Self.writeAndVerify(candidate, at: coordinatedURL)
                }
                return (candidate, outcome)
            }
            cachedProfile = updated
            return outcome
        }
    }

    private func performOperation<T>(_ operation: () throws -> T) throws -> T {
        try lock.withLock {
            guard !isOperating else {
                throw FluencyProfileDocumentStoreError.reentrantOperation
            }
            isOperating = true
            defer { isOperating = false }
            return try operation()
        }
    }

    private func requireNoGenerationRollback(from current: FluencyProfile) throws {
        if current.identifier == cachedProfile.identifier,
           current.historyGeneration < cachedProfile.historyGeneration {
            throw FluencyProfileDocumentStoreError.historyGenerationChanged
        }
    }

    private func currentAfterCloudConflictCleanup() throws -> FluencyProfile? {
        guard placement == .iCloud else { return nil }
        let current = try Self.read(at: profileURL)
        try requireNoGenerationRollback(from: current)
        try conflictVersionResolver.resolveNoncurrentVersions(at: profileURL, expectedCurrentProfile: current)
        // The cleanup has its own coordinated write claim. The caller must
        // recheck this snapshot when acquiring the separate replacement claim.
        return current
    }

    private static func chooseWinner(
        local: FluencyProfile?,
        cloud: FluencyProfile?,
        createProfile: () throws -> FluencyProfile
    ) throws -> FluencyProfile {
        switch (local, cloud) {
        case let (local?, cloud?):
            if local.identifier == cloud.identifier,
               local.historyGeneration != cloud.historyGeneration {
                return local.historyGeneration > cloud.historyGeneration ? local : cloud
            }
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
        let current = try read(at: url)
        try conflictVersionResolver?.resolveNoncurrentVersions(
            at: url,
            expectedCurrentProfile: current
        )
        return current
    }

    private static func read(at url: URL) throws -> FluencyProfile {
        var coordinationError: NSError?
        var result: Result<FluencyProfile, Error>?
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(readingItemAt: url, options: [], error: &coordinationError) { coordinatedURL in
            result = Result { try decodeProfile(at: coordinatedURL) }
        }
        return try finishCoordination(result, error: coordinationError)
    }

    /// Direct access to a URL already held by a file coordination claim.
    private static func decodeProfile(at url: URL) throws -> FluencyProfile {
        do {
            let profile = try JSONDecoder().decode(FluencyProfile.self, from: Data(contentsOf: url))
            try profile.validate()
            return profile
        } catch {
            throw FluencyProfileDocumentStoreError.invalidProfile(error.localizedDescription)
        }
    }

    private static func replaceProfile(
        _ replacement: FluencyProfile,
        at url: URL,
        expected: FluencyProfile?,
        fileManager: FileManager
    ) throws {
        if expected == nil {
            try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        }
        try withCoordinatedReplacement(at: url) { coordinatedURL in
            let current = fileManager.fileExists(atPath: coordinatedURL.path)
                ? try decodeProfile(at: coordinatedURL)
                : nil
            try requireCurrent(current, matches: expected)
            if replacement != current {
                try writeAndVerify(replacement, at: coordinatedURL)
            }
        }
    }

    private static func requireCurrent(_ current: FluencyProfile?, matches expected: FluencyProfile?) throws {
        if let current, let expected, current.identifier != expected.identifier {
            throw FluencyProfileDocumentStoreError.profileIdentifierChanged
        }
        guard current == expected else {
            throw FluencyProfileDocumentStoreError.currentProfileChanged
        }
    }

    /// Check, write, and verify within the same claim; another coordinated
    /// writer must not be able to change the document between those steps.
    private static func writeAndVerify(_ profile: FluencyProfile, at coordinatedURL: URL) throws {
        try profile.validate()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(profile)
        try data.write(to: coordinatedURL, options: .atomic)
        guard try decodeProfile(at: coordinatedURL) == profile else {
            throw FluencyProfileDocumentStoreError.writeVerificationFailed
        }
    }

    private static func withCoordinatedReplacement<T>(
        at url: URL,
        _ operation: (URL) throws -> T
    ) throws -> T {
        var coordinationError: NSError?
        var result: Result<T, Error>?
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(
            writingItemAt: url,
            options: .forReplacing,
            error: &coordinationError
        ) { coordinatedURL in
            result = Result { try operation(coordinatedURL) }
        }
        return try finishCoordination(result, error: coordinationError)
    }

    private static func finishCoordination<T>(_ result: Result<T, Error>?, error coordinationError: NSError?) throws -> T {
        if let coordinationError {
            throw FluencyProfileDocumentStoreError.fileCoordinationFailed(
                coordinationError.localizedDescription
            )
        }
        guard let result else {
            throw FluencyProfileDocumentStoreError.fileCoordinationFailed("No coordinated accessor ran.")
        }
        return try result.get()
    }

    private static func coordinatedDelete(
        at url: URL,
        expected: FluencyProfile,
        fileManager: FileManager
    ) throws {
        var coordinationError: NSError?
        var result: Result<Void, Error>?
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(
            writingItemAt: url,
            options: .forDeleting,
            error: &coordinationError
        ) { coordinatedURL in
            result = Result {
                guard fileManager.fileExists(atPath: coordinatedURL.path) else { return }
                try requireCurrent(decodeProfile(at: coordinatedURL), matches: expected)
                try fileManager.removeItem(at: coordinatedURL)
            }
        }
        try finishCoordination(result, error: coordinationError)
    }
}
