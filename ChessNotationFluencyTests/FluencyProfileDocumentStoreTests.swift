import Foundation
import XCTest
@testable import ChessNotationFluencyCore

final class FluencyProfileDocumentStoreTests: XCTestCase {
    func testDisabledICloudCreatesAndReopensOneLocalProfile() throws {
        let directories = try makeDirectories()
        let original = try profile(id: "10000000-0000-0000-0000-000000000000", historyTime: 10)

        let created = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .disabled,
            createProfile: { original }
        )
        let reopened = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .disabled,
            createProfile: { XCTFail("Existing local profile should be reused"); return original }
        )

        XCTAssertEqual(created.placement, .local)
        XCTAssertEqual(reopened.profile, original)
        XCTAssertEqual(reopened.profileURL.lastPathComponent, FluencyProfileDocumentStore.profileFileName)
    }

    func testAvailableICloudCreatesOnlyPrivateCloudCopy() throws {
        let directories = try makeDirectories()
        let original = try profile(id: "20000000-0000-0000-0000-000000000000", historyTime: 20)

        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .available(directory: directories.cloud),
            createProfile: { original }
        )

        XCTAssertEqual(store.placement, .iCloud)
        XCTAssertEqual(store.profile, original)
        XCTAssertTrue(FileManager.default.fileExists(atPath: store.profileURL.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: localProfileURL(in: directories).path))
    }

    func testExistingLocalProfilePromotesAndIsDeletedOnlyAfterVerifiedCloudWrite() throws {
        let directories = try makeDirectories()
        let original = try profile(id: "30000000-0000-0000-0000-000000000000", historyTime: 30)
        try write(original, to: localProfileURL(in: directories))

        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .available(directory: directories.cloud),
            createProfile: { XCTFail("Promotion should reuse local profile"); return original }
        )

        XCTAssertEqual(store.profile, original)
        XCTAssertEqual(try decode(store.profileURL), original)
        XCTAssertFalse(FileManager.default.fileExists(atPath: localProfileURL(in: directories).path))
    }

    func testNewestHistoryWinsWhenIndependentProfilesExist() throws {
        let directories = try makeDirectories()
        let olderCloud = try profile(id: "40000000-0000-0000-0000-000000000000", historyTime: 40)
        let newerLocal = try profile(id: "50000000-0000-0000-0000-000000000000", historyTime: 50)
        try write(olderCloud, to: cloudProfileURL(in: directories))
        try write(newerLocal, to: localProfileURL(in: directories))

        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .available(directory: directories.cloud),
            createProfile: { newerLocal }
        )

        XCTAssertEqual(store.profile, newerLocal)
        XCTAssertEqual(try decode(cloudProfileURL(in: directories)), newerLocal)
        XCTAssertFalse(FileManager.default.fileExists(atPath: localProfileURL(in: directories).path))
    }

    func testExactHistoryTimestampTieUsesStableUUIDOrder() throws {
        let directories = try makeDirectories()
        let expectedLocal = try profile(id: "10000000-0000-0000-0000-000000000000", historyTime: 60)
        let cloud = try profile(id: "F0000000-0000-0000-0000-000000000000", historyTime: 60)
        try write(expectedLocal, to: localProfileURL(in: directories))
        try write(cloud, to: cloudProfileURL(in: directories))

        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .available(directory: directories.cloud),
            createProfile: { expectedLocal }
        )

        XCTAssertEqual(store.profile.identifier, expectedLocal.identifier)
    }

    func testTemporaryCloudFailureNeverCreatesAReplacementProfile() throws {
        let directories = try makeDirectories()
        let candidate = try profile(id: "60000000-0000-0000-0000-000000000000", historyTime: 70)

        XCTAssertThrowsError(
            try FluencyProfileDocumentStore.open(
                localDirectory: directories.local,
                cloudAvailability: .temporarilyUnavailable,
                createProfile: { candidate }
            )
        ) {
            XCTAssertEqual(
                $0 as? FluencyProfileDocumentStoreError,
                .cloudTemporarilyUnavailable
            )
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: localProfileURL(in: directories).path))
    }

    func testExistingLegitimateLocalFallbackRemainsUsableDuringCloudFailure() throws {
        let directories = try makeDirectories()
        let local = try profile(id: "70000000-0000-0000-0000-000000000000", historyTime: 80)
        try write(local, to: localProfileURL(in: directories))

        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .temporarilyUnavailable,
            createProfile: { local }
        )

        XCTAssertEqual(store.placement, .local)
        XCTAssertEqual(store.profile, local)
    }

    func testSigningOutCarriesDownloadedICloudHistoryIntoLocalStorage() throws {
        let directories = try makeDirectories()
        let downloaded = try profile(id: "71000000-0000-0000-0000-000000000000", historyTime: 85)

        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .disabled,
            continuityProfile: downloaded,
            createProfile: {
                XCTFail("The downloaded profile should prevent a replacement")
                return downloaded
            }
        )

        XCTAssertEqual(store.placement, .local)
        XCTAssertEqual(store.profile, downloaded)
        XCTAssertEqual(try decode(localProfileURL(in: directories)), downloaded)
        XCTAssertFalse(store.wasCreated)
    }

    func testSaveRoundTripsBeforePublishingCandidate() throws {
        let directories = try makeDirectories()
        let original = try profile(id: "80000000-0000-0000-0000-000000000000", historyTime: 90)
        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .disabled,
            createProfile: { original }
        )
        var candidate = original
        let configuration = TrainingSessionConfiguration(
            mode: .sanToBoard,
            perspective: .black,
            answerMethod: .typed,
            phase: .endgame,
            length: .rounds(.five)
        )
        candidate.updateRememberedPracticeConfiguration(configuration, at: Date(timeIntervalSince1970: 100))

        try store.save(candidate)

        XCTAssertEqual(store.profile, candidate)
        XCTAssertEqual(try store.reload(), candidate)
        XCTAssertEqual(store.profile.historyModifiedAt, original.historyModifiedAt)
    }

    func testPreferenceUpdatePreservesExerciseAddedByAnotherStoreAtTheSameTimestamp() throws {
        let directories = try makeDirectories()
        let id = "80100000-0000-0000-0000-000000000000"
        let date = Date(timeIntervalSince1970: 100)
        let completed = try profileWithHistory(id: id, historyTime: 100, generation: 0)
        let exercise = try XCTUnwrap(completed.exerciseRecords.first)
        var original = try profile(id: id, historyTime: 100)
        original.updateRememberedPracticeConfiguration(original.rememberedPracticeConfiguration, at: date)
        let first = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local, cloudAvailability: .disabled, createProfile: { original }
        )
        let second = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local, cloudAvailability: .disabled, createProfile: { original }
        )
        try second.update(expectedHistoryGeneration: 0) { try $0.recordExercise(exercise, at: date) }
        XCTAssertEqual(first.profile.modifiedAt, second.profile.modifiedAt)
        XCTAssertEqual(first.profile.historyModifiedAt, second.profile.historyModifiedAt)

        var stale = first.profile
        stale.updateRememberedPracticeConfiguration(completed.rememberedPracticeConfiguration, at: date)
        XCTAssertThrowsError(try first.save(stale)) {
            XCTAssertEqual($0 as? FluencyProfileDocumentStoreError, .currentProfileChanged)
        }
        let updated = try first.update {
            $0.updateRememberedPracticeConfiguration(completed.rememberedPracticeConfiguration, at: date)
        }

        XCTAssertEqual(updated.exerciseRecords, [exercise])
        XCTAssertEqual(updated.rememberedPracticeConfiguration, completed.rememberedPracticeConfiguration)
        XCTAssertEqual(first.profile, updated)
        XCTAssertEqual(try second.reload(), updated)
    }

    func testOldSessionAndWholeProfileCannotOverwriteAnotherStoresReset() throws {
        let directories = try makeDirectories()
        let id = "80200000-0000-0000-0000-000000000000"
        let original = try profileWithHistory(id: id, historyTime: 100, generation: 4)
        let first = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local, cloudAvailability: .disabled, createProfile: { original }
        )
        let second = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local, cloudAvailability: .disabled, createProfile: { original }
        )
        XCTAssertEqual(
            try second.resetStatistics(expectedProfileIdentifier: original.identifier, isPracticeSessionActive: false),
            .reset(newHistoryGeneration: 5)
        )

        let preferences = try profile(id: id, historyTime: 100).rememberedPracticeConfiguration
        var stale = first.profile
        stale.updateRememberedPracticeConfiguration(preferences)
        XCTAssertThrowsError(try first.save(stale)) {
            XCTAssertEqual($0 as? FluencyProfileDocumentStoreError, .currentProfileChanged)
        }
        XCTAssertThrowsError(try first.update(expectedHistoryGeneration: 4) { _ in
            XCTFail("A mutation from the pre-reset practice session must not run")
        }) {
            XCTAssertEqual($0 as? FluencyProfileDocumentStoreError, .historyGenerationChanged)
        }
        XCTAssertEqual(first.profile, second.profile, "The latest valid snapshot is available after the rejection")
        XCTAssertEqual(try decode(second.profileURL), second.profile)

        let updated = try first.update { $0.updateRememberedPracticeConfiguration(preferences) }
        XCTAssertEqual(updated.historyGeneration, 5)
        XCTAssertTrue(updated.exerciseRecords.isEmpty)
        XCTAssertEqual(updated.rememberedPracticeConfiguration, preferences)
    }

    func testSaveDoesNotRecreateAnUnexpectedlyMissingProfile() throws {
        let directories = try makeDirectories()
        let original = try profile(id: "80300000-0000-0000-0000-000000000000", historyTime: 100)
        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local, cloudAvailability: .disabled, createProfile: { original }
        )
        try FileManager.default.removeItem(at: store.profileURL)

        XCTAssertThrowsError(try store.save(original))
        XCTAssertFalse(FileManager.default.fileExists(atPath: store.profileURL.path))
        XCTAssertEqual(store.profile, original)
    }

    func testReloadAdoptsAnExternallyReplacedCurrentICloudProfile() throws {
        let directories = try makeDirectories()
        let original = try profile(id: "80500000-0000-0000-0000-000000000000", historyTime: 92)
        try write(original, to: cloudProfileURL(in: directories))
        let conflicts = FakeConflictVersionResolver(obsoleteVersionCount: 0)
        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .available(directory: directories.cloud),
            conflictVersionResolver: conflicts,
            createProfile: { XCTFail("The existing iCloud profile should be reused"); return original }
        )

        var deliveredByICloud = original
        deliveredByICloud.updateRememberedPracticeConfiguration(
            TrainingSessionConfiguration(
                mode: .sanToBoard,
                perspective: .black,
                answerMethod: .typed,
                phase: .middlegame,
                length: .rounds(.ten)
            ),
            at: Date(timeIntervalSince1970: 110)
        )
        try write(deliveredByICloud, to: store.profileURL)

        XCTAssertEqual(try store.reload(), deliveredByICloud)
        XCTAssertEqual(store.profile, deliveredByICloud)
        XCTAssertEqual(conflicts.expectedCurrentProfiles.last, deliveredByICloud)
    }

    func testFailedSaveDoesNotPublishCandidateInMemory() throws {
        let directories = try makeDirectories()
        let original = try profile(id: "81000000-0000-0000-0000-000000000000", historyTime: 95)
        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .disabled,
            createProfile: { original }
        )
        var candidate = original
        candidate.updateRememberedPracticeConfiguration(
            TrainingSessionConfiguration(
                mode: .boardToSAN,
                perspective: .black,
                answerMethod: .multipleChoice,
                phase: .middlegame,
                length: .rounds(.five)
            ),
            at: Date(timeIntervalSince1970: 110)
        )

        try FileManager.default.removeItem(at: store.profileURL)
        try FileManager.default.createDirectory(at: store.profileURL, withIntermediateDirectories: false)

        XCTAssertThrowsError(try store.save(candidate))
        XCTAssertEqual(store.profile, original)
    }

    func testCorruptCloudCopyDoesNotDeleteValidLocalCopy() throws {
        let directories = try makeDirectories()
        let local = try profile(id: "90000000-0000-0000-0000-000000000000", historyTime: 100)
        try write(local, to: localProfileURL(in: directories))
        try FileManager.default.createDirectory(at: directories.cloud, withIntermediateDirectories: true)
        try Data("not-json".utf8).write(to: cloudProfileURL(in: directories), options: .atomic)

        XCTAssertThrowsError(
            try FluencyProfileDocumentStore.open(
                localDirectory: directories.local,
                cloudAvailability: .available(directory: directories.cloud),
                createProfile: { local }
            )
        )
        XCTAssertEqual(try decode(localProfileURL(in: directories)), local)
    }

    func testValidCurrentCloudProfileIsKeptAndObsoleteConflictVersionsAreRemoved() throws {
        let directories = try makeDirectories()
        let current = try profile(id: "A0000000-0000-0000-0000-000000000000", historyTime: 120)
        let conflicts = FakeConflictVersionResolver(obsoleteVersionCount: 2)
        try write(current, to: cloudProfileURL(in: directories))

        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .available(directory: directories.cloud),
            conflictVersionResolver: conflicts,
            createProfile: { XCTFail("The current cloud profile should be kept"); return current }
        )

        XCTAssertEqual(store.profile, current)
        XCTAssertEqual(try decode(cloudProfileURL(in: directories)), current)
        XCTAssertEqual(conflicts.obsoleteVersionCount, 0)
        XCTAssertGreaterThanOrEqual(conflicts.resolvedURLs.count, 1)
        XCTAssertEqual(conflicts.expectedCurrentProfiles.first, current)
    }

    func testInvalidCurrentCloudProfilePreservesEveryConflictVersion() throws {
        let directories = try makeDirectories()
        let fallback = try profile(id: "A1000000-0000-0000-0000-000000000000", historyTime: 121)
        let conflicts = FakeConflictVersionResolver(obsoleteVersionCount: 2)
        try FileManager.default.createDirectory(at: directories.cloud, withIntermediateDirectories: true)
        try Data("not-json".utf8).write(to: cloudProfileURL(in: directories), options: .atomic)

        XCTAssertThrowsError(
            try FluencyProfileDocumentStore.open(
                localDirectory: directories.local,
                cloudAvailability: .available(directory: directories.cloud),
                conflictVersionResolver: conflicts,
                createProfile: { fallback }
            )
        )
        XCTAssertTrue(conflicts.resolvedURLs.isEmpty)
        XCTAssertEqual(conflicts.obsoleteVersionCount, 2)
        XCTAssertEqual(try Data(contentsOf: cloudProfileURL(in: directories)), Data("not-json".utf8))
    }

    func testConflictCleanupFailureDoesNotReplaceValidCurrentProfile() throws {
        let directories = try makeDirectories()
        let current = try profile(id: "A2000000-0000-0000-0000-000000000000", historyTime: 122)
        let conflicts = FakeConflictVersionResolver(obsoleteVersionCount: 2, failureCall: 1)
        try write(current, to: cloudProfileURL(in: directories))

        XCTAssertThrowsError(
            try FluencyProfileDocumentStore.open(
                localDirectory: directories.local,
                cloudAvailability: .available(directory: directories.cloud),
                conflictVersionResolver: conflicts,
                createProfile: { current }
            )
        )
        XCTAssertEqual(try decode(cloudProfileURL(in: directories)), current)
        XCTAssertEqual(conflicts.obsoleteVersionCount, 2)
    }

    func testResetStatisticsUsesCurrentProfileAndPreservesIdentityAndPracticeChoices() throws {
        let directories = try makeDirectories()
        let original = try profileWithHistory(
            id: "A3000000-0000-0000-0000-000000000000",
            historyTime: 123,
            generation: 7
        )
        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .disabled,
            createProfile: { original }
        )

        let outcome = try store.resetStatistics(
            expectedProfileIdentifier: original.identifier,
            isPracticeSessionActive: false,
            at: Date(timeIntervalSince1970: 130)
        )

        XCTAssertEqual(outcome, .reset(newHistoryGeneration: 8))
        XCTAssertEqual(store.profile.identifier, original.identifier)
        XCTAssertEqual(
            store.profile.rememberedPracticeConfiguration,
            original.rememberedPracticeConfiguration
        )
        XCTAssertEqual(store.profile.historyGeneration, 8)
        XCTAssertTrue(store.profile.exerciseRecords.isEmpty)
        XCTAssertTrue(store.profile.recentSessions.isEmpty)
        XCTAssertEqual(try decode(store.profileURL), store.profile)
    }

    func testResetStatisticsRefusesActivePracticeWithoutChangingHistory() throws {
        let directories = try makeDirectories()
        let original = try profileWithHistory(
            id: "A4000000-0000-0000-0000-000000000000",
            historyTime: 124,
            generation: 3
        )
        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .disabled,
            createProfile: { original }
        )

        XCTAssertThrowsError(
            try store.resetStatistics(
                expectedProfileIdentifier: original.identifier,
                isPracticeSessionActive: true
            )
        ) {
            XCTAssertEqual($0 as? FluencyProfileMutationError, .practiceSessionActive)
        }
        XCTAssertEqual(store.profile, original)
        XCTAssertEqual(try decode(store.profileURL), original)
    }

    func testResetStatisticsLeavesCurrentHistoryUntouchedWhenConflictCleanupFails() throws {
        let directories = try makeDirectories()
        let original = try profileWithHistory(
            id: "A5000000-0000-0000-0000-000000000000",
            historyTime: 125,
            generation: 4
        )
        // Opening validates and cleans the current representation once. The
        // reset's required fresh read is the second cleanup attempt.
        let conflicts = FakeConflictVersionResolver(obsoleteVersionCount: 1, failureCall: 2)
        try write(original, to: cloudProfileURL(in: directories))
        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .available(directory: directories.cloud),
            conflictVersionResolver: conflicts,
            createProfile: { original }
        )

        // Simulate newly discovered iCloud conflict residue after open.
        conflicts.obsoleteVersionCount = 1
        XCTAssertThrowsError(
            try store.resetStatistics(
                expectedProfileIdentifier: original.identifier,
                isPracticeSessionActive: false
            )
        )
        XCTAssertEqual(store.profile, original)
        XCTAssertEqual(try decode(store.profileURL), original)
        XCTAssertEqual(conflicts.obsoleteVersionCount, 1)
    }

    func testUpdateDoesNotOverwriteAReplacementDeliveredDuringConflictCleanup() throws {
        let directories = try makeDirectories()
        let id = "A6000000-0000-0000-0000-000000000000"
        let original = try profile(id: id, historyTime: 100)
        let delivered = try profileWithHistory(id: id, historyTime: 105, generation: 0)
        try write(original, to: cloudProfileURL(in: directories))
        let conflicts = FakeConflictVersionResolver(obsoleteVersionCount: 0) { url, call in
            if call == 2 { try self.write(delivered, to: url) }
        }
        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local, cloudAvailability: .available(directory: directories.cloud),
            conflictVersionResolver: conflicts, createProfile: { original }
        )

        XCTAssertThrowsError(try store.update { _ in
            XCTFail("Do not run the mutation against a cloud snapshot that has not passed cleanup")
        }) {
            XCTAssertEqual($0 as? FluencyProfileDocumentStoreError, .currentProfileChanged)
        }
        XCTAssertEqual(store.profile, original)
        XCTAssertEqual(try decode(store.profileURL), delivered)
        XCTAssertEqual(try store.update { _ in }, delivered, "Retry must pick up the fresh snapshot")
    }

    func testResetDoesNotDiscardAReplacementDeliveredDuringConflictCleanup() throws {
        let directories = try makeDirectories()
        let id = "A7000000-0000-0000-0000-000000000000"
        let original = try profileWithHistory(id: id, historyTime: 100, generation: 3)
        var delivered = original
        delivered.updateRememberedPracticeConfiguration(try profile(id: id, historyTime: 100).rememberedPracticeConfiguration)
        try write(original, to: cloudProfileURL(in: directories))
        let conflicts = FakeConflictVersionResolver(obsoleteVersionCount: 0) { url, call in
            if call == 2 { try self.write(delivered, to: url) }
        }
        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local, cloudAvailability: .available(directory: directories.cloud),
            conflictVersionResolver: conflicts, createProfile: { original }
        )

        XCTAssertThrowsError(try store.resetStatistics(
            expectedProfileIdentifier: original.identifier, isPracticeSessionActive: false
        )) {
            XCTAssertEqual($0 as? FluencyProfileDocumentStoreError, .currentProfileChanged)
        }
        XCTAssertEqual(store.profile, original)
        XCTAssertEqual(try decode(store.profileURL), delivered)
        XCTAssertEqual(try store.resetStatistics(
            expectedProfileIdentifier: original.identifier, isPracticeSessionActive: false
        ), .reset(newHistoryGeneration: 4))
        XCTAssertEqual(store.profile.rememberedPracticeConfiguration, delivered.rememberedPracticeConfiguration)
    }

    func testSameProfilePromotionPrefersNewerResetToMoreRecentTimestamp() throws {
        let directories = try makeDirectories()
        let id = "A8000000-0000-0000-0000-000000000000"
        let old = try profileWithHistory(id: id, historyTime: 130, generation: 2)
        var reset = try profileWithHistory(id: id, historyTime: 100, generation: 2)
        _ = try reset.resetStatistics(
            expectedProfileIdentifier: reset.identifier, isPracticeSessionActive: false,
            readiness: .verified(maximumHistoryGeneration: 2), at: Date(timeIntervalSince1970: 110)
        )
        try write(old, to: localProfileURL(in: directories))
        try write(reset, to: cloudProfileURL(in: directories))

        let store = try FluencyProfileDocumentStore.open(
            localDirectory: directories.local, cloudAvailability: .available(directory: directories.cloud),
            conflictVersionResolver: FakeConflictVersionResolver(obsoleteVersionCount: 0),
            createProfile: { old }
        )
        XCTAssertEqual(store.profile, reset)
        XCTAssertFalse(FileManager.default.fileExists(atPath: localProfileURL(in: directories).path))

        try write(old, to: store.profileURL)
        XCTAssertThrowsError(try store.reload()) {
            XCTAssertEqual($0 as? FluencyProfileDocumentStoreError, .historyGenerationChanged)
        }
        XCTAssertEqual(store.profile, reset, "Never publish a known previous reset generation")
    }

    private func profile(id: String, historyTime: TimeInterval) throws -> FluencyProfile {
        try FluencyProfile(
            identifier: try XCTUnwrap(UUID(uuidString: id)),
            displayName: "Fluency Profile",
            createdAt: Date(timeIntervalSince1970: 1),
            historyModifiedAt: Date(timeIntervalSince1970: historyTime),
            rememberedPracticeConfiguration: TrainingSessionConfiguration(
                mode: .mixed,
                perspective: .white,
                answerMethod: .typed,
                phase: .any,
                length: .rounds(.three)
            )
        )
    }

    private func profileWithHistory(
        id: String,
        historyTime: TimeInterval,
        generation: UInt64
    ) throws -> FluencyProfile {
        var result = try FluencyProfile(
            identifier: try XCTUnwrap(UUID(uuidString: id)),
            displayName: "Fluency Profile",
            createdAt: Date(timeIntervalSince1970: 1),
            historyModifiedAt: Date(timeIntervalSince1970: historyTime),
            historyGeneration: generation,
            rememberedPracticeConfiguration: TrainingSessionConfiguration(
                mode: .mixed,
                perspective: .black,
                answerMethod: .multipleChoice,
                phase: .opening,
                length: .rounds(.five)
            )
        )
        let sessionID = try XCTUnwrap(UUID(uuidString: "B0000000-0000-0000-0000-000000000000"))
        try result.recordExercise(
            FluencyExerciseRecord(
                id: FluencyExerciseRecord.identifier(sessionID: sessionID, exerciseID: "exercise-1"),
                sessionIdentifier: sessionID,
                completedAt: Date(timeIntervalSince1970: historyTime),
                gameIdentifier: "game-1",
                checkpointIdentifier: "opening",
                sourcePly: 1,
                sessionMode: .mixed,
                sessionLength: .rounds(.five),
                selectedPhase: .opening,
                perspective: .black,
                direction: .boardToSAN,
                answerMethod: .multipleChoice,
                canonicalAnswer: "e4",
                firstSubmittedAnswer: FluencySubmittedAnswer(kind: .san, value: "e4"),
                resolution: .answeredCorrectly,
                firstAttemptWasCorrect: true,
                attemptCount: 1,
                responseTimeSeconds: 2,
                featureTags: [.quiet],
                errorCategories: []
            ),
            at: Date(timeIntervalSince1970: historyTime)
        )
        return result
    }

    private func makeDirectories() throws -> (root: URL, local: URL, cloud: URL) {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("FluencyProfileDocumentStoreTests-\(UUID().uuidString)", isDirectory: true)
        let directories = (
            root: root,
            local: root.appendingPathComponent("Local", isDirectory: true),
            cloud: root.appendingPathComponent("Cloud/Data", isDirectory: true)
        )
        addTeardownBlock {
            try? FileManager.default.removeItem(at: root)
        }
        return directories
    }

    private func localProfileURL(
        in directories: (root: URL, local: URL, cloud: URL)
    ) -> URL {
        directories.local.appendingPathComponent(FluencyProfileDocumentStore.profileFileName)
    }

    private func cloudProfileURL(
        in directories: (root: URL, local: URL, cloud: URL)
    ) -> URL {
        directories.cloud.appendingPathComponent(FluencyProfileDocumentStore.profileFileName)
    }

    private func write(_ profile: FluencyProfile, to url: URL) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try JSONEncoder().encode(profile).write(to: url, options: .atomic)
    }

    private func decode(_ url: URL) throws -> FluencyProfile {
        try JSONDecoder().decode(FluencyProfile.self, from: Data(contentsOf: url))
    }
}

private final class FakeConflictVersionResolver:
    FluencyProfileConflictVersionResolving,
    @unchecked Sendable
{
    var obsoleteVersionCount: Int
    private let failureCall: Int?
    private let onResolve: ((URL, Int) throws -> Void)?
    private(set) var resolvedURLs: [URL] = []
    private(set) var expectedCurrentProfiles: [FluencyProfile] = []

    init(obsoleteVersionCount: Int, failureCall: Int? = nil, onResolve: ((URL, Int) throws -> Void)? = nil) {
        self.obsoleteVersionCount = obsoleteVersionCount
        self.failureCall = failureCall
        self.onResolve = onResolve
    }

    func resolveNoncurrentVersions(
        at profileURL: URL,
        expectedCurrentProfile: FluencyProfile
    ) throws -> Int {
        resolvedURLs.append(profileURL)
        expectedCurrentProfiles.append(expectedCurrentProfile)
        if resolvedURLs.count == failureCall {
            throw FluencyProfileDocumentStoreError.conflictCleanupFailed("Synthetic failure")
        }
        try onResolve?(profileURL, resolvedURLs.count)
        let resolved = obsoleteVersionCount
        obsoleteVersionCount = 0
        return resolved
    }
}
