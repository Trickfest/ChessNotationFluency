import ChessNotationFluencyCore
import SwiftUI

struct PracticeProgressView: View {
    @Bindable var model: FluencyPrototypeModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let fixtureMetrics = [
        FluencyMetricValue("87%", label: "First try"),
        FluencyMetricValue("96%", label: "After correction"),
        FluencyMetricValue("4.6s", label: "Median"),
    ]

    private var liveMetrics: [FluencyMetricValue] {
        let statistics = model.activeProfile.statistics
        let count = max(1, statistics.completedExerciseCount)
        let firstTry = Int((Double(statistics.firstTryCount) / Double(count) * 100).rounded())
        let answered = Int((Double(statistics.answeredCorrectlyCount) / Double(count) * 100).rounded())
        let median = statistics.medianResponseTimeSeconds
            .map { String(format: "%.1fs", $0) }
            ?? "—"
        return [
            FluencyMetricValue("\(firstTry)%", label: "First try"),
            FluencyMetricValue("\(answered)%", label: "Answered"),
            FluencyMetricValue(median, label: "Median"),
        ]
    }

    private var displayedMetrics: [FluencyMetricValue] {
        model.isUsingDesignFixtures ? fixtureMetrics : liveMetrics
    }

    private var liveSessions: [ProgressSessionFixture] {
        let records = Dictionary(uniqueKeysWithValues: model.activeProfile.exerciseRecords.map { ($0.id, $0) })
        return model.activeProfile.recentSessions
            .sorted { $0.completedAt > $1.completedAt }
            .prefix(10)
            .enumerated()
            .map { index, session in
                let sessionRecords = session.exerciseRecordIdentifiers.compactMap { records[$0] }
                let firstTry = sessionRecords.filter(\.firstAttemptWasCorrect).count
                let direction = switch session.configuration.mode {
                case .mixed: "Mixed"
                case .boardToSAN: "Watch & Write"
                case .sanToBoard: "Read & Play"
                }
                let side = session.configuration.perspective == .white ? "White" : "Black"
                return ProgressSessionFixture(
                    id: index,
                    date: session.completedAt.formatted(date: .abbreviated, time: .shortened),
                    description: "\(direction) · \(side)",
                    result: "\(firstTry) of \(sessionRecords.count) first try"
                )
            }
    }

    private var livePracticeBreakdowns: [ProgressBreakdownItem] {
        let statistics = model.activeProfile.statistics
        var items: [ProgressBreakdownItem] = []
        items += TrainingDirection.allCases.compactMap { direction in
            statistics.directionPerformance[direction].map {
                ProgressBreakdownItem(
                    id: "direction-\(direction.rawValue)",
                    label: direction.progressLabel,
                    statistics: $0
                )
            }
        }
        items += TrainingAnswerMethod.allCases.compactMap { method in
            statistics.answerMethodPerformance[method].map {
                ProgressBreakdownItem(
                    id: "answer-\(method.rawValue)",
                    label: method.progressLabel,
                    statistics: $0
                )
            }
        }
        items += TrainingMode.allCases.compactMap { mode in
            statistics.sessionModePerformance[mode].map {
                ProgressBreakdownItem(
                    id: "mode-\(mode.rawValue)",
                    label: mode.progressLabel,
                    statistics: $0
                )
            }
        }
        items += TrainingPerspective.allCases.compactMap { perspective in
            statistics.perspectivePerformance[perspective].map {
                ProgressBreakdownItem(
                    id: "perspective-\(perspective.rawValue)",
                    label: perspective.progressLabel,
                    statistics: $0
                )
            }
        }
        return items
    }

    private var liveFeatureBreakdowns: [ProgressBreakdownItem] {
        let performance = model.activeProfile.statistics.featurePerformance
        return SANFeature.allCases.compactMap { feature in
            performance[feature].map {
                ProgressBreakdownItem(
                    id: "feature-\(feature.rawValue)",
                    label: feature.progressLabel,
                    statistics: $0
                )
            }
        }
    }

    private var liveErrorBreakdowns: [(category: FluencyErrorCategory, count: Int)] {
        model.activeProfile.statistics.errorCategoryCounts
            .map { (category: $0.key, count: $0.value) }
            .sorted {
                $0.count == $1.count
                    ? $0.category.progressLabel < $1.category.progressLabel
                    : $0.count > $1.count
            }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FluencyDesign.sectionSpacing) {
                if !model.isUsingDesignFixtures {
                    if model.activeProfile.hasPracticeHistory {
                        populatedProgress
                    } else {
                        emptyProgress
                    }
                } else {
                    switch model.progressState {
                    case .empty:
                        emptyProgress
                    case .populated:
                        populatedProgress
                    }
                }

                if model.isUsingDesignFixtures {
                    fixtureProfileNote
                } else {
                    liveProfileBoundaryNote
                }
            }
            .frame(maxWidth: FluencyDesign.contentWidth)
            .padding(FluencyDesign.pagePadding)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Progress")
        .accessibilityIdentifier("progress-root")
    }

    private var emptyProgress: some View {
        Group {
            FluencyPageHeader(
                eyebrow: model.isUsingDesignFixtures ? "Progress preview" : "Progress",
                title: "Your first few moves start the story.",
                detail: model.isUsingDesignFixtures
                    ? "Practice briefly whenever you have a minute. Your completed moves will collect here over time."
                    : "Practice briefly whenever you have a minute. Your saved exercises and sessions will collect here over time."
            )

            FluencySection {
                VStack(spacing: 18) {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.system(size: 38, weight: .medium))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)

                    VStack(spacing: 7) {
                        Text("No practice history yet")
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)
                            .accessibilityAddTraits(.isHeader)
                        Text(model.isUsingDesignFixtures
                            ? "A three-move session is enough to begin building fluency."
                            : "A three-round session is enough to begin building fluency.")
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Button {
                    model.startRememberedPractice()
                    } label: {
                        PrimaryActionLabel(
                            "Start Practice",
                            subtitle: model.rememberedPracticeSummary,
                            symbol: "play.fill"
                        )
                    }
                    .fluencyProminentButtonStyle()
                    .controlSize(.large)
                    .accessibilityIdentifier("progress-empty-quick-practice")
                }
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .accessibilityIdentifier("progress-empty")
        }
    }

    private var populatedProgress: some View {
        Group {
            FluencyPageHeader(
                eyebrow: model.isUsingDesignFixtures ? "Progress preview" : "Progress",
                title: "Accuracy before speed.",
                detail: "A quiet view of the habits your short sessions are building."
            )

            FluencySection(model.isUsingDesignFixtures ? "Last 30 moves" : "All saved exercises") {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(Array(displayedMetrics.enumerated()), id: \.element.id) { index, metric in
                            FluencyMetric(value: metric.value, label: metric.label)
                            if index < displayedMetrics.count - 1 {
                                Divider()
                            }
                        }
                    }
                } else {
                    AdaptiveMetricRow(metrics: displayedMetrics)
                }
            }

            if !model.isUsingDesignFixtures {
                FluencySection("Practice breakdown") {
                    ProgressBreakdownList(items: livePracticeBreakdowns)
                }
                .accessibilityIdentifier("progress-practice-breakdown")

                FluencySection("Notation features") {
                    ProgressBreakdownList(items: liveFeatureBreakdowns)
                }
                .accessibilityIdentifier("progress-feature-breakdown")

                FluencySection("Mistake patterns") {
                    if liveErrorBreakdowns.isEmpty {
                        Text("No mistake patterns recorded yet")
                            .foregroundStyle(.primary)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(liveErrorBreakdowns.enumerated()), id: \.element.category) { index, item in
                                LabeledContent(item.category.progressLabel, value: "\(item.count)")
                                    .padding(.vertical, 9)
                                if index < liveErrorBreakdowns.count - 1 {
                                    Divider()
                                }
                            }
                        }
                    }
                }
                .accessibilityIdentifier("progress-error-breakdown")
            }

            FluencySection("Recent sessions") {
                VStack(spacing: 0) {
                    let sessions = model.isUsingDesignFixtures ? ProgressSessionFixture.samples : liveSessions
                    ForEach(Array(sessions.enumerated()), id: \.element.id) { index, session in
                        AdaptiveProgressSessionRow(session: session)
                        if index < sessions.count - 1 {
                            Divider()
                        }
                    }
                }
            }
            .accessibilityIdentifier("progress-populated")
        }
    }

    private var fixtureProfileNote: some View {
        Label(
            "Sample history · \(model.profileLocation.rawValue)",
            systemImage: model.profileLocation == .iCloud ? "icloud" : "internaldrive"
        )
        .font(.footnote)
        .foregroundStyle(.primary)
        .frame(maxWidth: .infinity, alignment: .center)
        .accessibilityLabel("Design fixture. Sample history stored in \(model.profileLocation.rawValue).")
    }

    private var liveProfileBoundaryNote: some View {
        let sessionCount = model.activeProfile.recentSessions.count
        let sessionLabel = sessionCount == 1 ? "1 recent session" : "\(sessionCount) recent sessions"
        return Label(
            "\(model.activeProfile.statistics.completedExerciseCount) saved exercises · \(sessionLabel) · \(model.profileStorageDescription)",
            systemImage: model.profileStoragePlacement == .iCloud ? "icloud" : "internaldrive"
        )
        .font(.footnote)
        .foregroundStyle(.primary)
        .frame(maxWidth: .infinity, alignment: .center)
        .accessibilityIdentifier("progress-profile-boundary")
    }
}

private struct ProgressBreakdownItem: Identifiable {
    let id: String
    let label: String
    let statistics: FluencyPerformanceStatistics

    var result: String {
        let rate = Int(((statistics.firstTryRate ?? 0) * 100).rounded())
        let exerciseLabel = statistics.completedExerciseCount == 1 ? "exercise" : "exercises"
        let revealed = statistics.revealedCount > 0 ? " · \(statistics.revealedCount) revealed" : ""
        return "\(rate)% first try · \(statistics.completedExerciseCount) \(exerciseLabel)\(revealed)"
    }
}

private struct ProgressBreakdownList: View {
    let items: [ProgressBreakdownItem]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                ViewThatFits(in: .horizontal) {
                    LabeledContent(item.label, value: item.result)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.label)
                            .font(.headline)
                        Text(item.result)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 9)
                .accessibilityElement(children: .combine)
                if index < items.count - 1 {
                    Divider()
                }
            }
        }
    }
}

private extension TrainingDirection {
    var progressLabel: String {
        switch self {
        case .boardToSAN: "Watch & Write exercises"
        case .sanToBoard: "Read & Play exercises"
        }
    }
}

private extension TrainingAnswerMethod {
    var progressLabel: String {
        switch self {
        case .typed: "Typed answers"
        case .multipleChoice: "Multiple choice"
        }
    }
}

private extension TrainingMode {
    var progressLabel: String {
        switch self {
        case .mixed: "Mixed-session exercises"
        case .boardToSAN: "Focused Watch & Write"
        case .sanToBoard: "Focused Read & Play"
        }
    }
}

private extension TrainingPerspective {
    var progressLabel: String {
        switch self {
        case .white: "White perspective"
        case .black: "Black perspective"
        }
    }
}

private extension SANFeature {
    var progressLabel: String {
        switch self {
        case .quiet: "Quiet moves"
        case .capture: "Captures"
        case .check: "Checks"
        case .mate: "Checkmates"
        case .castling: "Castling"
        case .promotion: "Promotions"
        case .enPassant: "En passant"
        case .disambiguation: "Disambiguation"
        }
    }
}

private extension FluencyErrorCategory {
    var progressLabel: String {
        switch self {
        case .piece: "Piece"
        case .capture: "Capture marker"
        case .destination: "Destination square"
        case .disambiguation: "Disambiguation"
        case .pawnFile: "Pawn file"
        case .castling: "Castling"
        case .promotion: "Promotion"
        case .check: "Check marker"
        case .mate: "Mate marker"
        case .caseMismatch: "Letter case"
        case .malformed: "Malformed SAN"
        case .wrongBoardMove: "Wrong board move"
        case .illegalBoardMove: "Illegal board move"
        }
    }
}

private struct ProgressSessionFixture: Identifiable {
    let id: Int
    let date: String
    let description: String
    let result: String

    static let samples = [
        ProgressSessionFixture(id: 1, date: "Today", description: "Watch & Write · White", result: "5 of 6 first try"),
        ProgressSessionFixture(id: 2, date: "Yesterday", description: "Read & Play · Black", result: "3 of 3 first try"),
        ProgressSessionFixture(id: 3, date: "Monday", description: "Watch & Write · White", result: "7 of 10 first try"),
    ]
}

private struct AdaptiveProgressSessionRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let session: ProgressSessionFixture

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                verticalContent
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 16) {
                        sessionDescription
                        Spacer(minLength: 12)
                        result
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    verticalContent
                }
            }
        }
        .padding(.vertical, 9)
        .accessibilityElement(children: .combine)
    }

    private var verticalContent: some View {
        VStack(alignment: .leading, spacing: 7) {
            sessionDescription
            result
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var sessionDescription: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(session.date)
                .font(.headline)
            Text(session.description)
                .font(.subheadline)
                .foregroundStyle(.primary)
        }
    }

    private var result: some View {
        Text(session.result)
            .font(.subheadline.weight(.medium))
    }
}
