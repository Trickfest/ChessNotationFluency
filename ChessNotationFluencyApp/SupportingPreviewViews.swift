import ChessNotationFluencyCore
import SwiftUI

struct ProgressPreviewView: View {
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
                            .foregroundStyle(.secondary)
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
                    .buttonStyle(.borderedProminent)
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
                            .foregroundStyle(.secondary)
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
        .foregroundStyle(.secondary)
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
        .foregroundStyle(.secondary)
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
                            .foregroundStyle(.secondary)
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
                .foregroundStyle(.secondary)
        }
    }

    private var result: some View {
        Text(session.result)
            .font(.subheadline.weight(.medium))
    }
}

struct LibraryPreviewView: View {
    @Bindable var model: FluencyPrototypeModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var isCompactGameInfoPresented = false
    @State private var regularColumnVisibility: NavigationSplitViewVisibility = .all
    @State private var practiceCustomizationGame: TrainingCatalogGame?
    @State private var searchText = ""

    private let minimumListDetailWidth: CGFloat = 720

    private var usesCompactNavigation: Bool {
        #if os(macOS)
        false
        #else
        horizontalSizeClass == .compact
        #endif
    }

    private var selectedFixtureGame: GameFixture {
        GameFixture.game(withID: model.selectedLibraryGameID)
    }

    private var catalogGames: [TrainingCatalogGame] {
        model.entitledTrainingCatalog?.games ?? []
    }

    private var filteredCatalogGames: [TrainingCatalogGame] {
        guard !searchText.isEmpty else { return catalogGames }
        return catalogGames.filter { game in
            [game.displayTitle, game.gameNumberLabel, game.opening, game.event, game.summary]
                .contains { $0.localizedCaseInsensitiveContains(searchText) }
        }
    }

    private var selectedCatalogGame: TrainingCatalogGame? {
        catalogGames.first(where: { $0.id == model.selectedCatalogLibraryGameID })
            ?? catalogGames.first
    }

    var body: some View {
        GeometryReader { geometry in
            let usesSingleColumnLibrary = usesCompactNavigation
                || geometry.size.width < minimumListDetailWidth

            Group {
                if usesSingleColumnLibrary {
                    model.isUsingDesignFixtures ? AnyView(compactFixtureLibrary) : AnyView(compactCatalogLibrary)
                } else {
                    model.isUsingDesignFixtures ? AnyView(regularFixtureLibrary) : AnyView(regularCatalogLibrary)
                }
            }
            .onAppear {
                if usesSingleColumnLibrary, model.designScenario == .gameInfoLibrary {
                    isCompactGameInfoPresented = true
                } else if !usesSingleColumnLibrary {
                    regularColumnVisibility = .all
                }
            }
            .onChange(of: model.designScenario) { _, scenario in
                if usesSingleColumnLibrary, scenario == .gameInfoLibrary {
                    isCompactGameInfoPresented = true
                }
            }
            .onChange(of: usesSingleColumnLibrary) { _, usesSingleColumn in
                if !usesSingleColumn {
                    isCompactGameInfoPresented = false
                    regularColumnVisibility = .all
                }
            }
        }
        .navigationTitle("Library")
        .accessibilityIdentifier("library-root")
        .searchable(
            text: $searchText,
            placement: .automatic,
            prompt: "Opening or game number"
        )
        .onChange(of: model.fullGameLibraryStore.entitlement) { _, _ in
            if !catalogGames.contains(where: { $0.id == model.selectedCatalogLibraryGameID }) {
                model.selectedCatalogLibraryGameID = catalogGames.first?.id
            }
        }
        .onChange(of: model.journey) { _, journey in
            if journey != .browsing {
                practiceCustomizationGame = nil
            }
        }
        .navigationDestination(isPresented: $isCompactGameInfoPresented) {
            if model.isUsingDesignFixtures {
                GameInfoPreviewView(
                    gameID: model.selectedLibraryGameID,
                    showsDismissButton: false
                )
            } else {
                catalogGameInfo(
                    for: selectedCatalogGame,
                    showsDismissButton: false
                )
            }
        }
        .sheet(item: $practiceCustomizationGame) { game in
            NavigationStack {
                PracticeConfigurationView(
                    model: model,
                    fixedCatalogGame: game
                )
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            practiceCustomizationGame = nil
                        }
                    }
                }
            }
            #if os(macOS)
            .frame(minWidth: 620, minHeight: 620)
            #else
            .presentationDetents([.large])
            #endif
        }
    }

    private var compactCatalogLibrary: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FluencyDesign.sectionSpacing) {
                libraryHeader

                FluencySection {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(filteredCatalogGames.enumerated()), id: \.element.id) { index, game in
                            Button {
                                model.selectedCatalogLibraryGameID = game.id
                                isCompactGameInfoPresented = true
                            } label: {
                                CatalogGameRow(game: game, showsChevron: true)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("library-game-number-\(game.gameNumber)")

                            if index < filteredCatalogGames.count - 1 {
                                Divider()
                                    .padding(.leading, 48)
                            }
                        }
                    }
                }

                importButton
                catalogNote
                fullLibraryCallout
            }
            .frame(maxWidth: FluencyDesign.contentWidth)
            .padding(FluencyDesign.pagePadding)
            .frame(maxWidth: .infinity)
        }
    }

    private var regularCatalogLibrary: some View {
        #if os(macOS)
        HSplitView {
            catalogGameList
                .frame(minWidth: 320, idealWidth: 400, maxWidth: 400)

            catalogGameDetail
                .frame(minWidth: 240, maxWidth: .infinity, maxHeight: .infinity)
        }
        #else
        NavigationSplitView(columnVisibility: $regularColumnVisibility) {
            catalogGameList
                .libraryListColumnWidth()
        } detail: {
            catalogGameDetail
        }
        .navigationSplitViewStyle(.balanced)
        #endif
    }

    private var catalogGameList: some View {
        List(selection: $model.selectedCatalogLibraryGameID) {
            Section {
                ForEach(filteredCatalogGames) { game in
                    CatalogGameRow(game: game, showsChevron: false)
                        .tag(game.id)
                        .accessibilityIdentifier("library-game-number-\(game.gameNumber)")
                }
            } header: {
                Text("Included games · \(catalogGames.count)")
            } footer: {
                Text("CC0 games selected for notation and phase coverage.")
            }

            Section {
                importButton
            }

            if !model.fullGameLibraryStore.isUnlocked {
                Section("More games") {
                    fullLibraryCallout
                }
            }
        }
        .navigationTitle("Game Library")
        .accessibilityIdentifier("library-game-list")
    }

    private var catalogGameDetail: some View {
        catalogGameInfo(
            for: selectedCatalogGame,
            showsDismissButton: false
        )
    }

    @ViewBuilder
    private func catalogGameInfo(
        for game: TrainingCatalogGame?,
        showsDismissButton: Bool
    ) -> some View {
        if let game {
            GameInfoPreviewView(
                showsDismissButton: showsDismissButton,
                catalogGame: game,
                practiceConfigurationSummary: model.rememberedPracticeSummary,
                onStartPractice: {
                    model.startRememberedPractice(with: game)
                },
                onCustomizePractice: {
                    practiceCustomizationGame = game
                }
            )
        } else {
            GameInfoPreviewView(
                showsDismissButton: showsDismissButton,
                catalogGame: nil
            )
        }
    }

    private var compactFixtureLibrary: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FluencyDesign.sectionSpacing) {
                libraryHeader
                FluencySection {
                    VStack(spacing: 0) {
                        ForEach(Array(GameFixture.samples.enumerated()), id: \.element.id) { index, game in
                            Button {
                                model.selectedLibraryGameID = game.id
                                isCompactGameInfoPresented = true
                            } label: {
                                GameFixtureRow(game: game, showsChevron: true)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("library-game-\(game.id)")
                            if index < GameFixture.samples.count - 1 {
                                Divider().padding(.leading, 48)
                            }
                        }
                    }
                }
                importButton
                fixtureCatalogNote
            }
            .frame(maxWidth: FluencyDesign.contentWidth)
            .padding(FluencyDesign.pagePadding)
            .frame(maxWidth: .infinity)
        }
    }

    private var regularFixtureLibrary: some View {
        #if os(macOS)
        HSplitView {
            fixtureGameList
                .frame(minWidth: 320, idealWidth: 400, maxWidth: 400)

            fixtureGameDetail
                .frame(minWidth: 240, maxWidth: .infinity, maxHeight: .infinity)
        }
        #else
        NavigationSplitView(columnVisibility: $regularColumnVisibility) {
            fixtureGameList
                .libraryListColumnWidth()
        } detail: {
            fixtureGameDetail
        }
        .navigationSplitViewStyle(.balanced)
        #endif
    }

    private var fixtureGameList: some View {
        List(selection: $model.selectedLibraryGameID) {
            Section {
                ForEach(GameFixture.samples) { game in
                    GameFixtureRow(game: game, showsChevron: false)
                        .tag(game.id)
                        .accessibilityIdentifier("library-game-\(game.id)")
                }
            } header: {
                Text("Included games")
            } footer: {
                Text("Selected for notation-training coverage.")
            }
            Section { importButton }
        }
        .navigationTitle("Game Library")
        .accessibilityIdentifier("library-game-list")
    }

    private var fixtureGameDetail: some View {
        GameInfoPreviewView(
            gameID: selectedFixtureGame.id,
            showsDismissButton: false
        )
    }

    private var libraryHeader: some View {
        FluencyPageHeader(
            eyebrow: "Included games",
            title: "Real positions, chosen for coverage.",
            detail: model.isUsingDesignFixtures
                ? "The initial library favors useful notation situations over famous names."
                : "\(catalogGames.count) complete games provide varied opening, middlegame, and endgame practice."
        )
    }

    private var importButton: some View {
        Button {
            model.presentImportPGNExplanation()
        } label: {
            Label("Import PGN…", systemImage: "square.and.arrow.down")
        }
        .buttonStyle(.bordered)
        .disabled(!model.isPGNImportUnlocked)
        .help(model.pgnImportAvailabilityDescription)
        .accessibilityHint(model.pgnImportAvailabilityDescription)
        .accessibilityIdentifier("import-pgn-action")
    }

    private var fixtureCatalogNote: some View {
        Text("Game names and coverage labels are design fixtures, not the selected v1 catalog.")
            .font(.footnote)
            .foregroundStyle(.secondary)
    }

    private var catalogNote: some View {
        Label(
            "\(catalogGames.count) included CC0 games · available offline",
            systemImage: "checkmark.seal"
        )
        .font(.footnote)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .center)
        .accessibilityIdentifier("library-catalog-count")
    }

    @ViewBuilder
    private var fullLibraryCallout: some View {
        if !model.fullGameLibraryStore.isUnlocked {
            VStack(alignment: .leading, spacing: 10) {
                Text("Want more variety?")
                    .font(.headline)
                Text("Unlock the complete offline Full Game Library. Every practice feature already works with the two starter games.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if model.fullGameLibraryStore.canRetryAvailability {
                    Button("Try Again") {
                        Task { await model.fullGameLibraryStore.retryAvailability() }
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("library-retry-full-game-library")
                } else {
                    Button {
                        Task { await model.fullGameLibraryStore.purchase() }
                    } label: {
                        if let price = model.fullGameLibraryStore.displayPrice {
                            Text("Unlock Full Game Library · \(price)")
                        } else {
                            Text("Unlock Full Game Library")
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!model.fullGameLibraryStore.canPurchase)
                    .accessibilityIdentifier("library-purchase-full-game-library")
                }
            }
        }
    }
}

private extension View {
    @ViewBuilder
    func libraryListColumnWidth() -> some View {
        #if os(macOS)
        navigationSplitViewColumnWidth(min: 320, ideal: 400, max: 400)
        #else
        // The full-width iPad presentation has room for the list's maximum
        // supported width. Starting there keeps player names readable and
        // avoids making the learner resize a newly opened Library.
        navigationSplitViewColumnWidth(400)
        #endif
    }
}

private struct CatalogGameRow: View {
    let game: TrainingCatalogGame
    let showsChevron: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "checkerboard.rectangle")
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 34)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(game.displayTitle)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text("\(game.result) · \(game.date)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(phaseSummary)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            Spacer(minLength: 8)
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(Rectangle())
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(game.displayTitle), \(game.result). \(phaseSummary)."
        )
        .accessibilityHint(showsChevron ? "Shows game information" : "Selects this game")
    }

    private var phaseSummary: String {
        let phases = Set(game.checkpoints.map(\.phase))
        return [
            phases.contains(.opening) ? "Opening" : nil,
            phases.contains(.middlegame) ? "Middlegame" : nil,
            phases.contains(.endgame) ? "Endgame" : nil,
        ].compactMap { $0 }.joined(separator: " · ")
    }
}

private struct GameFixtureRow: View {
    let game: GameFixture
    let showsChevron: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "checkerboard.rectangle")
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 34)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text("\(game.white) – \(game.black)")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text("\(game.result) · \(game.coverage)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(Rectangle())
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(game.white) versus \(game.black), \(game.result). \(game.coverage).")
        .accessibilityHint(showsChevron ? "Shows game information" : "Selects this game")
    }
}

private struct GameFixture: Identifiable {
    let id: Int
    let white: String
    let black: String
    let result: String
    let coverage: String
    let event: String
    let date: String
    let source: String
    let coverageDetail: String

    static let samples = [
        GameFixture(
            id: 1,
            white: "A. Moreno",
            black: "L. Chen",
            result: "1–0",
            coverage: "castling · checks",
            event: "Training Coverage Sample",
            date: "2024.05.18",
            source: "Fixture PGN",
            coverageDetail: "Castling, captures, checks, and source-square disambiguation"
        ),
        GameFixture(
            id: 2,
            white: "S. Patel",
            black: "J. Evans",
            result: "½–½",
            coverage: "captures · disambiguation",
            event: "Training Coverage Sample",
            date: "2023.11.04",
            source: "Fixture PGN",
            coverageDetail: "Pawn and piece captures, check suffixes, and source-square disambiguation"
        ),
        GameFixture(
            id: 3,
            white: "M. Rossi",
            black: "K. Novak",
            result: "0–1",
            coverage: "promotion · mate",
            event: "Training Coverage Sample",
            date: "2022.08.27",
            source: "Fixture PGN",
            coverageDetail: "Promotion choices, checking promotions, and checkmate suffixes"
        ),
        GameFixture(
            id: 4,
            white: "D. Okafor",
            black: "R. Silva",
            result: "1–0",
            coverage: "en passant · endgame",
            event: "Training Coverage Sample",
            date: "2024.02.10",
            source: "Fixture PGN",
            coverageDetail: "En passant, king movement, pawn races, and endgame checks"
        ),
    ]

    static func game(withID id: Int?) -> GameFixture {
        samples.first(where: { $0.id == id }) ?? samples[0]
    }
}

struct GameInfoPreviewView: View {
    @Environment(\.dismiss) private var dismiss
    let gameID: Int?
    let showsDismissButton: Bool
    let catalogGame: TrainingCatalogGame?
    let practiceConfigurationSummary: String?
    let onStartPractice: (() -> Void)?
    let onCustomizePractice: (() -> Void)?

    init(
        gameID: Int? = nil,
        showsDismissButton: Bool = true,
        catalogGame: TrainingCatalogGame? = nil,
        practiceConfigurationSummary: String? = nil,
        onStartPractice: (() -> Void)? = nil,
        onCustomizePractice: (() -> Void)? = nil
    ) {
        self.gameID = gameID
        self.showsDismissButton = showsDismissButton
        self.catalogGame = catalogGame
        self.practiceConfigurationSummary = practiceConfigurationSummary
        self.onStartPractice = onStartPractice
        self.onCustomizePractice = onCustomizePractice
    }

    private var game: GameFixture {
        GameFixture.game(withID: gameID)
    }

    var body: some View {
        Group {
            if showsDismissButton {
                contextualPresentation
            } else {
                gameInfoContent
            }
        }
        .overlay(alignment: .topLeading) {
            Text("Game Info")
                .font(.caption2)
                .frame(width: 1, height: 1)
                .opacity(0.01)
                .allowsHitTesting(false)
                .accessibilityIdentifier("game-info-root")
        }
    }

    private var contextualPresentation: some View {
        NavigationStack {
            gameInfoContent
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                            .accessibilityIdentifier("game-info-done")
                    }
                }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 440)
        #else
        .presentationDetents([.medium, .large])
        #endif
    }

    private var gameInfoContent: some View {
        List {
            if let catalogGame {
                Section("Game") {
                    LabeledContent("Catalog entry", value: catalogGame.gameNumberLabel)
                    if let rating = catalogGame.whiteRating {
                        LabeledContent("White rating", value: rating)
                    }
                    if let rating = catalogGame.blackRating {
                        LabeledContent("Black rating", value: rating)
                    }
                    LabeledContent("Result", value: catalogGame.result)
                }
            } else {
                Section("Players") {
                    LabeledContent("White", value: game.white)
                    LabeledContent("Black", value: game.black)
                    LabeledContent("Result", value: game.result)
                }
            }

            Section(catalogGame == nil ? "Game" : "Details") {
                LabeledContent("Event", value: catalogGame?.event ?? game.event)
                LabeledContent("Date", value: catalogGame?.date ?? game.date)
                LabeledContent("Opening", value: catalogGame?.opening ?? "Not listed")
                if let catalogGame {
                    LabeledContent("Time control", value: catalogGame.timeControl)
                } else {
                    LabeledContent("Source", value: game.source)
                }
            }

            Section("Notation coverage") {
                Text(catalogGame.map(catalogCoverageDescription) ?? game.coverageDetail)
                    .fixedSize(horizontal: false, vertical: true)
                if let catalogGame {
                    Text(catalogPhaseDescription(catalogGame))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if let catalogGame {
                Section("Why it is included") {
                    Text(catalogGame.summary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Section {
                    Text("All metadata on this screen is a design fixture.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Game Info")
        .safeAreaInset(edge: .bottom, spacing: 0) {
            practiceActions
        }
    }

    @ViewBuilder
    private var practiceActions: some View {
        if let practiceConfigurationSummary,
           let onStartPractice,
           let onCustomizePractice {
            VStack(spacing: 8) {
                Button(action: onStartPractice) {
                    PrimaryActionLabel(
                        "Practice This Game",
                        subtitle: practiceConfigurationSummary,
                        symbol: "play.fill"
                    )
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("practice-this-game")

                Button(action: onCustomizePractice) {
#if os(macOS)
                    Label("Customize…", systemImage: "slider.horizontal.3")
                        .font(.body.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
#else
                    Label("Customize…", systemImage: "slider.horizontal.3")
                        .font(.subheadline.weight(.semibold))
#endif
                }
                .buttonStyle(.plain)
                .foregroundStyle(.tint)
                .accessibilityIdentifier("customize-this-game")
            }
            .frame(maxWidth: 560)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(.bar)
            .overlay(alignment: .top) {
                Divider()
            }
        }
    }

    private func catalogCoverageDescription(_ game: TrainingCatalogGame) -> String {
        game.featureTags
            .map(\.rawValue)
            .sorted()
            .joined(separator: ", ")
    }

    private func catalogPhaseDescription(_ game: TrainingCatalogGame) -> String {
        let phases = Set(game.checkpoints.map(\.phase))
        let labels = [
            phases.contains(.opening) ? "Opening" : nil,
            phases.contains(.middlegame) ? "Middlegame" : nil,
            phases.contains(.endgame) ? "Endgame" : nil,
        ].compactMap { $0 }
        return "Practice starts: \(labels.joined(separator: ", "))"
    }
}

struct ImportPGNExplanationView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 40, weight: .medium))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)

                    VStack(spacing: 8) {
                        Text("Import PGN")
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier("import-pgn-title")
                        Text("Import your own games with the Full Game Library in a future update.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    FluencySection("Planned workflow") {
                        VStack(alignment: .leading, spacing: 14) {
                            Label("Choose a PGN file or paste PGN text", systemImage: "doc.text")
                            Label("Validate and preview the included games", systemImage: "checkmark.seal")
                            Label("Add approved games to your training library", systemImage: "books.vertical")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Text("Import PGN is a Full Game Library feature. It does not read or save files in this version.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: 560)
                .padding(FluencyDesign.pagePadding)
                .frame(maxWidth: .infinity)
            }
            .safeAreaInset(edge: .bottom) {
                Button("Done") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .frame(maxWidth: 420)
                    .padding(.horizontal, FluencyDesign.pagePadding)
                    .padding(.vertical, 10)
                    .background(.bar)
                    .accessibilityIdentifier("import-pgn-done")
            }
            .navigationTitle("Import PGN")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 470)
        #else
        .presentationDetents(dynamicTypeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        #endif
        .accessibilityIdentifier("import-pgn-explanation")
    }
}
