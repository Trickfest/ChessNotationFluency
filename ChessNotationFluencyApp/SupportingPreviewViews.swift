import ChessNotationFluencyCore
import Accessibility
import SwiftUI
import UniformTypeIdentifiers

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

struct LibraryPreviewView: View {
    @Bindable var model: FluencyPrototypeModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var regularColumnVisibility: NavigationSplitViewVisibility = .all
    @State private var practiceCustomizationGame: TrainingCatalogGame?
    @State private var pendingImportedGameDeletion: TrainingCatalogGame?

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
        let scoped = catalogGames.filter { game in
            switch model.libraryScope {
            case .all: true
            case .included: !game.isImported
            case .imported: game.isImported
            }
        }
        guard !model.librarySearchText.isEmpty else { return scoped }
        return scoped.filter { game in
            [
                game.displayTitle,
                game.gameNumberLabel,
                game.opening,
                game.event,
                game.summary,
                game.white,
                game.black,
            ]
                .contains { $0.localizedCaseInsensitiveContains(model.librarySearchText) }
        }
    }

    private var selectedCatalogGame: TrainingCatalogGame? {
        filteredCatalogGames.first(where: { $0.id == model.selectedCatalogLibraryGameID })
            ?? filteredCatalogGames.first
    }

    private var deletionAlertPresented: Binding<Bool> {
        Binding(
            get: { pendingImportedGameDeletion != nil },
            set: { if !$0 { pendingImportedGameDeletion = nil } }
        )
    }

    var body: some View {
        libraryPresentation
    }

    private var libraryLayout: some View {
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
            .navigationDestination(isPresented: gameInfoPresentation(inSingleColumn: usesSingleColumnLibrary)) {
                if model.isUsingDesignFixtures {
                    GameInfoPreviewView(gameID: model.selectedLibraryGameID, showsDismissButton: false)
                } else {
                    catalogGameInfo(for: selectedCatalogGame, showsDismissButton: false)
                }
            }
            .onAppear {
                if !usesSingleColumnLibrary {
                    regularColumnVisibility = .all
                }
            }
            .onChange(of: usesSingleColumnLibrary) { _, usesSingleColumn in
                if !usesSingleColumn {
                    regularColumnVisibility = .all
                }
            }
        }
    }

    private var libraryNavigation: some View {
        libraryLayout
        .navigationTitle("Library")
        .accessibilityIdentifier("library-root")
        .modifier(
            DebouncedLibrarySearchModifier(
                searchText: $model.librarySearchText,
                prompt: "Search games",
                pendingSearchText: $model.librarySearchDraft
            )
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
        .onChange(of: model.libraryScope) { _, _ in
            if !filteredCatalogGames.contains(where: {
                $0.id == model.selectedCatalogLibraryGameID
            }) {
                model.selectedCatalogLibraryGameID = filteredCatalogGames.first?.id
            }
        }
        .onChange(of: model.pgnImportStatus) { _, status in
            if case let .succeeded(addedCount, _) = status, addedCount > 0 {
                model.libraryScope = .imported
            }
        }
        .onChange(of: model.importedCatalogGameCount) { previous, current in
            if current <= previous,
               model.libraryScope == .imported,
               !filteredCatalogGames.contains(where: {
                   $0.id == model.selectedCatalogLibraryGameID
               }) {
                model.selectedCatalogLibraryGameID = filteredCatalogGames.first?.id
            }
        }
    }

    private func gameInfoPresentation(inSingleColumn singleColumn: Bool) -> Binding<Bool> {
        Binding(
            get: { singleColumn && model.isLibraryGameInfoRequested },
            set: { presented in
                // An inline detail replaces the push at wide widths. Its removal
                // must not be mistaken for the learner explicitly going Back.
                if singleColumn { model.isLibraryGameInfoRequested = presented }
            }
        )
    }

    private var libraryPresentation: some View {
        libraryNavigation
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
        .alert(
            "Delete Imported Game?",
            isPresented: deletionAlertPresented,
            presenting: pendingImportedGameDeletion
        ) { game in
            Button("Delete Game", role: .destructive) {
                Task { await model.deleteImportedGame(game) }
            }
            Button("Cancel", role: .cancel) {}
        } message: { game in
            Text("\(game.white) – \(game.black) will be removed from this device and your private iCloud library.")
        }
    }

    private var compactCatalogLibrary: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FluencyDesign.sectionSpacing) {
                libraryHeader
                libraryScopePicker
                importButton

                FluencySection {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(filteredCatalogGames.enumerated()), id: \.element.id) { index, game in
                            Button {
                                model.selectedCatalogLibraryGameID = game.id
                                model.isLibraryGameInfoRequested = true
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
        List(selection: Binding(
            get: { model.selectedCatalogLibraryGameID },
            set: { selection in
                model.selectedCatalogLibraryGameID = selection
                if selection != nil { model.isLibraryGameInfoRequested = true }
            }
        )) {
            Section {
                libraryScopePicker
            }

            Section {
                importButton
            }

            Section {
                ForEach(filteredCatalogGames) { game in
                    CatalogGameRow(game: game, showsChevron: false)
                        .tag(game.id)
                        .accessibilityIdentifier("library-game-number-\(game.gameNumber)")
                }
            } header: {
                Text("\(model.libraryScope.title) · \(filteredCatalogGames.count)")
            } footer: {
                Text(model.libraryScope.footer)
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
                },
                onDeleteImportedGame: game.isImported ? {
                    pendingImportedGameDeletion = game
                } : nil
            )
        } else {
            GameInfoPreviewView(
                showsDismissButton: showsDismissButton,
                catalogGame: nil
            )
        }
    }

    private var libraryScopePicker: some View {
        Picker("Games", selection: $model.libraryScope) {
            ForEach(LibraryGameScope.allCases) { scope in
                Text(scope.title).tag(scope)
            }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("library-game-scope")
    }

    private var catalogScopeDescription: String {
        switch model.libraryScope {
        case .all:
            "\(model.includedCatalogGameCount) included and \(model.importedCatalogGameCount) imported games"
        case .included:
            "\(model.includedCatalogGameCount) included games"
        case .imported:
            "\(model.importedCatalogGameCount) imported games"
        }
    }

    private var compactFixtureLibrary: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FluencyDesign.sectionSpacing) {
                libraryHeader
                importButton
                FluencySection {
                    VStack(spacing: 0) {
                        ForEach(Array(GameFixture.samples.enumerated()), id: \.element.id) { index, game in
                            Button {
                                model.selectedLibraryGameID = game.id
                                model.isLibraryGameInfoRequested = true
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
        List(selection: Binding(
            get: { model.selectedLibraryGameID },
            set: { selection in
                model.selectedLibraryGameID = selection
                if selection != nil { model.isLibraryGameInfoRequested = true }
            }
        )) {
            Section { importButton }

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
            eyebrow: "Game library",
            title: "Real positions, chosen for coverage.",
            detail: model.isUsingDesignFixtures
                ? "The initial library favors useful notation situations over famous names."
                : "\(catalogScopeDescription) provide varied opening, middlegame, and endgame practice."
        )
    }

    private var importButton: some View {
        Button {
            model.presentImportPGN()
        } label: {
            Label("Import PGN…", systemImage: "square.and.arrow.down")
        }
        .fluencyProminentButtonStyle()
        .disabled(!model.isPGNImportUnlocked)
        .help(model.pgnImportAvailabilityDescription)
        .accessibilityHint(model.pgnImportAvailabilityDescription)
        .accessibilityIdentifier("import-pgn-action")
    }

    private var fixtureCatalogNote: some View {
        Text("Game names and coverage labels are design fixtures, not the selected v1 catalog.")
            .font(.footnote)
            .foregroundStyle(.primary)
    }

    private var catalogNote: some View {
        Label(
            "\(model.includedCatalogGameCount) included · \(model.importedCatalogGameCount) imported",
            systemImage: "checkmark.seal"
        )
        .font(.footnote)
        .foregroundStyle(.primary)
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
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                if model.fullGameLibraryStore.canRetryAvailability {
                    Button("Try Again") {
                        Task { await model.fullGameLibraryStore.retryAvailability() }
                    }
                    .fluencyProminentButtonStyle()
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
                    .fluencyProminentButtonStyle()
                    .disabled(!model.fullGameLibraryStore.canPurchase)
                    .accessibilityIdentifier("library-purchase-full-game-library")
                }
            }
        }
    }
}

private struct DebouncedLibrarySearchModifier: ViewModifier {
    @Binding var searchText: String
    let prompt: String
    @Binding var pendingSearchText: String

    private var placement: SearchFieldPlacement {
        #if os(iOS)
        .navigationBarDrawer(displayMode: .always)
        #else
        .automatic
        #endif
    }

    func body(content: Content) -> some View {
        content
            .searchable(
                text: $pendingSearchText,
                placement: placement,
                prompt: prompt
            )
            .task(id: pendingSearchText) {
                if pendingSearchText.isEmpty {
                    searchText = ""
                    return
                }

                do {
                    try await Task.sleep(for: .milliseconds(300))
                } catch {
                    return
                }

                searchText = pendingSearchText
            }
    }
}

enum LibraryGameScope: String, CaseIterable, Identifiable {
    case all
    case included
    case imported

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "All"
        case .included: "Included"
        case .imported: "Imported"
        }
    }

    var footer: String {
        switch self {
        case .all: "Included CC0 games and your private imported games."
        case .included: "CC0 games selected for notation and phase coverage."
        case .imported: "Personal games synchronized through the app’s private iCloud storage."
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
            Image(systemName: game.isImported ? "tray.and.arrow.down" : "checkerboard.rectangle")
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
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(phaseSummary)
                    .font(.caption)
                    .foregroundStyle(.primary)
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
                    .foregroundStyle(.primary)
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
    let onDeleteImportedGame: (() -> Void)?

    init(
        gameID: Int? = nil,
        showsDismissButton: Bool = true,
        catalogGame: TrainingCatalogGame? = nil,
        practiceConfigurationSummary: String? = nil,
        onStartPractice: (() -> Void)? = nil,
        onCustomizePractice: (() -> Void)? = nil,
        onDeleteImportedGame: (() -> Void)? = nil
    ) {
        self.gameID = gameID
        self.showsDismissButton = showsDismissButton
        self.catalogGame = catalogGame
        self.practiceConfigurationSummary = practiceConfigurationSummary
        self.onStartPractice = onStartPractice
        self.onCustomizePractice = onCustomizePractice
        self.onDeleteImportedGame = onDeleteImportedGame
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
                Section(catalogGame.isImported ? "Players" : "Game") {
                    if catalogGame.isImported {
                        LabeledContent("White", value: catalogGame.white)
                        LabeledContent("Black", value: catalogGame.black)
                    } else {
                        LabeledContent("Catalog entry", value: catalogGame.gameNumberLabel)
                    }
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

            if catalogGame?.isImported == true, let onDeleteImportedGame {
                Section {
                    Button("Delete Imported Game…", role: .destructive) {
                        onDeleteImportedGame()
                    }
                    .accessibilityIdentifier("delete-imported-game")
                }
            }

            Section("Notation coverage") {
                Text(catalogGame.map(catalogCoverageDescription) ?? game.coverageDetail)
                    .fixedSize(horizontal: false, vertical: true)
                if let catalogGame {
                    Text(catalogPhaseDescription(catalogGame))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if catalogGame == nil {
                Section {
                    Text("All metadata on this screen is a design fixture.")
                        .font(.footnote)
                        .foregroundStyle(.primary)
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
                .fluencyProminentButtonStyle()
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

struct ImportPGNView: View {
    @Bindable var model: FluencyPrototypeModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverEnabled
    @State private var pgnText = ""
    @State private var isFileImporterPresented = false

    private var pgnType: UTType {
        UTType(filenameExtension: "pgn") ?? .plainText
    }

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
                        Text("Paste one or more games, or choose a PGN file. Each game is validated before it is saved.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    FluencySection("PGN text") {
                        VStack(alignment: .leading, spacing: 12) {
                            TextEditor(text: $pgnText)
                                .font(.system(.body, design: .monospaced))
                                .frame(height: 180)
                                .padding(8)
                                .background(.background, in: RoundedRectangle(cornerRadius: 8))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(.separator)
                                }
                                .accessibilityLabel("PGN text")
                                .accessibilityIdentifier("import-pgn-text")
                                .onChange(of: pgnText) { _, newValue in
                                    if !newValue.isEmpty {
                                        model.resetPGNImportStatus()
                                    }
                                }

                            HStack {
                                Button("Choose PGN File…") {
                                    isFileImporterPresented = true
                                }
                                .fluencySecondaryButtonStyle()
                                .accessibilityIdentifier("choose-pgn-file")

                                Spacer()

                                Button("Import") {
                                    Task {
                                        await model.importPGN(text: pgnText)
                                        if case .succeeded = model.pgnImportStatus {
                                            pgnText = ""
                                        }
                                    }
                                }
                                .fluencyProminentButtonStyle()
                                .disabled(!canSubmitImport)
                                .accessibilityRespondsToUserInteraction(
                                    canSubmitImport,
                                    isEnabled: canSubmitImport
                                )
                                .accessibilityIdentifier("import-pgn-submit")
                            }
                        }
                    }

                    importStatus

                    Text("Imported games are private, survive Reset Statistics, and synchronize across your devices through the app’s iCloud storage.")
                        .font(.footnote)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: 560)
                .padding(FluencyDesign.pagePadding)
                .frame(maxWidth: .infinity)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        #if os(macOS)
                        Text("Done")
                        #else
                        Image(systemName: "checkmark")
                            .font(.title3.bold())
                            .frame(minWidth: 36, minHeight: 30)
                        #endif
                    }
                    .fluencyProminentButtonStyle()
                    .accessibilityLabel("Done")
                    .accessibilityIdentifier("import-pgn-close")
                }
            }
            .navigationTitle("Import PGN")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 470)
        #else
        .presentationDetents([.large])
        #endif
        .fileImporter(
            isPresented: $isFileImporterPresented,
            allowedContentTypes: [pgnType],
            allowsMultipleSelection: false
        ) { result in
            guard case let .success(urls) = result, let url = urls.first else {
                if case let .failure(error) = result {
                    model.reportPGNImportFailure(error.localizedDescription)
                }
                return
            }
            Task {
                if let selectedText = await model.loadPGNText(from: url) {
                    pgnText = selectedText
                }
            }
        }
        .accessibilityIdentifier("import-pgn-sheet")
        .onChange(of: model.pgnImportStatus) { _, status in
            guard isVoiceOverEnabled,
                  let message = importAnnouncement(for: status)
            else { return }
            AccessibilityNotification.Announcement(message).post()
        }
    }

    @ViewBuilder
    private var importStatus: some View {
        switch model.pgnImportStatus {
        case .idle:
            EmptyView()
        case .importing:
            HStack(spacing: 10) {
                ProgressView()
                Text("Validating and saving…")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("import-pgn-status")
        case let .succeeded(addedCount, duplicateCount):
            Label(successMessage(addedCount: addedCount, duplicateCount: duplicateCount), systemImage: "checkmark.circle.fill")
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("import-pgn-status")
        case let .failed(message):
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("import-pgn-status")
        }
    }

    private func importAnnouncement(for status: PGNImportStatus) -> String? {
        switch status {
        case .idle, .importing:
            nil
        case let .succeeded(addedCount, duplicateCount):
            successMessage(addedCount: addedCount, duplicateCount: duplicateCount)
        case let .failed(message):
            "Import failed. \(message)"
        }
    }

    private func successMessage(addedCount: Int, duplicateCount: Int) -> String {
        if addedCount == 0 {
            return duplicateCount == 1
                ? "That game is already in your library."
                : "Those \(duplicateCount) games are already in your library."
        }
        let added = addedCount == 1 ? "1 game imported." : "\(addedCount) games imported."
        guard duplicateCount > 0 else { return added }
        let duplicates = duplicateCount == 1 ? "1 duplicate skipped." : "\(duplicateCount) duplicates skipped."
        return "\(added) \(duplicates)"
    }

    private var canSubmitImport: Bool {
        !pgnText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && model.pgnImportStatus != .importing
    }
}
