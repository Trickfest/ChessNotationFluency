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
}

/// A coordinated, atomic store for the app's one hidden profile document.
///
/// The document always has a fixed app-private name. When iCloud is available,
/// a device-local profile is promoted automatically. If both locations contain
/// independently created histories, the most recent history timestamp wins;
/// an exact tie is resolved deterministically by profile UUID.
public final class FluencyProfileDocumentStore: @unchecked Sendable {
    public static let profileFileName = "FluencyProfile.json"

    public private(set) var profile: FluencyProfile
    public private(set) var placement: FluencyProfileStoragePlacement
    public private(set) var profileURL: URL
    public let wasCreated: Bool
    public let isAwaitingICloud: Bool

    private let fileManager: FileManager

    private init(
        profile: FluencyProfile,
        placement: FluencyProfileStoragePlacement,
        profileURL: URL,
        wasCreated: Bool,
        isAwaitingICloud: Bool,
        fileManager: FileManager
    ) {
        self.profile = profile
        self.placement = placement
        self.profileURL = profileURL
        self.wasCreated = wasCreated
        self.isAwaitingICloud = isAwaitingICloud
        self.fileManager = fileManager
    }

    public static func open(
        localDirectory: URL,
        cloudAvailability: FluencyProfileCloudAvailability,
        continuityProfile: FluencyProfile? = nil,
        fileManager: FileManager = .default,
        createProfile: () throws -> FluencyProfile
    ) throws -> FluencyProfileDocumentStore {
        let localURL = localDirectory.appendingPathComponent(profileFileName, isDirectory: false)
        let localProfile = try readIfPresent(at: localURL, fileManager: fileManager)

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
            try writeAndVerify(profile, to: localURL, fileManager: fileManager)
            return FluencyProfileDocumentStore(
                profile: profile,
                placement: .local,
                profileURL: localURL,
                wasCreated: localProfile == nil && continuityProfile == nil,
                isAwaitingICloud: false,
                fileManager: fileManager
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
                fileManager: fileManager
            )

        case let .available(cloudDirectory):
            let cloudURL = cloudDirectory.appendingPathComponent(profileFileName, isDirectory: false)
            let cloudProfile = try readIfPresent(at: cloudURL, fileManager: fileManager)
            let winner = try chooseWinner(
                local: localProfile,
                cloud: cloudProfile,
                createProfile: createProfile
            )

            // Verification happens before the local source is removed. A
            // failed or partial promotion therefore leaves a usable copy.
            try writeAndVerify(winner, to: cloudURL, fileManager: fileManager)
            if fileManager.fileExists(atPath: localURL.path) {
                try coordinatedDelete(at: localURL, fileManager: fileManager)
            }
            return FluencyProfileDocumentStore(
                profile: winner,
                placement: .iCloud,
                profileURL: cloudURL,
                wasCreated: localProfile == nil && cloudProfile == nil,
                isAwaitingICloud: false,
                fileManager: fileManager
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
        try Self.writeAndVerify(candidate, to: profileURL, fileManager: fileManager)
        profile = candidate
    }

    public func reload() throws -> FluencyProfile {
        let reloaded = try Self.read(at: profileURL, fileManager: fileManager)
        profile = reloaded
        return reloaded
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
        fileManager: FileManager
    ) throws -> FluencyProfile? {
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        return try read(at: url, fileManager: fileManager)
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
