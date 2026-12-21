import ChessCore
import Foundation
import XCTest
@testable import ChessNotationFluencyCore

final class ImportedGameLibraryTests: XCTestCase {
    func testRecorderAnnotationsStayInTheCopyAndOutOfPracticeSAN() throws {
        let pgn = """
        [Event "Casual game"]
        [Site "Local"]
        [Result "1/2-1/2"]
        [ECO "C88"]

        1. e4 e5 2. Nf3 Nc6 3. Bb5 $5 a6 4. Ba4 Nf6 5. O-O Be7 6. Re1 b5 7. Bb3 d6 1/2-1/2
        """
        let importer = ImportedGameImporter()
        let first = try XCTUnwrap(importer.prepare(pgnText: pgn).games.first)
        let identical = try XCTUnwrap(importer.prepare(pgnText: first.normalizedPGN).games.first)
        let changed = try XCTUnwrap(importer.prepare(pgnText: pgn.replacingOccurrences(of: "$5", with: "$3")).games.first)
        XCTAssertEqual(first.id, identical.id)
        XCTAssertNotEqual(first.id, changed.id)
        let directories = try makeDirectories()
        let store = try ImportedGameDocumentStore.open(localDirectory: directories.local, cloudAvailability: .disabled)
        XCTAssertEqual(try store.save([first]).added.count, 1)
        XCTAssertEqual(try store.save([identical]).duplicateCount, 1)
        XCTAssertEqual(try store.save([changed]).added.count, 1)
        let original = try XCTUnwrap(store.reload().first { $0.id == first.id })
        let parsed = try PGNSerializer().game(from: original.normalizedPGN)
        XCTAssertEqual(parsed.tagValue(for: "ECO"), "C88")
        XCTAssertEqual(parsed.moveRecords[4].nags.map(\.rawValue), [5])
        XCTAssertEqual(parsed.result, .draw)
        let training = try original.catalogGame(gameNumber: 5_001).loadTrainingGame()
        XCTAssertEqual(training.plies[4].record.canonicalSAN, "Bb5")
    }

    func testImporterValidatesNormalizesAndKeepsPrivateDisplayMetadata() throws {
        let pgn = """
        [Event "Saturday Club"]
        [Site "https://lichess.org/private-example"]
        [Date "2026.08.23"]
        [Round "-"]
        [White "Alice"]
        [Black "Bob"]
        [WhiteElo "1720"]
        [BlackElo "1685"]
        [Result "*"]
        [Opening "Italian Game"]
        [TimeControl "600+5"]

        1. e4 e5 2. Nf3 Nc6 3. Bc4 Nf6 4. d3 Be7 5. O-O O-O
        6. Re1 d6 7. c3 Na5 8. Bb5 c6 9. Ba4 b5 10. Bc2 Qc7 *
        """

        let result = try ImportedGameImporter().prepare(
            pgnText: pgn,
            importedAt: Date(timeIntervalSince1970: 123)
        )
        let record = try XCTUnwrap(result.games.first)

        XCTAssertEqual(result.games.count, 1)
        XCTAssertEqual(record.white, "Alice")
        XCTAssertEqual(record.black, "Bob")
        XCTAssertEqual(record.opening, "Italian Game")
        XCTAssertEqual(record.whiteRating, "1720")
        XCTAssertEqual(record.importedAt, Date(timeIntervalSince1970: 123))
        XCTAssertTrue(record.id.hasPrefix("imported-"))
        XCTAssertTrue(record.normalizedPGN.contains("[White \"Alice\"]"))
        XCTAssertTrue(record.trainingPGN.contains("[White \"White\"]"))
        XCTAssertTrue(record.trainingPGN.contains("[Black \"Black\"]"))
        XCTAssertFalse(record.trainingPGN.contains("private-example"))
        XCTAssertEqual(Set(record.checkpoints.map(\.phase)), [.opening])

        let game = record.catalogGame(gameNumber: 5_001)
        XCTAssertTrue(game.isImported)
        XCTAssertEqual(game.displayTitle, "Alice – Bob · Italian Game")
        XCTAssertEqual(game.gameNumberLabel, "Imported game")
        XCTAssertNoThrow(try game.loadTrainingGame())
    }

    func testImporterHandlesMultipleGamesAndProducesStableDuplicateIdentifiers() throws {
        let combined = CoreTestSupport.openingPGN + "\n\n" + CoreTestSupport.openingPGN
        let result = try ImportedGameImporter().prepare(pgnText: combined)

        XCTAssertEqual(result.games.count, 2)
        XCTAssertEqual(result.games[0].id, result.games[1].id)
        XCTAssertEqual(result.games[0].normalizedPGN, result.games[1].normalizedPGN)
    }

    func testImporterDerivesOpeningMiddlegameAndEndgameCheckpoints() throws {
        let bundled = try XCTUnwrap(TrainingCatalog.bundled().games.first)
        let trainingGame = try bundled.loadTrainingGame()
        let moveText = trainingGame.plies.map { ply in
            ply.record.side == .white
                ? "\(ply.record.fullMoveNumber). \(ply.record.canonicalSAN)"
                : ply.record.canonicalSAN
        }.joined(separator: " ")
        let pgn = """
        [Event "Checkpoint comparison"]
        [White "White"]
        [Black "Black"]
        [Result "\(bundled.result)"]

        \(moveText) \(bundled.result)
        """

        let imported = try XCTUnwrap(
            ImportedGameImporter().prepare(pgnText: pgn).games.first
        )
        XCTAssertEqual(
            imported.checkpoints.map { ($0.phase, $0.perspective) }.map {
                "\($0.0.rawValue)-\($0.1.rawValue)"
            },
            [
                "opening-white", "opening-black",
                "middlegame-white", "middlegame-black",
                "endgame-white", "endgame-black",
            ]
        )
        XCTAssertEqual(imported.checkpoints.map(\.firstLearnerPly), [1, 2, 25, 26, 45, 46])
        XCTAssertTrue(imported.checkpoints.allSatisfy { !$0.supportedMoveCounts.isEmpty })
    }

    func testImporterRejectsEmptyIllegalAndNonstandardGames() throws {
        XCTAssertThrowsError(try ImportedGameImporter().prepare(pgnText: "  \n")) {
            XCTAssertEqual($0 as? ImportedGameValidationError, .emptyInput)
        }

        XCTAssertThrowsError(
            try ImportedGameImporter().prepare(pgnText: "[Result \"*\"]\n\n1. e5 *")
        )

        let nonstandard = """
        [SetUp "1"]
        [FEN "7k/8/8/8/8/8/4K3/R7 w - - 0 1"]
        [Result "*"]

        1. Kf3 *
        """
        XCTAssertThrowsError(try ImportedGameImporter().prepare(pgnText: nonstandard)) {
            XCTAssertEqual(
                $0 as? ImportedGameValidationError,
                .unsupportedInitialPosition(index: 1)
            )
        }

        let unsupportedVariant = """
        [Variant "Chess960"]
        [Result "*"]

        1. e4 e5 *
        """
        XCTAssertThrowsError(try ImportedGameImporter().prepare(pgnText: unsupportedVariant)) {
            XCTAssertEqual(
                $0 as? ImportedGameValidationError,
                .unsupportedVariant(index: 1, variant: "Chess960")
            )
        }
    }

    func testDocumentStorePersistsDeduplicatesReloadsAndDeletes() throws {
        let directories = try makeDirectories()
        let record = try XCTUnwrap(
            ImportedGameImporter().prepare(pgnText: CoreTestSupport.openingPGN).games.first
        )
        let store = try ImportedGameDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .disabled
        )

        let first = try store.save([record])
        XCTAssertEqual(first.added.map(\.id), [record.id])
        XCTAssertEqual(first.duplicateCount, 0)

        let duplicate = try store.save([record])
        XCTAssertTrue(duplicate.added.isEmpty)
        XCTAssertEqual(duplicate.duplicateCount, 1)
        XCTAssertEqual(try store.reload(), [record])

        try store.delete(identifier: record.id)
        XCTAssertTrue(store.records.isEmpty)
        XCTAssertTrue(try store.reload().isEmpty)
    }

    func testDocumentStorePromotesLocalGamesToCloudDirectory() throws {
        let directories = try makeDirectories()
        let record = try XCTUnwrap(
            ImportedGameImporter().prepare(pgnText: CoreTestSupport.openingPGN).games.first
        )
        let local = try ImportedGameDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .disabled
        )
        try local.save([record])

        let promoted = try ImportedGameDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .available(directory: directories.cloud)
        )

        XCTAssertEqual(promoted.placement, .iCloud)
        XCTAssertEqual(promoted.records, [record])
        XCTAssertFalse(
            FileManager.default.fileExists(
                atPath: directories.local
                    .appendingPathComponent(ImportedGameDocumentStore.directoryName)
                    .path
            )
        )
        XCTAssertTrue(
            FileManager.default.fileExists(
                atPath: directories.cloud
                    .appendingPathComponent(ImportedGameDocumentStore.directoryName)
                    .appendingPathComponent("\(record.id).json")
                    .path
            )
        )
    }

    func testPromotionTreatsTheSameNormalizedGameAsADuplicate() throws {
        let directories = try makeDirectories()
        let localRecord = try XCTUnwrap(
            ImportedGameImporter().prepare(
                pgnText: CoreTestSupport.openingPGN,
                importedAt: Date(timeIntervalSince1970: 1)
            ).games.first
        )
        let cloudRecord = try XCTUnwrap(
            ImportedGameImporter().prepare(
                pgnText: CoreTestSupport.openingPGN,
                importedAt: Date(timeIntervalSince1970: 2)
            ).games.first
        )
        let local = try ImportedGameDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .disabled
        )
        try local.save([localRecord])
        let cloud = try ImportedGameDocumentStore.open(
            localDirectory: directories.cloud,
            cloudAvailability: .disabled
        )
        try cloud.save([cloudRecord])

        let promoted = try ImportedGameDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .available(directory: directories.cloud)
        )

        XCTAssertEqual(promoted.records, [cloudRecord])
    }

    func testCloudSignOutCarriesDownloadedGamesIntoLocalStorage() throws {
        let directories = try makeDirectories()
        let record = try XCTUnwrap(
            ImportedGameImporter().prepare(pgnText: CoreTestSupport.openingPGN).games.first
        )

        let local = try ImportedGameDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .disabled,
            continuityRecords: [record]
        )

        XCTAssertEqual(local.records, [record])
        let reopened = try ImportedGameDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .disabled
        )
        XCTAssertEqual(reopened.records, [record])
    }

    func testCloudDeletionSuppressesAnOfflineDuplicateEvenWithAFutureClock() throws {
        let directories = try makeDirectories()
        let record = try makeRecord()
        let lateClockCopy = try makeRecord(importedAt: .distantFuture)
        let cloudOwnerLocal = directories.root.appendingPathComponent("Cloud Owner")
        let cloud = try ImportedGameDocumentStore.open(
            localDirectory: cloudOwnerLocal,
            cloudAvailability: .available(directory: directories.cloud)
        )
        try cloud.save([record])

        let offline = try ImportedGameDocumentStore.open(
            localDirectory: directories.local, cloudAvailability: .disabled
        )
        try offline.save([lateClockCopy])
        try cloud.delete(identifier: record.id)
        XCTAssertFalse(FileManager.default.fileExists(atPath: recordURL(record, in: directories.cloud).path))

        let promoted = try ImportedGameDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .available(directory: directories.cloud)
        )
        XCTAssertTrue(promoted.records.isEmpty)
        XCTAssertEqual(promoted.deletionMarkers.map(\.identifier), [record.id])
        XCTAssertFalse(FileManager.default.fileExists(atPath: recordURL(record, in: directories.local).path))
        let downloadedMarker = try JSONSerialization.jsonObject(
            with: Data(contentsOf: markerURL(record, in: directories.local))
        )
        let fields = try XCTUnwrap(downloadedMarker as? [String: Any])
        XCTAssertEqual(Set(fields.keys), ["identifier", "deletedThroughGeneration"])
    }

    func testOfflineDeletionRemovesStaleCloudGameAndLeavesOtherGamesAlone() throws {
        let directories = try makeDirectories()
        let record = try makeRecord()
        let unrelated = try makeRecord(
            pgn: CoreTestSupport.openingPGN.replacingOccurrences(of: "Core Test", with: "Other Club")
        )
        let cloud = try ImportedGameDocumentStore.open(
            localDirectory: directories.cloud, cloudAvailability: .disabled
        )
        try cloud.save([record, unrelated])
        let offline = try ImportedGameDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .temporarilyUnavailable,
            continuityRecords: [record, unrelated]
        )
        try offline.delete(identifier: record.id)

        let promoted = try ImportedGameDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .available(directory: directories.cloud)
        )
        XCTAssertEqual(promoted.records, [unrelated])
        XCTAssertEqual(promoted.deletionMarkers.map(\.identifier), [record.id])
        XCTAssertTrue(FileManager.default.fileExists(atPath: markerURL(record, in: directories.cloud).path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: recordURL(record, in: directories.cloud).path))
    }

    func testCloudDeletionSurvivesRestartAndContinuityInLocalFallback() throws {
        let directories = try makeDirectories()
        let record = try makeRecord()
        let cloud = try ImportedGameDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .available(directory: directories.cloud)
        )
        try cloud.save([record])
        try cloud.delete(identifier: record.id)

        let restartedFallback = try ImportedGameDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .temporarilyUnavailable,
            continuityRecords: [record]
        )
        XCTAssertTrue(restartedFallback.records.isEmpty)
        XCTAssertEqual(restartedFallback.deletionMarkers, cloud.deletionMarkers)

        let freshFallbackDirectory = directories.root.appendingPathComponent("Other Local")
        let fallback = try ImportedGameDocumentStore.open(
            localDirectory: freshFallbackDirectory,
            cloudAvailability: .disabled,
            continuityRecords: [record],
            continuityDeletions: cloud.continuitySnapshot().deletions
        )
        XCTAssertTrue(fallback.records.isEmpty)
        XCTAssertEqual(fallback.deletionMarkers, cloud.deletionMarkers)
        XCTAssertTrue(FileManager.default.fileExists(atPath: markerURL(record, in: freshFallbackDirectory).path))
    }

    func testReimportAdvancesPastObservedDeletionAndASecondDeletionWinsTies() throws {
        let directories = try makeDirectories()
        let record = try makeRecord(importedAt: .distantFuture)
        let earlierClock = try makeRecord(importedAt: .distantPast)
        let store = try ImportedGameDocumentStore.open(
            localDirectory: directories.local, cloudAvailability: .disabled
        )
        try store.save([record])
        XCTAssertNil(store.records.first?.reimportGeneration)
        try store.delete(identifier: record.id)
        let reimported = try XCTUnwrap(try store.save([earlierClock]).added.first)
        XCTAssertEqual(reimported.importedAt, earlierClock.importedAt)
        XCTAssertEqual(reimported.reimportGeneration, 1)
        XCTAssertEqual(try store.reload(), [reimported])
        XCTAssertEqual(try store.save([record]).duplicateCount, 1)

        try store.delete(identifier: record.id)
        XCTAssertEqual(store.deletionMarkers.first?.deletedThroughGeneration, 1)
        // Simulate a late, generation-matching iCloud file delivery.
        try JSONEncoder().encode(reimported).write(to: recordURL(reimported, in: directories.local))
        XCTAssertTrue(try store.reload().isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: recordURL(reimported, in: directories.local).path))
        let secondReimport = try XCTUnwrap(try store.save([earlierClock]).added.first)
        XCTAssertEqual(secondReimport.reimportGeneration, 2)
    }

    func testFailedMarkerMirroringDoesNotRemoveTheGameFile() throws {
        let directories = try makeDirectories()
        let record = try makeRecord()
        let fileManager = DenyingMarkerWritesFileManager(
            blockedDirectory: markerURL(record, in: directories.local).deletingLastPathComponent()
        )
        let cloud = try ImportedGameDocumentStore.open(
            localDirectory: directories.local,
            cloudAvailability: .available(directory: directories.cloud),
            fileManager: fileManager
        )
        try cloud.save([record])
        let savedURL = recordURL(record, in: directories.cloud)
        let savedBytes = try Data(contentsOf: savedURL)

        XCTAssertThrowsError(try cloud.delete(identifier: record.id))
        XCTAssertEqual(try Data(contentsOf: savedURL), savedBytes)
        XCTAssertEqual(cloud.records, [record])
    }

    private func makeRecord(
        pgn: String = CoreTestSupport.openingPGN,
        importedAt: Date = Date(timeIntervalSince1970: 123)
    ) throws -> ImportedGameRecord {
        try XCTUnwrap(ImportedGameImporter().prepare(pgnText: pgn, importedAt: importedAt).games.first)
    }

    private func recordURL(_ record: ImportedGameRecord, in directory: URL) -> URL {
        directory.appendingPathComponent(ImportedGameDocumentStore.directoryName)
            .appendingPathComponent("\(record.id).json")
    }

    private func markerURL(_ record: ImportedGameRecord, in directory: URL) -> URL {
        directory.appendingPathComponent(ImportedGameDocumentStore.deletionDirectoryName)
            .appendingPathComponent("\(record.id).json")
    }

    private final class DenyingMarkerWritesFileManager: FileManager, @unchecked Sendable {
        let blockedDirectory: URL

        init(blockedDirectory: URL) {
            self.blockedDirectory = blockedDirectory
            super.init()
        }

        override func createDirectory(
            at url: URL,
            withIntermediateDirectories createIntermediates: Bool,
            attributes: [FileAttributeKey: Any]?
        ) throws {
            if url.standardizedFileURL.path == blockedDirectory.standardizedFileURL.path {
                throw CocoaError(.fileWriteNoPermission)
            }
            try super.createDirectory(
                at: url, withIntermediateDirectories: createIntermediates, attributes: attributes
            )
        }
    }

    private func makeDirectories() throws -> (root: URL, local: URL, cloud: URL) {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("ImportedGameLibraryTests-\(UUID().uuidString)", isDirectory: true)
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
}
