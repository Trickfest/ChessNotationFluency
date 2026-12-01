/// One reproducible performance slice derived from detailed exercise records.
public struct FluencyPerformanceStatistics: Equatable, Sendable {
    public let completedExerciseCount: Int
    public let answeredCorrectlyCount: Int
    public let revealedCount: Int
    public let firstTryCount: Int
    public let correctedAfterRetryCount: Int
    public let totalAttemptCount: Int
    public let medianResponseTimeSeconds: Double?

    public var firstTryRate: Double? {
        guard completedExerciseCount > 0 else { return nil }
        return Double(firstTryCount) / Double(completedExerciseCount)
    }

    public init(records: [FluencyExerciseRecord]) {
        completedExerciseCount = records.count
        answeredCorrectlyCount = records.count { $0.resolution == .answeredCorrectly }
        revealedCount = records.count { $0.resolution == .answerRevealed }
        firstTryCount = records.count { $0.firstAttemptWasCorrect }
        correctedAfterRetryCount = records.count { $0.correctedAfterRetry }
        totalAttemptCount = records.reduce(0) { $0 + $1.attemptCount }
        medianResponseTimeSeconds = Self.median(records.map(\.responseTimeSeconds))
    }

    private static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let midpoint = sorted.count / 2
        if sorted.count.isMultiple(of: 2) {
            return (sorted[midpoint - 1] + sorted[midpoint]) / 2
        }
        return sorted[midpoint]
    }
}

/// Reproducible statistics derived only from detailed exercise records.
public struct FluencyProfileStatistics: Equatable, Sendable {
    public let completedExerciseCount: Int
    public let answeredCorrectlyCount: Int
    public let revealedCount: Int
    public let firstTryCount: Int
    public let correctedAfterRetryCount: Int
    public let totalAttemptCount: Int
    public let medianResponseTimeSeconds: Double?
    public let directionCounts: [TrainingDirection: Int]
    public let answerMethodCounts: [TrainingAnswerMethod: Int]
    public let perspectiveCounts: [TrainingPerspective: Int]
    public let sessionModeCounts: [TrainingMode: Int]
    public let selectedPhaseCounts: [TrainingPhase: Int]
    public let featureCounts: [SANFeature: Int]
    public let errorCategoryCounts: [FluencyErrorCategory: Int]
    public let directionPerformance: [TrainingDirection: FluencyPerformanceStatistics]
    public let answerMethodPerformance: [TrainingAnswerMethod: FluencyPerformanceStatistics]
    public let perspectivePerformance: [TrainingPerspective: FluencyPerformanceStatistics]
    public let sessionModePerformance: [TrainingMode: FluencyPerformanceStatistics]
    public let selectedPhasePerformance: [TrainingPhase: FluencyPerformanceStatistics]
    public let featurePerformance: [SANFeature: FluencyPerformanceStatistics]

    public init(records: [FluencyExerciseRecord]) {
        completedExerciseCount = records.count
        answeredCorrectlyCount = records.count { $0.resolution == .answeredCorrectly }
        revealedCount = records.count { $0.resolution == .answerRevealed }
        firstTryCount = records.count { $0.firstAttemptWasCorrect }
        correctedAfterRetryCount = records.count { $0.correctedAfterRetry }
        totalAttemptCount = records.reduce(0) { $0 + $1.attemptCount }
        medianResponseTimeSeconds = Self.median(records.map(\.responseTimeSeconds))
        directionCounts = Self.counts(records.map(\.direction))
        answerMethodCounts = Self.counts(
            records.filter { $0.direction == .boardToSAN }.map(\.answerMethod)
        )
        perspectiveCounts = Self.counts(records.map(\.perspective))
        sessionModeCounts = Self.counts(records.map(\.sessionMode))
        selectedPhaseCounts = Self.counts(records.map(\.selectedPhase))
        featureCounts = Self.counts(records.flatMap(\.featureTags))
        errorCategoryCounts = Self.counts(records.flatMap(\.errorCategories))
        directionPerformance = Self.performance(records, by: \.direction)
        answerMethodPerformance = Self.performance(
            records.filter { $0.direction == .boardToSAN },
            by: \.answerMethod
        )
        perspectivePerformance = Self.performance(records, by: \.perspective)
        sessionModePerformance = Self.performance(records, by: \.sessionMode)
        selectedPhasePerformance = Self.performance(records, by: \.selectedPhase)
        featurePerformance = Self.featurePerformance(records)
    }

    private static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let midpoint = sorted.count / 2
        if sorted.count.isMultiple(of: 2) {
            return (sorted[midpoint - 1] + sorted[midpoint]) / 2
        }
        return sorted[midpoint]
    }

    private static func counts<Value: Hashable>(_ values: [Value]) -> [Value: Int] {
        values.reduce(into: [:]) { result, value in
            result[value, default: 0] += 1
        }
    }

    private static func performance<Value: Hashable>(
        _ records: [FluencyExerciseRecord],
        by keyPath: KeyPath<FluencyExerciseRecord, Value>
    ) -> [Value: FluencyPerformanceStatistics] {
        Dictionary(grouping: records, by: { $0[keyPath: keyPath] })
            .mapValues(FluencyPerformanceStatistics.init(records:))
    }

    private static func featurePerformance(
        _ records: [FluencyExerciseRecord]
    ) -> [SANFeature: FluencyPerformanceStatistics] {
        var grouped: [SANFeature: [FluencyExerciseRecord]] = [:]
        for record in records {
            for feature in record.featureTags {
                grouped[feature, default: []].append(record)
            }
        }
        return grouped.mapValues(FluencyPerformanceStatistics.init(records:))
    }
}
