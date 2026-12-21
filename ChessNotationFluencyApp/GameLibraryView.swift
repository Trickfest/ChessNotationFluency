import ChessNotationFluencyCore
import SwiftUI
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

struct GameLibraryView: View {
    @Bindable var model: FluencyAppModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var regularColumnVisibility: NavigationSplitViewVisibility = .all
    @State private var practiceCustomizationGame: TrainingCatalogGame?
    @State private var pendingImportedGameDeletion: TrainingCatalogGame?
    #if os(macOS)
    @State private var singleColumnDuringResize: Bool?
    #endif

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
        model.combinedTrainingCatalog?.games ?? []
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

    private enum DeletionAlert {
        case confirmation(TrainingCatalogGame)
        case failure(String)

        var title: String {
            switch self {
            case .confirmation: "Delete Imported Game?"
            case .failure: "Couldn’t Delete Game"
            }
        }
    }

    private var deletionAlert: DeletionAlert? {
        if let pendingImportedGameDeletion { return .confirmation(pendingImportedGameDeletion) }
        return model.importedGameDeletionFailureMessage.map(DeletionAlert.failure)
    }

    private var deletionAlertPresented: Binding<Bool> {
        Binding(
            get: { deletionAlert != nil },
            set: { presented in
                guard !presented else { return }
                if pendingImportedGameDeletion != nil {
                    pendingImportedGameDeletion = nil
                } else {
                    model.importedGameDeletionFailureMessage = nil
                }
            }
        )
    }

    var body: some View {
        libraryPresentation
    }

    private var libraryLayout: some View {
        GeometryReader { geometry in
            #if os(macOS)
            let usesSingleColumnLibrary = singleColumnDuringResize ?? (geometry.size.width < minimumListDetailWidth)
            #else
            let usesSingleColumnLibrary = usesCompactNavigation
                || geometry.size.width < minimumListDetailWidth
            #endif

            searchableLibrary(singleColumn: usesSingleColumnLibrary)
                .navigationDestination(isPresented: gameInfoPresentation(inSingleColumn: usesSingleColumnLibrary)) {
                    if model.isUsingDesignFixtures {
                        GameInfoView(gameID: model.selectedLibraryGameID, showsDismissButton: false)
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
                #if os(macOS)
                // Dismantling the outline while AppKit is resizing it can
                // trigger a stale row lookup in viewDidEndLiveResize. Keep
                // its layout until the drag ends, then use the final width.
                .onReceive(NotificationCenter.default.publisher(for: NSWindow.willStartLiveResizeNotification)) { note in
                    guard (note.object as? NSWindow)?.isMainWindow == true else { return }
                    singleColumnDuringResize = usesSingleColumnLibrary
                }
                .onReceive(NotificationCenter.default.publisher(for: NSWindow.didEndLiveResizeNotification)) { _ in
                    singleColumnDuringResize = nil
                }
                #endif
        }
    }

    @ViewBuilder
    private func searchableLibrary(singleColumn: Bool) -> some View {
        let content = Group {
            if singleColumn {
                model.isUsingDesignFixtures ? AnyView(compactFixtureLibrary) : AnyView(compactCatalogLibrary)
            } else {
                model.isUsingDesignFixtures ? AnyView(regularFixtureLibrary) : AnyView(regularCatalogLibrary)
            }
        }
        #if os(iOS)
        if singleColumn && !usesCompactNavigation {
            // A narrow detail pane beside the app sidebar can suppress the
            // navigation drawer. Keep the search field in the pane itself.
            content.safeAreaInset(edge: .top, spacing: 0) {
                LibrarySearchField(text: $model.librarySearchDraft)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12)
                    .background(.regularMaterial)
            }
        } else {
            content.searchable(
                text: $model.librarySearchDraft,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search games"
            )
        }
        #else
        content.searchable(text: $model.librarySearchDraft, prompt: "Search games")
        #endif
    }

    private var libraryNavigation: some View {
        libraryLayout
        .navigationTitle("Library")
        .accessibilityIdentifier("library-root")
        .modifier(
            DebouncedLibrarySearchModifier(
                searchText: $model.librarySearchText,
                pendingSearchText: $model.librarySearchDraft
            )
        )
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

    private func catalogGameInfo(
        for game: TrainingCatalogGame?,
        showsDismissButton: Bool
    ) -> some View {
        Group {
            if let game {
                GameInfoView(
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
                GameInfoView(
                    showsDismissButton: showsDismissButton,
                    catalogGame: nil
                )
            }
        }
        // On a compact iPhone, Game Info is pushed on top of the library list.
        // Present alerts from the visible detail, not the covered list.
        .alert(
            deletionAlert?.title ?? "",
            isPresented: deletionAlertPresented,
            presenting: deletionAlert
        ) { alert in
            switch alert {
            case let .confirmation(game):
                Button("Delete Game", role: .destructive) {
                    Task { await model.deleteImportedGame(game) }
                }
                Button("Cancel", role: .cancel) {}
            case .failure:
                Button("OK", role: .cancel) {}
            }
        } message: { alert in
            switch alert {
            case let .confirmation(game):
                Text("\(game.white) – \(game.black)\n\n\(model.importedGameDeletionDetail)")
            case let .failure(message):
                Text(message)
            }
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
        GameInfoView(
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
        .help("Add a personal game from PGN text or a file.")
        .accessibilityHint("Add a personal game from PGN text or a file.")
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

}

#if os(iOS)
private struct LibrarySearchField: UIViewRepresentable {
    @Binding var text: String

    func makeUIView(context: Context) -> UISearchBar {
        let bar = UISearchBar()
        bar.searchBarStyle = .minimal
        bar.placeholder = "Search games"
        let field = bar.searchTextField
        field.autocorrectionType = .no
        field.addAction(UIAction { [weak field, $text] _ in
            $text.wrappedValue = field?.text ?? ""
        }, for: .editingChanged)
        field.addAction(UIAction { [weak field] _ in
            field?.resignFirstResponder()
        }, for: .editingDidEndOnExit)
        return bar
    }

    func updateUIView(_ bar: UISearchBar, context: Context) {
        if bar.text != text { bar.text = text }
    }
}
#endif

private struct DebouncedLibrarySearchModifier: ViewModifier {
    @Binding var searchText: String
    @Binding var pendingSearchText: String

    func body(content: Content) -> some View {
        content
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

struct GameFixture: Identifiable {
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
