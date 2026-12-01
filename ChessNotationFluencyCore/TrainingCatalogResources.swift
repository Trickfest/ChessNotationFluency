import ChessCore
import Foundation

private enum TrainingPGNSource: Equatable, Sendable {
    case inline(String)
    case packed(url: URL, offset: UInt64, length: Int)

    func text() throws -> String {
        switch self {
        case let .inline(text):
            return text
        case let .packed(url, offset, length):
            let handle: FileHandle
            do {
                handle = try FileHandle(forReadingFrom: url)
                defer { try? handle.close() }
                try handle.seek(toOffset: offset)
                let data = try handle.read(upToCount: length) ?? Data()
                guard data.count == length,
                      let text = String(data: data, encoding: .utf8)
                else {
                    throw TrainingCatalogError.unreadableResource(url.lastPathComponent)
                }
                return text
            } catch let error as TrainingCatalogError {
                throw error
            } catch {
                throw TrainingCatalogError.unreadableResource(url.lastPathComponent)
            }
        }
    }
}

/// Display metadata and validated training data for one bundled real game.
public struct TrainingCatalogGame: Identifiable, Equatable, Sendable {
    public let id: String
    public let gameNumber: Int
    public let access: TrainingCatalogAccess
    public let pgnResource: String
    public let sourceURL: URL
    public let sourceLicense: String
    public let summary: String
    public let event: String
    public let date: String
    public let white: String
    public let black: String
    public let whiteRating: String?
    public let blackRating: String?
    public let result: String
    public let opening: String
    public let timeControl: String
    public let featureTags: Set<SANFeature>
    public let featureOccurrences: [TrainingFeatureOccurrence]
    public let checkpoints: [TrainingCheckpoint]
    public let isImported: Bool
    private let pgnSource: TrainingPGNSource

    public var gameNumberLabel: String {
        isImported ? "Imported game" : "Game \(String(format: "%04d", gameNumber))"
    }

    public var displayTitle: String {
        if isImported {
            let players = "\(white) – \(black)"
            return opening == "Imported game" ? players : "\(players) · \(opening)"
        }
        return "\(opening) · \(gameNumberLabel)"
    }

    public var isStarter: Bool { access == .starter }

    var sourcePGN: String {
        (try? pgnSource.text()) ?? ""
    }

    public init(
        id: String,
        gameNumber: Int = 1,
        access: TrainingCatalogAccess = .full,
        pgnResource: String,
        sourceURL: URL,
        sourceLicense: String,
        summary: String,
        event: String,
        date: String,
        white: String,
        black: String,
        whiteRating: String?,
        blackRating: String?,
        result: String,
        opening: String,
        timeControl: String,
        featureTags: Set<SANFeature>,
        featureOccurrences: [TrainingFeatureOccurrence],
        checkpoints: [TrainingCheckpoint],
        sourcePGN: String,
        isImported: Bool = false
    ) {
        self.id = id
        self.gameNumber = gameNumber
        self.access = access
        self.pgnResource = pgnResource
        self.sourceURL = sourceURL
        self.sourceLicense = sourceLicense
        self.summary = summary
        self.event = event
        self.date = date
        self.white = white
        self.black = black
        self.whiteRating = whiteRating
        self.blackRating = blackRating
        self.result = result
        self.opening = opening
        self.timeControl = timeControl
        self.featureTags = featureTags
        self.featureOccurrences = featureOccurrences
        self.checkpoints = checkpoints
        self.isImported = isImported
        pgnSource = .inline(sourcePGN)
    }

    fileprivate init(
        id: String,
        gameNumber: Int,
        access: TrainingCatalogAccess,
        pgnResource: String,
        sourceURL: URL,
        sourceLicense: String,
        summary: String,
        event: String,
        date: String,
        whiteRating: String?,
        blackRating: String?,
        result: String,
        opening: String,
        timeControl: String,
        featureTags: Set<SANFeature>,
        featureOccurrences: [TrainingFeatureOccurrence],
        checkpoints: [TrainingCheckpoint],
        archiveURL: URL,
        pgnOffset: UInt64,
        pgnLength: Int
    ) {
        self.id = id
        self.gameNumber = gameNumber
        self.access = access
        self.pgnResource = pgnResource
        self.sourceURL = sourceURL
        self.sourceLicense = sourceLicense
        self.summary = summary
        self.event = event
        self.date = date
        white = "White"
        black = "Black"
        self.whiteRating = whiteRating
        self.blackRating = blackRating
        self.result = result
        self.opening = opening
        self.timeControl = timeControl
        self.featureTags = featureTags
        self.featureOccurrences = featureOccurrences
        self.checkpoints = checkpoints
        isImported = false
        pgnSource = .packed(url: archiveURL, offset: pgnOffset, length: pgnLength)
    }

    /// Parses and validates this game's PGN only when a session actually uses it.
    ///
    /// Keeping source replay lazy lets a large bundled catalog appear instantly
    /// while the catalog-integrity suite can still audit every complete game.
    public func loadTrainingGame() throws -> TrainingGame {
        let sourcePGN = try pgnSource.text()
        let tags = PGNHeader.tags(in: sourcePGN)
        guard tags["Site"] == sourceURL.absoluteString else {
            throw TrainingCatalogError.sourceMismatch(gameID: id)
        }
        guard tags["White"] == "White", tags["Black"] == "Black" else {
            throw TrainingCatalogError.playerIdentityPresent(gameID: id)
        }
        if let variant = tags["Variant"], variant != "Standard" {
            throw TrainingCatalogError.unsupportedVariant(gameID: id, variant: variant)
        }
        let parsedGame: PGNGame
        do {
            parsedGame = try PGNSerializer().game(from: sourcePGN)
        } catch {
            throw TrainingCatalogError.invalidPGN(
                gameID: id,
                message: error.localizedDescription
            )
        }
        guard parsedGame.initialPosition == .standard else {
            throw TrainingCatalogError.unsupportedVariant(
                gameID: id,
                variant: "nonstandard initial position"
            )
        }
        do {
            return try TrainingGame(identifier: id, pgnGame: parsedGame)
        } catch {
            throw TrainingCatalogError.invalidTrainingGame(
                gameID: id,
                message: String(describing: error)
            )
        }
    }
}

extension TrainingCatalog {
    /// Loads the production catalog from the app-owned framework bundle.
    public static func bundled(bundle: Bundle? = nil) throws -> TrainingCatalog {
        let resourceBundle = bundle ?? Bundle(for: TrainingCatalogBundleToken.self)
        let manifestURL = resourceBundle.url(
            forResource: "catalog",
            withExtension: "json",
            subdirectory: "TrainingCatalog"
        ) ?? resourceBundle.url(forResource: "catalog", withExtension: "json")

        guard let manifestURL else {
            throw TrainingCatalogError.missingResource("catalog.json")
        }
        let data: Data
        do {
            data = try Data(contentsOf: manifestURL)
        } catch {
            throw TrainingCatalogError.unreadableResource("catalog.json")
        }

        let header: ManifestHeader
        do {
            header = try JSONDecoder().decode(ManifestHeader.self, from: data)
        } catch {
            throw TrainingCatalogError.invalidManifest(error.localizedDescription)
        }
        let archiveURL = resourceBundle.url(
            forResource: header.pgnArchive,
            withExtension: nil,
            subdirectory: "TrainingCatalog"
        ) ?? resourceBundle.url(forResource: header.pgnArchive, withExtension: nil)
        guard let archiveURL else {
            throw TrainingCatalogError.missingResource(header.pgnArchive)
        }
        return try decode(manifestData: data, pgnArchiveURL: archiveURL)
    }

    /// Decodes only the packed manifest. Individual PGNs remain lazy byte ranges.
    public static func decode(
        manifestData: Data,
        pgnArchiveURL: URL
    ) throws -> TrainingCatalog {
        let manifest: Manifest
        do {
            manifest = try JSONDecoder().decode(Manifest.self, from: manifestData)
        } catch {
            throw TrainingCatalogError.invalidManifest(error.localizedDescription)
        }

        guard manifest.schemaVersion == 2 else {
            throw TrainingCatalogError.unsupportedSchemaVersion(manifest.schemaVersion)
        }
        guard manifest.pgnArchive == pgnArchiveURL.lastPathComponent else {
            throw TrainingCatalogError.missingResource(manifest.pgnArchive)
        }
        let archiveSize: UInt64
        do {
            let values = try pgnArchiveURL.resourceValues(forKeys: [.fileSizeKey])
            archiveSize = UInt64(values.fileSize ?? 0)
        } catch {
            throw TrainingCatalogError.unreadableResource(manifest.pgnArchive)
        }

        var expectedOffset = 0
        for (index, entry) in manifest.games.enumerated() {
            guard entry.gameNumber == index + 1,
                  entry.pgnOffset == expectedOffset,
                  entry.pgnLength > 0
            else {
                throw TrainingCatalogError.invalidPackedRange(gameID: entry.id)
            }
            expectedOffset += entry.pgnLength
        }
        guard UInt64(expectedOffset) == archiveSize else {
            throw TrainingCatalogError.invalidPackedArchiveSize(
                expected: UInt64(expectedOffset),
                actual: archiveSize
            )
        }

        let catalogGames = try manifest.games.map { entry -> TrainingCatalogGame in
            guard !entry.id.isEmpty else {
                throw TrainingCatalogError.emptyGameIdentifier
            }
            guard let sourceURL = URL(string: entry.sourceURL),
                  sourceURL.scheme == "https"
            else {
                throw TrainingCatalogError.invalidSourceURL(gameID: entry.id)
            }

            guard entry.gameNumber > 0,
                  entry.pgnOffset >= 0,
                  entry.pgnLength > 0,
                  UInt64(entry.pgnOffset) + UInt64(entry.pgnLength) <= archiveSize
            else {
                throw TrainingCatalogError.invalidPackedRange(gameID: entry.id)
            }

            let featureTags = try Set(entry.featureTags.map { rawValue in
                guard let feature = SANFeature(rawValue: rawValue) else {
                    throw TrainingCatalogError.unknownFeature(gameID: entry.id, feature: rawValue)
                }
                return feature
            })
            let occurrences = try entry.featureOccurrences.map { occurrence in
                let features = try Set(occurrence.features.map { rawValue in
                    guard let feature = SANFeature(rawValue: rawValue) else {
                        throw TrainingCatalogError.unknownFeature(gameID: entry.id, feature: rawValue)
                    }
                    return feature
                })
                return TrainingFeatureOccurrence(ply: occurrence.ply, features: features)
            }
            let checkpoints = try entry.checkpoints.map { checkpoint in
                guard let phase = TrainingPhase(rawValue: checkpoint.phase), phase != .any else {
                    throw TrainingCatalogError.invalidCheckpoint(
                        gameID: entry.id,
                        checkpointID: checkpoint.id,
                        reason: "Unknown or nonconcrete phase \(checkpoint.phase)."
                    )
                }
                guard let perspective = TrainingPerspective(rawValue: checkpoint.perspective) else {
                    throw TrainingCatalogError.invalidCheckpoint(
                        gameID: entry.id,
                        checkpointID: checkpoint.id,
                        reason: "Unknown perspective \(checkpoint.perspective)."
                    )
                }
                let moveCounts = try Set(checkpoint.sessionLengths.map { rawValue in
                    guard let count = TrainingMoveCount(rawValue: rawValue) else {
                        throw TrainingCatalogError.invalidCheckpoint(
                            gameID: entry.id,
                            checkpointID: checkpoint.id,
                            reason: "Unsupported session length \(rawValue)."
                        )
                    }
                    return count
                })
                guard !checkpoint.id.isEmpty, !moveCounts.isEmpty else {
                    throw TrainingCatalogError.invalidCheckpoint(
                        gameID: entry.id,
                        checkpointID: checkpoint.id,
                        reason: "Checkpoint identifiers and session lengths cannot be empty."
                    )
                }
                return TrainingCheckpoint(
                    id: checkpoint.id,
                    phase: phase,
                    perspective: perspective,
                    firstLearnerPly: checkpoint.startingPly,
                    supportedMoveCounts: moveCounts
                )
            }

            return TrainingCatalogGame(
                id: entry.id,
                gameNumber: entry.gameNumber,
                access: entry.access,
                pgnResource: manifest.pgnArchive,
                sourceURL: sourceURL,
                sourceLicense: entry.sourceLicense,
                summary: entry.summary,
                event: entry.event,
                date: entry.date,
                whiteRating: entry.whiteRating,
                blackRating: entry.blackRating,
                result: entry.result,
                opening: entry.opening,
                timeControl: entry.timeControl,
                featureTags: featureTags,
                featureOccurrences: occurrences,
                checkpoints: checkpoints,
                archiveURL: pgnArchiveURL,
                pgnOffset: UInt64(entry.pgnOffset),
                pgnLength: entry.pgnLength
            )
        }

        let catalog = TrainingCatalog(
            schemaVersion: manifest.schemaVersion,
            sourceArchiveURL: URL(string: manifest.sourceArchiveURL),
            minimumRating: manifest.minimumRating,
            games: catalogGames
        )
        try TrainingCatalogValidator().validateMetadata(catalog)
        return catalog
    }
}

private final class TrainingCatalogBundleToken {}

private enum PGNHeader {
    static func tags(in pgn: String) -> [String: String] {
        var tags = [String: String]()
        for line in pgn.split(separator: "\n", omittingEmptySubsequences: false) {
            if line.isEmpty { break }
            guard line.first == "[",
                  line.last == "]",
                  let separator = line.firstIndex(of: " ")
            else { continue }
            let name = String(line[line.index(after: line.startIndex)..<separator])
            let valueStart = line.index(after: separator)
            let rawValue = line[valueStart..<line.index(before: line.endIndex)]
            guard rawValue.first == "\"", rawValue.last == "\"" else { continue }
            tags[name] = String(rawValue.dropFirst().dropLast())
                .replacingOccurrences(of: "\\\"", with: "\"")
                .replacingOccurrences(of: "\\\\", with: "\\")
        }
        return tags
    }
}

private struct ManifestHeader: Decodable {
    let pgnArchive: String
}

private struct Manifest: Decodable {
    let schemaVersion: Int
    let pgnArchive: String
    let sourceArchiveURL: String
    let minimumRating: Int
    let games: [ManifestGame]
}

private struct ManifestGame: Decodable {
    let id: String
    let gameNumber: Int
    let access: TrainingCatalogAccess
    let sourceURL: String
    let sourceLicense: String
    let summary: String
    let event: String
    let date: String
    let whiteRating: String?
    let blackRating: String?
    let result: String
    let opening: String
    let timeControl: String
    let pgnOffset: Int
    let pgnLength: Int
    let featureTags: [String]
    let featureOccurrences: [ManifestFeatureOccurrence]
    let checkpoints: [ManifestCheckpoint]
}

private struct ManifestFeatureOccurrence: Decodable {
    let ply: Int
    let features: [String]
}

private struct ManifestCheckpoint: Decodable {
    let id: String
    let phase: String
    let perspective: String
    let startingPly: Int
    let sessionLengths: [Int]
}
