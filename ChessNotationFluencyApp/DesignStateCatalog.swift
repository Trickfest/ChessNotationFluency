import SwiftUI

enum DesignStateGroup: String, CaseIterable, Identifiable {
    case launchAndProfiles = "Launch & Profiles"
    case browsing = "Browsing"
    case trainingPresentations = "Training Presentations"
    case feedbackAndCompletion = "Feedback & Completion"

    var id: String { rawValue }
}

enum DesignScenario: String, CaseIterable, Identifiable {
    case welcome = "welcome"
    case profileChoice = "profile-choice"
    case profileResolving = "profile-resolving"
    case profileUnavailable = "profile-unavailable-icloud"
    case home = "home"
    case practiceBoardToSAN = "practice-board-to-san"
    case practiceSANToBoard = "practice-san-to-board"
    case practiceUnavailable = "practice-unavailable"
    case progressEmpty = "progress-empty"
    case progressPopulated = "progress-populated"
    case library = "library-populated"
    case gameInfoLibrary = "game-info-library"
    case gameInfoContextual = "game-info-contextual"
    case importPGN = "import-pgn"
    case settingsICloud = "settings-icloud-profile"
    case settingsLocal = "settings-local-profile"
    case profileManagementICloud = "profile-management-icloud"
    case profileManagementLocal = "profile-management-local"
    case trainingTypedWhiteOpening = "training-b2san-typed-white-opening"
    case trainingKeypadWhiteMiddlegame = "training-b2san-keypad-white-middlegame"
    case trainingKeypadBlackMiddlegame = "training-b2san-keypad-black-middlegame"
    case trainingChoiceWhiteEndgame = "training-b2san-choice-white-endgame"
    case trainingSANBoardWhiteOpening = "training-san2board-white-opening"
    case trainingSANBoardBlackEndgame = "training-san2board-black-endgame"
    case trainingOrientation = "training-preceding-opponent-orientation"
    case trainingOpponentMove = "training-opponent-move-playing"
    case trainingCorrect = "training-answer-correct"
    case trainingIncorrect = "training-answer-incorrect"
    case trainingCorrection = "training-targeted-correction"
    case trainingWrongMove = "training-board-move-wrong"
    case trainingIllegalMove = "training-board-move-illegal"
    case trainingExerciseComplete = "training-exercise-complete"
    case trainingPaused = "training-paused"
    case summaryComplete = "summary-complete"
    case summaryEarly = "summary-ended-early"

    var id: String { rawValue }

    var group: DesignStateGroup {
        switch self {
        case .welcome, .profileChoice, .profileResolving, .profileUnavailable,
             .settingsICloud, .settingsLocal, .profileManagementICloud,
             .profileManagementLocal:
            .launchAndProfiles
        case .home, .practiceBoardToSAN, .practiceSANToBoard,
             .practiceUnavailable, .progressEmpty, .progressPopulated,
             .library, .gameInfoLibrary, .gameInfoContextual, .importPGN:
            .browsing
        case .trainingTypedWhiteOpening, .trainingKeypadWhiteMiddlegame,
             .trainingKeypadBlackMiddlegame, .trainingChoiceWhiteEndgame,
             .trainingSANBoardWhiteOpening, .trainingSANBoardBlackEndgame,
             .trainingOrientation, .trainingOpponentMove:
            .trainingPresentations
        case .trainingCorrect, .trainingIncorrect, .trainingCorrection,
             .trainingWrongMove, .trainingIllegalMove,
             .trainingExerciseComplete, .trainingPaused, .summaryComplete,
             .summaryEarly:
            .feedbackAndCompletion
        }
    }

    var title: String {
        switch self {
        case .welcome: "Welcome"
        case .profileChoice: "Open or Create Profile"
        case .profileResolving: "Resolving Profile"
        case .profileUnavailable: "Profile Unavailable"
        case .home: "Home"
        case .practiceBoardToSAN: "Configure Board to SAN"
        case .practiceSANToBoard: "Configure SAN to Board"
        case .practiceUnavailable: "Practice Disabled"
        case .progressEmpty: "Progress — Empty"
        case .progressPopulated: "Progress — Populated"
        case .library: "Game Library"
        case .gameInfoLibrary: "Game Info — Library"
        case .gameInfoContextual: "Game Info — Contextual"
        case .importPGN: "Import PGN Explanation"
        case .settingsICloud: "Settings — iCloud Profile"
        case .settingsLocal: "Settings — Local Profile"
        case .profileManagementICloud: "Profile Management — iCloud"
        case .profileManagementLocal: "Profile Management — Local"
        case .trainingTypedWhiteOpening: "Watch & Write — Keyboard"
        case .trainingKeypadWhiteMiddlegame: "Watch & Write — Keypad"
        case .trainingKeypadBlackMiddlegame: "Watch & Write — Black"
        case .trainingChoiceWhiteEndgame: "Watch & Write — Choices"
        case .trainingSANBoardWhiteOpening: "Read & Play — White"
        case .trainingSANBoardBlackEndgame: "Read & Play — Black"
        case .trainingOrientation: "Preceding Move Orientation"
        case .trainingOpponentMove: "Opponent Move Presentation"
        case .trainingCorrect: "Correct Answer"
        case .trainingIncorrect: "Incorrect Answer"
        case .trainingCorrection: "Targeted Correction"
        case .trainingWrongMove: "Wrong Legal Move"
        case .trainingIllegalMove: "Illegal Move"
        case .trainingExerciseComplete: "Exercise Complete"
        case .trainingPaused: "Practice Paused"
        case .summaryComplete: "Session Summary"
        case .summaryEarly: "Early-Exit Summary"
        }
    }

    var detail: String {
        switch self {
        case .welcome: "First launch, before a profile is selected."
        case .profileChoice: "Open an existing profile or choose local/iCloud storage."
        case .profileResolving: "Blocking launch state while the selected document opens."
        case .profileUnavailable: "Recover from a selected profile that cannot be opened."
        case .home: "One-action reentry with remembered practice choices."
        case .practiceBoardToSAN: "All Board-to-SAN configuration choices."
        case .practiceSANToBoard: "Configuration with the inapplicable answer method hidden."
        case .practiceUnavailable: "Representative disabled state with a recovery explanation."
        case .progressEmpty: "First-use explanation and a dominant Quick Practice action."
        case .progressPopulated: "Concise metrics and recent fixture sessions."
        case .library: "Four training-coverage games and the permanent import affordance."
        case .gameInfoLibrary: "Metadata reached from the game library."
        case .gameInfoContextual: "Metadata presented without leaving focused practice."
        case .importPGN: "Permanent future-feature explanation."
        case .settingsICloud: "Utility hierarchy with a shared profile location."
        case .settingsLocal: "Utility hierarchy with device-local storage copy."
        case .profileManagementICloud: "Profile actions and shared-history explanation."
        case .profileManagementLocal: "Move-to-iCloud placement and device-local warning."
        case .trainingTypedWhiteOpening: "Keypad-hidden, focusable SAN entry for a keyboard."
        case .trainingKeypadWhiteMiddlegame: "App-owned canonical SAN keypad."
        case .trainingKeypadBlackMiddlegame: "Black perspective and selected-side language."
        case .trainingChoiceWhiteEndgame: "Four plausible SAN answers in an endgame position."
        case .trainingSANBoardWhiteOpening: "Read SAN and tap or drag the board."
        case .trainingSANBoardBlackEndgame: "Black-at-bottom SAN-to-board presentation."
        case .trainingOrientation: "The preceding opponent move establishes a later position."
        case .trainingOpponentMove: "Non-interactive opponent reply presentation."
        case .trainingCorrect: "Success treatment that does not depend on color."
        case .trainingIncorrect: "Selected wrong answer with a clear retry path."
        case .trainingCorrection: "Specific canonical-SAN coaching without advancing."
        case .trainingWrongMove: "A legal move that is not the source-game move."
        case .trainingIllegalMove: "An illegal attempt, distinct from a wrong legal move."
        case .trainingExerciseComplete: "A brief completion bridge before the next task."
        case .trainingPaused: "Resume or safely end the current short session."
        case .summaryComplete: "Concise completed-session result."
        case .summaryEarly: "Completed work retained after a safe early exit."
        }
    }

    var symbol: String {
        switch group {
        case .launchAndProfiles: "person.text.rectangle"
        case .browsing: "rectangle.grid.1x2"
        case .trainingPresentations: "checkerboard.rectangle"
        case .feedbackAndCompletion: "checkmark.bubble"
        }
    }
}

enum DesignColorScheme: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var id: String { rawValue }

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

enum DesignTypeSize: String, CaseIterable, Identifiable {
    case system = "System"
    case extraExtraExtraLarge = "XXXL"
    case accessibility3 = "Accessibility 3"

    var id: String { rawValue }

    var dynamicTypeSize: DynamicTypeSize? {
        switch self {
        case .system: nil
        case .extraExtraExtraLarge: .xxxLarge
        case .accessibility3: .accessibility3
        }
    }
}

enum ProfileGateState: Equatable {
    case welcome
    case choice
    case resolving
    case unavailable
}

enum ProfileLocation: String, Equatable {
    case iCloud = "iCloud Drive"
    case local = "On This Device"
}

enum ProgressDesignState: Equatable {
    case empty
    case populated
}

enum TrainingDesignState: String, Equatable {
    case typedWhiteOpening
    case keypadWhiteMiddlegame
    case keypadBlackMiddlegame
    case choiceWhiteEndgame
    case sanBoardWhiteOpening
    case sanBoardBlackEndgame
    case orientation
    case opponentMoving
    case correct
    case incorrect
    case correction
    case wrongMove
    case illegalMove
    case exerciseComplete
}

enum TrainingFeedbackContext: Equatable {
    case openingTyped
    case middlegameTyped
    case blackMiddlegameTyped
    case endgameChoice
    case whiteOpeningBoard
    case blackEndgameBoard
}
