import ChessNotationFluencyCore
import Foundation

enum FluencyProfileRuntimeError: Error {
    case applicationSupportUnavailable
}

struct FluencyProfileRuntimeEnvironment: Sendable {
    nonisolated static let ubiquityContainerIdentifier = "iCloud.com.trickfest.ChessNotationFluency"

    let localDirectory: URL
    let cloudAvailability: FluencyProfileCloudAvailability

    nonisolated static func resolve(
        functionalTest: Bool,
        arguments: [String] = ProcessInfo.processInfo.arguments
    ) async throws -> FluencyProfileRuntimeEnvironment {
        if functionalTest {
            let profileIdentity = argumentValue(
                named: "-functionalProfileIdentity",
                in: arguments
            ) ?? "Default"
            let directory = FileManager.default.temporaryDirectory
                .appendingPathComponent(
                    "ChessNotationFluency-FunctionalProfile-\(profileIdentity)",
                    isDirectory: true
                )
            if !arguments.contains("-functionalPreserveProfile"),
               FileManager.default.fileExists(atPath: directory.path) {
                try FileManager.default.removeItem(at: directory)
            }
            return FluencyProfileRuntimeEnvironment(
                localDirectory: directory,
                cloudAvailability: .disabled
            )
        }

        guard let applicationSupport = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else {
            throw FluencyProfileRuntimeError.applicationSupportUnavailable
        }
        let localDirectory = applicationSupport
            .appendingPathComponent("ChessNotationFluency", isDirectory: true)
            .appendingPathComponent("Profile", isDirectory: true)

        guard FileManager.default.ubiquityIdentityToken != nil else {
            return FluencyProfileRuntimeEnvironment(
                localDirectory: localDirectory,
                cloudAvailability: .disabled
            )
        }
        guard let container = FileManager.default.url(
            forUbiquityContainerIdentifier: ubiquityContainerIdentifier
        ) else {
            return FluencyProfileRuntimeEnvironment(
                localDirectory: localDirectory,
                cloudAvailability: .temporarilyUnavailable
            )
        }

        let privateDataDirectory = container.appendingPathComponent("Data", isDirectory: true)
        let profileURL = privateDataDirectory.appendingPathComponent(
            FluencyProfileDocumentStore.profileFileName,
            isDirectory: false
        )
        if !FileManager.default.fileExists(atPath: profileURL.path) {
            guard await UbiquitousProfileDiscovery.performInitialGathering() else {
                return FluencyProfileRuntimeEnvironment(
                    localDirectory: localDirectory,
                    cloudAvailability: .temporarilyUnavailable
                )
            }
        }
        return FluencyProfileRuntimeEnvironment(
            localDirectory: localDirectory,
            cloudAvailability: .available(directory: privateDataDirectory)
        )
    }

    nonisolated private static func argumentValue(
        named name: String,
        in arguments: [String]
    ) -> String? {
        guard let index = arguments.firstIndex(of: name),
              arguments.indices.contains(index + 1)
        else { return nil }
        return arguments[index + 1]
    }
}

/// Waits for iCloud metadata to finish its initial pass before a missing fixed
/// filename is treated as genuinely absent. This avoids turning a slow iCloud
/// startup into an independently created profile.
@MainActor
private final class UbiquitousProfileDiscovery: NSObject {
    private let query = NSMetadataQuery()
    private var continuation: CheckedContinuation<Bool, Never>?
    private var timeoutTask: Task<Void, Never>?

    static func performInitialGathering() async -> Bool {
        await UbiquitousProfileDiscovery().waitForInitialGathering()
    }

    func waitForInitialGathering() async -> Bool {
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(didFinishGathering),
                name: .NSMetadataQueryDidFinishGathering,
                object: query
            )
            query.searchScopes = [NSMetadataQueryUbiquitousDataScope]
            query.predicate = NSPredicate(
                format: "%K == %@",
                NSMetadataItemFSNameKey,
                FluencyProfileDocumentStore.profileFileName
            )
            guard query.start() else {
                finish(false)
                return
            }
            timeoutTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(8))
                self?.finish(false)
            }
        }
    }

    @objc private func didFinishGathering() {
        finish(true)
    }

    private func finish(_ succeeded: Bool) {
        guard let continuation else { return }
        self.continuation = nil
        timeoutTask?.cancel()
        timeoutTask = nil
        query.stop()
        NotificationCenter.default.removeObserver(self)
        continuation.resume(returning: succeeded)
    }
}
