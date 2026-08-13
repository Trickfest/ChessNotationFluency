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

enum PrototypeJourney: Equatable {
    case browsing
    case training
    case summary(endedEarly: Bool)
}

enum PracticeDirection: String, CaseIterable, Identifiable {
    case boardToSAN = "Board to SAN"
    case sanToBoard = "SAN to Board"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .boardToSAN: "Watch the move, then write its notation."
        case .sanToBoard: "Read the notation, then play the move."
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

@MainActor
@Observable
final class FluencyPrototypeModel {
    var profileGateState: ProfileGateState?
    var selectedDestination: FluencyDestination = .home
    var journey: PrototypeJourney = .browsing
    var isPausePresented = false
    var isGameInfoPresented = false
    var isImportExplanationPresented = false
    var isMobileSettingsPresented = false
    var isProfileManagementPresented = false
    var isDesignBrowserPresented = false

    var direction: PracticeDirection = .boardToSAN
    var perspective: PracticePerspective = .white
    var answerMethod: PracticeAnswerMethod = .type
    var phase: PracticePhase = .any
    var moveCount = 3
    var sanEntry = ""
    var isKeypadVisible = true
    var selectedChoice: String?
    var selectedLibraryGameID: Int? = 1

    var progressState: ProgressDesignState = .populated
    var profileLocation: ProfileLocation = .iCloud
    var isPracticeUnavailable = false
    var trainingState: TrainingDesignState = .keypadWhiteMiddlegame
    var trainingFeedbackContext: TrainingFeedbackContext = .endgameChoice
    var trainingBoardAttemptContext: TrainingBoardAttemptContext = .whiteOpening

    var designScenario: DesignScenario = .home
    var designColorScheme: DesignColorScheme = .system
    var designTypeSize: DesignTypeSize = .system
    var designIncreasedContrast = false
    var designReduceTransparency = false
    var designReduceMotion = false

    var hasProfile: Bool { profileGateState == nil }

    init() {
        profileGateState = nil

        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        let requestedScenario = Self.argumentValue(after: "-designState", in: arguments)
            .flatMap(DesignScenario.init(rawValue:))
            ?? Self.legacyScenario(in: arguments)
            ?? .home
        applyDesignScenario(requestedScenario)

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
        applyDesignScenario(.home)
        #endif
    }

    var practiceSummary: String {
        var values = [direction.rawValue, perspective.rawValue]
        if direction == .boardToSAN {
            values.append(answerMethod.rawValue)
        }
        values.append(phase.rawValue)
        values.append("\(moveCount) moves")
        return values.joined(separator: " · ")
    }

    func useFixtureProfile() {
        applyDesignScenario(.home)
    }

    func showProfileChoice() {
        applyDesignScenario(.profileChoice)
    }

    func startPractice() {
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
        isPausePresented = true
    }

    func resume() {
        isPausePresented = false
    }

    func endPractice() {
        isPausePresented = false
        designScenario = .summaryEarly
        journey = .summary(endedEarly: true)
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
        journey = .browsing
        selectedDestination = .home
    }

    func showProgress() {
        journey = .browsing
        selectedDestination = .progress
    }

    func configurePractice() {
        guard journey == .browsing else { return }
        designScenario = direction == .boardToSAN
            ? .practiceBoardToSAN
            : .practiceSANToBoard
        selectedDestination = .practice
    }

    func quickPractice() {
        guard hasProfile, journey == .browsing else { return }
        applyDesignScenario(.trainingKeypadWhiteMiddlegame)
    }

    func appendSAN(_ component: String) {
        sanEntry.append(component)
    }

    func deleteSANCharacter() {
        guard !sanEntry.isEmpty else { return }
        sanEntry.removeLast()
    }

    func clearSAN() {
        sanEntry = ""
    }

    func previewSubmit() {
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

    func showDesignBrowser() {
        #if DEBUG
        isDesignBrowserPresented = true
        #endif
    }

    func applyDesignScenario(_ scenario: DesignScenario) {
        designScenario = scenario
        profileGateState = nil
        selectedDestination = .home
        journey = .browsing
        isPausePresented = false
        isGameInfoPresented = false
        isImportExplanationPresented = false
        isMobileSettingsPresented = false
        isProfileManagementPresented = false
        isDesignBrowserPresented = false
        isPracticeUnavailable = false
        progressState = .populated
        profileLocation = .iCloud
        selectedLibraryGameID = 1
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
        case .profileChoice:
            profileGateState = .choice
        case .profileResolving:
            profileGateState = .resolving
        case .profileUnavailable:
            profileGateState = .unavailable
        case .home:
            break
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
            isImportExplanationPresented = true
        case .settingsICloud:
            selectedDestination = .settings
        case .settingsLocal:
            selectedDestination = .settings
            profileLocation = .local
        case .profileManagementICloud:
            selectedDestination = .settings
            isProfileManagementPresented = true
        case .profileManagementLocal:
            selectedDestination = .settings
            profileLocation = .local
            isProfileManagementPresented = true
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
