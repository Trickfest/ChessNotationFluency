import Foundation

/// A human-curated place where a selected-side practice sequence can begin.
public struct TrainingCheckpoint: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let phase: TrainingPhase
    public let perspective: TrainingPerspective
    public let firstLearnerPly: Int
    public let supportedMoveCounts: Set<TrainingMoveCount>

    public init(
        id: String,
        phase: TrainingPhase,
        perspective: TrainingPerspective,
        firstLearnerPly: Int,
        supportedMoveCounts: Set<TrainingMoveCount>
    ) {
        self.id = id
        self.phase = phase
        self.perspective = perspective
        self.firstLearnerPly = firstLearnerPly
        self.supportedMoveCounts = supportedMoveCounts
    }
}

/// A declared notation feature at a specific one-based source-game ply.
public struct TrainingFeatureOccurrence: Codable, Equatable, Sendable {
    public let ply: Int
    public let features: Set<SANFeature>

    public init(ply: Int, features: Set<SANFeature>) {
        self.ply = ply
        self.features = features
    }
}

/// Retained manifest classification; it no longer restricts access.
public enum TrainingCatalogAccess: String, Codable, Equatable, Sendable {
    case starter
    case full
}

/// The versioned, data-driven collection of bundled training games.
public struct TrainingCatalog: Equatable, Sendable {
    public let schemaVersion: Int
    public let sourceArchiveURL: URL?
    public let minimumRating: Int?
    public let games: [TrainingCatalogGame]

    public init(
        schemaVersion: Int,
        sourceArchiveURL: URL? = nil,
        minimumRating: Int? = nil,
        games: [TrainingCatalogGame]
    ) {
        self.schemaVersion = schemaVersion
        self.sourceArchiveURL = sourceArchiveURL
        self.minimumRating = minimumRating
        self.games = games
    }

    public var starterGames: [TrainingCatalogGame] {
        games.filter(\.isStarter)
    }
}

public enum TrainingCatalogError: Error, Equatable, Sendable {
    case missingResource(String)
    case unreadableResource(String)
    case invalidManifest(String)
    case unsupportedSchemaVersion(Int)
    case emptyCatalog
    case emptyGameIdentifier
    case duplicateGameIdentifier
    case duplicateGameNumber
    case duplicateSourceGame
    case invalidStarterGameCount(actual: Int)
    case duplicateCheckpointIdentifier(gameID: String)
    case invalidSourceURL(gameID: String)
    case invalidPackedRange(gameID: String)
    case invalidPackedArchiveSize(expected: UInt64, actual: UInt64)
    case sourceMismatch(gameID: String)
    case playerIdentityPresent(gameID: String)
    case unsupportedSourceLicense(gameID: String)
    case unsupportedVariant(gameID: String, variant: String)
    case invalidPGN(gameID: String, message: String)
    case invalidTrainingGame(gameID: String, message: String)
    case unknownFeature(gameID: String, feature: String)
    case featureTagMismatch(gameID: String, expected: Set<SANFeature>, actual: Set<SANFeature>)
    case featureOccurrenceOutOfRange(gameID: String, ply: Int)
    case featureOccurrenceMismatch(gameID: String, ply: Int)
    case invalidCheckpoint(gameID: String, checkpointID: String, reason: String)
    case incompleteFeatureCoverage(missing: Set<SANFeature>)
    case insufficientDistinctGameCoverage(
        phase: TrainingPhase,
        perspective: TrainingPerspective,
        moveCount: TrainingMoveCount,
        required: Int,
        actual: Int
    )
    case insufficientFullGameCoverage(
        perspective: TrainingPerspective,
        required: Int,
        actual: Int
    )
    case insufficientShippingCatalog(minimum: Int, actual: Int)
    case oversizedShippingCatalog(maximum: Int, actual: Int)
    case selectionConfigurationMismatch(checkpointID: String)
    case noEligibleCheckpoint
}
