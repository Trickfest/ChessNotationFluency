import ChessCore
import ChessNotationFluencyCore
import ChessUI
import SwiftUI

enum FluencyDestination: String, CaseIterable, Identifiable {
    case home
    case practice
    case progress
    case library
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: "Home"
        case .practice: "Practice"
        case .progress: "Progress"
        case .library: "Library"
        case .settings: "Settings"
        }
    }

    var symbol: String {
        switch self {
        case .home: "house"
        case .practice: "square.and.pencil"
        case .progress: "chart.line.uptrend.xyaxis"
        case .library: "books.vertical"
        case .settings: "gearshape"
        }
    }
}

enum PracticeJourney: Equatable {
    case browsing
    case playAndRecord
    case training
    case summary(endedEarly: Bool)
}

enum LiveMoveReplayStage: String {
    case idle
    case restored
    case animating
}

enum PGNImportStatus: Equatable {
    case idle
    case importing
    case succeeded(addedCount: Int, duplicateCount: Int)
    case failed(String)
}

private struct ActivePracticeProfileSession {
    let context: FluencyProfileSessionContext
    let historyGeneration: UInt64
}

enum PracticeDirection: String, CaseIterable, Identifiable {
    case mixed = "Mixed"
    case boardToSAN = "Board to SAN"
    case sanToBoard = "SAN to Board"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .mixed: "Read and play your moves; watch and write the opponent’s."
        case .boardToSAN: "Watch the move, then write its notation."
        case .sanToBoard: "Read the notation, then play the move."
        }
    }

    var symbol: String {
        switch self {
        case .mixed: "arrow.left.arrow.right"
        case .boardToSAN: "eye"
        case .sanToBoard: "hand.tap"
        }
    }

    var accessibilityIdentifier: String {
        switch self {
        case .mixed: "direction-mixed"
        case .boardToSAN: "direction-board-to-san"
        case .sanToBoard: "direction-san-to-board"
        }
    }
}

enum PracticeLength: String, CaseIterable, Identifiable {
    case threeRounds = "3 rounds"
    case fiveRounds = "5 rounds"
    case tenRounds = "10 rounds"
    case fullGame = "Full Game"

    var id: String { rawValue }

    var coreLength: TrainingSessionLength {
        switch self {
        case .threeRounds: .rounds(.three)
        case .fiveRounds: .rounds(.five)
        case .tenRounds: .rounds(.ten)
        case .fullGame: .fullGame
        }
    }

    init(_ length: TrainingSessionLength) {
        switch length {
        case .rounds(.three): self = .threeRounds
        case .rounds(.five): self = .fiveRounds
        case .rounds(.ten): self = .tenRounds
        case .fullGame: self = .fullGame
        }
    }
}

enum PracticePerspective: String, CaseIterable, Identifiable {
    case white = "White"
    case black = "Black"

    var id: String { rawValue }
}

enum PracticeAnswerMethod: String, CaseIterable, Identifiable {
    case type = "Type"
    case multipleChoice = "Multiple Choice"

    var id: String { rawValue }
}

enum PracticePhase: String, CaseIterable, Identifiable {
    case any = "Any"
    case opening = "Opening"
    case middlegame = "Middlegame"
    case endgame = "Endgame"

    var id: String { rawValue }
}

private struct LiveExerciseTiming {
    let exerciseIdentifier: String
    private(set) var elapsedActiveSeconds: TimeInterval = 0
    private(set) var resumedAt: Date?

    init(exerciseIdentifier: String, startedAt: Date) {
        self.exerciseIdentifier = exerciseIdentifier
        resumedAt = startedAt
    }

    mutating func pause(at date: Date) {
        guard let resumedAt else { return }
        elapsedActiveSeconds += max(0, date.timeIntervalSince(resumedAt))
        self.resumedAt = nil
    }

    mutating func resume(at date: Date) {
        guard resumedAt == nil else { return }
        resumedAt = date
    }

    func elapsed(at date: Date) -> TimeInterval {
        elapsedActiveSeconds + (resumedAt.map { max(0, date.timeIntervalSince($0)) } ?? 0)
    }
}

@MainActor
@Observable
final class FluencyAppModel {
    var profileGateState: ProfileGateState?
    var selectedDestination: FluencyDestination = .home
    var journey: PracticeJourney = .browsing
    var isPausePresented = false
    var isGameInfoPresented = false
    var isImportPGNPresented = false
    var isMobileSettingsPresented = false
    var isDesignBrowserPresented = false

    var direction: PracticeDirection = .mixed
    var perspective: PracticePerspective = .white
    var answerMethod: PracticeAnswerMethod = .type
    var phase: PracticePhase = .any
    var practiceLength: PracticeLength = .threeRounds
    var moveCount: Int {
        get {
            switch practiceLength {
            case .threeRounds: 3
            case .fiveRounds: 5
            case .tenRounds: 10
            case .fullGame: 0
            }
        }
        set {
            practiceLength = switch newValue {
            case 5: .fiveRounds
            case 10: .tenRounds
            case 0: .fullGame
            default: .threeRounds
            }
        }
    }
    var sanEntry = ""
    var isKeypadVisible = true
    var selectedChoice: String?
    var selectedLibraryGameID: Int? = 1
    var selectedCatalogLibraryGameID: String?
    // In-process browsing state belongs above the adaptive tab/sidebar shells.
    // Resizing must not reset a pending query or the learner's detail route.
    var librarySearchDraft = ""
    var librarySearchText = ""
    var libraryScope: LibraryGameScope = .all
    var isLibraryGameInfoRequested = false

    var progressState: ProgressDesignState = .populated
    var profileLocation: ProfileLocation = .iCloud
    var isPracticeUnavailable = false
    var trainingState: TrainingDesignState = .keypadWhiteMiddlegame
    var trainingFeedbackContext: TrainingFeedbackContext = .endgameChoice
    var trainingBoardAttemptContext: TrainingBoardAttemptContext = .whiteOpening

    private(set) var isUsingDesignFixtures = false
    private(set) var trainingCatalog: TrainingCatalog?
    private(set) var liveSelection: TrainingCatalogSelection?
    private(set) var liveEngine: TrainingSessionEngine?
    private(set) var liveChoiceSet: SANChoiceSet?
    private(set) var liveSessionError: String?
    private(set) var liveBoardRevision = 0
    private(set) var liveAnimatedMove: Move?
    private(set) var liveBoardFENOverride: String?
    private(set) var isReplayingLiveMove = false
    private(set) var liveMoveReplayStage: LiveMoveReplayStage = .idle
    private(set) var liveMoveAccessibilityAnnouncement: TrainingMoveAccessibilityAnnouncement?
    private(set) var liveInputState = SANInputState()
    private(set) var rememberedPracticeState = RememberedPracticeState.initial
    private(set) var activeProfile: FluencyProfile
    private(set) var profileStoragePlacement: FluencyProfileStoragePlacement?
    private(set) var isProfileWaitingForICloud = false
    private(set) var completedPracticeSession: CompletedPracticeSession?
    private(set) var isResettingStatistics = false
    private(set) var resetStatisticsFailureMessage: String?
    var isPracticeResetNoticePresented = false
    var importedGameDeletionFailureMessage: String?
    private(set) var importedGameRecords = [ImportedGameRecord]()
    private(set) var pgnImportStatus: PGNImportStatus = .idle
    let physicalKeyboardMonitor = PhysicalKeyboardMonitor()
    var hasPhysicalKeyboard: Bool {
        forcedPhysicalKeyboardAvailability ?? physicalKeyboardMonitor.isPhysicalKeyboardAvailable
    }
    // One owner across window reconstruction, not one writer per view.
    private(set) var scoresheet = PlayController(hints: RecordingHints())

    @ObservationIgnored private var presentationTask: Task<Void, Never>?
    @ObservationIgnored private var liveMoveAccessibilityAnnouncementSequence: UInt64 = 0
    @ObservationIgnored private var boardReplayTask: Task<Void, Never>?
    @ObservationIgnored private var correctAdvanceTask: Task<Void, Never>?
    @ObservationIgnored private var practiceStore = RememberedPracticeStore()
    @ObservationIgnored private var profileStore: FluencyProfileDocumentStore?
    @ObservationIgnored private var importedGameStore: ImportedGameDocumentStore?
    @ObservationIgnored private var isFunctionalTest = false
    private var isPreparingProfile = false
    private var isMutatingImportedGames = false
    @ObservationIgnored private var needsProfileEnvironmentRefresh = false
    @ObservationIgnored private var isRefreshingProfileFromICloud = false
    @ObservationIgnored private var functionalGameID: String?
    @ObservationIgnored private var functionalGameNumber: Int?
    @ObservationIgnored private var functionalCheckpointID: String?
    @ObservationIgnored private var forcedPhysicalKeyboardAvailability: Bool?
    @ObservationIgnored private var forcedKeypadShown = false
    @ObservationIgnored private var presentationDelay: Duration = .milliseconds(425)
    @ObservationIgnored private var correctAdvanceDelayOverride: Duration?
    @ObservationIgnored private var isVoiceOverEnabled = false
    @ObservationIgnored private var forcedVoiceOverEnabled: Bool?
    @ObservationIgnored private var liveSessionGeneration: UInt64 = 0
    @ObservationIgnored private var currentSessionSeed: UInt64 = 0x434E_4601
    @ObservationIgnored private var activePracticeProfileSession: ActivePracticeProfileSession?
    @ObservationIgnored private var activeExerciseTiming: LiveExerciseTiming?

    var designScenario: DesignScenario = .home
    var designColorScheme: DesignColorScheme = .system
    var designTypeSize: DesignTypeSize = .system
    var designIncreasedContrast = false
    var designReduceTransparency = false
    var designReduceMotion = false

    var hasProfile: Bool { profileGateState == nil }

    var profileStorageDescription: String {
        if isProfileWaitingForICloud {
            return "On This Device · waiting for iCloud"
        }
        return switch profileStoragePlacement {
        case .iCloud: "iCloud"
        case .local: "On This Device"
        case nil: "Preparing"
        }
    }

    var profileStorageDetail: String {
        if isProfileWaitingForICloud {
            if profileStoragePlacement == .iCloud {
                return "Your downloaded profile remains available while the app waits for iCloud."
            }
            return "This existing local profile remains available. It will move to the app’s private iCloud storage automatically when iCloud is ready."
        }
        return switch profileStoragePlacement {
        case .iCloud:
            "Practice history is saved in the app’s private iCloud storage and is not exposed as a file in iCloud Drive."
        case .local:
            "iCloud is disabled or signed out, so practice history is saved privately on this device."
        case nil:
            "The app is preparing its private profile storage."
        }
    }

    var isLiveTrainingSession: Bool {
        !isUsingDesignFixtures && liveEngine != nil
    }

    var isPracticeStartBlockedByStorage: Bool {
        isPreparingProfile || isResettingStatistics
    }

    var canResetStatistics: Bool {
        if isUsingDesignFixtures { return true }
        return profileStore != nil
            && journey == .browsing
            && activeProfile.hasPracticeHistory
            && !isResettingStatistics
    }

    var resetStatisticsAvailabilityDetail: String {
        if isUsingDesignFixtures {
            return "This fixture previews the active-profile reset. It does not delete data."
        }
        if journey != .browsing {
            return "Finish or end the current practice session before resetting statistics."
        }
        if !activeProfile.hasPracticeHistory {
            return "There is no practice history to reset."
        }
        return "Reset permanently deletes saved exercises and recent sessions. Your profile and practice choices are kept."
    }

    var liveSessionPhase: String {
        liveEngine?.phase.rawValue ?? "none"
    }

    var liveProgressTitle: String? {
        guard let engine = liveEngine,
              let exercise = engine.currentExercise
        else { return nil }
        return "Round \(exercise.roundNumber) of \(engine.requestedRoundCount)"
    }

    var liveProgressSubtitle: String? {
        guard let engine = liveEngine else { return nil }
        let exerciseNumber = min(engine.results.count + 1, engine.requestedExerciseCount)
        let phaseLabel = engine.configuration.length.isFullGame
            ? "Full Game"
            : (liveSelection.map { practicePhase($0.checkpoint.phase).rawValue }
                ?? practicePhase(engine.configuration.phase).rawValue)
        let side = engine.configuration.perspective == .white ? "White" : "Black"
        return "Exercise \(exerciseNumber) of \(engine.requestedExerciseCount) · \(phaseLabel) · \(side)"
    }

    var liveDisplayedBoardFEN: String {
        if let liveBoardFENOverride { return liveBoardFENOverride }
        guard let position = liveEngine?.position else { return "none" }
        return FENSerializer().fen(from: position)
    }

    var activeCatalogGame: TrainingCatalogGame? {
        liveSelection?.game
    }

    var combinedTrainingCatalog: TrainingCatalog? {
        guard let bundled = trainingCatalog else { return nil }
        guard !importedGameRecords.isEmpty else { return bundled }
        let firstImportedNumber = bundled.games.count + 1
        let imported = importedGameRecords.enumerated().map { offset, record in
            record.catalogGame(gameNumber: firstImportedNumber + offset)
        }
        return TrainingCatalog(
            schemaVersion: bundled.schemaVersion,
            sourceArchiveURL: bundled.sourceArchiveURL,
            minimumRating: bundled.minimumRating,
            games: bundled.games + imported
        )
    }

    var includedCatalogGameCount: Int {
        trainingCatalog?.games.count ?? 0
    }

    var importedCatalogGameCount: Int {
        importedGameRecords.count
    }

    var importedGameDeletionDetail: String {
        if importedGameStore?.placement == .iCloud {
            return "The game will be removed from your private library. Other devices update when iCloud syncs."
        }
        return "The game will be removed from this device. If it’s also in your private iCloud library, the deletion will sync when iCloud is available."
    }

    var completedLiveResults: [TrainingExerciseResult] {
        completedPracticeSession?.completion.results
            ?? liveEngine?.completion?.results
            ?? liveEngine?.results
            ?? []
    }

    var completedRoundCount: Int {
        completedPracticeSession?.completion.completedRoundCount
            ?? liveEngine?.completion?.completedRoundCount
            ?? liveEngine?.completedRoundCount
            ?? 0
    }

    var requestedRoundCount: Int {
        completedPracticeSession?.completion.requestedRoundCount ?? liveEngine?.requestedRoundCount ?? 0
    }

    var requestedExerciseCount: Int {
        completedPracticeSession?.completion.requestedExerciseCount ?? liveEngine?.requestedExerciseCount ?? 0
    }

    var completedSessionWasFullGame: Bool {
        completedPracticeSession?.configuration.length.isFullGame == true
    }

    var completedDirectionBreakdown: String? {
        guard !isUsingDesignFixtures else { return nil }
        let boardToSAN = completedLiveResults.filter { $0.direction == .boardToSAN }.count
        let sanToBoard = completedLiveResults.filter { $0.direction == .sanToBoard }.count
        return "\(boardToSAN) Watch & Write · \(sanToBoard) Read & Play"
    }

    var canReplayLiveMove: Bool {
        guard let engine = liveEngine,
              engine.currentDirection == .boardToSAN
        else { return false }
        switch engine.phase {
        case .awaitingSAN, .showingCorrection:
            return true
        case .completedExercise:
            return liveExerciseAnswerWasRevealed
        default:
            return false
        }
    }

    var canRevealLiveAnswer: Bool {
        liveEngine?.canRevealAnswer == true
    }

    var liveRevealActionTitle: String {
        liveEngine?.currentDirection == .sanToBoard ? "Show Move" : "Show Answer"
    }

    var liveRevealedSAN: String? {
        guard case let .answerRevealed(canonicalSAN)? = liveEngine?.feedback else {
            return nil
        }
        return canonicalSAN
    }

    var liveExerciseAnswerWasRevealed: Bool {
        liveRevealedSAN != nil
    }

    var liveExerciseWasAnsweredCorrectly: Bool {
        guard let engine = liveEngine,
              engine.phase == .completedExercise,
              case .correct? = engine.feedback,
              engine.results.last?.exercise.id == engine.currentExercise?.id,
              engine.results.last?.resolution == .answeredCorrectly
        else { return false }
        return true
    }

    var liveRevealedContinuationTitle: String {
        guard let engine = liveEngine else { return "Continue" }
        return engine.results.count == engine.requestedExerciseCount
            ? "View Summary"
            : "Continue"
    }

    init() {
        activeProfile = try! FluencyProfile(
            displayName: "Fluency Profile",
            rememberedPracticeConfiguration: RememberedPracticeState.initial.configuration
        )
        profileGateState = .resolving

        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        let requestedScenario = Self.argumentValue(after: "-designState", in: arguments)
            .flatMap(DesignScenario.init(rawValue:))
            ?? Self.legacyScenario(in: arguments)

        if let requestedScenario {
            applyDesignScenario(requestedScenario)
        } else {
            initializeLiveExperience(arguments: arguments)
        }

        if let colorValue = Self.argumentValue(after: "-designColorScheme", in: arguments),
           let colorScheme = DesignColorScheme.allCases.first(where: {
               $0.rawValue.lowercased() == colorValue.lowercased()
           }) {
            designColorScheme = colorScheme
        }

        if let typeValue = Self.argumentValue(after: "-designDynamicType", in: arguments) {
            switch typeValue.lowercased() {
            case "xxxlarge", "xxxl": designTypeSize = .extraExtraExtraLarge
            case "accessibility3": designTypeSize = .accessibility3
            default: break
            }
        }

        designIncreasedContrast = arguments.contains("-designContrastIncreased")
        designReduceTransparency = arguments.contains("-designReduceTransparency")
        designReduceMotion = arguments.contains("-designReduceMotion")
        #else
        initializeLiveExperience(arguments: ProcessInfo.processInfo.arguments)
        #endif
    }

    var practiceSummary: String {
        practiceSummary(for: coreConfiguration)
    }

    var rememberedPracticeSummary: String {
        practiceSummary(for: rememberedPracticeState.configuration)
    }

    func updatePracticeDirection(_ newDirection: PracticeDirection) {
        direction = newDirection
        rememberCurrentPracticeConfiguration()
    }

    func updatePracticePerspective(_ newPerspective: PracticePerspective) {
        perspective = newPerspective
        rememberCurrentPracticeConfiguration()
    }

    func updatePracticeAnswerMethod(_ newAnswerMethod: PracticeAnswerMethod) {
        answerMethod = newAnswerMethod
        rememberCurrentPracticeConfiguration()
    }

    func updatePracticePhase(_ newPhase: PracticePhase) {
        phase = newPhase
        rememberCurrentPracticeConfiguration()
    }

    func updatePracticeLength(_ newLength: PracticeLength) {
        practiceLength = newLength
        rememberCurrentPracticeConfiguration()
    }

    private func practiceSummary(for configuration: TrainingSessionConfiguration) -> String {
        var values = [practiceDirection(configuration.mode).rawValue,
                      configuration.perspective == .white ? "White" : "Black"]
        if configuration.mode != .sanToBoard {
            values.append(configuration.answerMethod == .typed ? "Type" : "Multiple Choice")
        }
        if configuration.length.isFullGame {
            values.append("Full Game")
        } else {
            values.append(practicePhase(configuration.phase).rawValue)
            values.append(PracticeLength(configuration.length).rawValue)
        }
        return values.joined(separator: " · ")
    }

    func useFixtureProfile() {
        applyDesignScenario(.home)
    }

    func startPractice() {
        guard !isUsingDesignFixtures else {
            startFixturePractice()
            return
        }
        startLivePractice(configuration: coreConfiguration)
    }

    func startPractice(with game: TrainingCatalogGame) {
        guard !isUsingDesignFixtures else {
            startFixturePractice()
            return
        }
        startLivePractice(
            configuration: PracticeSelectionPolicy.normalizedConfiguration(
                for: game,
                preferred: coreConfiguration
            ),
            requiredGameID: game.id
        )
    }

    func startRememberedPractice() {
        guard hasProfile, journey == .browsing else { return }
        if isUsingDesignFixtures {
            applyDesignScenario(.trainingKeypadWhiteMiddlegame)
        } else {
            startLivePractice(configuration: rememberedPracticeState.configuration)
        }
    }

    func startRememberedPractice(with game: TrainingCatalogGame) {
        guard hasProfile, journey == .browsing else { return }
        if isUsingDesignFixtures {
            startFixturePractice()
        } else {
            startLivePractice(
                configuration: PracticeSelectionPolicy.normalizedConfiguration(
                    for: game,
                    preferred: rememberedPracticeState.configuration
                ),
                requiredGameID: game.id
            )
        }
    }

    func practiceAgain() {
        guard !isUsingDesignFixtures else {
            startPractice()
            return
        }
        let configuration = completedPracticeSession?.configuration
            ?? rememberedPracticeState.configuration
        startLivePractice(configuration: configuration)
    }

    private func startFixturePractice() {
        if direction == .sanToBoard {
            applyDesignScenario(
                perspective == .white
                    ? .trainingSANBoardWhiteOpening
                    : .trainingSANBoardBlackEndgame
            )
        } else if answerMethod == .multipleChoice {
            applyDesignScenario(.trainingChoiceWhiteEndgame)
        } else if perspective == .black {
            applyDesignScenario(.trainingKeypadBlackMiddlegame)
        } else {
            applyDesignScenario(.trainingKeypadWhiteMiddlegame)
        }
    }

    func pause() {
        if isLiveTrainingSession {
            cancelLiveMoveReplay()
            cancelAutomaticCorrectAdvance()
            presentationTask?.cancel()
            do {
                try liveEngine?.pause()
                activeExerciseTiming?.pause(at: Date())
            } catch {
                liveSessionError = String(describing: error)
            }
        }
        isPausePresented = true
    }

    func resume() {
        var shouldResumeCorrectAdvance = false
        if isLiveTrainingSession {
            do {
                try liveEngine?.resume()
                activeExerciseTiming?.resume(at: Date())
                if isLiveAutomaticPresentation {
                    scheduleAutomaticPresentationIfNeeded()
                } else if liveExerciseWasAnsweredCorrectly {
                    shouldResumeCorrectAdvance = true
                } else {
                    // Input and feedback states were already prepared before
                    // pausing. Do not run preparation again here: doing so
                    // would clear a partially entered SAN answer on resume.
                    liveBoardRevision += 1
                }
            } catch {
                liveSessionError = String(describing: error)
            }
        }
        isPausePresented = false
        if shouldResumeCorrectAdvance {
            scheduleAutomaticCorrectAdvanceIfNeeded()
        }
    }

    func endPractice() {
        if isLiveTrainingSession {
            cancelLiveMoveReplay()
            cancelAutomaticCorrectAdvance()
            presentationTask?.cancel()

            guard liveEngine?.hasLearnerActivity == true else {
                cancelUntouchedLivePractice()
                return
            }

            liveEngine?.finishEarly()

            let endedEarly = liveEngine?.completion?.reason == .stoppedEarly
            isPausePresented = false
            showLiveSummary(endedEarly: endedEarly)
            return
        }
        isPausePresented = false
        designScenario = .summaryEarly
        journey = .summary(endedEarly: true)
    }

    private func cancelUntouchedLivePractice() {
        liveEngine?.finishEarly()
        isPausePresented = false
        liveSessionGeneration &+= 1
        liveEngine = nil
        liveChoiceSet = nil
        liveAnimatedMove = nil
        liveMoveAccessibilityAnnouncement = nil
        activePracticeProfileSession = nil
        activeExerciseTiming = nil
        completedPracticeSession = nil
        journey = .browsing
    }

    func completeFixtureExercise() {
        designScenario = .trainingExerciseComplete
        trainingState = .exerciseComplete
        selectedChoice = nil
    }

    func finishFixtureSession() {
        designScenario = .summaryComplete
        journey = .summary(endedEarly: false)
    }

    func finishSummary() {
        cancelLiveMoveReplay(restoreBoard: false)
        cancelAutomaticCorrectAdvance()
        presentationTask?.cancel()
        liveSessionGeneration &+= 1
        liveEngine = nil
        liveChoiceSet = nil
        liveAnimatedMove = nil
        liveMoveAccessibilityAnnouncement = nil
        activePracticeProfileSession = nil
        activeExerciseTiming = nil
        journey = .browsing
        selectedDestination = .home
    }

    func showProgress() {
        journey = .browsing
        selectedDestination = .progress
    }

    func configurePractice() {
        guard journey == .browsing else { return }
        designScenario = direction == .sanToBoard
            ? .practiceSANToBoard
            : .practiceBoardToSAN
        selectedDestination = .practice
    }

    var canOpenPlayAndRecord: Bool {
        hasProfile && journey == .browsing && !isPracticeStartBlockedByStorage
            && !isImportPGNPresented && !isMutatingImportedGames
    }

    func openPlayAndRecord() {
        guard canOpenPlayAndRecord else { return }
        #if DEBUG
        if isUsingDesignFixtures {
            applyDesignScenario(.gameSetup)
            return
        }
        #endif
        journey = .playAndRecord
    }

    func exitPlayAndRecord() {
        guard journey == .playAndRecord, !scoresheet.playing else { return }
        if isProfileWaitingForICloud { needsProfileEnvironmentRefresh = true }
        selectedDestination = .home
        journey = .browsing
    }

    func presentImportPGN() {
        guard journey != .playAndRecord else { return }
        pgnImportStatus = .idle
        isImportPGNPresented = true
    }

    func importPGN(text: String) async {
        guard !isPreparingProfile, !isMutatingImportedGames else {
            pgnImportStatus = .failed("Personal game storage is busy. Please try again in a moment.")
            return
        }

        pgnImportStatus = .importing
        do {
            let outcome = try await saveImportedPGN(text)
            pgnImportStatus = .succeeded(
                addedCount: outcome.added.count,
                duplicateCount: outcome.duplicateCount
            )
        } catch {
            pgnImportStatus = .failed(error.localizedDescription)
        }
    }

    /// Only an explicit copy crosses from the local scoresheet to the Library.
    /// In particular, don't queue work for a possibly different iCloud account.
    func saveCompletedGame(_ pgn: String) async throws -> String {
        guard !isUsingDesignFixtures, journey == .playAndRecord, scoresheet.playing,
              let game = scoresheet.sheet, game.finished, game.ply > 0, !scoresheet.busy
        else { throw PlayError("Finish a game with at least one move first.") }
        let outcome = try await saveImportedPGN(pgn, from: game.revision)
        return outcome.added.isEmpty ? "This game is already in your Library." : "Saved to Library."
    }

    private func saveImportedPGN(_ text: String, from revision: GameRevision? = nil) async throws -> ImportedGameSaveOutcome {
        guard let importedGameStore, !isPreparingProfile, !isMutatingImportedGames else {
            throw PlayError("Personal game storage is unavailable. Please try again in a moment.")
        }
        isMutatingImportedGames = true
        defer { finishImportedGameMutation() }
        let prepared = try await Task.detached {
            try ImportedGameImporter().prepare(pgnText: text)
        }.value
        if let revision {
            guard scoresheet.sheet?.revision == revision, !scoresheet.busy, scoresheet.playing else {
                throw PlayError("The game changed. Review it before saving a copy.")
            }
            guard !needsProfileEnvironmentRefresh, !isProfileWaitingForICloud else {
                throw PlayError("Return Home to refresh your Library, then reopen the game and save again.")
            }
        }
        let outcome = try await Task.detached { try importedGameStore.save(prepared.games) }.value
        importedGameRecords = importedGameStore.records
        if let firstAdded = outcome.added.first {
            selectedCatalogLibraryGameID = firstAdded.id
        }
        return outcome
    }

    func loadPGNText(from url: URL) async -> String? {
        let didAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didAccess { url.stopAccessingSecurityScopedResource() }
        }
        do {
            let text = try await Task.detached {
                try String(contentsOf: url, encoding: .utf8)
            }.value
            pgnImportStatus = .idle
            return text
        } catch {
            pgnImportStatus = .failed("The selected PGN file could not be read. \(error.localizedDescription)")
            return nil
        }
    }

    func resetPGNImportStatus() {
        guard pgnImportStatus != .importing else { return }
        pgnImportStatus = .idle
    }

    func reportPGNImportFailure(_ message: String) {
        pgnImportStatus = .failed(message)
    }

    func deleteImportedGame(_ game: TrainingCatalogGame) async {
        guard game.isImported else { return }
        guard let importedGameStore, !isPreparingProfile, !isMutatingImportedGames else {
            importedGameDeletionFailureMessage = "Personal game storage is busy. Please try again in a moment."
            return
        }
        isMutatingImportedGames = true
        defer { finishImportedGameMutation() }
        do {
            try await Task.detached {
                try importedGameStore.delete(identifier: game.id)
            }.value
            importedGameRecords = importedGameStore.records
            if selectedCatalogLibraryGameID == game.id {
                selectedCatalogLibraryGameID = combinedTrainingCatalog?.games.first?.id
            }
        } catch {
            importedGameRecords = importedGameStore.records
            importedGameDeletionFailureMessage = "The deletion could not finish. \(error.localizedDescription)"
        }
    }

    private func finishImportedGameMutation() {
        isMutatingImportedGames = false
        resumePendingProfileEnvironmentRefresh()
    }

    func resumePendingProfileEnvironmentRefresh() {
        guard needsProfileEnvironmentRefresh,
              journey == .browsing,
              !isPreparingProfile,
              !isResettingStatistics,
              !isMutatingImportedGames
        else { return }
        needsProfileEnvironmentRefresh = false
        Task { @MainActor [weak self] in
            await self?.prepareProfileIfNeeded(forceRefresh: true)
            await self?.refreshProfileFromICloudIfAvailable()
        }
    }

    func quickPractice() {
        startRememberedPractice()
    }

    func appendSAN(_ component: String) {
        if isLiveTrainingSession, let token = SANKeypadToken(rawValue: component) {
            liveInputState.append(token)
            sanEntry = liveInputState.answer
            return
        }
        sanEntry.append(component)
    }

    func deleteSANCharacter() {
        if isLiveTrainingSession {
            liveInputState.backspace()
            sanEntry = liveInputState.answer
            return
        }
        guard !sanEntry.isEmpty else { return }
        sanEntry.removeLast()
    }

    func clearSAN() {
        if isLiveTrainingSession {
            liveInputState.clear()
        }
        sanEntry = ""
    }

    func replaceSANEntry(_ value: String) {
        sanEntry = value
        guard isLiveTrainingSession else { return }
        liveInputState.replaceAnswer(with: value)
    }

    /// Feeds non-text-field hardware-key events into the same exact SAN buffer
    /// used by the app keypad and editable system field.
    func appendPhysicalSANText(_ text: String) {
        guard isLiveTrainingSession,
              isLiveTypedSANInput,
              !isReplayingLiveMove
        else { return }
        liveInputState.appendPhysicalKeyboardText(text)
        sanEntry = liveInputState.answer
    }

    /// Keeps the success confirmation readable before automatic advancement.
    /// VoiceOver receives a longer hold so its announcement is not immediately
    /// displaced by the next exercise.
    func automaticCorrectAdvanceAccessibilityChanged(isVoiceOverEnabled: Bool) {
        let effectiveValue = forcedVoiceOverEnabled ?? isVoiceOverEnabled
        guard self.isVoiceOverEnabled != effectiveValue else { return }
        self.isVoiceOverEnabled = effectiveValue
        if liveExerciseWasAnsweredCorrectly {
            scheduleAutomaticCorrectAdvanceIfNeeded()
        }
    }

    func showKeypad() {
        guard isLiveTrainingSession else {
            isKeypadVisible = true
            return
        }
        liveInputState.setVisibilityOverride(.forcedShown)
        isKeypadVisible = liveInputState.isAppKeypadVisible
    }

    func hideKeypad() {
        guard isLiveTrainingSession else {
            isKeypadVisible = false
            return
        }
        guard liveInputState.isPhysicalKeyboardConnected else {
            // Touch-only practice always uses the app-owned response deck. Do
            // not permit a hidden state that would fall back to the oversized
            // generic software keyboard and resize the fixed training stage.
            liveInputState.setVisibilityOverride(.automatic)
            isKeypadVisible = true
            return
        }
        liveInputState.setVisibilityOverride(.forcedHidden)
        isKeypadVisible = liveInputState.isAppKeypadVisible
    }

    func toggleKeypad() {
        isKeypadVisible ? hideKeypad() : showKeypad()
    }

    func physicalKeyboardAvailabilityChanged(_ isAvailable: Bool) {
        guard !isUsingDesignFixtures, forcedPhysicalKeyboardAvailability == nil else { return }
        liveInputState.setPhysicalKeyboardConnected(isAvailable)
        if !isAvailable,
           liveInputState.visibilityOverride == .forcedHidden {
            // A disconnected keyboard must never strand a touch device with
            // neither the app keypad nor a usable fixed input surface.
            liveInputState.setVisibilityOverride(.automatic)
        }
        isKeypadVisible = liveInputState.isAppKeypadVisible
    }

    func previewSubmit() {
        if isLiveTrainingSession {
            submitLiveSAN(sanEntry)
            return
        }
        switch trainingState {
        case .typedWhiteOpening:
            trainingFeedbackContext = .openingTyped
            applyDesignScenarioPreservingFeedbackContext(.trainingCorrection)
            sanEntry = "b5"
        case .keypadWhiteMiddlegame:
            trainingFeedbackContext = .middlegameTyped
            applyDesignScenarioPreservingFeedbackContext(.trainingCorrection)
        case .keypadBlackMiddlegame:
            trainingFeedbackContext = .blackMiddlegameTyped
            applyDesignScenarioPreservingFeedbackContext(.trainingCorrection)
        case .correction:
            applyDesignScenarioPreservingFeedbackContext(.trainingCorrect)
        case .incorrect:
            applyDesignScenario(.trainingChoiceWhiteEndgame)
        case .correct:
            completeFixtureExercise()
        default:
            break
        }
    }

    func selectFixtureChoice(_ choice: String) {
        if isLiveTrainingSession {
            guard isLiveMultipleChoiceInput else { return }
            selectedChoice = choice
            submitLiveSAN(choice)
            return
        }
        trainingFeedbackContext = .endgameChoice
        selectedChoice = choice
        applyDesignScenario(
            choice == "g8=Q+"
                ? .trainingCorrect
                : .trainingIncorrect
        )
        selectedChoice = choice
    }

    func previewBoardAttempt(isLegal: Bool) {
        guard trainingState == .sanBoardWhiteOpening
                || trainingState == .sanBoardBlackEndgame else { return }
        trainingBoardAttemptContext = trainingState == .sanBoardBlackEndgame
            ? .blackEndgame
            : .whiteOpening

        guard isLegal else {
            applyDesignScenarioPreservingBoardAttemptContext(.trainingIllegalMove)
            return
        }

        // Phase 3 previews the accepted-move presentation only. Matching the
        // attempted move against the requested SAN remains Phase 4 work.
        trainingFeedbackContext = trainingBoardAttemptContext == .blackEndgame
            ? .blackEndgameBoard
            : .whiteOpeningBoard
        applyDesignScenarioPreservingFeedbackContext(.trainingCorrect)
    }

    func submitBoardAttempt(_ attempt: ChessBoardMoveAttempt) {
        guard isLiveTrainingSession else {
            previewBoardAttempt(isLegal: attempt.isLegal)
            return
        }
        guard isLiveBoardInputEnabled, !isReplayingLiveMove else { return }
        cancelAutomaticCorrectAdvance()
        do {
            let assessment = try liveEngine?.submitBoardMove(attempt.move)
            liveAnimatedMove = assessment == .correct ? attempt.move : nil
            liveBoardRevision += 1
            if assessment == .correct {
                if recordLatestCompletedExerciseIfNeeded() {
                    scheduleAutomaticCorrectAdvanceIfNeeded()
                }
            }
        } catch {
            liveSessionError = String(describing: error)
        }
    }

    /// Replays the current Watch & Write move without touching session state,
    /// prior attempts, the scoresheet, or a partially entered SAN answer.
    func replayLiveMove() {
        guard canReplayLiveMove,
              let exercise = liveEngine?.currentExercise
        else { return }

        cancelAutomaticCorrectAdvance()
        cancelLiveMoveReplay(restoreBoard: false)
        isReplayingLiveMove = true
        liveMoveReplayStage = .restored
        liveAnimatedMove = nil
        liveBoardFENOverride = FENSerializer().fen(from: exercise.preMovePosition)
        liveBoardRevision += 1

        boardReplayTask = Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                // Keep the restored position visible long enough for a captured
                // piece to reappear before ChessUI animates the source move.
                try await Task.sleep(for: .milliseconds(900))
                try Task.checkCancellation()
                guard self.canReplayLiveMove,
                      self.liveEngine?.currentExercise?.id == exercise.id
                else {
                    self.cancelLiveMoveReplay()
                    return
                }

                self.liveBoardFENOverride = nil
                self.liveMoveReplayStage = .animating
                self.liveAnimatedMove = exercise.record.move
                self.publishMoveAccessibilityAnnouncement(
                    for: exercise.record,
                    in: exercise.preMovePosition
                )
                self.liveBoardRevision += 1

                try await Task.sleep(for: .milliseconds(340))
                try Task.checkCancellation()
                self.isReplayingLiveMove = false
                self.liveMoveReplayStage = .idle
                self.boardReplayTask = nil
            } catch is CancellationError {
                // The action that cancelled the replay restores the authoritative
                // engine position, so the cancelled task has nothing else to do.
            } catch {
                self.liveSessionError = String(describing: error)
                self.cancelLiveMoveReplay()
            }
        }
    }

    /// Resolves the exercise as revealed rather than correct. Read & Play also
    /// animates the canonical source move so the learner can inspect it.
    func revealLiveAnswer() {
        guard canRevealLiveAnswer,
              let engine = liveEngine,
              let exercise = engine.currentExercise
        else { return }

        cancelAutomaticCorrectAdvance()
        cancelLiveMoveReplay()
        do {
            let canonicalSAN = try liveEngine?.revealAnswer()
            selectedChoice = exercise.answerMethod == .multipleChoice
                ? canonicalSAN
                : selectedChoice
            liveAnimatedMove = exercise.direction == .sanToBoard
                ? exercise.record.move
                : nil
            if exercise.direction == .sanToBoard {
                publishMoveAccessibilityAnnouncement(
                    for: exercise.record,
                    in: exercise.preMovePosition
                )
            }
            liveBoardRevision += 1
            _ = recordLatestCompletedExerciseIfNeeded()
        } catch {
            liveSessionError = String(describing: error)
        }
    }

    /// Returns the next board animation exactly once.
    ///
    /// Board revisions also occur for focus, pause, and phase synchronization.
    /// Clearing the move as the view consumes it prevents those unrelated
    /// revisions from replaying a move the learner has already watched.
    func consumeLiveAnimatedMove() -> Move? {
        defer { liveAnimatedMove = nil }
        return liveAnimatedMove
    }

    func retryFixture() {
        switch trainingState {
        case .wrongMove, .illegalMove:
            applyDesignScenario(
                trainingBoardAttemptContext == .blackEndgame
                    ? .trainingSANBoardBlackEndgame
                    : .trainingSANBoardWhiteOpening
            )
        case .incorrect:
            applyDesignScenario(.trainingChoiceWhiteEndgame)
        case .correction:
            applyDesignScenarioPreservingFeedbackContext(.trainingCorrect)
        default:
            break
        }
    }

    func continueFixture() {
        if isLiveTrainingSession {
            continueLiveSession()
            return
        }
        switch trainingState {
        case .orientation:
            applyDesignScenario(.trainingSANBoardBlackEndgame)
        case .opponentMoving:
            applyDesignScenario(.trainingKeypadWhiteMiddlegame)
        case .correct:
            completeFixtureExercise()
        case .exerciseComplete:
            finishFixtureSession()
        default:
            break
        }
    }

    private func initializeLiveExperience(arguments: [String]) {
        isUsingDesignFixtures = false
        designScenario = .home
        profileGateState = .resolving
        selectedDestination = .home
        journey = .browsing

        #if DEBUG
        isFunctionalTest = arguments.contains("-functionalUITest")
        if isFunctionalTest {
            let directory = FluencyProfileRuntimeEnvironment.testDirectory(arguments)
                .appending(path: "PlayAndRecord")
            let hintKey = "test.recording.reviewHint." + directory.deletingLastPathComponent().lastPathComponent
            let store = GameStore(directory: directory)
            scoresheet = PlayController(store: store, hints: RecordingHints(key: hintKey))
            if let moves = Self.argumentValue(after: "-functionalRecordedMoves", in: arguments) {
                scoresheet.prepareTestRecording = {
                    try await store.prepareTestRecording(moves, draw: arguments.contains("-functionalAgreedDraw"),
                                                         board: arguments.contains("-functionalRecordingBoard"))
                }
            }
        }
        practiceStore = isFunctionalTest ? .ephemeral : RememberedPracticeStore()
        functionalGameID = Self.argumentValue(after: "-functionalGameID", in: arguments)
        functionalGameNumber = Self.argumentValue(after: "-functionalGameNumber", in: arguments)
            .flatMap(Int.init)
        functionalCheckpointID = Self.argumentValue(after: "-functionalCheckpointID", in: arguments)
        if arguments.contains("-functionalKeyboardConnected") {
            forcedPhysicalKeyboardAvailability = true
        } else if arguments.contains("-functionalKeyboardDisconnected") {
            forcedPhysicalKeyboardAvailability = false
        }
        forcedKeypadShown = arguments.contains("-functionalKeypadShown")
        if arguments.contains("-functionalVoiceOverEnabled") {
            forcedVoiceOverEnabled = true
            isVoiceOverEnabled = true
        }
        if let delay = Self.argumentValue(after: "-functionalPresentationDelay", in: arguments)
            .flatMap(Double.init) {
            presentationDelay = .milliseconds(Int64(max(0, delay) * 1_000))
        } else if isFunctionalTest {
            presentationDelay = .zero
        }
        if let delay = Self.argumentValue(after: "-functionalCorrectAdvanceDelay", in: arguments)
            .flatMap(Double.init) {
            correctAdvanceDelayOverride = .milliseconds(Int64(max(0, delay) * 1_000))
        }
        #else
        practiceStore = RememberedPracticeStore()
        #endif

        rememberedPracticeState = practiceStore.load()
        #if DEBUG
        // Functional tests force a direction so their focused assertions do
        // not depend on the product's remembered/default Step 16 mode.
        if let functionalMode = Self.argumentValue(after: "-functionalMode", in: arguments) {
            let mode: TrainingMode? = switch functionalMode.lowercased() {
            case "mixed": .mixed
            case "boardtosan", "board-to-san": .boardToSAN
            case "santoboard", "san-to-board": .sanToBoard
            default: nil
            }
            if let mode {
                let configuration = rememberedPracticeState.configuration
                rememberedPracticeState.configuration = TrainingSessionConfiguration(
                    mode: mode,
                    perspective: configuration.perspective,
                    answerMethod: configuration.answerMethod,
                    phase: configuration.phase,
                    length: configuration.length
                )
            }
        }
        #endif
        applyDraftConfiguration(rememberedPracticeState.configuration)

        do {
            let catalog = try TrainingCatalog.bundled()
            trainingCatalog = catalog
            if selectedCatalogLibraryGameID == nil
                || !catalog.games.contains(where: { $0.id == selectedCatalogLibraryGameID }) {
                selectedCatalogLibraryGameID = catalog.games.first?.id
            }
            isPracticeUnavailable = false

            if let forcedCheckpointID = functionalCheckpointID,
               let game = functionalGameReference?.resolve(in: catalog),
               let checkpoint = game.checkpoints.first(where: { $0.id == forcedCheckpointID }) {
                perspective = checkpoint.perspective == .white ? .white : .black
                phase = practicePhase(checkpoint.phase)
                moveCount = 3
            }
        } catch {
            trainingCatalog = nil
            isPracticeUnavailable = true
            liveSessionError = "The included game catalog could not be loaded. \(error)"
        }

        liveInputState = SANInputState(
            isPhysicalKeyboardConnected: hasPhysicalKeyboard,
            visibilityOverride: forcedKeypadShown ? .forcedShown : .automatic
        )
        isKeypadVisible = liveInputState.isAppKeypadVisible
    }

    func prepareProfileIfNeeded(forceRefresh: Bool = false) async {
        guard !isUsingDesignFixtures, forceRefresh || profileStore == nil else { return }
        // An identity change can arrive during a session or a library write.
        // Defer it until the receiving store can take an up-to-date snapshot.
        guard journey == .browsing,
              !isPreparingProfile,
              !isResettingStatistics,
              !isMutatingImportedGames
        else {
            if forceRefresh { needsProfileEnvironmentRefresh = true }
            return
        }

        needsProfileEnvironmentRefresh = false
        isPreparingProfile = true
        if profileStore == nil {
            profileGateState = .resolving
        }
        defer {
            isPreparingProfile = false
            resumePendingProfileEnvironmentRefresh()
        }

        do {
            let environment = try await FluencyProfileRuntimeEnvironment.resolve(
                functionalTest: isFunctionalTest
            )

            // An already-open iCloud document is a usable downloaded copy.
            // Keep it available through a temporary account/network outage;
            // only a cold launch with no usable profile should show Retry.
            if case .temporarilyUnavailable = environment.cloudAvailability,
               profileStore != nil {
                isProfileWaitingForICloud = true
                reloadImportedGames()
                liveSessionError = nil
                return
            }

            let rememberedConfiguration = rememberedPracticeState.configuration
            let continuityProfile = profileStore == nil ? nil : activeProfile
            let store = try await Task.detached {
                try FluencyProfileDocumentStore.open(
                    localDirectory: environment.localDirectory,
                    cloudAvailability: environment.cloudAvailability,
                    continuityProfile: continuityProfile
                ) {
                    try FluencyProfile(
                        displayName: "Fluency Profile",
                        rememberedPracticeConfiguration: rememberedConfiguration
                    )
                }
            }.value

            profileStore = store
            activeProfile = store.profile
            profileStoragePlacement = store.placement
            isProfileWaitingForICloud = store.isAwaitingICloud

            rememberedPracticeState.configuration = activeProfile.rememberedPracticeConfiguration
            practiceStore.save(rememberedPracticeState)
            applyDraftConfiguration(rememberedPracticeState.configuration)
            liveSessionError = nil
            profileGateState = store.wasCreated && !isFunctionalTest ? .welcome : nil

            let libraryContinuity = importedGameStore?.continuitySnapshot()
            do {
                #if DEBUG
                // Exercise the window where Home is visible before the library is ready.
                if isFunctionalTest,
                   let delay = Self.argumentValue(
                       after: "-functionalImportedLibraryOpenDelay",
                       in: ProcessInfo.processInfo.arguments
                   ).flatMap(Double.init),
                   (0...10).contains(delay) {
                    try await Task.sleep(for: .seconds(delay))
                }
                #endif
                let importedStore = try await Task.detached {
                    try ImportedGameDocumentStore.open(
                        localDirectory: environment.localDirectory,
                        cloudAvailability: environment.cloudAvailability,
                        continuityRecords: libraryContinuity?.records ?? [],
                        continuityDeletions: libraryContinuity?.deletions ?? []
                    )
                }.value
                importedGameStore = importedStore
                importedGameRecords = importedStore.records
            } catch {
                importedGameStore = nil
                importedGameRecords = []
                liveSessionError = "Personal games could not be opened. \(error.localizedDescription)"
            }
        } catch FluencyProfileDocumentStoreError.cloudTemporarilyUnavailable {
            profileGateState = .unavailable
            liveSessionError = "iCloud is temporarily unavailable. No replacement profile was created."
        } catch {
            profileGateState = .unavailable
            liveSessionError = "The Fluency Profile could not be opened. \(error)"
        }
    }

    /// Requests iCloud's latest server representation on launch or foreground
    /// activation, but only while the learner is browsing. Active practice and
    /// its summary keep ownership of their in-memory profile state until a
    /// later safe activation. Network or provider failures do not invalidate
    /// the downloaded copy; normal iCloud synchronization remains active.
    func refreshProfileFromICloudIfAvailable() async {
        if profileStore?.placement == .local, isProfileWaitingForICloud, journey == .browsing,
           !isPreparingProfile, !isResettingStatistics, !isMutatingImportedGames {
            await prepareProfileIfNeeded(forceRefresh: true)
            return
        }
        guard !isUsingDesignFixtures,
              journey == .browsing,
              let profileStore,
              profileStore.placement == .iCloud,
              !isPreparingProfile,
              !isResettingStatistics,
              !isRefreshingProfileFromICloud
        else { return }

        isRefreshingProfileFromICloud = true
        defer { isRefreshingProfileFromICloud = false }

        do {
            _ = try await FileManager.default.fetchLatestRemoteVersionOfItem(
                at: profileStore.profileURL
            )
        } catch {
            // Offline and temporarily unreachable iCloud states are expected.
            // The downloaded document remains usable and automatic sync keeps
            // trying, so an explicit fetch failure is intentionally nonfatal.
        }

        guard self.profileStore === profileStore,
              journey == .browsing,
              !isResettingStatistics
        else { return }
        reloadProfile(from: profileStore)
        reloadImportedGames()
    }

    private func reloadImportedGames() {
        guard let importedGameStore, !isMutatingImportedGames else { return }
        do {
            importedGameRecords = try importedGameStore.reload()
        } catch {
            liveSessionError = "Personal games could not refresh from iCloud. \(error.localizedDescription)"
        }
    }

    private func reloadProfile(from profileStore: FluencyProfileDocumentStore) {
        guard self.profileStore === profileStore else { return }

        do {
            let reloadedProfile = try profileStore.reload()
            guard self.profileStore === profileStore else { return }

            activeProfile = reloadedProfile
            profileStoragePlacement = profileStore.placement
            isProfileWaitingForICloud = profileStore.isAwaitingICloud
            rememberedPracticeState.configuration = reloadedProfile.rememberedPracticeConfiguration
            practiceStore.save(rememberedPracticeState)
            if journey == .browsing {
                applyDraftConfiguration(rememberedPracticeState.configuration)
            }
            if profileGateState == .unavailable {
                profileGateState = nil
            }
        } catch FluencyProfileDocumentStoreError.historyGenerationChanged {
            // iCloud has surfaced a copy from before a reset we already observed.
            // Keep the last verified profile instead of showing the older history.
            isProfileWaitingForICloud = true
        } catch {
            liveSessionError = "The Fluency Profile could not refresh from iCloud. \(error)"
            if journey == .browsing {
                profileGateState = .unavailable
            }
        }
    }

    func retryProfileResolution() {
        Task { @MainActor [weak self] in
            await self?.prepareProfileIfNeeded(forceRefresh: true)
        }
    }

    func resetStatistics() async {
        guard !isUsingDesignFixtures,
              let profileStore,
              journey == .browsing,
              !isPreparingProfile,
              !isResettingStatistics
        else { return }

        isResettingStatistics = true
        resetStatisticsFailureMessage = nil
        defer {
            isResettingStatistics = false
            resumePendingProfileEnvironmentRefresh()
        }

        let expectedIdentifier = activeProfile.identifier
        do {
            _ = try await Task.detached {
                try profileStore.resetStatistics(
                    expectedProfileIdentifier: expectedIdentifier,
                    isPracticeSessionActive: false
                )
            }.value
            activeProfile = profileStore.profile
            liveSessionError = nil
        } catch {
            resetStatisticsFailureMessage = "The current profile could not be verified and reset. No practice history was deleted. Please try again."
        }
    }

    func retryResetStatistics() {
        Task { @MainActor [weak self] in
            await self?.resetStatistics()
        }
    }

    func clearResetStatisticsFailure() {
        resetStatisticsFailureMessage = nil
    }

    func completeOnboarding() {
        if isUsingDesignFixtures {
            applyDesignScenario(.home)
            return
        }
        guard profileStore != nil else { return }
        profileGateState = nil
    }

    private func updatePersistedProfile(
        expectedHistoryGeneration: UInt64? = nil,
        _ mutation: (inout FluencyProfile) throws -> Void
    ) throws {
        guard let profileStore else {
            throw FluencyProfileDocumentStoreError.cloudTemporarilyUnavailable
        }
        do {
            activeProfile = try profileStore.update(expectedHistoryGeneration: expectedHistoryGeneration, mutation)
        } catch FluencyProfileDocumentStoreError.currentProfileChanged {
            // The store rejected the write before applying the mutation.
            // Retry the intended change, never the stale whole-file snapshot.
            activeProfile = try profileStore.update(expectedHistoryGeneration: expectedHistoryGeneration, mutation)
        }
    }

    private func handleHistoryGenerationChange(during session: ActivePracticeProfileSession) {
        guard let updated = profileStore?.profile,
              updated.historyGeneration > session.historyGeneration
        else {
            liveSessionError = "The latest practice history isn’t available yet. Try again after iCloud syncs."
            return
        }

        // Do not let an old in-flight exercise be retried into the new history.
        finishSummary()
        liveSelection = nil
        completedPracticeSession = nil
        isPausePresented = false
        isGameInfoPresented = false
        activeProfile = updated
        rememberedPracticeState.configuration = updated.rememberedPracticeConfiguration
        practiceStore.save(rememberedPracticeState)
        applyDraftConfiguration(rememberedPracticeState.configuration)
        liveSessionError = nil
        isPracticeResetNoticePresented = true
    }

    private func startLivePractice(
        configuration requestedConfiguration: TrainingSessionConfiguration,
        requiredGameID: String? = nil
    ) {
        guard !isPracticeStartBlockedByStorage else { return }
        cancelAutomaticCorrectAdvance()
        liveSessionGeneration &+= 1
        guard let trainingCatalog = combinedTrainingCatalog else {
            isPracticeUnavailable = true
            liveSessionError = "The included game catalog is unavailable."
            selectedDestination = .practice
            return
        }

        cancelLiveMoveReplay(restoreBoard: false)
        presentationTask?.cancel()
        liveSessionError = nil
        selectedChoice = nil
        sanEntry = ""
        liveChoiceSet = nil
        liveAnimatedMove = nil
        liveBoardFENOverride = nil
        liveMoveAccessibilityAnnouncement = nil

        var foundEligibleGame = false
        do {
            currentSessionSeed = functionalGameID == nil
                && functionalGameNumber == nil
                && functionalCheckpointID == nil
                ? UInt64.random(in: UInt64.min...UInt64.max)
                : 0x434E_4601
            let selection = try PracticeSelectionPolicy.select(
                from: trainingCatalog,
                configuration: requestedConfiguration,
                requiredGameID: requiredGameID,
                preferredCheckpoint: functionalCheckpointPreference,
                excludingImmediateRepeat: rememberedPracticeState.lastSelectedGameID,
                seed: currentSessionSeed
            )
            let input = try selection.sessionInput(configuration: requestedConfiguration)
            foundEligibleGame = true
            let startedAt = Date()
            try updatePersistedProfile { profile in
                profile.updateRememberedPracticeConfiguration(requestedConfiguration, at: startedAt)
            }
            liveSelection = selection
            liveEngine = TrainingSessionEngine(input: input)
            activePracticeProfileSession = ActivePracticeProfileSession(
                context: FluencyProfileSessionContext(
                    gameIdentifier: selection.game.id,
                    checkpointIdentifier: selection.checkpoint.id,
                    selectedPhase: selection.checkpoint.phase,
                    configuration: requestedConfiguration,
                    startedAt: startedAt
                ),
                historyGeneration: activeProfile.historyGeneration
            )
            activeExerciseTiming = nil
            completedPracticeSession = nil
            journey = .training
            isPausePresented = false
            liveBoardRevision += 1

            rememberedPracticeState = RememberedPracticeState(
                schemaVersion: RememberedPracticeState.currentSchemaVersion,
                configuration: requestedConfiguration,
                lastSelectedGameID: selection.game.id
            )
            practiceStore.save(rememberedPracticeState)
            applyDraftConfiguration(requestedConfiguration)

            liveInputState = SANInputState(
                isPhysicalKeyboardConnected: hasPhysicalKeyboard,
                visibilityOverride: forcedKeypadShown ? .forcedShown : .automatic
            )
            isKeypadVisible = liveInputState.isAppKeypadVisible
            scheduleAutomaticPresentationIfNeeded()
        } catch {
            liveEngine = nil
            liveSelection = nil
            activePracticeProfileSession = nil
            activeExerciseTiming = nil
            journey = .browsing
            selectedDestination = .practice
            // The catalog is still healthy; this particular configuration has no
            // eligible game. Keep the form usable so the learner can adjust it.
            isPracticeUnavailable = false
            liveSessionError = foundEligibleGame
                ? "The Fluency Profile could not start practice. \(error)"
                : "No included game supports that practice setup. \(error)"
        }
    }

    private var functionalCheckpointPreference: PracticeSelectionPolicy.PreferredCheckpoint? {
        guard let functionalGameReference, let functionalCheckpointID else { return nil }
        return PracticeSelectionPolicy.PreferredCheckpoint(
            game: functionalGameReference,
            checkpointID: functionalCheckpointID
        )
    }

    private var functionalGameReference: PracticeSelectionPolicy.GameReference? {
        if let functionalGameID {
            return .id(functionalGameID)
        }
        if let functionalGameNumber {
            return .number(functionalGameNumber)
        }
        return nil
    }

    private var coreConfiguration: TrainingSessionConfiguration {
        let mode: TrainingMode = switch direction {
            case .mixed: .mixed
            case .boardToSAN: .boardToSAN
            case .sanToBoard: .sanToBoard
        }
        return TrainingSessionConfiguration(
            mode: mode,
            perspective: perspective == .white ? .white : .black,
            answerMethod: answerMethod == .type ? .typed : .multipleChoice,
            phase: corePhase(phase),
            length: practiceLength.coreLength
        )
    }

    private func scheduleAutomaticPresentationIfNeeded() {
        cancelAutomaticCorrectAdvance()
        presentationTask?.cancel()
        guard let engine = liveEngine,
              engine.phase == .orienting
                || engine.phase == .presentingLearnerMove
                || engine.phase == .replayingOpponent
        else {
            prepareLiveInputIfNeeded()
            return
        }

        presentationTask = Task { @MainActor [weak self] in
            guard let self else { return }
            while let engine = self.liveEngine,
                  engine.phase == .orienting
                    || engine.phase == .presentingLearnerMove
                    || engine.phase == .replayingOpponent {
                if engine.phase == .presentingLearnerMove,
                   engine.currentDirection == .sanToBoard {
                    do {
                        try self.liveEngine?.advancePresentation()
                    } catch {
                        self.liveSessionError = String(describing: error)
                        return
                    }
                    self.liveBoardRevision += 1
                    continue
                }

                let presentationRecord = engine.presentationMove
                let preMovePosition = engine.position
                do {
                    try await Task.sleep(for: self.presentationDelay)
                    try Task.checkCancellation()
                    try self.liveEngine?.advancePresentation()
                    if self.liveEngine?.phase == .presentingLearnerMove,
                       self.liveEngine?.currentDirection == .sanToBoard {
                        // Read & Play has no learner-move presentation. Enter
                        // the interactive prompt before publishing the one
                        // revision that animates the opponent/orientation move.
                        // ChessUI blocks interaction while that move animates.
                        try self.liveEngine?.advancePresentation()
                    }
                } catch is CancellationError {
                    return
                } catch {
                    self.liveSessionError = String(describing: error)
                    return
                }
                self.liveAnimatedMove = presentationRecord?.move
                if let presentationRecord {
                    self.publishMoveAccessibilityAnnouncement(
                        for: presentationRecord,
                        in: preMovePosition
                    )
                }
                self.liveBoardRevision += 1
            }
            if self.liveEngine?.phase == .completed {
                self.showLiveSummary(endedEarly: false)
            } else {
                self.prepareLiveInputIfNeeded()
            }
        }
    }

    private func prepareLiveInputIfNeeded() {
        guard let engine = liveEngine else { return }
        if (engine.phase == .awaitingSAN || engine.phase == .awaitingBoardMove),
           let exercise = engine.currentExercise,
           activeExerciseTiming?.exerciseIdentifier != exercise.id {
            activeExerciseTiming = LiveExerciseTiming(
                exerciseIdentifier: exercise.id,
                startedAt: Date()
            )
        }
        if engine.phase == .awaitingSAN {
            sanEntry = ""
            liveInputState.clear()
            selectedChoice = nil
            if engine.currentExercise?.answerMethod == .multipleChoice,
               let exercise = engine.currentExercise {
                do {
                    liveChoiceSet = try SANDistractorGenerator().choices(
                        for: exercise.record.move,
                        in: exercise.preMovePosition,
                        seed: currentSessionSeed &+ UInt64(exercise.record.ply)
                    )
                } catch {
                    liveChoiceSet = nil
                    liveSessionError = "Plausible answers could not be prepared. \(error)"
                }
            } else {
                liveChoiceSet = nil
            }
        }
    }

    private func submitLiveSAN(_ submission: String) {
        guard let engine = liveEngine,
              engine.currentDirection == .boardToSAN,
              engine.phase == .awaitingSAN || engine.phase == .showingCorrection,
              !isReplayingLiveMove
        else { return }
        cancelAutomaticCorrectAdvance()
        cancelLiveMoveReplay()
        do {
            let assessment = try liveEngine?.submitSAN(submission)
            liveAnimatedMove = nil
            liveBoardRevision += 1
            if assessment?.isCorrect == true {
                if recordLatestCompletedExerciseIfNeeded() {
                    scheduleAutomaticCorrectAdvanceIfNeeded()
                }
            }
        } catch {
            liveSessionError = String(describing: error)
        }
    }

    private func continueLiveSession() {
        cancelAutomaticCorrectAdvance()
        guard let engine = liveEngine,
              engine.phase == .completedExercise,
              !isReplayingLiveMove,
              recordLatestCompletedExerciseIfNeeded()
        else { return }
        do {
            try liveEngine?.advancePresentation()
            liveBoardRevision += 1
            if liveEngine?.phase == .completed {
                presentationTask?.cancel()
                showLiveSummary(endedEarly: false)
            } else {
                scheduleAutomaticPresentationIfNeeded()
            }
        } catch {
            liveSessionError = String(describing: error)
        }
    }

    private func cancelLiveMoveReplay(restoreBoard: Bool = true) {
        let needsBoardRestore = liveBoardFENOverride != nil
        boardReplayTask?.cancel()
        boardReplayTask = nil
        isReplayingLiveMove = false
        liveMoveReplayStage = .idle
        liveBoardFENOverride = nil
        liveAnimatedMove = nil
        if restoreBoard && needsBoardRestore {
            liveBoardRevision += 1
        }
    }

    private func publishMoveAccessibilityAnnouncement(
        for record: TrainingMoveRecord,
        in preMovePosition: Position
    ) {
        liveMoveAccessibilityAnnouncementSequence &+= 1
        liveMoveAccessibilityAnnouncement = TrainingMoveAccessibilityAnnouncement(
            id: liveMoveAccessibilityAnnouncementSequence,
            text: TrainingMoveAccessibilityNarrator.narration(
                for: record,
                in: preMovePosition
            )
        )
    }

    private func scheduleAutomaticCorrectAdvanceIfNeeded() {
        cancelAutomaticCorrectAdvance()
        guard liveExerciseWasAnsweredCorrectly,
              let engine = liveEngine,
              let exerciseID = engine.currentExercise?.id,
              journey == .training,
              !isPausePresented
        else { return }

        let generation = liveSessionGeneration
        let completedResultCount = engine.results.count
        let delay = correctAdvanceDelayOverride
            ?? (isVoiceOverEnabled ? .milliseconds(1_800) : .milliseconds(600))

        correctAdvanceTask = Task { @MainActor [weak self] in
            do {
                try await Task.sleep(for: delay)
                try Task.checkCancellation()
                guard let self,
                      self.liveSessionGeneration == generation,
                      self.journey == .training,
                      !self.isPausePresented,
                      let currentEngine = self.liveEngine,
                      currentEngine.phase == .completedExercise,
                      currentEngine.currentExercise?.id == exerciseID,
                      currentEngine.results.count == completedResultCount,
                      self.liveExerciseWasAnsweredCorrectly
                else { return }

                self.correctAdvanceTask = nil
                self.continueLiveSession()
            } catch is CancellationError {
                return
            } catch {
                self?.liveSessionError = String(describing: error)
            }
        }
    }

    private func cancelAutomaticCorrectAdvance() {
        correctAdvanceTask?.cancel()
        correctAdvanceTask = nil
    }

    private func corePhase(_ phase: PracticePhase) -> TrainingPhase {
        switch phase {
        case .any: .any
        case .opening: .opening
        case .middlegame: .middlegame
        case .endgame: .endgame
        }
    }

    private func practiceDirection(_ mode: TrainingMode) -> PracticeDirection {
        switch mode {
        case .mixed: .mixed
        case .boardToSAN: .boardToSAN
        case .sanToBoard: .sanToBoard
        }
    }

    private func applyDraftConfiguration(_ configuration: TrainingSessionConfiguration) {
        direction = practiceDirection(configuration.mode)
        perspective = configuration.perspective == .white ? .white : .black
        answerMethod = configuration.answerMethod == .typed ? .type : .multipleChoice
        phase = practicePhase(configuration.phase)
        practiceLength = PracticeLength(configuration.length)
    }

    private func rememberCurrentPracticeConfiguration() {
        let configuration = coreConfiguration

        // TrainingSessionConfiguration owns cross-field normalization. In
        // particular, choosing Full Game changes the persisted phase to Any.
        applyDraftConfiguration(configuration)

        guard !isUsingDesignFixtures,
              profileStore != nil,
              journey == .browsing,
              !isResettingStatistics,
              !isPreparingProfile,
              configuration != rememberedPracticeState.configuration
        else { return }

        rememberedPracticeState.configuration = configuration
        practiceStore.save(rememberedPracticeState)

        do {
            try updatePersistedProfile { profile in
                profile.updateRememberedPracticeConfiguration(configuration)
            }
            liveSessionError = nil
        } catch {
            liveSessionError = "The Fluency Profile could not save these practice choices. \(error)"
        }
    }

    @discardableResult
    private func recordLatestCompletedExerciseIfNeeded() -> Bool {
        guard let session = activePracticeProfileSession,
              let result = liveEngine?.results.last
        else { return false }

        let context = session.context
        let identifier = FluencyExerciseRecord.identifier(
            sessionID: context.id,
            exerciseID: result.exercise.id
        )
        if activeProfile.exerciseRecords.contains(where: { $0.id == identifier }) {
            if activeExerciseTiming?.exerciseIdentifier == result.exercise.id {
                activeExerciseTiming = nil
            }
            return true
        }

        guard let timing = activeExerciseTiming,
              timing.exerciseIdentifier == result.exercise.id
        else {
            liveSessionError = "The Fluency Profile could not measure this exercise."
            return false
        }

        let completedAt = Date()
        let record = FluencyExerciseRecord(
            result: result,
            context: context,
            completedAt: completedAt,
            responseTimeSeconds: timing.elapsed(at: completedAt)
        )
        do {
            try updatePersistedProfile(expectedHistoryGeneration: session.historyGeneration) { profile in
                guard !profile.exerciseRecords.contains(where: { $0.id == identifier }) else { return }
                try profile.recordExercise(record, at: completedAt)
            }
            activeExerciseTiming = nil
            return true
        } catch FluencyProfileDocumentStoreError.historyGenerationChanged {
            handleHistoryGenerationChange(during: session)
            return false
        } catch {
            liveSessionError = "The Fluency Profile could not save this exercise. You can retry without leaving the current screen. \(error)"
            return false
        }
    }

    private func showLiveSummary(endedEarly: Bool) {
        guard let engine = liveEngine,
              let completion = engine.completion,
              let gameID = liveSelection?.game.id,
              let session = activePracticeProfileSession
        else {
            journey = .summary(endedEarly: endedEarly)
            return
        }
        if !engine.results.isEmpty,
           !recordLatestCompletedExerciseIfNeeded() {
            return
        }
        let completedAt = Date()
        do {
            try updatePersistedProfile(expectedHistoryGeneration: session.historyGeneration) { profile in
                guard !profile.recentSessions.contains(where: { $0.id == session.context.id }) else { return }
                try profile.recordSession(
                    FluencySessionRecord(
                        context: session.context,
                        completion: completion,
                        completedAt: completedAt
                    ),
                    at: completedAt
                )
            }
        } catch FluencyProfileDocumentStoreError.historyGenerationChanged {
            handleHistoryGenerationChange(during: session)
            return
        } catch {
            liveSessionError = "The Fluency Profile could not save this session. \(error)"
            return
        }
        activeExerciseTiming = nil
        completedPracticeSession = CompletedPracticeSession(
            configuration: engine.configuration,
            gameID: gameID,
            completion: completion,
            completedAt: completedAt
        )
        designScenario = endedEarly ? .summaryEarly : .summaryComplete
        journey = .summary(endedEarly: endedEarly)
    }

    func practicePhase(_ phase: TrainingPhase) -> PracticePhase {
        switch phase {
        case .any: .any
        case .opening: .opening
        case .middlegame: .middlegame
        case .endgame: .endgame
        }
    }

    func showDesignBrowser() {
        #if DEBUG
        isDesignBrowserPresented = true
        #endif
    }

    func applyDesignScenario(_ scenario: DesignScenario) {
        cancelLiveMoveReplay(restoreBoard: false)
        cancelAutomaticCorrectAdvance()
        presentationTask?.cancel()
        liveSessionGeneration &+= 1
        isUsingDesignFixtures = true
        #if DEBUG
        // Switching to sample content must never read or replace a real game.
        scoresheet = PlayController(
            preview: scenario.previewGame,
            store: GameStore(directory: URL.temporaryDirectory.appending(path: UUID().uuidString))
        )
        #endif
        liveEngine = nil
        completedPracticeSession = nil
        liveSelection = nil
        activePracticeProfileSession = nil
        activeExerciseTiming = nil
        liveChoiceSet = nil
        liveAnimatedMove = nil
        liveBoardFENOverride = nil
        liveMoveAccessibilityAnnouncement = nil
        designScenario = scenario
        profileGateState = nil
        selectedDestination = .home
        journey = .browsing
        isPausePresented = false
        isGameInfoPresented = false
        isImportPGNPresented = false
        pgnImportStatus = .idle
        isMobileSettingsPresented = false
        isDesignBrowserPresented = false
        isPracticeUnavailable = false
        progressState = .populated
        profileLocation = .iCloud
        selectedLibraryGameID = 1
        librarySearchDraft = ""
        librarySearchText = ""
        libraryScope = .all
        isLibraryGameInfoRequested = scenario == .gameInfoLibrary
        selectedChoice = nil
        trainingFeedbackContext = .endgameChoice
        trainingBoardAttemptContext = .whiteOpening
        sanEntry = ""
        isKeypadVisible = true
        direction = .boardToSAN
        perspective = .white
        answerMethod = .type
        phase = .any
        moveCount = 3

        switch scenario {
        case .welcome:
            profileGateState = .welcome
        case .profileResolving:
            profileGateState = .resolving
        case .profileUnavailable:
            profileGateState = .unavailable
        case .home:
            break
        case .gameSetup, .otterSheet, .gameRecorder, .recordedResult:
            journey = .playAndRecord
        case .practiceBoardToSAN:
            selectedDestination = .practice
        case .practiceSANToBoard:
            selectedDestination = .practice
            direction = .sanToBoard
            perspective = .black
            phase = .endgame
        case .practiceUnavailable:
            selectedDestination = .practice
            isPracticeUnavailable = true
        case .progressEmpty:
            selectedDestination = .progress
            progressState = .empty
        case .progressPopulated:
            selectedDestination = .progress
        case .library:
            selectedDestination = .library
        case .gameInfoLibrary:
            selectedDestination = .library
            selectedLibraryGameID = 1
        case .gameInfoContextual:
            setTrainingState(.keypadWhiteMiddlegame)
            isGameInfoPresented = true
        case .importPGN:
            selectedDestination = .library
            isImportPGNPresented = true
        case .importPGNSuccess:
            selectedDestination = .library
            pgnImportStatus = .succeeded(addedCount: 2, duplicateCount: 1)
            isImportPGNPresented = true
        case .importPGNDuplicate:
            selectedDestination = .library
            pgnImportStatus = .succeeded(addedCount: 0, duplicateCount: 1)
            isImportPGNPresented = true
        case .importPGNFailure:
            selectedDestination = .library
            pgnImportStatus = .failed(
                "Game 1 was not imported because its mainline contains an illegal move."
            )
            isImportPGNPresented = true
        case .settingsICloud:
            selectedDestination = .settings
        case .settingsLocal:
            selectedDestination = .settings
            profileLocation = .local
        case .trainingTypedWhiteOpening:
            setTrainingState(.typedWhiteOpening)
            isKeypadVisible = false
        case .trainingKeypadWhiteMiddlegame:
            setTrainingState(.keypadWhiteMiddlegame)
        case .trainingKeypadBlackMiddlegame:
            setTrainingState(.keypadBlackMiddlegame)
            perspective = .black
        case .trainingChoiceWhiteEndgame:
            answerMethod = .multipleChoice
            phase = .endgame
            setTrainingState(.choiceWhiteEndgame)
        case .trainingSANBoardWhiteOpening:
            direction = .sanToBoard
            phase = .opening
            trainingBoardAttemptContext = .whiteOpening
            setTrainingState(.sanBoardWhiteOpening)
        case .trainingSANBoardBlackEndgame:
            direction = .sanToBoard
            perspective = .black
            phase = .endgame
            trainingBoardAttemptContext = .blackEndgame
            setTrainingState(.sanBoardBlackEndgame)
        case .trainingOrientation:
            direction = .sanToBoard
            perspective = .black
            phase = .middlegame
            setTrainingState(.orientation)
        case .trainingOpponentMove:
            setTrainingState(.opponentMoving)
        case .trainingCorrect:
            answerMethod = .multipleChoice
            phase = .endgame
            selectedChoice = "g8=Q+"
            setTrainingState(.correct)
        case .trainingIncorrect:
            answerMethod = .multipleChoice
            phase = .endgame
            selectedChoice = "g8=Q"
            setTrainingState(.incorrect)
        case .trainingCorrection:
            trainingFeedbackContext = .middlegameTyped
            sanEntry = "Rxe7"
            isKeypadVisible = false
            setTrainingState(.correction)
        case .trainingWrongMove:
            direction = .sanToBoard
            trainingBoardAttemptContext = .whiteOpening
            setTrainingState(.wrongMove)
        case .trainingIllegalMove:
            direction = .sanToBoard
            perspective = .black
            phase = .endgame
            trainingBoardAttemptContext = .blackEndgame
            setTrainingState(.illegalMove)
        case .trainingExerciseComplete:
            setTrainingState(.exerciseComplete)
        case .trainingPaused:
            setTrainingState(.keypadWhiteMiddlegame)
            isPausePresented = true
        case .summaryComplete:
            journey = .summary(endedEarly: false)
        case .summaryEarly:
            journey = .summary(endedEarly: true)
        }
    }

    func selectPreviousDesignScenario() {
        guard let index = DesignScenario.allCases.firstIndex(of: designScenario) else { return }
        let previous = index == DesignScenario.allCases.startIndex
            ? DesignScenario.allCases.index(before: DesignScenario.allCases.endIndex)
            : DesignScenario.allCases.index(before: index)
        applyDesignScenario(DesignScenario.allCases[previous])
    }

    func selectNextDesignScenario() {
        guard let index = DesignScenario.allCases.firstIndex(of: designScenario) else { return }
        let next = DesignScenario.allCases.index(after: index)
        applyDesignScenario(
            next == DesignScenario.allCases.endIndex
                ? DesignScenario.allCases[DesignScenario.allCases.startIndex]
                : DesignScenario.allCases[next]
        )
    }

    private func setTrainingState(_ state: TrainingDesignState) {
        trainingState = state
        journey = .training
        isPausePresented = false

        switch state {
        case .typedWhiteOpening:
            sanEntry = ""
        case .keypadWhiteMiddlegame:
            sanEntry = "Rxe7"
        case .keypadBlackMiddlegame:
            sanEntry = "Bxf2"
        case .correction:
            if sanEntry.isEmpty { sanEntry = "Rxe7" }
        default:
            break
        }
    }

    private func applyDesignScenarioPreservingFeedbackContext(_ scenario: DesignScenario) {
        let context = trainingFeedbackContext
        applyDesignScenario(scenario)
        trainingFeedbackContext = context

        switch context {
        case .openingTyped:
            direction = .boardToSAN
            perspective = .white
            answerMethod = .type
            phase = .opening
            isKeypadVisible = false
        case .middlegameTyped:
            direction = .boardToSAN
            perspective = .white
            answerMethod = .type
            phase = .middlegame
            isKeypadVisible = true
        case .blackMiddlegameTyped:
            direction = .boardToSAN
            perspective = .black
            answerMethod = .type
            phase = .middlegame
            isKeypadVisible = true
        case .endgameChoice:
            direction = .boardToSAN
            perspective = .white
            answerMethod = .multipleChoice
            phase = .endgame
        case .whiteOpeningBoard:
            direction = .sanToBoard
            perspective = .white
            answerMethod = .type
            phase = .opening
            isKeypadVisible = false
        case .blackEndgameBoard:
            direction = .sanToBoard
            perspective = .black
            answerMethod = .type
            phase = .endgame
            isKeypadVisible = false
        }

        if scenario == .trainingCorrection {
            switch context {
            case .openingTyped: sanEntry = "b5"
            case .blackMiddlegameTyped: sanEntry = "Bxf2"
            case .middlegameTyped, .endgameChoice: sanEntry = "Rxe7"
            case .whiteOpeningBoard, .blackEndgameBoard: break
            }
        } else if scenario == .trainingCorrect {
            switch context {
            case .openingTyped: sanEntry = "Bb5"
            case .middlegameTyped: sanEntry = "Rxe7+"
            case .blackMiddlegameTyped: sanEntry = "Bxf2+"
            case .endgameChoice: selectedChoice = "g8=Q+"
            case .whiteOpeningBoard, .blackEndgameBoard: break
            }
        }
    }

    private func applyDesignScenarioPreservingBoardAttemptContext(_ scenario: DesignScenario) {
        let context = trainingBoardAttemptContext
        applyDesignScenario(scenario)
        trainingBoardAttemptContext = context
        direction = .sanToBoard
        answerMethod = .type

        switch context {
        case .whiteOpening:
            perspective = .white
            phase = .opening
        case .blackEndgame:
            perspective = .black
            phase = .endgame
        }
    }

    private static func argumentValue(after flag: String, in arguments: [String]) -> String? {
        guard let flagIndex = arguments.firstIndex(of: flag) else { return nil }
        let valueIndex = arguments.index(after: flagIndex)
        guard valueIndex < arguments.endIndex else { return nil }
        return arguments[valueIndex]
    }

    private static func legacyScenario(in arguments: [String]) -> DesignScenario? {
        if arguments.contains("-prototypeOnboarding") { return .welcome }
        if arguments.contains("-prototypePractice") { return .practiceBoardToSAN }
        if arguments.contains("-prototypeTraining") { return .trainingKeypadWhiteMiddlegame }
        if arguments.contains("-prototypeSummary") { return .summaryComplete }
        return nil
    }
}
